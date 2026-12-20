class_name ForwardBases
extends RefCounted

const HOLD: float = 6.0
const CAPTURE_WARNING: String = "Losing outpost! Send defenders now."
const CONTEST: float = 12.0
const RADIUS: float = 9.0
const ORE_RANGE: float = 21.0

var ops: FieldOperations
var target: Dictionary = {}
var progress: float = 0.0
var contested: bool = false
var holds: Dictionary = {}
var intel: Dictionary = {}
var _former: Dictionary = {}
var _crew: Array[UnitBase] = []


func configure(sim: FieldOperations) -> void:
	ops = sim


func reset() -> void:
	for bot: UnitBase in _crew:
		if is_instance_valid(bot) and bot.state == "CAPTURE":
			bot.stop()
	_crew.clear()
	target = {}
	progress = 0.0
	contested = false


func reason(cell: Vector2i) -> String:
	var point: Vector2 = ops.grid.center(cell)
	if not ops.vision.sees(point):
		return "Scout the outpost site first."
	if ops.events.reserved(point):
		return "Keep the expedition site clear."
	if ops.expedition.reserved(point):
		return "Recover the cache before building here."
	var near: bool = false
	for i: int in KharosTerrain.ore_candidates(point):
		if point.distance_to(ops.vein(i)) <= ORE_RANGE and ops.known_ore(i):
			near = true
			break
	if not near:
		return "Map a deposit within 21 m."
	var error: String = ops.grid.outpost_reason(cell)
	if not error.is_empty():
		return error
	for site: Dictionary in ops.industry.sites:
		if point.distance_to(site.pos) < 7.0:
			return "Occupied by a rival."
	for bot: UnitBase in ops.units:
		if not bot.air and bot.hp > 0.0 and bot.carrier == null and bot.pos.distance_to(point) < 5.0:
			return "Move the unit off the site."
	var shortfall: int = ops.grid.cost("Outpost") - GameState.credits
	if shortfall > 0:
		return "Need %d more credits." % shortfall
	return ""


func place(cell: Vector2i) -> bool:
	var denial: String = reason(cell)
	if not denial.is_empty():
		ops.game._message(denial)
		return false
	return ops.grid.establish_outpost(cell)


func _active(site: Dictionary) -> bool:
	return site.get("ip") in CombatUnitAI.BASES and not Commanders.peaceful("", site.ip) and is_same(ops.industry.outpost_at(site.pos), site) and site.hp > 0.0


func _guarded(site: Dictionary) -> bool:
	return ops.industry.guarding_site(site)


func _staging(bot: UnitBase, center: Vector2, taken: PackedVector2Array) -> Vector2:
	if bot.pos.distance_to(center) <= RADIUS:
		return bot.pos
	var inward: Vector2 = center.direction_to(bot.pos)
	for step: int in range(12):
		var turn: int = ((step + 1) >> 1) * (1 if step % 2 == 0 else -1)
		var point: Vector2 = ops.game._nearest(center + inward.rotated(turn * PI / 6.0) * 7.3)
		if point.distance_to(center) > RADIUS:
			continue
		var free: bool = true
		for slot: Vector2 in taken:
			if point.distance_to(slot) < 3.8:
				free = false
				break
		if free:
			return point
	return Vector2.INF


func capture(site: Dictionary) -> bool:
	if site.has("ip") and Commanders.peaceful("", site.ip):
		ops.game._message("Ceasefire. End it in Diplomacy first." if Commanders.truce("", site.ip) else "Allied outposts cannot be captured.")
		return false
	if not _active(site) or not ops.vision.sees(site.pos):
		ops.game._message("Choose a visible, operating rival outpost.")
		return false
	if _guarded(site):
		ops.game._message("Destroy the outpost turret first.")
		return false
	var force: Array[UnitBase] = ops.squad.fighters()
	if force.is_empty():
		ops.game._message("Select fighters to capture.")
		return false
	reset()
	var slots: PackedVector2Array = []
	for bot: UnitBase in force:
		var point: Vector2 = _staging(bot, site.pos, slots)
		if not point.is_finite():
			continue
		if point == bot.pos:
			bot.stop()
			bot.state = "CAPTURE"
		elif not bot.travel(point, "CAPTURE"):
			continue
		bot.holding = false
		bot.target = ""
		bot.face_on_arrival = point.direction_to(site.pos)
		if bot == ops.game.rover:
			ops.game.destination = -1
		slots.append(point)
		_crew.append(bot)
	if _crew.is_empty():
		ops.game._message("No open route to this outpost.")
		return false
	target = site
	ops.diplomacy.aggression("", site.ip, 2)
	ops.squad.orders = PackedVector2Array([site.pos])
	ops.squad.acknowledge(true)
	ops.game._message("Hold the outpost for 6 seconds.")
	return true


func resume(bot: UnitBase, claim: Dictionary) -> void:
	var site: Dictionary = ops.industry.outpost_at(Vector2(claim.center[0], claim.center[1])) if claim.has("center") else ops.industry.outpost(claim.ip)
	if not _active(site) or site.ip != claim.ip or _guarded(site):
		return
	var slot: Vector2 = Vector2(claim.point[0], claim.point[1])
	if slot.distance_to(site.pos) > RADIUS or not bot.travel(slot, "CAPTURE"):
		return
	target = site
	_crew.append(bot)
	if bot.pos.distance_to(site.pos) <= RADIUS:
		progress = float(claim.progress)


func lost(point: Vector2, owner: String) -> bool:
	return owner in _former.get(point, [])


func _record(point: Vector2, previous: String, current: String) -> void:
	ops.diplomacy.aggression(current, previous, 3)
	var owners: Array = _former.get(point, [])
	owners.erase(current)
	if previous not in owners:
		owners.append(previous)
	_former[point] = owners


func _plant(point: Vector2) -> BuildingBase:
	var b: BuildingBase = ops.grid.at(ops.grid.cell_at(point))
	if b and b.outpost and b.world_pos == point and b.remaining <= 0.0 and b.hp > 0.0:
		return b
	return null


func claimable(ip: String, point: Vector2) -> bool:
	if not point.is_finite() or ip not in CombatUnitAI.BASES:
		return false
	var site: Dictionary = ops.industry.outpost_at(point)
	return not Commanders.peaceful(ip, site.ip) if not site.is_empty() else not Commanders.peaceful(ip, "") and _plant(point) != null


func guard(ip: String, point: Vector2) -> Vector2:
	if ip not in CombatUnitAI.BASES:
		return Vector2.INF
	var site: Dictionary = ops.industry.outpost_at(point)
	if not site.is_empty():
		if Commanders.peaceful(ip, site.ip):
			return Vector2.INF
		return ops.industry.guard_site(site).get("pos", Vector2.INF)
	if Commanders.peaceful(ip, "") or not _plant(point) or GameState.power_mw < 0:
		return Vector2.INF
	var nearest: Vector2 = Vector2.INF
	var reach: float = GameState.units_buildings.buildings.PulseTurret.range_m
	for b: BuildingBase in ops.grid.buildings:
		if b.code == "PulseTurret" and b.powered and b.world_pos.distance_to(point) <= reach:
			nearest = b.world_pos
			reach = nearest.distance_to(point)
	return nearest


func objective(ip: String) -> Dictionary:
	if ip not in CombatUnitAI.BASES:
		return {}
	var candidates: Array[Dictionary] = []
	if not Commanders.peaceful(ip, "") and ops.battle.front_available(""):
		for b: BuildingBase in ops.grid.buildings:
			if b.outpost and b.remaining <= 0.0:
				candidates.append({"pos": b.world_pos, "owner": ""})
	for site: Dictionary in ops.industry.sites:
		if site.outpost and site.code == "SilicaRefinery" and site.remaining <= 0.0 and not Commanders.peaceful(ip, site.ip) and ops.battle.front_available(site.ip):
			candidates.append({"pos": site.pos, "owner": site.ip, "mine": site.mine})
	var best: Dictionary = {}
	var score: float = INF
	var strategy: String = Commanders.strategy(ip)
	for candidate: Dictionary in candidates:
		var point: Vector2 = candidate.pos
		var distance: float = point.distance_to(CombatUnitAI.BASES[ip])
		var mine: int = candidate.get("mine", -1)
		if strategy == "Prospector" and mine >= 0 and mine < ops.patches.size():
			distance -= 100.0 * ops.patches[mine] / FieldOperations.DEPOSIT
		if lost(point, ip):
			distance -= maxf(160.0, KharosTerrain.EXTENT)
		if guard(ip, point).is_finite():
			distance += 85.0 if strategy == "Pioneer" else 22.0
		if not threat_at(point).is_empty():
			distance += 80.0
		if distance < score:
			score = distance
			best = candidate
	return best


func threat_at(point: Vector2) -> String:
	return holds.get(point, {}).get("ip", "")


func _defended(point: Vector2, ip: String) -> bool:
	for bot: UnitBase in ops.units:
		if bot.hp > 0 and bot.carrier == null and bot.code in UnitBase.FIGHTERS:
			if bot.pos.distance_squared_to(point) <= CONTEST * CONTEST and not Commanders.peaceful(ops.battle._team(bot), ip):
				return true
	return false


func _transfer(ip: String, point: Vector2) -> void:
	if not claimable(ip, point) or not ops.industry.can_take(point):
		return
	var site: Dictionary = ops.industry.outpost_at(point)
	var previous: String = ""
	var hp: float
	if site.is_empty():
		var b: BuildingBase = _plant(point)
		if not b:
			return
		hp = b.hp
		if ops.structure == b:
			ops.structure = null
		ops.grid.surrender(b)
	else:
		previous = site.ip
		hp = site.hp
		if not ops.industry.release_outpost(site):
			return
	_record(point, previous, ip)
	ops.industry.take_outpost(ip, point, hp)
	if previous.is_empty() or ops.vision.sees(point):
		var side: String = Commanders.name_of(ip)
		ops.alert(side + (" took your outpost." if previous.is_empty() else " captured a rival outpost."))
		var taken: Dictionary = ops.industry.outpost_at(point)
		taken.seen = true
		intel[point] = ip
	ops.vision.refresh()
	ops._contacts()


func _rival_tick(delta: float) -> void:
	var active: Dictionary = {}
	for bot: UnitBase in ops.units:
		if bot.tactic != CombatUnitAI.BREAK_MINE or not ops.battle.occupying(bot):
			continue
		var point: Vector2 = ops.battle.claim_point(bot)
		if active.has(point) or not claimable(bot.faction, point) or guard(bot.faction, point).is_finite():
			continue
		var hold: Dictionary = holds.get(point, {})
		var defended: bool = hold.get("contested", false)
		if hold.get("ip") != bot.faction:
			hold = {"ip": bot.faction, "progress": 0.0}
		var fresh: bool = not hold.has("contested")
		hold.contested = _defended(point, bot.faction)
		if (fresh or defended != hold.contested) and _plant(point):
			if hold.contested:
				ops.alert("Outpost contested. Keep defenders in range.")
			else:
				ops.alert(CAPTURE_WARNING)
				AudioSynth.play("sentry")
		hold.progress = 0.0 if hold.contested else minf(1.0, hold.progress + delta / HOLD)
		active[point] = hold
	if active.is_empty() and not holds.is_empty() and ops.game.notice == CAPTURE_WARNING:
		ops.game.notice_seconds = 0.0
	holds = active
	for point: Vector2 in holds.keys():
		if holds[point].progress >= 1.0 - 0.000001:
			_transfer(holds[point].ip, point)
			holds.erase(point)


func snapshot() -> Array:
	var rows: Array = []
	var points: Dictionary = _former.duplicate()
	points.merge(holds)
	points.merge(intel)
	for point: Vector2 in points:
		var row: Dictionary = {"point": [point.x, point.y], "former": _former.get(point, [])}
		if holds.has(point):
			row.hold = holds[point].duplicate()
		if intel.has(point):
			row.intel = intel[point]
		rows.append(row)
	return rows


func restore(rows: Array) -> void:
	holds.clear()
	_former.clear()
	intel.clear()
	for row: Dictionary in rows:
		var point: Vector2 = Vector2(row.point[0], row.point[1])
		if not row.former.is_empty():
			_former[point] = row.former.duplicate()
		if row.has("hold") and claimable(row.hold.ip, point):
			holds[point] = row.hold.duplicate()
		if row.has("intel"):
			intel[point] = row.intel
	for site: Dictionary in ops.industry.sites:
		if site.seen and site.outpost and site.code == "SilicaRefinery" and not intel.has(site.pos):
			intel[site.pos] = site.ip


func valid(rows: Variant) -> bool:
	if not rows is Array or rows.size() > 4096:
		return false
	var seen: Dictionary = {}
	for row: Variant in rows:
		if not row is Dictionary or not ops._pair(row.get("point"), -KharosTerrain.BUILD_LIMIT, KharosTerrain.BUILD_LIMIT):
			return false
		var point: Vector2 = Vector2(row.point[0], row.point[1])
		if point in seen or ops.grid.center(ops.grid.cell_at(point)) != point:
			return false
		seen[point] = true
		if row.has("intel") and row.intel not in CombatUnitAI.BASES:
			return false
		if not row.get("former") is Array or row.former.size() > CombatUnitAI.BASES.size():
			return false
		for side: Variant in row.former:
			if side != "" and side not in CombatUnitAI.BASES:
				return false
		if row.has("hold"):
			var hold: Variant = row.hold
			if not hold is Dictionary or hold.get("ip") not in CombatUnitAI.BASES:
				return false
			if not hold.get("contested") is bool or not ops._number(hold.get("progress"), 0, 1):
				return false
	return true


func tick(delta: float) -> void:
	_rival_tick(delta)
	if target.is_empty():
		return
	if not _active(target) or _guarded(target):
		reset()
		return
	var holding: bool = false
	for i: int in range(_crew.size() - 1, -1, -1):
		var bot: UnitBase = _crew[i]
		if not is_instance_valid(bot) or bot not in ops.units or bot.state != "CAPTURE":
			_crew.remove_at(i)
		elif not SquadOrders.fighter(bot):
			bot.stop()
			_crew.remove_at(i)
		elif bot.path.is_empty():
			if bot.pos.distance_to(target.pos) <= RADIUS:
				holding = true
			else:
				bot.stop()
				_crew.remove_at(i)
	if _crew.is_empty():
		reset()
		return
	var blocked: bool = holding and _defended(target.pos, "")
	if blocked and not contested:
		ops.game._message("Capture contested. Clear nearby fighters.")
	contested = blocked
	if not holding or contested or not ops.vision.sees(target.pos):
		progress = 0.0
		return
	progress = clampf(progress + delta / HOLD, 0.0, 1.0)
	if progress < 1.0 - 0.000001:
		return
	var cell: Vector2i = ops.grid.cell_at(target.pos)
	var hp: float = target.hp
	if ops.grid.outpost_reason(cell).is_empty() and ops.industry.release_outpost(target):
		_record(target.pos, target.ip, "")
		intel.erase(target.pos)
		ops.grid.establish_outpost(cell, hp)
		ops.alert("Outpost captured. Refinery online.")
	reset()
