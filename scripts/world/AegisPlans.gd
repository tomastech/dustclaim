class_name AegisPlans
extends RefCounted

const KINDS: Array[String] = ["build", "outpost", "raid", "trade"]
const WINDOW: float = 18.0
const DEFER: float = 90.0

var pending: Dictionary = {}
var reviewing: String = ""
var editing: bool = false
var _ops: FieldOperations
var _deferred: Dictionary = {}


func _init(ops: FieldOperations) -> void:
	_ops = ops


func leave() -> void:
	reviewing = ""
	editing = false


func drop(kind: String) -> void:
	if reviewing == kind:
		leave()
	pending.erase(kind)


func blocked(kind: String, ip: String = "") -> bool:
	if _deferred.has(kind + ip):
		return true
	var conflict: String = "trade" if kind == "raid" else "raid"
	return not ip.is_empty() and pending.has(conflict) and pending[conflict].ip == ip


func propose(kind: String, ip: String, code: String, cell: Vector2i, why: String, seconds: float = WINDOW) -> bool:
	if pending.has(kind):
		return true
	if blocked(kind, ip):
		return false
	pending[kind] = {"ip": ip, "code": code, "cell": cell, "why": why, "seconds": seconds, "manual": false}
	return true


func active(kind: String) -> bool:
	var ai: FieldAdvisor = _ops.advisor
	match kind:
		"build": return ai.expand or (kind in pending and pending[kind].code in _ops.opening.queue)
		"outpost": return ai.expand
		"raid": return ai.autoplay and ai.priorities.aggression > 0 and not _ops.battle.won
		"trade": return ai.autoplay and ai.priorities.trade > 0 and not _ops.battle.won
	return false


func reason(kind: String, ip: String, code: String, cell: Vector2i) -> String:
	if _ops.advisor.paused:
		return "Resume AEGIS with 0 to issue orders."
	if not active(kind):
		return "Automation is off for this plan."
	if blocked(kind, ip):
		return "Target deferred or assigned to another plan."
	match kind:
		"raid": return _ops.advisor.pilot.raid_reason(ip)
		"trade": return _ops.diplomacy.route_reason(ip)
	return _ops.opening.site_reason(code, cell)


func redirect(kind: String, ip: String, cell: Vector2i = Vector2i.ZERO) -> String:
	if kind not in pending:
		return "Plan no longer available."
	var plan: Dictionary = pending[kind]
	var issue: String = reason(kind, ip, plan.code, cell)
	if not issue.is_empty():
		return issue
	if kind == "trade" and plan.ip != ip:
		_ops.diplomacy.decline_route(plan.ip)
		pending[kind] = plan
		plan.why = "Your route / 40 silica for 120 CR every 90s"
	elif kind == "raid":
		plan.why = _ops.advisor.pilot.raid_why(ip)
	elif kind == "outpost":
		plan.why = "Your site near a surveyed deposit."
	plan.manual = true
	plan.ip = ip
	plan.cell = cell
	plan.seconds = OpeningPlan.COUNTDOWN if kind == "build" else WINDOW
	editing = false
	return ""


func cancel(kind: String) -> void:
	if kind not in pending:
		return
	var plan: Dictionary = pending[kind]
	drop(kind)
	if kind != "build":
		_deferred[kind + plan.ip] = DEFER
	if kind == "trade":
		_ops.diplomacy.decline_route(plan.ip)
	elif not plan.code.is_empty():
		_ops.opening.cancel_site(plan.code)


func approve(kind: String) -> bool:
	if kind not in pending:
		return false
	var plan: Dictionary = pending[kind]
	var issue: String = reason(kind, plan.ip, plan.code, plan.cell)
	if not issue.is_empty():
		if reviewing == kind:
			_ops.game._message(issue)
		return false
	var success: bool
	match kind:
		"raid": success = _ops.advisor.pilot.commit_raid(plan.ip)
		"trade": success = _ops.diplomacy.commit_route(plan.ip)
		_: success = _ops.opening.commit_site(plan.code, plan.cell)
	if success and is_same(pending.get(kind), plan):
		drop(kind)
	return success


func tick(delta: float) -> void:
	if _ops.advisor.paused:
		return
	for key: String in _deferred.keys():
		_deferred[key] -= delta
		if _deferred[key] <= 0.000001:
			_deferred.erase(key)
	if pending.is_empty():
		return
	for kind: String in pending.keys():
		if not active(kind):
			drop(kind)
			continue
		if _ops.advisor.standing.requires(kind) or reviewing == kind or (kind == "trade" and _ops.menu == "diplomacy"):
			continue
		var plan: Dictionary = pending[kind]
		if not plan.code.is_empty() and not _ops.build.is_empty():
			continue
		plan.seconds -= delta
		if plan.seconds <= 0.000001 and not approve(kind):
			if plan.manual:
				_ops.game._message("AEGIS / Redirect no longer valid. Replanning.")
			drop(kind)


func snapshot() -> Dictionary:
	var saved: Dictionary = pending.duplicate(true)
	for plan: Dictionary in saved.values():
		plan.cell = [plan.cell.x, plan.cell.y]
	return {"pending": saved, "deferred": _deferred.duplicate()}


func valid(data: Variant) -> bool:
	if not data is Dictionary or data.is_empty():
		return data is Dictionary
	if not data.get("pending") is Dictionary or not data.get("deferred") is Dictionary:
		return false
	for key: Variant in data.deferred:
		if not key is String or not _ops._number(data.deferred[key], 0, DEFER):
			return false
		if key != "outpost" and not ((key.begins_with("raid") and key.substr(4) in Commanders.IPS) or (key.begins_with("trade") and key.substr(5) in Commanders.IPS)):
			return false
	for kind: Variant in data.pending:
		var plan: Variant = data.pending[kind]
		if kind not in KINDS or not plan is Dictionary or plan.size() != 6 or not plan.get("manual") is bool:
			return false
		if not plan.get("why") is String or plan.why.length() > 90 or not _ops._number(plan.get("seconds"), 0, WINDOW):
			return false
		if not _ops._pair(plan.get("cell"), -200, 200) or plan.cell[0] != int(plan.cell[0]) or plan.cell[1] != int(plan.cell[1]):
			return false
		if kind in ["trade", "raid"]:
			if plan.get("ip") not in Commanders.IPS or plan.get("code") != "":
				return false
		elif plan.get("ip") != "" or (plan.get("code") != "Outpost" if kind == "outpost" else plan.get("code") not in OpeningPlan.REASONS):
			return false
	return true


func reset(data: Dictionary) -> void:
	leave()
	pending.clear()
	_deferred = data.get("deferred", {}).duplicate()
	for kind: String in data.get("pending", {}):
		var plan: Dictionary = data.pending[kind].duplicate()
		if not plan.ip.is_empty() and plan.ip not in _ops.battle.rivals:
			continue
		plan.cell = Vector2i(int(plan.cell[0]), int(plan.cell[1]))
		if not plan.code.is_empty() and not GridBuilder.BOUNDS.has_point(plan.cell):
			continue
		pending[kind] = plan
