class_name FieldAdvisor
extends RefCounted

const LEVEL: Dictionary = {"harvest": 2, "defense": 1, "scout": 3, "repair": 3}
const DEFAULTS: Dictionary = {"expansion": 2, "defense": 2, "trade": 2, "aggression": 2}
const RESERVE: int = 600
const LOCAL: float = 14.0
const RESPONSE: float = 20.0
const INBOUND: float = 34.0
const MAX_GUARDS: int = 6
const FRONTIER_STEP: int = 8
const SAMPLES: Array[Vector2] = [
	Vector2(-14, 0), Vector2(14, 0), Vector2(0, -14), Vector2(0, 14),
	Vector2(-10, -10), Vector2(-10, 10), Vector2(10, -10), Vector2(10, 10)
]

class Contact extends RefCounted:
	var enemy: UnitBase
	var post: BuildingBase
	var capture: bool
	var assault: bool
	var home: bool
	var priority: float

var tier: int = 1
var paused: bool = false
var autoplay: bool = false
var priorities: Dictionary = DEFAULTS.duplicate()
var pilot: CampaignPilot
var plans: AegisPlans
var standing: AegisStandingOrders
var garrisons: Garrisons
var warnings: AegisWarnings
var expand: bool = false
var enabled: Dictionary = {"harvest": false, "defense": false, "scout": false, "repair": false}
var _ops: FieldOperations
var _guards: Dictionary = {}
var _routes: Dictionary = {}
var _cache: Dictionary = {}
var _frontier: PackedVector3Array = []
var _interior: Dictionary = {}
var _charted: int = -1
var _delay: float = 0.0
var _scout_delay: float = 0.0
var _repair_delay: float = 0.0
var _alert_delay: float = 0.0


func configure(sim: FieldOperations) -> void:
	_ops = sim
	pilot = CampaignPilot.new(sim)
	plans = AegisPlans.new(sim)
	standing = AegisStandingOrders.new(sim)
	garrisons = Garrisons.new(sim)
	warnings = AegisWarnings.new(sim)


func valid(data: Dictionary) -> bool:
	if data.is_empty():
		return true
	var level: Variant = data.get("tier")
	if not (level is int or level is float) or not is_finite(level) or level < 1 or level > 3 or level != int(level):
		return false
	var flags: Variant = data.get("enabled")
	if not data.get("paused", false) is bool or not data.get("expand", false) is bool:
		return false
	for key: Variant in data:
		if key not in ["tier", "enabled", "paused", "expand", "priorities", "autoplay", "orders", "plans", "standing"]:
			return false
	if not plans.valid(data.get("plans", {})) or not standing.valid(data.get("standing", {})):
		return false
	if not data.get("autoplay", false) is bool or not pilot.valid(data.get("orders", {})):
		return false
	if not flags is Dictionary or flags.size() != LEVEL.size():
		return false
	for key: String in LEVEL:
		if not flags.get(key) is bool or (flags[key] and level < LEVEL[key]):
			return false
	return valid_priorities(data.get("priorities", DEFAULTS))


func valid_priorities(settings: Variant) -> bool:
	if not settings is Dictionary or settings.size() != DEFAULTS.size():
		return false
	for key: String in DEFAULTS:
		if not GameState._is_count(settings.get(key)) or settings[key] > 3:
			return false
	return true


func snapshot() -> Dictionary:
	return {"tier": tier, "enabled": enabled.duplicate(), "paused": paused, "expand": expand,
		"autoplay": autoplay, "priorities": priorities.duplicate(), "standing": standing.snapshot(),
		"orders": pilot.snapshot(), "plans": plans.snapshot()}


func reset(data: Dictionary, fresh: bool = false) -> void:
	tier = 1
	paused = false
	autoplay = false
	priorities = DEFAULTS.duplicate()
	expand = fresh
	for key: String in LEVEL:
		enabled[key] = false
	enabled.defense = fresh and data.is_empty()
	var restoring: bool = not data.is_empty() and valid(data)
	if restoring:
		tier = int(data.tier)
		enabled = data.enabled.duplicate()
		paused = data.get("paused", false)
		expand = data.get("expand", false)
		autoplay = data.get("autoplay", false)
		for key: String in DEFAULTS:
			priorities[key] = int(data.get("priorities", DEFAULTS)[key])
	pilot.reset(data.get("orders", {}) if restoring else {})
	plans.reset(data.get("plans", {}) if restoring else {})
	garrisons.reset()
	warnings.reset()
	standing.reset(data.get("standing", {}) if restoring else {})
	priorities.expansion = maxi(1, priorities.expansion) if expand else 0
	priorities.defense = maxi(1, priorities.defense) if enabled.defense else 0
	_guards.clear()
	_routes.clear()
	_cache.clear()
	_interior.clear()
	_charted = -1
	_delay = 0.0
	_scout_delay = 0.0
	_repair_delay = 0.0
	_alert_delay = 0.0


func is_responding(bot: UnitBase) -> bool:
	if not is_instance_valid(bot) or not SquadOrders.fighter(bot) or bot.holding or not bot.target.is_empty():
		return false
	if garrisons.responding(bot):
		return true
	var id: int = bot.get_instance_id()
	if id in _guards:
		var guard: Dictionary = _guards[id]
		if guard.has("stage"):
			return bot.state == "MOVE" and not bot.path.is_empty() and bot.path[-1].is_equal_approx(guard.stage)
		return bot.state == "FOCUS" and is_instance_valid(bot.focus_target) and bot.focus_target.get_instance_id() == guard.target and bot.focus_offset == guard.offset
	if id in _routes:
		var route: Dictionary = _routes[id]
		if bot.state == "SCOUT" and route.has("goal"):
			return bot.scout_goal == route.goal and bot.scout_origin == route.origin
		return bot.state == "RETURN" and not bot.path.is_empty() and bot.path[-1].distance_to(route.origin) <= 1.0
	return false


func set_paused(value: bool) -> void:
	if value == paused:
		return
	paused = value
	_delay = 0.0
	_cache.clear()
	if paused:
		garrisons.release_all()
		pilot.relinquish(false)
		for bot: UnitBase in _ops.units:
			if is_responding(bot):
				bot.stop()
		_guards.clear()
		_routes.clear()


func toggle_expand() -> void:
	set_priority("expansion", 0 if expand else 2)
	_ops.game._message("AEGIS / Expansion on" if expand else "AEGIS / Expansion off")


func set_priority(key: String, level: int) -> void:
	if key not in DEFAULTS or level < 0 or level > 3:
		return
	_ops.game.presets.override_active()
	priorities[key] = level
	if level == 0 and key != "defense":
		plans.drop({"aggression": "raid", "expansion": "outpost", "trade": "trade"}[key])
	if key == "expansion":
		expand = level > 0
	elif key == "defense":
		enabled.defense = level > 0
		if level == 0:
			garrisons.release_all()
	elif key == "aggression" and level == 0:
		pilot.cancel_attacks()
	_delay = 0.0
	_cache.clear()


func set_autoplay(value: bool) -> void:
	autoplay = value
	_scout_delay = 0.0
	if value:
		set_paused(false)
	else:
		pilot.relinquish(true)
		plans.drop("raid")
		plans.drop("trade")
	_ops.game._message("AEGIS / Full auto engaged" if value else "Command returned / Assisted play")


func command_status() -> String:
	if paused:
		return "AI paused / Tap Resume AI" if _ops.game.hud.touch else "AI paused / 0 resumes orders"
	if _ops.battle.won:
		return "Kharos secured"
	return pilot.status.left(42) if autoplay else "You control diplomacy and attacks"


func expansion_status() -> String:
	if not expand:
		return "Manual after opening"
	if paused:
		return "Expansion paused"
	if not _ops.opening.queue.is_empty():
		return "Expanding after opening"
	return _ops.opening.next_action


func _release(bot: UnitBase) -> void:
	garrisons.release(bot)
	_guards.erase(bot.get_instance_id())
	_routes.erase(bot.get_instance_id())
	_cache.clear()
	bot.stop()
	bot.target = ""
	bot.holding = false
	bot.patrol = -1
	bot.mine = -1


func redeploy(bot: UnitBase) -> String:
	if not SquadOrders.available(bot) or bot not in _ops.units or not bot.faction.is_empty() or bot.is_queued_for_deletion():
		return ""
	var old_goal: Vector2 = bot.path[-1] if not bot.path.is_empty() else Vector2.INF
	if bot.code == "CrawlerHarvester":
		var plant: BuildingBase = _ops.closest_plant(bot.pos)
		if plant != null:
			if bot.cargo > 0.01:
				var path: PackedVector2Array = _ops.dock_path(bot.pos, plant.world_pos)
				if not path.is_empty() or bot.pos.distance_to(plant.world_pos) <= 8.5:
					_release(bot)
					bot.path = path
					bot.state = "RETURN_TO_REFINERY"
					return "Unload silica"
			else:
				var skip: int = bot.mine if bot.state in ["SEEK_SILICA", "HARVESTING"] else -1
				var plan: Dictionary = _harvest_plan(bot.pos, plant.world_pos, skip)
				if not plan.is_empty():
					_release(bot)
					bot.mine = plan.mine
					bot.path = plan.path
					bot.state = "SEEK_SILICA"
					return "Harvest vein %02d" % (bot.mine + 1)
	elif bot.air:
		var protect: UnitBase
		for ally: UnitBase in _ops.units:
			if not ally.faction.is_empty() or ally.air or not SquadOrders.available(ally) or ally.pos == old_goal:
				continue
			if _ops.hazard.danger(ally) or ally.hp < ally.maximum * 0.5:
				protect = ally
				break
			if ally.code == "CrawlerHarvester" and bot.pos.distance_to(ally.pos) > 3.0:
				protect = ally
		if protect != null:
			_release(bot)
			bot.travel(protect.pos, "MOVE")
			return "Cover " + FieldOperations.LABELS[protect.code].to_lower()
	elif SquadOrders.fighter(bot):
		for contact: Contact in _contacts():
			if bot.focus_target == contact.enemy:
				continue
			_release(bot)
			if _ops.battle.focus_fire(bot, contact.enemy):
				return "Intercept hostile"
		var prior: Vector2 = bot.scout_goal if bot.state == "SCOUT" else Vector2.INF
		var task: Dictionary = _scout_tip(bot, prior)
		if _send_scout(bot, task, true):
			return "Recover cache" if task.has("cache") else "Scout frontier"
	for point: Vector2 in [CombatUnitAI.RALLY, CombatUnitAI.HOME + Vector2(-9, 8), CombatUnitAI.HOME + Vector2(9, -8)]:
		var staging: Vector2 = _ops.game._nearest(point)
		if staging == old_goal or bot.pos.distance_to(staging) <= 2.0:
			continue
		var path: PackedVector2Array = PackedVector2Array([staging]) if bot.air else _ops.game.find_route(bot.pos, staging, false)
		if not path.is_empty():
			_release(bot)
			bot.path = path
			bot.state = "MOVE"
			return "Regroup at core"
	return ""


func cost() -> int:
	return 400 if tier == 1 else (750 if tier == 2 else 0)


func upgrade() -> bool:
	var price: int = cost()
	if price == 0:
		_ops.game._message("AEGIS is at maximum tier.")
		return false
	if GameState.credits < price:
		_ops.game._message("AEGIS needs %d more CR." % (price - GameState.credits))
		return false
	GameState.credits -= price
	tier += 1
	if autoplay and expand and tier == LEVEL.scout:
		enabled.scout = true
	_cache.clear()
	_ops.game._message("AEGIS II / Harvest, wider defense, recall." if tier == 2 else "AEGIS III / Coordinate, scout and repair.")
	AudioSynth.play("ready")
	return true


func toggle(key: String) -> void:
	if key not in LEVEL:
		return
	if tier < LEVEL[key]:
		_ops.game._message("Unlock AEGIS %s first." % ("II" if LEVEL[key] == 2 else "III"))
		return
	if key == "defense":
		set_priority("defense", 0 if enabled.defense else 2)
	else:
		enabled[key] = not enabled[key]
	_delay = 0.0
	_cache.clear()
	_ops.game._message("AEGIS / Auto %s %s." % [key, "on" if enabled[key] else "off"])


func _tip(text: String, point: Vector2 = Vector2.INF, route: PackedVector2Array = PackedVector2Array()) -> Dictionary:
	return {"text": text.left(35), "point": point, "route": route}


func advice(key: String) -> Dictionary:
	if key == "defense":
		return _defense_tip()
	if key in _cache:
		var tip: Dictionary = _cache[key]
		if not tip.has("mine") or (_ops.known_ore(tip.mine) and _ops.vision.sees(tip.point) == tip.live):
			return tip
	var result: Dictionary
	match key:
		"harvest": result = _harvest_tip()
		"scout": result = _scout_tip()
		"repair": result = _repair_tip()
		_: return _tip("No advisory available.")
	_cache[key] = result
	return result


func tick(delta: float) -> void:
	if not _guards.is_empty() or not _routes.is_empty():
		for selected: UnitBase in _ops.squad.members:
			if not is_responding(selected):
				_guards.erase(selected.get_instance_id())
				_routes.erase(selected.get_instance_id())
	_delay -= delta
	_alert_delay = maxf(0.0, _alert_delay - delta)
	if not paused:
		if autoplay:
			pilot.tick(delta)
		_scout_delay = maxf(0.0, _scout_delay - delta)
		_repair_delay = maxf(0.0, _repair_delay - delta)
	if _delay > 0.0:
		return
	_delay = 0.3 if enabled.defense else 0.6
	_cache.clear()
	if paused:
		return
	if _ops.hazard.warning > 0.0:
		_shelter_crawlers()
	for id: int in _routes.keys():
		if not is_instance_id_valid(id) or not is_responding(instance_from_id(id) as UnitBase):
			_routes.erase(id)
	if enabled.defense:
		garrisons.tick()
	if not _guards.is_empty():
		_recall()
	var capacity: int = scout_capacity()
	if enabled.defense or capacity > 0:
		var contacts: Array[Contact] = _contacts(LOCAL if tier == 1 else RESPONSE)
		if not contacts.is_empty() and enabled.defense:
			var stationed: int = garrisons.defend(contacts)
			var raid: bool = contacts.any(func(contact: Contact) -> bool: return contact.assault)
			if tier == 3 or raid:
				_coordinate(contacts, raid)
			else:
				_defend(contacts[0].enemy)
			if raid and _alert_delay <= 0.0:
				_alert_delay = 12.0
				var fighters: int = _guards.size() + stationed
				_ops.alert("AEGIS / Intercepting with %d %s" % [fighters, "fighter" if fighters == 1 else "fighters"] if fighters > 0 else "AEGIS / Under attack. No idle fighters nearby.")
		elif contacts.is_empty() and capacity > 0 and _scout_delay <= 0.0:
			_explore(capacity)
	if tier >= 3 and enabled.repair and _repair_delay <= 0.0:
		var target: BuildingBase = _damaged(true)
		if target != null and _ops.grid.repair(target):
			_ops.alert("AEGIS / Repaired " + FieldOperations.LABELS[target.code] + ".")
			_repair_delay = 10.0


func can_shelter(bot: UnitBase) -> bool:
	# Inspecting a working crawler leaves its hauling cycle under protection.
	return not paused and expand and (tier == 1 or enabled.harvest) \
		and SquadOrders.available(bot) and bot.code == "CrawlerHarvester" and bot.faction.is_empty() and not bot.holding \
		and bot.state in ["HARVESTING", "SEEK_SILICA", "UNLOADING", "RETURN_TO_REFINERY"]


func _shelter_crawlers() -> void:
	var hazard: SeismicLeviathan = _ops.hazard
	for bot: UnitBase in _ops.units:
		if not can_shelter(bot):
			continue
		if not hazard.danger(bot):
			# A short unloading cycle can send the crawler straight back into the same tremor.
			if bot.state == "SEEK_SILICA" and not bot.path.is_empty() and bot.path[-1].distance_to(hazard.center) <= SeismicLeviathan.RANGE:
				bot.stop()
				bot.timer = hazard.warning
			continue
		if bot.state == "RETURN_TO_REFINERY" and not bot.path.is_empty():
			continue
		if _ops.return_to_base(bot) and not bot.path.is_empty():
			continue
		var home: BuildingBase = _ops.closest_plant(bot.pos)
		var toward: Vector2 = bot.pos.direction_to(home.world_pos) if home else Vector2.RIGHT
		if bot.travel(hazard.center + toward * (SeismicLeviathan.RANGE + 3.0), "MOVE"):
			bot.timer = hazard.warning


func _available(bot: UnitBase, defending: bool = false) -> bool:
	return SquadOrders.fighter(bot) and not _ops.convoys.assigned(bot) and (defending or bot not in _ops.squad.members) and not bot.holding and bot.patrol < 0 and bot.target == "" and not bot.is_queued_for_deletion() and (bot != _ops.game.rover or _ops.game.destination < 0)


func _idle(bot: UnitBase, defending: bool = false) -> bool:
	return _available(bot, defending) and bot.state == "IDLE" and not garrisons.assigned(bot) and bot.path.is_empty() and bot.face_on_arrival.is_zero_approx() and not bot.engaging and bot.siege.is_empty() and bot.focus_target == null


func _perimeter(point: Vector2) -> float:
	var distance: float = INF
	for building: BuildingBase in _ops.grid.buildings:
		if building.remaining <= 0.0:
			distance = minf(distance, point.distance_to(building.world_pos))
	return distance


func _contacts(radius: float = RESPONSE) -> Array[Contact]:
	var result: Array[Contact] = []
	var captures: Dictionary = {}
	if tier == 3:
		for b: BuildingBase in _ops.grid.buildings:
			if b.outpost and b.remaining <= 0.0 and _ops.vision.sees(b.world_pos):
				var attacker: String = _ops.forward.threat_at(b.world_pos)
				if not attacker.is_empty():
					captures[b] = attacker
	for bot: UnitBase in _ops.units:
		if not bot.enemy() or bot.carrier != null or bot.code == "CrawlerHarvester" or not _ops.spotted(bot) or bot.is_queued_for_deletion():
			continue
		var assault: bool = bot.state == "ATTACK" and bot.tactic != CombatUnitAI.RIVAL_RAID
		var closest: BuildingBase
		var best: float = INF
		var capturing: bool = false
		for b: BuildingBase in _ops.grid.buildings:
			if b.remaining > 0.0:
				continue
			var distance: float = b.world_pos.distance_to(bot.pos)
			if distance > (INBOUND if assault else radius):
				continue
			if captures.get(b) == bot.faction and distance <= ForwardBases.CONTEST:
				closest = b
				best = distance
				capturing = true
				break
			if distance < best:
				closest = b
				best = distance
		if closest == null:
			continue
		var contact: Contact = Contact.new()
		contact.enemy = bot
		contact.post = closest
		contact.capture = capturing
		contact.assault = assault
		contact.home = not closest.outpost if assault else bot.pos.distance_to(CombatUnitAI.HOME) <= RESPONSE
		contact.priority = best
		if capturing:
			contact.priority -= 2.0 * RESPONSE
		elif tier == 3 and contact.home:
			contact.priority -= RESPONSE
		result.append(contact)
	result.sort_custom(func(a: Contact, b: Contact) -> bool: return a.priority < b.priority)
	return result


func _coordinate(contacts: Array[Contact], raid: bool) -> void:
	var capacity: int = [3, 4, MAX_GUARDS][tier - 1]
	if priorities.defense == 1:
		capacity -= 2
	var reach: float = [56.0, 90.0, INF][tier - 1]
	var mobilize: bool = raid and (contacts.any(func(c: Contact) -> bool: return c.assault and c.home) or (_guards.is_empty() and not _ops.units.any(_idle)))
	var available: Array[UnitBase] = []
	var reserve: UnitBase
	for bot: UnitBase in _ops.units:
		if garrisons.assigned(bot):
			continue
		if bot in _ops.squad.members and not mobilize and not is_responding(bot):
			continue
		var guarding: bool = _guards.has(bot.get_instance_id())
		# Selection alone is not an order. Held fighters and active manual routes stay put.
		var returning: bool = raid and bot.state == "RETURN" and is_responding(bot)
		if not guarding and not returning and (not _idle(bot, raid) or bot.hp < bot.maximum * 0.25):
			continue
		if tier < 3 and not contacts.any(func(c: Contact) -> bool: return bot.pos.distance_to(c.post.world_pos) <= reach):
			continue
		available.append(bot)
		if not guarding and (reserve == null or bot.pos.distance_squared_to(CombatUnitAI.HOME) < reserve.pos.distance_squared_to(CombatUnitAI.HOME)):
			reserve = bot
	if available.size() == 1:
		reserve = available[0] if contacts.any(func(contact: Contact) -> bool: return contact.home) else null
	var taken: PackedVector2Array = []
	var sent: int = 0
	for wave: int in range(2):
		for contact: Contact in contacts:
			if available.is_empty() or sent >= capacity:
				return
			if wave == 1 and not contact.capture and not contact.home:
				continue
			var chosen: UnitBase
			var best: float = INF
			var target_id: int = contact.enemy.get_instance_id()
			for bot: UnitBase in available:
				if bot.pos.distance_to(contact.post.world_pos) > reach or (bot == reserve and not contact.home and tier == 3):
					continue
				var id: int = bot.get_instance_id()
				if id not in _guards and _guards.size() >= capacity:
					continue
				var distance: float = bot.pos.distance_to(contact.enemy.pos)
				if id in _guards and _guards[id].target == target_id:
					distance -= 200.0
				elif contact.home and bot == reserve:
					distance -= 10.0
				if distance < best:
					best = distance
					chosen = bot
			if chosen == null:
				continue
			if _respond(chosen, contact, wave, taken):
				available.erase(chosen)
				sent += 1


func _respond(bot: UnitBase, contact: Contact, wave: int, taken: PackedVector2Array) -> bool:
	var id: int = bot.get_instance_id()
	var guard: Dictionary = _guards.get(id, {})
	var origin: Vector2 = guard.get("origin", _routes.get(id, {}).get("origin", bot.pos))
	_routes.erase(id)
	var target_id: int = contact.enemy.get_instance_id()
	if contact.capture and bot.pos.distance_to(contact.post.world_pos) > ForwardBases.CONTEST - 1.0:
		if guard.has("stage") and guard.target == target_id and bot.state == "MOVE":
			taken.append(guard.stage)
			return true
		var slot: Vector2 = _ops.forward._staging(bot, contact.post.world_pos, taken)
		if slot.is_finite() and bot.travel(slot, "MOVE") and not bot.path.is_empty():
			_guards[id] = {"origin": origin, "target": target_id, "stage": bot.path[-1]}
			taken.append(bot.path[-1])
			return true
	if bot.focus_target == contact.enemy:
		return true
	var offset: Vector2 = contact.enemy.pos.direction_to(contact.post.world_pos).rotated(wave * 0.7) * 5.0
	if not _ops.battle.focus_fire(bot, contact.enemy, offset):
		return false
	_guards[id] = {"origin": origin, "target": target_id, "offset": bot.focus_offset}
	return true


func _defend(threat: UnitBase) -> void:
	var limit: int = 1 if priorities.defense == 1 else tier
	while _guards.size() < limit:
		var chosen: UnitBase
		var nearest: float = 56.0 if tier == 1 else 90.0
		for bot: UnitBase in _ops.units:
			if not _idle(bot) or bot.hp < bot.maximum * 0.25:
				continue
			var distance: float = bot.pos.distance_to(threat.pos)
			if distance < nearest:
				nearest = distance
				chosen = bot
		if chosen == null and _guards.is_empty():
			for member: UnitBase in _ops.squad.members:
				if _idle(member, true) and member.pos.distance_to(threat.pos) < nearest:
					nearest = member.pos.distance_to(threat.pos)
					chosen = member
		if chosen == null:
			return
		var offset: Vector2 = threat.pos.direction_to(chosen.pos) * 5.0
		if not _ops.battle.focus_fire(chosen, threat, offset):
			return
		_guards[chosen.get_instance_id()] = {"origin": chosen.pos, "target": threat.get_instance_id(), "offset": chosen.focus_offset}


func _recall() -> void:
	for id: int in _guards.keys():
		var guard: Dictionary = _guards[id]
		if not is_instance_id_valid(id):
			_guards.erase(id)
			continue
		var bot: UnitBase = instance_from_id(id) as UnitBase
		_guards.erase(id)
		if not is_instance_valid(bot) or bot not in _ops.units or not _available(bot, true):
			continue
		if guard.has("stage"):
			if bot.state == "MOVE":
				if bot.path.is_empty() or not bot.path[-1].is_equal_approx(guard.stage):
					continue
			elif not _idle(bot):
				continue
			if enabled.defense and is_instance_id_valid(guard.target):
				var attacker: UnitBase = instance_from_id(guard.target) as UnitBase
				if attacker in _ops.units and attacker.enemy() and _ops.spotted(attacker) and _perimeter(attacker.pos) <= RESPONSE:
					_guards[id] = guard
					continue
			bot.stop()
		elif bot.state == "FOCUS":
			var enemy: UnitBase = bot.focus_target
			if is_instance_valid(enemy):
				if enemy.get_instance_id() != guard.target or bot.focus_offset != guard.offset:
					continue
				var leash: float = INBOUND + 3.0 if enemy.state == "ATTACK" else (LOCAL if tier == 1 else RESPONSE + 4.0)
				if enabled.defense and enemy.enemy() and _ops.spotted(enemy) and _perimeter(enemy.pos) <= leash:
					_guards[id] = guard
					continue
			bot.stop()
		elif not _idle(bot):
			continue
		if tier >= 2 and bot.pos.distance_to(guard.origin) > 1.0 and bot.travel(guard.origin, "RETURN"):
			_routes[id] = {"origin": guard.origin}


func _defense_tip() -> Dictionary:
	var contacts: Array[Contact] = _contacts()
	if not contacts.is_empty():
		var first: Contact = contacts[0]
		var enemy: UnitBase = first.enemy
		if tier == 3:
			if first.capture:
				return _tip("Stop capture / reinforce outpost", first.post.world_pos)
			if contacts.size() > 1:
				return _tip("Split defense / %d hostiles" % contacts.size(), enemy.pos)
			if first.post.outpost:
				return _tip("Reinforce the forward refinery.", first.post.world_pos)
		var tactic: String = enemy.tactic.to_lower() if not enemy.tactic.is_empty() else "hostile contact"
		return _tip("Intercept / " + tactic, enemy.pos)
	if CombatUnitAI.BASES.is_empty():
		return _tip("No threats near your buildings.", CombatUnitAI.HOME)
	if tier == 3:
		var counter: Dictionary = _counterattack()
		if not counter.is_empty():
			return counter
	var objective: Dictionary = {}
	for site: Dictionary in _ops.industry.sites:
		if Commanders.peaceful("", site.ip) or standing.avoids(site.ip) or not site.outpost or not site.seen or not _ops.vision.sees(site.pos):
			continue
		if site.code == "PulseTurret":
			if site.remaining <= 0.0:
				return _tip("Focus fire on the outpost turret.", site.pos)
			continue
		if site.remaining <= 0.0:
			objective = site
	if not objective.is_empty():
		for bot: UnitBase in _ops.units:
			if bot.enemy() and not standing.avoids(bot.faction) and _ops.spotted(bot) and bot.code != "CrawlerHarvester" and bot.pos.distance_to(objective.pos) <= ForwardBases.CONTEST:
				return _tip("Clear the outpost guard first.", bot.pos)
		return _tip("Capture refinery / K then hold 6 s", objective.pos)
	var exposed: BuildingBase
	var gap: float = 0.0
	for b: BuildingBase in _ops.grid.buildings:
		if b.remaining > 0.0:
			continue
		var distance: float = INF
		for tower: BuildingBase in _ops.grid.buildings:
			if tower.code == "PulseTurret" and tower.powered:
				distance = minf(distance, tower.world_pos.distance_to(b.world_pos))
		if distance > gap:
			exposed = b
			gap = distance
	if exposed != null and gap > GameState.units_buildings.buildings.PulseTurret.range_m:
		return _tip("Turret needed / " + FieldOperations.LABELS[exposed.code].to_lower(), exposed.world_pos)
	return _tip("Perimeter covered. Keep a reserve.", CombatUnitAI.HOME)


func _counterattack() -> Dictionary:
	var target: Dictionary = {}
	var best: float = -INF
	for site: Dictionary in _ops.industry.sites:
		if Commanders.peaceful("", site.ip) or standing.avoids(site.ip) or not site.seen or not _ops.vision.sees(site.pos) or site.hp <= 0.0:
			continue
		var score: float = 1.0 - site.hp / site.maximum
		if site.outpost and site.code == "SilicaRefinery" and site.remaining <= 0.0:
			score += 6.0 if _ops.forward.lost(site.pos, "") else 4.0
		elif site.code == "BotFoundry":
			score += 2.0
		elif site.code == "SilicaRefinery":
			score += 1.0
		if score > best:
			best = score
			target = site
	if target.is_empty():
		for ip: String in _ops.battle.revealed:
			if ip not in CombatUnitAI.BASES or ip not in _ops.battle.rivals or Commanders.peaceful("", ip) or standing.avoids(ip):
				continue
			var point: Vector2 = CombatUnitAI.BASES[ip]
			if _ops.vision.sees(point) and _ops.battle.rivals[ip].cooldown <= 0:
				return _tip("Counter / raid core [R]", point)
		return {}
	for site: Dictionary in _ops.industry.sites:
		if site.code == "PulseTurret" and site.ip == target.ip and site.seen and _ops.vision.sees(site.pos) and site.remaining <= 0.0 and site.pos.distance_to(target.pos) <= GameState.units_buildings.buildings.PulseTurret.range_m:
			return _tip("Counter / destroy turret [C]", site.pos)
	for bot: UnitBase in _ops.units:
		if bot.enemy() and not standing.avoids(bot.faction) and _ops.spotted(bot) and bot.carrier == null and bot.code != "CrawlerHarvester" and bot.pos.distance_to(target.pos) <= ForwardBases.CONTEST:
			return _tip("Counter / clear the guard [C]", bot.pos)
	if target.outpost and target.code == "SilicaRefinery" and target.remaining <= 0.0:
		var verb: String = "retake" if _ops.forward.lost(target.pos, "") else "capture"
		return _tip("Counter / %s outpost [K]" % verb, target.pos)
	var label: String = FieldOperations.LABELS[target.code]
	return _tip("Counter / hit %s [C]" % label.to_lower(), target.pos)


func _damaged(automatic: bool, floor_only: bool = false) -> BuildingBase:
	var result: BuildingBase
	var priority: float = -1.0
	for b: BuildingBase in _ops.grid.buildings:
		if b.remaining > 0.0 or (b.hp >= b.max_hp and not b.unstable):
			continue
		var lost: float = 1.0 - b.hp / b.max_hp
		if automatic and (b == _ops.structure or (not b.unstable and b.hp >= b.max_hp * 0.8) or GameState.credits - _ops.grid.repair_cost(b) < (RESERVE if floor_only else standing.floor_for(RESERVE))):
			continue
		var score: float = lost + (1.0 if b.unstable else 0.0)
		if score > priority:
			priority = score
			result = b
	return result


func _repair_tip() -> Dictionary:
	var b: BuildingBase = _damaged(false)
	if b != null:
		var label: String = "Stop decay" if b.unstable else "Repair"
		return _tip("%s / %d CR" % [label, _ops.grid.repair_cost(b)], b.world_pos)
	if GameState.power_mw < 0:
		return _tip("Low power / build a tap.", _pad("GeothermalTap"))
	return _tip("Grid intact / keep %d CR spare." % standing.floor_for(RESERVE), CombatUnitAI.HOME)


func _pad(code: String) -> Vector2:
	var cell: Vector2i = _ops.opening._pad(code)
	return _ops.grid.center(cell) if cell != OpeningPlan.NONE else CombatUnitAI.HOME


func _dangers(scouting: bool = false) -> Array[Vector3]:
	var result: Array[Vector3] = []
	for bot: UnitBase in _ops.units:
		if bot.enemy() and (scouting or bot.code != "CrawlerHarvester") and _ops.spotted(bot):
			var radius: float = float(bot.config.get("range_m", 10)) + 1.0
			result.append(Vector3(bot.pos.x, bot.pos.y, maxf(17.5, radius) if scouting else radius))
	if scouting:
		for ip: String in CombatUnitAI.BASES:
			var core: Vector2 = CombatUnitAI.BASES[ip]
			if not Commanders.peaceful("", ip) and _ops.vision.sees(core):
				result.append(Vector3(core.x, core.y, 19.5))
	for site: Dictionary in _ops.industry.sites:
		if not Commanders.peaceful("", site.ip) and site.seen and site.code == "PulseTurret" and _ops.vision.sees(site.pos) and site.remaining <= 0.0:
			result.append(Vector3(site.pos.x, site.pos.y, GameState.units_buildings.buildings.PulseTurret.range_m))
	if _ops.hazard.warning > 0.0 and _ops.vision.sees(_ops.hazard.center):
		var center: Vector2 = _ops.hazard.center
		result.append(Vector3(center.x, center.y, SeismicLeviathan.RANGE + 1.0))
	return result


func _unsafe(start: Vector2, end: Vector2, danger: Array[Vector3]) -> bool:
	for zone: Vector3 in danger:
		var position: Vector2 = Vector2(zone.x, zone.y)
		var close: Vector2 = Geometry2D.get_closest_point_to_segment(position, start, end)
		if position.distance_squared_to(close) < zone.z * zone.z:
			return true
	return false


func _trip_length(route: PackedVector2Array, danger: Array[Vector3], chart: Array[Vector3] = []) -> float:
	if route.size() == 1 and _unsafe(route[0], route[0], danger):
		return INF
	var distance: float = 0.0
	for i: int in range(1, route.size()):
		var a: Vector2 = route[i - 1]
		var b: Vector2 = route[i]
		if _unsafe(a, b, danger):
			return INF
		var segment: float = a.distance_to(b)
		var samples: int = maxi(1, ceili(segment / 3.0))
		for j: int in range(1, samples + 1):
			var point: Vector2 = a.lerp(b, float(j) / samples)
			var known: bool = _ops.vision.explored(point) if chart.is_empty() else RivalIndustry.covered(point, chart)
			if not known:
				return INF
			if not _ops.grid.basalt(_ops.grid.cell_at(point)):
				distance += (segment / samples) * (0.25 + 0.01 * _ops.hazard.heat)
		distance += segment
	return distance


func _harvest_plan(start: Vector2, fallback: Vector2, skip: int = -1, rival: UnitBase = null) -> Dictionary:
	if rival and GameState.planets.remaining <= 0.0:
		return {}
	var local: bool = FieldOperations.kharos()
	var faction: String = rival.faction if rival else ""
	var survey: Dictionary = _ops.industry.survey(faction) if rival else {}
	var danger: Array[Vector3] = survey.danger if rival else _dangers()
	var chart: Array[Vector3] = []
	if rival:
		chart = survey.chart
	var rate: float = GameState.planets.drill_rate(true)
	var costs: Dictionary = {}
	for bot: UnitBase in _ops.units:
		if bot.faction != faction or bot.code != "CrawlerHarvester":
			continue
		if local:
			rate = _ops.expedition.extraction(bot)
		if bot != rival and bot.state in ["SEEK_SILICA", "HARVESTING"]:
			costs[bot.mine] = int(costs.get(bot.mine, 0)) + 1
	var spec: Dictionary = GameState.units_buildings.units.CrawlerHarvester
	var capacity: float = minf(spec.cargo_capacity, RivalIndustry.LOAD_SIZE) if rival else spec.cargo_capacity
	var best: float = 0.0
	var plan: Dictionary = {}
	for i: int in range(_ops.patches.size()):
		if i == skip or (not rival and not _ops.known_ore(i)):
			continue
		var point: Vector2 = _ops.vein(i)
		if rival and (i in survey.dry or not RivalIndustry.covered(point, chart)):
			continue
		var live: bool = RivalIndustry.covered(point, survey.live) if rival else _ops.vision.sees(point)
		var payload: float = minf(capacity, _ops.patches[i]) if live else capacity * 0.6
		if payload < FieldOperations.MIN_ORE:
			if rival:
				survey.dry.append(i)
			continue
		var approach: Vector2 = point + point.direction_to(start) * (KharosTerrain.VEINS[i].y + 2.2)
		var work: float = payload / (float(spec.silica_per_second) * rate) + HarvesterAI.UNLOAD_TIME
		var traffic: float = 1.0 + 1.3 * int(costs.get(i, 0))
		var lower: float = maxf(0, start.distance_to(approach) - 2.0) / float(spec.speed_mps)
		if payload / ((work + lower) * traffic) <= best:
			continue
		var path: PackedVector2Array = _ops.game.find_route(start, approach, false)
		var end: Vector2 = start if path.is_empty() else path[-1]
		if end.distance_to(point) > 6.5:
			continue
		var plant: BuildingBase = null if rival else _ops.closest_plant(end)
		var home: Vector2 = fallback
		var back: PackedVector2Array
		if rival:
			back = _ops.industry.intake_path(end, home)
		elif local and plant:
			var dock: Dictionary = HarvesterAI.intake(_ops, end)
			if dock.is_empty():
				continue
			home = dock.plant.world_pos
			back = dock.path
		else:
			home = fallback if plant == null else plant.world_pos
			back = _ops.dock_path(end, home)
		if (end if back.is_empty() else back[-1]).distance_to(home) > (6.6 if rival else 8.5):
			continue
		var trip: PackedVector2Array = PackedVector2Array([start])
		trip.append_array(path)
		trip.append_array(back)
		var travel: float = _trip_length(trip, danger, chart) / float(spec.speed_mps)
		var score: float = payload / ((travel + work) * traffic)
		if score > best:
			best = score
			plan = {"mine": i, "path": path, "trip": trip, "point": point, "live": live, "load": payload}
	return plan


func assign_harvest(bot: UnitBase) -> bool:
	if paused or tier < 2 or not enabled.harvest or not bot.faction.is_empty() or bot.code != "CrawlerHarvester":
		return false
	if not SquadOrders.available(bot) or bot.holding or bot in _ops.squad.members or bot.state not in ["IDLE", "WAIT FOR REFINERY"] or not bot.path.is_empty() or bot.cargo > 0.01:
		return false
	var plant: BuildingBase = _ops.closest_plant(bot.pos)
	if plant == null:
		return false
	var plan: Dictionary = _harvest_plan(bot.pos, plant.world_pos)
	if plan.is_empty():
		return false
	bot.mine = plan.mine
	bot.path = plan.path
	bot.state = "SEEK_SILICA"
	_cache.erase("harvest")
	return true


func _harvest_tip() -> Dictionary:
	var plant: BuildingBase = _ops.closest_plant(CombatUnitAI.HOME)
	var home: Vector2 = _pad("SilicaRefinery") if plant == null else plant.world_pos
	var start: Vector2 = _ops.game._nearest(home + Vector2.UP * 6.0)
	if plant != null:
		for bot: UnitBase in _ops.units:
			if bot.faction.is_empty() and bot.code == "CrawlerHarvester" and not bot.hostile() and bot.visible:
				start = bot.pos
				break
	var plan: Dictionary = _harvest_plan(start, home)
	if plant == null:
		return _tip("Build a refinery for silica.", home, plan.get("trip", PackedVector2Array()))
	if plan.is_empty():
		return _tip("Scout a safe silica route.", home)
	var message: String = "Recheck this mapped deposit."
	if plan.live:
		var credits: int = roundi(plan.load) * GameState.planets.ore_value
		message = "%s / %d CR per load" % [PlanetRun.ORES[GameState.planets.terrain_id], credits]
	var tip: Dictionary = _tip(message, plan.point, plan.trip)
	tip.mine = plan.mine
	tip.live = plan.live
	return tip


func _scout() -> UnitBase:
	var candidate: UnitBase
	for bot: UnitBase in _ops.units:
		if bot == _ops.game.rover and _ops.opening.link_delay > 0.0:
			continue
		if _idle(bot) and bot.hp >= bot.maximum * 0.7:
			if candidate == null or _ops.vision.sensor_range(bot) > _ops.vision.sensor_range(candidate):
				candidate = bot
	return candidate


func _survey_frontier() -> void:
	var vision: FieldVision = _ops.vision
	if _charted == vision.surveyed_cells():
		return
	if _charted > vision.surveyed_cells():
		_interior.clear()
	_charted = vision.surveyed_cells()
	_frontier.clear()
	if _charted == FieldVision.CELLS:
		return
	var edge: int = FieldVision.SIZE
	for x: int in range(-edge + FRONTIER_STEP, edge, FRONTIER_STEP):
		for z: int in range(-edge + FRONTIER_STEP, edge, FRONTIER_STEP):
			var point: Vector2 = Vector2(x, z)
			if point in _interior or not vision.explored(point):
				continue
			var gain: int = 0
			for offset: Vector2 in SAMPLES:
				var sample: Vector2 = point + offset
				if absf(sample.x) < edge and absf(sample.y) < edge and not vision.explored(sample):
					gain += 1
			if gain > 0:
				_frontier.append(Vector3(x, z, gain * 12.0))
			else:
				_interior[point] = true


func _scout_path(origin: Vector2, goal: Vector2, danger: Array[Vector3]) -> PackedVector2Array:
	var path: PackedVector2Array = _ops.game.find_route(origin, goal, false)
	if path.is_empty() or path[-1].distance_to(goal) > Expedition.RADIUS:
		return []
	var prev: Vector2 = origin
	for step: Vector2 in path:
		if _unsafe(prev, step, danger):
			return []
		prev = step
	path.insert(0, origin)
	return path


func _scout_tip(scout: UnitBase = null, skip: Vector2 = Vector2.INF, dispatch: bool = false) -> Dictionary:
	if scout == null:
		scout = _scout()
	var origin: Vector2 = scout.pos if scout != null else CombatUnitAI.RALLY
	var danger: Array[Vector3] = _dangers(true)
	var taken: PackedVector2Array = []
	for bot: UnitBase in _ops.units:
		if bot != scout and bot.faction.is_empty() and bot.state == "SCOUT":
			taken.append(bot.scout_goal)
		elif bot.faction.is_empty() and bot.state == "MOVE" and not bot.path.is_empty():
			taken.append(bot.path[-1])
	var leads: PackedVector3Array = []
	var drop: int = _ops.expedition.drop
	var beacon: Vector2 = _ops.expedition.points[drop] if drop in _ops.expedition.known else Vector2.INF
	var stars: Array[int] = _ops.expedition.stars
	var tracing: bool = not stars.is_empty() and not GameState.planets.result and _ops.expedition.owners.count("") < 5
	for index: int in _ops.expedition.known:
		var point: Vector2 = _ops.expedition.points[index]
		var distance: float = origin.distance_to(point)
		if point == skip or point in taken or distance <= Expedition.RADIUS or (not dispatch and index != drop and distance > 60.0 and not (tracing and index in stars)):
			continue
		var weight: float = 0.45 if index == drop else 1.0
		if tracing and index in stars:
			weight = 0.42 if _ops.expedition.star_count() >= 2 else 0.72
		leads.append(Vector3(distance * weight, point.x, point.y))
	var site: Vector2 = _ops.events.objective(scout) if dispatch else Vector2.INF
	if site.is_finite() and site not in taken and (leads.is_empty() or "" in _ops.expedition.owners):
		var needed: bool = not stars.is_empty() and _ops.events.completed < 2 and not GameState.planets.result
		leads.append(Vector3(origin.distance_to(site) * (0.28 if needed else 1.0), site.x, site.y))
	leads.sort()
	for index: int in mini(3, leads.size()):
		var lead: Vector3 = leads[index]
		var cache: Vector2 = Vector2(lead.y, lead.z)
		var trip: PackedVector2Array = _scout_path(origin, cache, danger)
		if not trip.is_empty():
			if cache == site:
				return _tip(_ops.events.title(), site, trip)
			var title: String = "Dead drop" if cache == beacon else "Recover cache"
			if tracing:
				for id: int in stars:
					if _ops.expedition.points[id] == cache:
						title = Expedition.STAR_NAMES[stars.find(id)] + " star"
			var tip: Dictionary = _tip("%s / %d m" % [title, roundi(origin.distance_to(cache))], cache, trip)
			tip.cache = true
			return tip
	_survey_frontier()
	var candidates: PackedVector3Array = []
	for sample: Vector3 in _frontier:
		var point: Vector2 = Vector2(sample.x, sample.y)
		if point == skip or origin.distance_squared_to(point) < 64.0:
			continue
		var crowded: bool = false
		for goal: Vector2 in taken:
			if point.distance_squared_to(goal) < 32.0 * 32.0:
				crowded = true
				break
		if crowded:
			continue
		if _ops.game.navigation.is_point_solid(Vector2i(point)) or _unsafe(origin, point, danger):
			continue
		candidates.append(Vector3(origin.distance_to(point) - sample.z, point.x, point.y))
	candidates.sort()
	for index: int in mini(4, candidates.size()):
		var goal: Vector2 = Vector2(candidates[index].y, candidates[index].z)
		var route: PackedVector2Array = _scout_path(origin, goal, danger)
		if route.is_empty():
			continue
		var bearing: Vector2 = goal - CombatUnitAI.HOME
		var direction: String = ("N" if bearing.y < -6 else ("S" if bearing.y > 6 else "")) + ("W" if bearing.x < -6 else ("E" if bearing.x > 6 else ""))
		return _tip("Scout %s / %d m to frontier" % [direction, roundi(origin.distance_to(goal))], goal, route)
	return _tip("Map surveyed." if _ops.vision.coverage() == 100 else "Hold / no safe frontier.")


func scout_capacity() -> int:
	if not autoplay:
		return int(enabled.scout)
	if not expand or (tier == LEVEL.scout and not enabled.scout):
		return 0
	return tier if tier < LEVEL.scout else 1 + priorities.expansion


func _explore(capacity: int) -> void:
	_scout_delay = 1.0 if autoplay else 3.0
	var idle: int = 0
	var reserve: int = standing.guard_target()
	var guards: int = 0
	if autoplay and not GameState.planets.protected and _ops.battle.peace_left() < 45.0 and Commanders.enemy_count() > 0:
		reserve = maxi(reserve, priorities.defense - 1)
		if priorities.aggression > 0 and not pilot._objective().is_empty():
			reserve += 2 if priorities.aggression == 1 else 3
	for bot: UnitBase in _ops.units:
		if not bot.faction.is_empty():
			continue
		if garrisons.assigned(bot):
			guards += 1
		elif bot.state == "SCOUT" and is_responding(bot):
			capacity -= 1
		elif _idle(bot) and bot.hp >= bot.maximum * 0.45:
			idle += 1
	if capacity <= 0 or idle <= reserve - guards:
		return
	var scout: UnitBase = _scout()
	if scout == null:
		return
	if _send_scout(scout, _scout_tip(scout, Vector2.INF, autoplay), false) and not autoplay:
		_scout_delay = 18.0 if not expand else 30.0 - 6.0 * priorities.expansion


func track_scout(bot: UnitBase) -> void:
	_routes[bot.get_instance_id()] = {"origin": bot.scout_origin, "goal": bot.scout_goal}


func _send_scout(scout: UnitBase, task: Dictionary, manual: bool) -> bool:
	var point: Vector2 = task.point
	var route: PackedVector2Array = task.route
	if not point.is_finite() or route.size() < 2:
		return false
	if manual:
		_release(scout)
	scout.scout_origin = scout.pos
	scout.scout_goal = point
	scout.path = route.slice(1)
	scout.state = "SCOUT"
	if not manual:
		track_scout(scout)
	return true
