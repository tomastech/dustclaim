class_name RivalSignals
extends RefCounted

const OUTAGE: float = 12.0
const RECOVERY: float = 60.0
const APPROACH: float = 26.0

var _war: CombatUnitAI
var _news: String = ""


func _init(war: CombatUnitAI) -> void:
	_war = war


func headline() -> String:
	return _news


func station(ip: String) -> Dictionary:
	return {"target": "", "credits": 0, "guards": 0, "spent": false,
		"wait": 5.0 * Commanders.index(ip), "ward": 0.0}


func valid(ip: String, data: Variant) -> bool:
	if not data is Dictionary or data.size() != 6 or not data.get("spent") is bool:
		return false
	var target: Variant = data.get("target")
	if not target is String or target == ip or (target != "" and target not in CombatUnitAI.BASES):
		return false
	if not GameState._is_count(data.get("credits")) or data.credits > 100000:
		return false
	if not GameState._is_count(data.get("guards")) or data.guards > CombatUnitAI.AI_CAP:
		return false
	return _war.ops._number(data.get("wait"), 0, SignalDesk.WINDOW) and _war.ops._number(data.get("ward"), 0, RECOVERY)


func _report(ip: String, target: String, action: String) -> void:
	var sight: FieldVision = _war.ops.vision
	if sight.sees(CombatUnitAI.BASES[ip]) or sight.sees(CombatUnitAI.BASES[target]):
		_news = "%s > %s / %s" % [Commanders.name_of(ip), Commanders.name_of(target), action]
		_war.ops.alert("Signals / " + _news)


func _choose(ip: String) -> String:
	var rival: Dictionary = _war.rivals[ip]
	var best: String = ""
	var cost: float = INF
	for target: String in _war.rivals:
		if Commanders.peaceful(ip, target):
			continue
		if target == rival.priority:
			return target
		var distance: float = CombatUnitAI.BASES[ip].distance_to(CombatUnitAI.BASES[target])
		var score: float = distance + _war.rivals[target].raid_gap + _war.ops.diplomacy.trust(ip, target)
		if target == rival.last:
			score += KharosTerrain.EXTENT
		if score < cost:
			cost = score
			best = target
	return best


func advantage(ip: String, target: String) -> float:
	var tape: Dictionary = _war.rivals[ip].intel
	if tape.target != target or tape.wait <= 0.0 or Commanders.peaceful(ip, target):
		return 0.0
	return 40.0 + minf(tape.credits * 0.04, 100.0) - 22.0 * tape.guards


func tick(ip: String, delta: float) -> void:
	var rival: Dictionary = _war.rivals[ip]
	var tape: Dictionary = rival.intel
	if tape.target != "" and Commanders.peaceful(ip, tape.target):
		tape.target = ""
	if _war.won or _war.peace_left() > 0.0:
		return
	tape.wait = maxf(0.0, tape.wait - delta)
	if tape.wait > 0.0:
		return
	var raid: String = ""
	for bot: UnitBase in _war.ops.units:
		if bot.faction == ip and bot.state == "ATTACK" and bot.tactic == CombatUnitAI.RIVAL_RAID and bot.hostile():
			raid = bot.siege.get("ip", "")
			break
	var target: String = raid if raid else _choose(ip)
	if target not in _war.rivals or Commanders.peaceful(ip, target):
		tape.wait = 10.0
		return
	tape.target = target
	tape.wait = SignalDesk.WINDOW
	tape.spent = false
	tape.credits = _war.rivals[target].credits
	tape.guards = _war._guard_count(target)
	var exposed: bool = (GameState.world_seed + _war.turn + Commanders.index(ip) + Commanders.index(target)) % 4 == 0
	if exposed:
		_war.ops.diplomacy.aggression(ip, target)
	_report(ip, target, "Spy exposed" if exposed else "Garrison surveyed")
	if raid.is_empty() and rival.wave > SignalDesk.WINDOW:
		jam(ip, target, "industry")


func jam(ip: String, target: String, kind: String) -> void:
	if target not in _war.rivals or Commanders.peaceful(ip, target) or _war.won or _war.peace_left() > 0.0:
		return
	var tape: Dictionary = _war.rivals[ip].intel
	var victim: Dictionary = _war.rivals[target]
	if tape.spent or tape.target != target or tape.wait <= 0 or victim.intel.ward > 0 or victim.active != "":
		return
	if _war.ops.signals.blocks(target, "grid" if kind == "turret_disable" else "industry"):
		return
	tape.spent = true
	victim.intel.ward = RECOVERY
	victim.active = kind
	victim.effect_source = ip
	victim.effect = OUTAGE
	_war.ops.diplomacy.aggression(ip, target)
	_report(ip, target, "Guns offline 12s" if kind == "turret_disable" else "Industry halted 12s")
