class_name SignalDefense
extends RefCounted

const GUARD_COST: int = 50
const DECOY_COST: int = 120
const REPAIR_COST: int = 90
const WARNING: float = 22.0
const DURATION: float = 18.0
const COOLDOWN: float = 105.0
const DELAY: float = 30.0
const TARGETS: Dictionary = {"radar": "RadarArray", "turrets": "PulseTurret", "foundry": "BotFoundry"}

var source: String = ""
var kind: String = ""
var warning: float = 0.0
var outage: float = 0.0
var cooldown: float:
	get:
		return maxf(_delay, _ops.battle._opening)
var auto_guard: bool:
	get:
		if _watch >= 0:
			return _watch == 1
		var mode: String = _ops.advisor.standing.cyber
		return _ops.advisor.autoplay if mode == "auto" else mode != "off"

var _ops: FieldOperations
var _delay: float = 0.0
var _watch: int = -1
var _round: int = 0
var _next: String = ""


func _init(ops: FieldOperations) -> void:
	_ops = ops


func follow_orders() -> void:
	_watch = -1


func response() -> String:
	var ai: FieldAdvisor = _ops.advisor
	if not auto_guard or ai.paused or not ai.enabled.defense or source.is_empty():
		return ""
	var available: int = GameState.credits - ai.standing.reserve
	if outage > 0.0:
		return "repair" if available >= REPAIR_COST and outage > 5.0 else ""
	if ai.standing.cyber == "counter" and not ai.standing.avoids(source) and ai.priorities.aggression > 0 and available >= DECOY_COST:
		return "decoy"
	return "guard" if available >= GUARD_COST else ""


func reset(data: Dictionary) -> void:
	source = data.get("source", "")
	kind = data.get("kind", "")
	warning = data.get("warning", 0.0)
	outage = data.get("outage", 0.0)
	_delay = data.get("cooldown", 0.0)
	_watch = int(data.get("watch", -1))
	_round = int(data.get("round", 0))
	_next = data.get("next", "")


func snapshot() -> Dictionary:
	return {"source": source, "kind": kind, "warning": warning, "outage": outage,
		"cooldown": _delay, "watch": _watch, "round": _round, "next": _next}


func valid(data: Variant) -> bool:
	if not data is Dictionary:
		return false
	if data.is_empty():
		return true
	if not _ops._number(data.get("warning"), 0, WARNING) or not _ops._number(data.get("outage"), 0, DURATION):
		return false
	if not _ops._number(data.get("cooldown"), 0, COOLDOWN) or not GameState._is_count(data.get("round")):
		return false
	if not _ops._number(data.get("watch"), -1, 1) or data.watch != int(data.watch):
		return false
	for key: String in ["next", "source"]:
		var ip: Variant = data.get(key)
		if not ip is String or (ip != "" and (not CombatUnitAI.BASES.has(ip) or Commanders.allied("", ip))):
			return false
	if data.source == "":
		return data.get("kind") == "" and data.warning == 0 and data.outage == 0
	return TARGETS.has(data.get("kind")) and data.next == "" and data.cooldown == 0 and (data.warning > 0) != (data.outage > 0)


func offline(key: String) -> bool:
	return key == kind and outage > 0.0


func _hostile(ip: String) -> bool:
	return ip in _ops.battle.rivals and not Commanders.peaceful("", ip)


func _present(target: String) -> bool:
	return GameState.structures.get(TARGETS[target], 0) > 0


func request(ip: String) -> void:
	if not source.is_empty() or _ops.battle._opening > 0.0 or _ops.battle.won or not _hostile(ip):
		return
	if _next.is_empty():
		_next = ip
	if cooldown <= 0.0 and not _ops.paused:
		_begin()


func _begin() -> void:
	var attackers: Array[String] = []
	var assets: Array[String] = []
	for ip: String in _ops.battle.rivals:
		if _hostile(ip):
			attackers.append(ip)
	for target: String in TARGETS:
		if _present(target) and (target == "foundry" or GameState.power_mw >= 0):
			assets.append(target)
	if attackers.is_empty() or assets.is_empty() or _ops.battle.blind > 0.0:
		_delay = 5.0
		return
	var index: int = GameState.world_seed + _round
	source = _next if _next in attackers else attackers[posmod(index, attackers.size())]
	_next = ""
	kind = assets[posmod(index, assets.size())]
	_round += 1
	warning = WARNING
	NetworkSim.intrusion(source, "PROBE / " + kind)
	_ops.diplomacy.aggression(source, "")
	_ops.alert("%s targeting %s in %d s. Terminal / guard %d CR or decoy %d CR." % [Commanders.name_of(source), kind, WARNING, GUARD_COST, DECOY_COST])
	AudioSynth.play("danger")


func _close(reason: String) -> void:
	NetworkSim.intrusion(source, kind + " / " + reason)
	source = ""
	kind = ""
	warning = 0.0
	outage = 0.0
	_delay = COOLDOWN


func cancel(ip: String) -> void:
	if ip == _next:
		_next = ""
	if not ip.is_empty() and ip == source:
		_close("STAND DOWN")
		_ops.alert("%s stood down. Signal threat cleared." % Commanders.name_of(ip))


func _active() -> bool:
	if source.is_empty():
		return false
	if not _hostile(source):
		cancel(source)
		return false
	if not _present(kind):
		_close("TARGET LOST")
		return false
	return true


func tick(delta: float) -> void:
	if _ops.paused:
		return
	if source.is_empty():
		_delay = maxf(0.0, _delay - delta)
		if cooldown <= 0.0 and not _ops.battle.won:
			_begin()
		return
	if not _active():
		return
	if outage > 0.0:
		outage = maxf(0.0, outage - delta)
		if outage <= 0.0:
			_ops.alert("%s signal restored." % kind.capitalize())
			_close("RESTORED")
		elif response() == "repair":
			_ops.alert("AEGIS / " + command("repair"))
		return
	warning = maxf(0.0, warning - delta)
	var order: String = response() if warning <= 5.0 else ""
	if not order.is_empty():
		_ops.alert("AEGIS / " + command(order))
	elif warning <= 0.0:
		outage = DURATION
		NetworkSim.intrusion(source, "OUTAGE / " + kind)
		_ops.alert("%s offline for %d s. Terminal / repair %d CR." % [kind.capitalize(), DURATION, REPAIR_COST])
		AudioSynth.play("danger")


func command(verb: String) -> String:
	if verb == "watch":
		_watch = int(not auto_guard)
		return "Watch on. AEGIS responds at 5s if defense and reserves allow." if auto_guard else "AEGIS watch off. Manual response only."
	if verb not in ["guard", "decoy", "repair"]:
		return "Use guard, decoy, repair or watch."
	if not _active():
		return "No incoming signal threat."
	if verb == "repair" and outage <= 0.0:
		return "No outage yet. Use guard or decoy."
	if verb != "repair" and outage > 0.0:
		return "Already offline. Use repair or wait %d s." % ceili(outage)
	var cost: int = {"guard": GUARD_COST, "decoy": DECOY_COST, "repair": REPAIR_COST}[verb]
	if GameState.credits < cost:
		return "%s requires %d CR." % [verb.capitalize(), cost]
	GameState.credits -= cost
	var report: String = "%s protected." % kind.capitalize()
	if verb == "repair":
		report = "%s signal restored." % kind.capitalize()
	elif verb == "decoy":
		_ops.battle.reveal(source)
		var rival: Dictionary = _ops.battle.rivals[source]
		var limit: float = CombatUnitAI.RAID_TIMES[GameState.difficulty] + 2.0 * CombatUnitAI.WAVE_GAPS[GameState.difficulty]
		var delay: float = minf(DELAY, limit - rival.wave)
		rival.wave += delay
		report = "%s Decoy located %s (%s). Next raid delayed %d s." % [report, Commanders.name_of(source), source, delay]
	_close(verb.to_upper())
	return "%s −%d CR." % [report, cost]
