class_name SignalPilot
extends RefCounted

const FRESH: float = 180.0
const GRACE: float = 8.0

var intel: Dictionary = {}
var suggestion: Dictionary = {}
var automatic: bool = false
var approved: bool = false
var held: bool = false
var _ops: FieldOperations
var _desk: SignalDesk:
	get: return _ops.signals
var _review: float = 0.0


func _init(ops: FieldOperations) -> void:
	_ops = ops


func record(ip: String, ready: int, credits: int, wave: float, aim: String) -> void:
	intel[ip] = {"ready": ready, "credits": credits, "wave": wave, "aim": aim, "ttl": FRESH}


func raid_bonus(ip: String) -> float:
	if ip not in intel:
		return 0.0
	var report: Dictionary = intel[ip]
	var bonus: float = 95.0 - 20.0 * mini(9, report.ready) + minf(40.0, report.credits / 60.0)
	if report.aim == NetworkSim.home_ip and report.wave <= 60.0:
		bonus += 125.0
	return bonus * (0.5 + 0.5 * report.ttl / FRESH)


func brief(ip: String) -> String:
	var report: Dictionary = intel[ip]
	var aim: String = Commanders.name_of(report.aim) if report.aim else "?"
	return "Intel / %d ready / wave ~%ds to %s" % [report.ready, ceili(report.wave), aim]


func _mode() -> String:
	var ai: FieldAdvisor = _ops.advisor
	if not ai.autoplay or ai.paused or ai.priorities.aggression == 0 or _ops.battle.won:
		return "off"
	return ai.standing.espionage


func _allowed(ip: String) -> bool:
	var ai: FieldAdvisor = _ops.advisor
	if ip not in _ops.battle.rivals or Commanders.allied("", ip) or Commanders.truce("", ip) or ai.standing.avoids(ip):
		return false
	var rival: Dictionary = _ops.battle.rivals[ip]
	return not rival.looted and rival.cooldown <= 0.0 and not ai.plans.blocked("raid", ip) and _ops.convoys.route(ip).is_empty()


func _arrival(ip: String) -> float:
	var eta: float = INF
	for bot: UnitBase in _ops.units:
		if not bot.auto_raid or bot.target != ip or bot.state != "RAID" or bot.hp <= 0 or bot.carrier or bot.flipped > 0.0:
			continue
		var distance: float = bot.pos.distance_to(CombatUnitAI.BASES[ip])
		var speed: float = bot.config.speed_mps * _ops.expedition.mobility(bot)
		eta = minf(eta, maxf(0.0, distance - 17.0) / speed)
	return eta


func _eligible(ip: String, verb: String) -> bool:
	var mode: String = _mode()
	if mode == "off" or not _allowed(ip):
		return false
	if verb == "jam":
		return mode != "intel" and not GameState.planets.protected and _ops.battle.peace_left() <= 0 and _arrival(ip) <= SignalDesk.LINK + 3.0
	return verb == "listen"


func stop(only: String = "") -> void:
	if suggestion.get("ip", "") == only or only.is_empty():
		suggestion.clear()
	if automatic and (only.is_empty() or only == _desk.target):
		_desk._cancel()
		_desk.tuned = 0


func defer() -> void:
	suggestion.clear()
	held = true


func decide(accept: bool) -> String:
	if suggestion.is_empty():
		return "No AEGIS request to review."
	if not accept:
		defer()
		return "AEGIS will leave this tape to you."
	var ip: String = suggestion.ip
	var verb: String = suggestion.verb
	suggestion.clear()
	if _mode() != "ask" or not _eligible(ip, verb) or _desk.remaining < SignalDesk.LINK:
		return "Orders or battlefield changed. Request withdrawn."
	return _start(ip, verb)


func _start(ip: String, verb: String) -> String:
	_desk.target = ip
	_desk.tuned = _desk.answer()
	var response: String = _desk.command(verb)
	automatic = _desk.action == verb
	approved = automatic and _mode() == "ask"
	if automatic:
		_ops.alert("AEGIS [6] / %s / %s" % [_desk.name_tag(), "Jamming for incoming raiders" if verb == "jam" else "Intercepting raid plans"])
	return response


func _propose(ip: String, verb: String) -> void:
	if _mode() == "ask":
		suggestion = {"ip": ip, "verb": verb}
		_desk.target = ip
		_desk.tuned = 0
		_ops.alert("AEGIS [6] / Approve %s on %s?" % [verb, _desk.name_tag()])
	elif not _ops.game.terminal.visible:
		_start(ip, verb)


func _plan() -> void:
	var mode: String = _mode()
	if mode == "off" or _ops.game.terminal.visible:
		return
	var best: String = ""
	var score: float = INF
	for ip: String in _ops.battle.rivals:
		if not _allowed(ip):
			continue
		if mode != "intel" and _ops.battle.peace_left() <= 0.0:
			var eta: float = _arrival(ip)
			if eta <= SignalDesk.LINK + 3.0:
				_propose(ip, "jam")
				return
			if is_finite(eta) or _ops.advisor.plans.pending.get("raid", {}).get("ip") == ip:
				return
		var cost: float = CombatUnitAI.HOME.distance_to(CombatUnitAI.BASES[ip])
		if ip in intel:
			cost += 500.0 + intel[ip].ttl
		if ip not in _ops.battle.revealed:
			cost -= 75.0
		if cost < score:
			best = ip
			score = cost
	if best.is_empty() or _desk.remaining > SignalDesk.WINDOW - GRACE:
		return
	if mode != "intel" and _ops.battle.peace_left() <= 0.0:
		var goal: String = _ops.advisor.pilot._objective()
		var reserve: bool = mode == "support" and best == goal and _desk.remaining > SignalDesk.WINDOW - AegisPlans.WINDOW
		if goal in intel and (reserve or _ops.advisor.pilot.raid_reason(goal).is_empty()):
			return
	if mode != "ask" and _desk.heat > 10 * _ops.advisor.priorities.aggression:
		return
	_propose(best, "listen")


func tick(delta: float) -> void:
	for ip: String in intel.keys():
		var report: Dictionary = intel[ip]
		report.ttl -= delta
		report.wave = maxf(0.0, report.wave - delta)
		if report.ttl <= 0.0:
			intel.erase(ip)
	if automatic and (not _eligible(_desk.target, _desk.action) or (_mode() == "ask" and not approved)):
		stop()
		_ops.alert("AEGIS / Transmission cancelled. Orders or target changed.")
	if not suggestion.is_empty():
		if _mode() != "ask" or _desk.remaining < SignalDesk.LINK or not _eligible(suggestion.ip, suggestion.verb):
			suggestion.clear()
		else:
			return
	if held or _desk.used or _desk.action or _desk.effect or _desk.remaining < SignalDesk.LINK:
		return
	_review -= delta
	if _review <= 0.0:
		_review = 0.25
		_plan()


func snapshot() -> Dictionary:
	return {"intel": intel.duplicate(true), "suggestion": suggestion.duplicate(), "automatic": automatic, "approved": approved, "held": held}


func valid(data: Variant, action: String, target: String, used: bool) -> bool:
	if not data is Dictionary or data.is_empty():
		return data is Dictionary
	if data.size() != 5 or not data.get("intel") is Dictionary or not data.get("suggestion") is Dictionary:
		return false
	if not data.get("automatic") is bool or not data.get("held") is bool:
		return false
	if not data.get("approved") is bool or (data.approved and not data.automatic):
		return false
	if data.automatic and (data.held or action.is_empty() or target.is_empty()):
		return false
	var request: Dictionary = data.suggestion
	if not request.is_empty():
		if request.size() != 2 or request.get("ip") != target or target.is_empty() or request.get("verb") not in ["listen", "jam"]:
			return false
		if used or data.held or not action.is_empty():
			return false
	for ip: Variant in data.intel:
		var report: Variant = data.intel[ip]
		if ip not in CombatUnitAI.BASES or not report is Dictionary or report.size() != 5:
			return false
		if not GameState._is_count(report.get("credits")) or not GameState._is_count(report.get("ready")):
			return false
		if not _ops._number(report.get("ttl"), 0.0, FRESH) or not _ops._number(report.get("wave"), 0.0, 1200.0):
			return false
		if report.get("aim") not in ["", NetworkSim.home_ip] and report.get("aim") not in CombatUnitAI.BASES:
			return false
	return true


func reset(data: Dictionary) -> void:
	intel = data.get("intel", {}).duplicate(true)
	suggestion = data.get("suggestion", {}).duplicate()
	automatic = data.get("automatic", false)
	approved = data.get("approved", false)
	held = data.get("held", false)
	_review = 0.0
