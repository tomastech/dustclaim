class_name SquadOrders
extends RefCounted

const FORMATIONS: Array[String] = ["LINE", "WEDGE", "COLUMN"]
const MAX_POINTS: int = 8
const SPACING: float = 5.0

var members: Array[UnitBase] = []
var formation: int = 0
var draft: PackedVector2Array = []
var armed_ids: PackedInt64Array
var armed: String = "":
	set(value):
		armed = value
		armed_ids = actor_ids() if value in ["MOVE", "ATTACK", "PATROL", "HARVEST"] and FieldOperations.kharos() else PackedInt64Array()
var orders: PackedVector2Array = []
var flash: float = 0
var attacking: bool = false


static func available(bot: UnitBase) -> bool:
	return is_instance_valid(bot) and bot.visible and bot.hp > 0 and not bot.hostile() and bot.carrier == null and bot.passenger == null


static func fighter(bot: UnitBase) -> bool:
	return available(bot) and bot.faction.is_empty() and bot.code in UnitBase.FIGHTERS


func actor_ids() -> PackedInt64Array:
	var ids: PackedInt64Array = [get_instance_id()]
	for bot: UnitBase in members:
		ids.append(bot.get_instance_id() if available(bot) and bot.faction.is_empty() else 0)
	return ids


func current(game: RelayField) -> bool:
	if armed_ids.is_empty() or armed_ids == actor_ids():
		return true
	game.ops.cancel()
	game._message("Selection changed. Choose the order again.")
	return false


func center() -> Vector2:
	var point: Vector2 = Vector2.ZERO
	for bot: UnitBase in members:
		point += bot.pos
	return point / maxi(1, members.size())


func fighters() -> Array[UnitBase]:
	var result: Array[UnitBase] = []
	for bot: UnitBase in members:
		if fighter(bot):
			result.append(bot)
	return result


func change(candidates: Array[UnitBase], additive: bool = false, toggle: bool = false) -> void:
	if not additive:
		members.clear()
	for bot: UnitBase in candidates:
		if not available(bot):
			continue
		if bot not in members:
			members.append(bot)
		elif toggle:
			members.erase(bot)
	armed = ""
	flash = 0


func prune() -> void:
	for i: int in range(members.size() - 1, -1, -1):
		if not available(members[i]):
			members.remove_at(i)
	if members.is_empty() and armed != "RALLY":
		armed = ""


func facing(point: Vector2, explicit: Vector2) -> Vector2:
	var direction: Vector2 = explicit.normalized() if not explicit.is_zero_approx() else center().direction_to(point)
	return Vector2.UP if direction.is_zero_approx() else direction


func offsets(count: int, forward: Vector2) -> PackedVector2Array:
	var result: PackedVector2Array = []
	var right: Vector2 = Vector2(-forward.y, forward.x)
	var mean: Vector2 = Vector2.ZERO
	for i: int in range(count):
		var pos: Vector2 = right * i
		if formation == 1:
			var rank: int = (i + 1) >> 1
			pos = (right * (-0.8 if i % 2 else 0.8) - forward * 0.8) * rank
		elif formation == 2:
			pos = -forward * i
		result.append(pos * SPACING)
		mean += result[-1]
	for i: int in range(count):
		result[i] -= mean / count
	return result


func destinations(game: RelayField, point: Vector2, direction: Vector2, force: Array[UnitBase]) -> PackedVector2Array:
	# Read live orders so retasking, arrival and cancellation release old slots immediately.
	var ground: PackedVector2Array = []
	var air: PackedVector2Array = []
	for bot: UnitBase in game.ops.units:
		if not available(bot) or not bot.faction.is_empty() or bot in force:
			continue
		var reserved: Vector2 = bot.pos if bot.path.is_empty() else bot.path[-1]
		if bot.air:
			air.append(reserved)
		else:
			ground.append(reserved)
	var free: Array[UnitBase] = force.duplicate()
	var assigned: PackedVector2Array = []
	assigned.resize(force.size())
	for offset: Vector2 in offsets(force.size(), direction):
		var ideal: Vector2 = UnitBase.clamp_target(point + offset)
		var closest: UnitBase = free[0]
		for bot: UnitBase in free:
			if bot.pos.distance_squared_to(ideal) < closest.pos.distance_squared_to(ideal):
				closest = bot
		free.erase(closest)
		var endpoint: Vector2 = _open_slot(game.navigation, ideal, air if closest.air else ground, closest.air, closest.pos)
		assigned[force.find(closest)] = endpoint
		if endpoint.is_finite():
			# Preserve the spacing of a mixed formation even where flight paths overlap ground.
			ground.append(endpoint)
			air.append(endpoint)
	return assigned


func _open_slot(grid: AStarGrid2D, ideal: Vector2, slots: PackedVector2Array, flying: bool, approach: Vector2 = Vector2.INF) -> Vector2:
	var origin: Vector2i = Vector2i(ideal.round())
	for ring: int in range(15):
		var best: Vector2 = Vector2.INF
		var distance: float = INF
		for x: int in range(-ring, ring + 1):
			for y: int in range(-ring, ring + 1):
				if maxi(absi(x), absi(y)) != ring:
					continue
				var cell: Vector2i = origin + Vector2i(x, y)
				if not grid.is_in_boundsv(cell) or (not flying and grid.is_point_solid(cell)):
					continue
				var candidate: Vector2 = Vector2(cell)
				var score: float = candidate.distance_squared_to(ideal)
				if score > distance:
					continue
				# Break ties on the approach side so a late arrival needn't cross a parked unit.
				if score == distance and candidate.distance_squared_to(approach) >= best.distance_squared_to(approach):
					continue
				for used: Vector2 in slots:
					if used.distance_squared_to(candidate) < 17.0:
						score = INF
						break
				if score < INF:
					best = candidate
					distance = score
		if best.is_finite():
			return best
	return Vector2.INF


func mark_patrol(game: RelayField, point: Vector2) -> void:
	var cell: Vector2 = game._nearest(point)
	if draft.size() > 1 and draft[0].distance_to(cell) <= 2.5:
		start_patrol(game)
	elif draft.is_empty() or draft[-1].distance_to(cell) > 2.5:
		draft.append(cell)
		if draft.size() == MAX_POINTS:
			start_patrol(game)
		elif game.hud.touch:
			game._message("Patrol / Tap a second point." if draft.size() == 1 else "Patrol / Tap Start to loop or add another point.")
		else:
			game._message("Patrol / Add a point, then press J or Enter to loop.")


func start_patrol(game: RelayField) -> void:
	if not current(game):
		return
	var force: Array[UnitBase] = fighters()
	if draft.size() < 2 or force.is_empty():
		game._message("Patrol needs fighters and at least two points.")
		return
	var slots: PackedVector2Array = offsets(force.size(), draft[0].direction_to(draft[1]))
	var loops: Array[PackedVector2Array] = []
	for bot: UnitBase in force:
		loops.append(PackedVector2Array())
	for point: Vector2 in draft:
		var used: PackedVector2Array = []
		for i: int in force.size():
			var ideal: Vector2 = UnitBase.clamp_target(point + slots[i])
			var slot: Vector2 = _open_slot(game.navigation, ideal, used, false)
			if not slot.is_finite():
				game._message("Not enough space. Try a smaller patrol.")
				return
			loops[i].append(slot)
			used.append(slot)
	var started: int = 0
	for i: int in force.size():
		var bot: UnitBase = force[i]
		bot.holding = false
		bot.target = ""
		if bot == game.rover:
			game.destination = -1
		if bot.patrol_leg(loops[i], 0):
			started += 1
	orders = draft.duplicate()
	draft.clear()
	acknowledge(false)
	game._message("Patrol / %d points / %d deployed" % [orders.size(), started])


func move(game: RelayField, point: Vector2, explicit: Vector2 = Vector2.ZERO, attack: bool = false) -> void:
	if not current(game):
		return
	prune()
	var scouting: bool = armed == "SCOUT"
	var force: Array[UnitBase] = fighters() if attack or scouting else members
	if force.is_empty():
		game._message("Select combat units first." if attack or scouting else "Select a unit first.")
		return
	var direction: Vector2 = facing(point, explicit)
	var targets: PackedVector2Array = destinations(game, point, direction, force)
	orders.clear()
	for i: int in range(force.size()):
		var bot: UnitBase = force[i]
		if not targets[i].is_finite():
			continue
		if bot == game.rover:
			game.destination = -1
		bot.holding = bot.air or bot.code == "CrawlerHarvester"
		bot.target = ""
		if scouting:
			bot.scout_origin = bot.pos
			bot.scout_goal = UnitBase.clamp_target(point)
		if bot.travel(targets[i], "SCOUT" if scouting else ("ATTACK_MOVE" if attack else "MOVE")):
			if not explicit.is_zero_approx() or force.size() > 1:
				bot.face_on_arrival = direction
			orders.append(targets[i])
	if orders.size() < force.size():
		game._message("%d of %d routes open." % [orders.size(), force.size()])
	acknowledge(attack)


func focus_fire(game: RelayField, enemy: UnitBase) -> void:
	if not current(game):
		return
	if not is_instance_valid(enemy) or not enemy.enemy() or not game.ops.spotted(enemy):
		if armed == "ATTACK" and FieldOperations.kharos():
			game._message("Choose a visible enemy.")
		return
	var force: Array[UnitBase] = fighters()
	var slots: PackedVector2Array = offsets(force.size(), facing(enemy.pos, Vector2.ZERO))
	var accepted: int = 0
	for i: int in range(force.size()):
		if game.ops.battle.focus_fire(force[i], enemy, slots[i]):
			if force[i] == game.rover:
				game.destination = -1
			accepted += 1
	if accepted == 0:
		game._message("No combat units can reach this target.")
		return
	orders = PackedVector2Array([enemy.pos])
	acknowledge(true)


func acknowledge(attack: bool) -> void:
	armed = ""
	attacking = attack
	flash = 0.75
	AudioSynth.play("move")
