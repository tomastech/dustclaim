class_name AegisPresets
extends RefCounted

const PATH: String = "user://aegis_presets.json"
const SLOTS: int = 6
const NAME_LENGTH: int = 16
const STANDARD: int = -1
const CUSTOM: int = -2
const LIMIT: int = 262144
const OFF: int = -2
const DEFEND: int = -3
const CONDITIONS: Array[String] = ["base", "outpost", "power", "credits"]
const LABELS: Dictionary = {"base": "Base attack", "outpost": "Outpost attack", "power": "Power deficit", "credits": "Low credits"}
const CLEAR_TIME: float = 8.0
const DEFAULT_THRESHOLD: int = 1000
const MAX_THRESHOLD: int = 100000

var readable: bool = true
var threshold: int = DEFAULT_THRESHOLD
var active_rule: String = ""
var hold: bool = false
var clearing: float = 0.0
var revision: int = 0
var _ops: FieldOperations
var _slots: Array = []
var _last: int = STANDARD
var _rules: Dictionary = {}
var _previous: Dictionary = {}
var _sample: float = 0.0
var _applying: bool = false
var _recheck: bool = false


func _init(ops: FieldOperations) -> void:
	_ops = ops
	reload()


func opening_limit() -> int:
	return GameState.STARTING_CREDITS - _ops.grid.cost("SilicaRefinery") - _ops.grid.cost("Foundation")


func filled(slot: int) -> bool:
	return slot >= 0 and slot < _slots.size() and not _slots[slot].is_empty()


func title(slot: int) -> String:
	if slot == DEFEND:
		return "Defend"
	if slot == STANDARD:
		return "Standard"
	if slot == CUSTOM:
		return "Custom"
	return _slots[slot].name if filled(slot) else "Empty"


func profile(slot: int) -> Dictionary:
	if slot == DEFEND and not _previous.is_empty():
		var defense: Dictionary = _previous.duplicate(true)
		defense.priorities.defense = 3
		defense.priorities.expansion = 0
		defense.priorities.aggression = 0
		return defense
	if slot == STANDARD:
		return {"priorities": FieldAdvisor.DEFAULTS.duplicate(), "reserve": 0, "hq": 0, "posts": 0,
			"sites": [], "avoid": [], "ask": [], "espionage": "support", "cyber": "auto"}
	return _slots[slot].duplicate(true) if filled(slot) else {}


func _map() -> Array:
	return [GameState.world_seed, GameState.map_size, GameState.bot_count, GameState.generated]


func current() -> Dictionary:
	var ai: FieldAdvisor = _ops.advisor
	var data: Dictionary = ai.standing.snapshot()
	data.priorities = ai.priorities.duplicate()
	data.hq = ai.standing.guards(_ops.grid.at(GridBuilder.HQ))
	data.sites = data.guards.filter(func(row: Array) -> bool: return _ops.grid._cell(row[0]) != GridBuilder.HQ)
	data.erase("guards")
	data.map = _map()
	return data


func _orders(data: Dictionary) -> Dictionary:
	var guards: Array = []
	if data.get("map", []) == _map():
		for row: Array in data.sites:
			var cell: Vector2i = _ops.grid._cell(row[0])
			var site: BuildingBase = _ops.grid.at(cell)
			if site and site.outpost and site.cell == cell:
				guards.append(row)
	if data.hq > 0:
		guards.push_front([[GridBuilder.HQ.x, GridBuilder.HQ.y], data.hq])
	var rivals: Array = data.avoid.filter(func(ip: String) -> bool: return ip in _ops.battle.rivals)
	return {"reserve": data.reserve, "posts": data.posts, "guards": guards, "avoid": rivals,
		"ask": data.ask, "espionage": data.espionage, "cyber": data.cyber}


func active_slot() -> int:
	var ai: FieldAdvisor = _ops.advisor
	var now: Dictionary = ai.standing.snapshot()
	for slot: int in [_last] + range(STANDARD, SLOTS):
		var data: Dictionary = profile(slot)
		if not data.is_empty() and data.priorities == ai.priorities and _orders(data) == now:
			return slot
	return CUSTOM


func apply(slot: int) -> bool:
	var data: Dictionary = profile(slot)
	if data.is_empty():
		return false
	override_active()
	_activate(slot, data)
	return true


func _activate(slot: int, data: Dictionary) -> void:
	_applying = true
	var ai: FieldAdvisor = _ops.advisor
	for key: String in FieldAdvisor.DEFAULTS:
		ai.set_priority(key, int(data.priorities[key]))
	ai.standing.reset(_orders(data))
	_ops.defense.follow_orders()
	for ip: String in ai.standing.avoided:
		ai.pilot.avoid(ip)
	ai.garrisons.tick()
	_ops.opening._refresh()
	ai.warnings.refresh()
	_last = slot
	_applying = false
	revision += 1


func _valid(data: Variant) -> bool:
	if not data is Dictionary or data.is_empty():
		return data is Dictionary
	if not AegisStandingOrders.valid_policy(data, 9) or not data.get("name") is String or not _name_ok(data.name):
		return false
	if not _ops.advisor.valid_priorities(data.get("priorities")) or not GameState._is_count(data.get("hq")) or data.hq > AegisStandingOrders.MAX_GUARDS:
		return false
	var world: Variant = data.get("map")
	if not world is Array or world.size() != 4 or not GameState._is_count(world[0]) or not GameState._is_count(world[1]) or int(world[1]) not in GameState.SIZES:
		return false
	if not GameState._is_count(world[2]) or world[2] > GameState.MAX_BOTS[GameState.SIZES.find(int(world[1]))] or not world[3] is bool:
		return false
	return _ops.advisor.standing.valid({"reserve": data.get("reserve"), "posts": data.get("posts"),
		"guards": data.get("sites"), "avoid": data.get("avoid"), "ask": data.get("ask")}, GridBuilder.bounds_for(int(world[1])))


func _normalize(entry: Dictionary) -> void:
	entry.merge({"espionage": "support", "cyber": "auto"})
	for key: String in FieldAdvisor.DEFAULTS:
		entry.priorities[key] = int(entry.priorities[key])
	for key: String in ["reserve", "posts", "hq"]:
		entry[key] = int(entry[key])
	for i: int in 3:
		entry.map[i] = int(entry.map[i])
	for row: Array in entry.sites:
		row[0] = [int(row[0][0]), int(row[0][1])]
		row[1] = int(row[1])


func _threshold_ok(value: Variant) -> bool:
	return GameState._is_count(value) and value >= 100 and value <= MAX_THRESHOLD and int(value) % 100 == 0


func reload() -> bool:
	readable = false
	if not FileAccess.file_exists(PATH):
		_slots = []
		_rules = {}
		threshold = DEFAULT_THRESHOLD
		for i: int in SLOTS:
			_slots.append({})
	else:
		var file: FileAccess = FileAccess.open(PATH, FileAccess.READ)
		if file == null or file.get_length() > LIMIT:
			return false
		var document: JSON = JSON.new()
		if document.parse(file.get_as_text()) != OK or not document.data is Dictionary:
			return false
		var data: Dictionary = document.data
		if data.get("version") != 1 or not data.get("slots") is Array or data.slots.size() != SLOTS or not data.slots.all(_valid):
			return false
		var rules: Variant = data.get("rules", {})
		if not rules is Dictionary or not _threshold_ok(data.get("threshold", DEFAULT_THRESHOLD)):
			return false
		for kind: Variant in rules:
			var slot: Variant = rules[kind]
			if kind not in CONDITIONS or not (slot is int or slot is float):
				return false
			if slot != STANDARD and slot != DEFEND and (not GameState._is_count(slot) or slot >= SLOTS or data.slots[int(slot)].is_empty()):
				return false
			rules[kind] = int(slot)
		for entry: Dictionary in data.slots:
			if not entry.is_empty():
				_normalize(entry)
		_slots = data.slots
		_rules = rules
		threshold = int(data.get("threshold", DEFAULT_THRESHOLD))
	readable = true
	return true


func _name_ok(value: String) -> bool:
	return not value.is_empty() and value.length() <= NAME_LENGTH and value == value.strip_edges().strip_escapes()


func _write(updated: Array, rules: Dictionary, amount: int) -> String:
	if not readable:
		return "Unreadable presets. File left untouched."
	var text: String = JSON.stringify({"version": 1, "slots": updated, "rules": rules, "threshold": amount})
	if text.to_utf8_buffer().size() > LIMIT or not GameState.write_local(PATH, text):
		return "Cannot save presets. Check local storage."
	var changed: bool = rule(active_rule) != rules.get(active_rule, OFF)
	_slots = updated
	_rules = rules
	threshold = amount
	if changed:
		if hold:
			override_active()
		elif active_rule not in _rules:
			_restore()
		else:
			_recheck = true
	revision += 1
	return ""


func save(slot: int, label: String) -> String:
	if slot < 0 or slot >= SLOTS or not _name_ok(label.strip_edges()):
		return "Use a name of 1 to 16 characters."
	var data: Dictionary = current()
	data.name = label.strip_edges()
	var updated: Array = _slots.duplicate()
	updated[slot] = data
	var error: String = _write(updated, _rules, threshold)
	if error.is_empty():
		_last = slot
	return error


func remove(slot: int) -> String:
	if not filled(slot):
		return "Select a saved preset first."
	var updated: Array = _slots.duplicate()
	updated[slot] = {}
	var rules: Dictionary = _rules.duplicate()
	for kind: String in _rules:
		if _rules[kind] == slot:
			rules.erase(kind)
	return _write(updated, rules, threshold)


func rule(kind: String) -> int:
	return _rules.get(kind, OFF)


func set_rule(kind: String, slot: int) -> String:
	if kind not in CONDITIONS or (slot not in [OFF, STANDARD, DEFEND] and not filled(slot)):
		return "Choose a preset from the list."
	var rules: Dictionary = _rules.duplicate()
	if slot == OFF:
		rules.erase(kind)
	else:
		rules[kind] = slot
	return _write(_slots, rules, threshold)


func set_threshold(amount: int) -> String:
	if not _threshold_ok(amount):
		return "Use 100 to 100000 CR in steps of 100."
	return _write(_slots, _rules, amount)


func set_hold(value: bool) -> void:
	hold = value
	_sample = 0.0
	revision += 1


func override_active() -> void:
	if _applying:
		return
	if active_rule.is_empty():
		if hold:
			revision += 1
		return
	active_rule = ""
	_recheck = false
	_previous = {}
	clearing = 0.0
	set_hold(true)
	_ops.game._message("Manual override / Auto-switch held")


func previous_title() -> String:
	return _previous.get("name", "")


func _restore() -> void:
	if _previous.is_empty():
		return
	active_rule = ""
	_recheck = false
	clearing = 0.0
	var slot: int = STANDARD
	for i: int in SLOTS:
		if filled(i) and title(i) == previous_title():
			slot = i
			break
	_activate(slot, _previous)
	_previous = {}
	_last = active_slot()
	_ops.alert("AEGIS / Resumed " + title(_last))


func restore_now() -> void:
	_restore()
	set_hold(true)


func _condition() -> String:
	if "base" in _rules or "outpost" in _rules:
		var outpost: bool = false
		for contact: FieldAdvisor.Contact in _ops.advisor._contacts():
			var bot: UnitBase = contact.enemy
			if not contact.assault or not bot.siege.get("ip", "").is_empty():
				continue
			if _ops.battle._contesting(bot):
				if "outpost" in _rules and _ops.forward._plant(bot.objective) != null:
					outpost = true
			elif "base" in _rules:
				return "base"
		if outpost:
			return "outpost"
	if "power" in _rules and GameState.power_mw < 0:
		return "power"
	if "credits" in _rules and GameState.credits < threshold:
		return "credits"
	return ""


func tick(delta: float) -> void:
	if hold or _ops.paused or _ops.advisor.paused or (_rules.is_empty() and active_rule.is_empty()):
		return
	_sample += delta
	if _sample < 0.25:
		return
	var elapsed: float = _sample
	_sample = 0.0
	var next: String = _condition()
	if next == active_rule and not _recheck:
		clearing = 0.0
		return
	if not active_rule.is_empty() and (next.is_empty() or CONDITIONS.find(next) > CONDITIONS.find(active_rule)):
		clearing += elapsed
		if clearing < CLEAR_TIME:
			return
	if next.is_empty():
		_restore()
		return
	if _previous.is_empty():
		_previous = current()
		_previous.name = title(active_slot())
	active_rule = next
	_recheck = false
	clearing = 0.0
	var slot: int = rule(next)
	_activate(slot, profile(slot))
	_ops.alert("AEGIS / %s / %s" % [LABELS[next], title(slot)])


func snapshot() -> Dictionary:
	return {"hold": hold, "active": active_rule, "clearing": clearing, "previous": _previous.duplicate(true)}


func valid_state(data: Variant) -> bool:
	if not data is Dictionary or data.is_empty():
		return data is Dictionary
	if data.size() != 4 or not data.get("hold") is bool or not data.get("active") is String:
		return false
	if not _ops._number(data.get("clearing"), 0.0, CLEAR_TIME) or not _valid(data.get("previous")):
		return false
	if data.active.is_empty():
		return data.previous.is_empty() and data.clearing == 0
	return data.active in CONDITIONS and not data.previous.is_empty()


func reset_selection(state: Dictionary = {}) -> void:
	_last = STANDARD
	_recheck = false
	set_hold(state.get("hold", false))
	active_rule = state.get("active", "")
	clearing = float(state.get("clearing", 0.0))
	_previous = state.get("previous", {}).duplicate(true)
	if not _previous.is_empty():
		_normalize(_previous)
		if active_rule in _rules:
			_last = rule(active_rule)
			_recheck = active_slot() != _last
		elif hold:
			override_active()
		else:
			_restore()
