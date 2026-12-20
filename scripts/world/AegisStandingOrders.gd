class_name AegisStandingOrders
extends RefCounted

const MAX_GUARDS: int = FieldAdvisor.MAX_GUARDS
const MAX_RESERVE: int = 1000000
const ESPIONAGE: Array[String] = ["off", "intel", "support", "ask"]
const CYBER: Array[String] = ["auto", "guard", "counter", "off"]

var espionage: String = "support"
var cyber: String = "auto"
var reserve: int:
	get: return _reserve
	set(value):
		_ops.game.presets.override_active()
		_reserve = value
var _reserve: int = 0
var avoided: Array[String] = []
var approvals: Array[String] = []
var _posts: int = 0
var _guards: Dictionary = {}
var _ops: FieldOperations


func _init(ops: FieldOperations) -> void:
	_ops = ops


func floor_for(buffer: int) -> int:
	return maxi(reserve, buffer)


func set_espionage(mode: String) -> void:
	if mode in ESPIONAGE and mode != espionage:
		_ops.game.presets.override_active()
		espionage = mode


func set_cyber(mode: String) -> void:
	if mode in CYBER:
		_ops.game.presets.override_active()
		cyber = mode
		_ops.defense.follow_orders()


func requires(kind: String) -> bool:
	return kind in approvals


func set_required(kind: String, value: bool) -> void:
	if kind in AegisPlans.KINDS and value != requires(kind):
		_ops.game.presets.override_active()
		if value:
			approvals.append(kind)
		else:
			approvals.erase(kind)


func avoids(ip: String) -> bool:
	return ip in avoided


func set_avoid(ip: String, value: bool) -> void:
	if ip not in _ops.battle.rivals or value == avoids(ip):
		return
	_ops.game.presets.override_active()
	if value:
		avoided.append(ip)
		var ai: FieldAdvisor = _ops.advisor
		if ai.plans.pending.get("raid", {}).get("ip") == ip:
			ai.plans.drop("raid")
		ai.pilot.avoid(ip)
	else:
		avoided.erase(ip)


func guards(base: BuildingBase) -> int:
	if base == null:
		return _posts
	return _guards.get(base, _posts if base.outpost else 0)


func set_guards(base: BuildingBase, amount: int) -> void:
	_ops.game.presets.override_active()
	var number: int = clampi(amount, 0, MAX_GUARDS)
	if base == null:
		_posts = number
	elif base in _ops.grid.buildings and (base.code == "CommandCore" or base.outpost):
		if number == (_posts if base.outpost else 0):
			_guards.erase(base)
		else:
			_guards[base] = number
	if _ops.advisor.enabled.defense and not _ops.advisor.paused:
		_ops.advisor.garrisons.tick()


func guard_target() -> int:
	if not _ops.advisor.enabled.defense or (_guards.is_empty() and _posts == 0):
		return 0
	var total: int = 0
	for base: BuildingBase in _ops.grid.buildings:
		if (base.outpost or base.code == "CommandCore") and base.hp > 0 and base.remaining <= 0.0:
			total += guards(base)
	return total


func snapshot() -> Dictionary:
	var sites: Array = []
	for base: BuildingBase in _ops.grid.buildings:
		if base in _guards:
			sites.append([[base.cell.x, base.cell.y], _guards[base]])
	return {"reserve": reserve, "posts": _posts, "guards": sites, "avoid": avoided.duplicate(),
		"ask": approvals.duplicate(), "espionage": espionage, "cyber": cyber}


static func valid_policy(data: Dictionary, old_size: int) -> bool:
	if data.size() == old_size:
		return not data.has("espionage") and not data.has("cyber")
	return data.size() == old_size + 2 and data.get("espionage") is String and data.espionage in ESPIONAGE \
		and data.get("cyber") is String and data.cyber in CYBER


func valid(data: Variant, area: Rect2i = GridBuilder.BOUNDS) -> bool:
	if not data is Dictionary or data.is_empty():
		return data is Dictionary
	if not valid_policy(data, 5) or not GameState._is_count(data.get("reserve")) or data.reserve > MAX_RESERVE:
		return false
	if not GameState._is_count(data.get("posts")) or data.posts > MAX_GUARDS or not data.get("guards") is Array:
		return false
	var seen: Dictionary = {}
	for row: Variant in data.guards:
		if not row is Array or row.size() != 2 or not GameState._is_count(row[1]) or row[1] > MAX_GUARDS:
			return false
		var cell: Vector2i = _ops.grid._cell(row[0], area)
		if cell == area.end or cell in seen:
			return false
		seen[cell] = true
	for key: String in ["avoid", "ask"]:
		if not data.get(key) is Array:
			return false
		var choices: Array[String] = Commanders.IPS if key == "avoid" else AegisPlans.KINDS
		for entry: Variant in data[key]:
			if not entry is String or entry not in choices or entry in seen:
				return false
			seen[entry] = true
	return true


func reset(data: Dictionary) -> void:
	espionage = data.get("espionage", "support")
	cyber = data.get("cyber", "auto")
	_reserve = int(data.get("reserve", 0))
	_posts = int(data.get("posts", 0))
	_guards.clear()
	for row: Array in data.get("guards", []):
		var cell: Vector2i = _ops.grid._cell(row[0])
		var base: BuildingBase = _ops.grid.at(cell)
		if base and base.cell == cell and (base.code == "CommandCore" or base.outpost):
			_guards[base] = int(row[1])
	approvals.assign(data.get("ask", []))
	avoided.clear()
	for ip: String in data.get("avoid", []):
		if ip in _ops.battle.rivals:
			avoided.append(ip)
	if avoids(_ops.advisor.plans.pending.get("raid", {}).get("ip", "")):
		_ops.advisor.plans.drop("raid")
