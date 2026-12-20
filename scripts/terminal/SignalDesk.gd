class_name SignalDesk
extends RefCounted

const WINDOW: float = 90.0
const LINK: float = 4.0
const DURATION: float = 25.0
const MODES: Array[String] = ["orders", "grid", "industry"]
const TITLES: Dictionary = {"orders": "False muster", "grid": "Night shift", "industry": "Empty hoppers"}
const HINTS: Dictionary = {"orders": "Read the tape right to left.", "grid": "Swap every high and low beat.", "industry": "Move the first beat to the end."}
const RESULTS: Dictionary = {"orders": "Reinforcements and raids delayed", "grid": "Core and perimeter guns offline", "industry": "Construction and ore processing halted"}
const VERBS: Array[String] = ["ops", "shell", "target", "tune", "listen", "jam", "abort", "guard", "decoy", "repair", "watch", "authorize", "skip"]

var target: String = ""
var round_id: int = 0
var remaining: float = WINDOW
var tuned: int = 0
var action: String = ""
var countdown: float = 0.0
var used: bool = false
var effect: String = ""
var effect_ip: String = ""
var effect_left: float = 0.0
var report: String = ""
var heat: int = 0
var cache: int = -1
var pilot: SignalPilot
var _odds: int = 0
var _ops: FieldOperations


func _init(ops: FieldOperations) -> void:
	_ops = ops
	pilot = SignalPilot.new(ops)


func scenario() -> String:
	return MODES[(round_id + maxi(0, Commanders.index(target) - 1)) % MODES.size()]


func _roll(key: String) -> int:
	return ("%d/%d/%s/%s" % [GameState.world_seed, round_id, target, key]).hash()


func tape() -> String:
	return String.num_int64(1 + _roll("tape") % 62, 2).pad_zeros(6)


func answer() -> int:
	return 1 + _roll("band") % 3


func band(number: int) -> String:
	var source: String = tape()
	var result: String = ""
	match scenario():
		"orders":
			for i: int in 6:
				result += source[5 - i]
		"industry": result = source.substr(1) + source[0]
		"grid":
			for bit: String in source:
				result += "1" if bit == "0" else "0"
	if number != answer():
		var offset: int = (_roll("noise") + number * 2) % 6
		result[offset] = "1" if result[offset] == "0" else "0"
	return result


func name_tag() -> String:
	return "Relay" if target.is_empty() else Commanders.name_of(target)


func risk(verb: String) -> int:
	if target.is_empty():
		return 0
	var value: int = 38 if verb == "jam" else 16
	if Commanders.peaceful("", target):
		value += 22
	value += heat - 4 * maxi(0, _ops.game.parser.tier() - 1)
	if NetworkSim.current_ip == target:
		value -= 12
	return clampi(value, 3, 95)


func blocks(ip: String, kind: String) -> bool:
	return effect_left > 0.0 and effect_ip == ip and effect == kind


func jam_lock() -> String:
	if GameState.planets.protected:
		return "Settlement charter. Open conflict in World [7]."
	if target.is_empty():
		return "No rival equipment on this relay."
	if Commanders.peaceful("", target):
		return "Pact protects this commander from sabotage."
	if _ops.battle.peace_left() > 0.0:
		return "Sabotage opens in %ds." % ceili(_ops.battle.peace_left())
	return ""


func command(verb: String, arg: String = "") -> String:
	if verb in ["authorize", "skip"]:
		return pilot.decide(verb == "authorize")
	if verb in ["guard", "decoy", "repair", "watch"]:
		return _ops.defense.command(verb)
	if verb == "ops":
		return "%s / %s / %ds left. %s" % [name_tag(), TITLES[scenario()], ceili(remaining), HINTS[scenario()]]
	if verb == "shell":
		return "Command shell restored."
	if verb == "abort":
		if action.is_empty():
			return "No active transmission."
		pilot.defer()
		_cancel()
		return "Transmission stopped. Channel free."
	if not action.is_empty():
		return "Transmitting. Use abort to stop."
	if used:
		return "Tape spent. Next intercept in %ds." % ceili(remaining)
	if verb == "target":
		for ip: String in _ops.battle.rivals:
			if arg.to_lower() == Commanders.name_of(ip).to_lower() or arg == ip:
				pilot.defer()
				target = ip
				tuned = 0
				return command("ops")
		return "Pick a commander with the arrows."
	if verb == "tune":
		if arg not in ["1", "2", "3"]:
			return "Use tune 1, tune 2 or tune 3."
		pilot.defer()
		tuned = int(arg)
		return "Channel %d selected. A wrong beat exposes you." % tuned
	if verb not in ["listen", "jam"]:
		return "Choose listen or jam."
	if effect_left > 0.0:
		return "Previous effect still active for %ds." % ceili(effect_left)
	if verb == "jam" and not jam_lock().is_empty():
		return jam_lock()
	if tuned == 0:
		return "Match the tape first. Choose channel 1, 2 or 3."
	if remaining < LINK:
		return "Too late for this tape. Wait for the next one."
	action = verb
	countdown = LINK
	_odds = risk(verb)
	return "%s / %s / 4s. Use abort to stop." % [name_tag(), verb.to_upper()]


func _cancel() -> void:
	pilot.automatic = false
	pilot.approved = false
	action = ""
	countdown = 0.0
	_odds = 0


func stand_down(ip: String) -> void:
	pilot.stop(ip)
	if target == ip and action == "jam":
		_cancel()
		_ops.alert("Signals / Pact signed. Sabotage cancelled.")
	if effect_ip == ip and effect in MODES:
		_clear_effect()


func _clear_effect() -> void:
	effect = ""
	effect_ip = ""
	effect_left = 0.0


func _lead() -> String:
	var hunt: Expedition = _ops.expedition
	cache = hunt._nearest_free(CombatUnitAI.HOME)
	if cache < 0:
		return "No uncharted caches left."
	hunt.known.append(cache)
	return "%s marked on chart." % Expedition.KINDS[hunt.kinds[cache]]


func _listen() -> String:
	if target.is_empty():
		return _lead()
	var rival: Dictionary = _ops.battle.rivals[target]
	var troops: int = _ops.battle._guard_count(target) + int(rival.units)
	var aim: String = _ops.battle._objective(target)
	var opponent: String = "undecided" if aim.is_empty() else Commanders.name_of(aim)
	var wave: float = maxf(rival.wave, _ops.battle._opening)
	pilot.record(target, troops, rival.credits, wave, aim)
	var intel: String = "%d CR / %d ready / wave ~%ds / likely target %s" % [rival.credits, troops, ceili(wave), opponent]
	if GameState.planets.protected:
		intel = "%d CR / %d guards / %d delivered" % [rival.credits, troops, GameState.planets.delivered[Commanders.index(target)]]
	if _ops.battle.peace_left() > 0.0:
		return intel + "\n" + _lead()
	effect = "feed"
	_ops.battle.reveal(target)
	for ship: FreightConvoy in _ops.convoys.ships:
		if target in [ship.sender, ship.receiver]:
			return intel + "\nTracking %s / %s to %s / %d CR." % [ship.cargo, Commanders.name_of(ship.sender), Commanders.name_of(ship.receiver), ship.price]
	return intel + "\nLive core and patrol feed for 25s."


func _resolve() -> void:
	if action == "jam" and not jam_lock().is_empty():
		_cancel()
		return
	var matched: bool = tuned == answer()
	var caught: bool = not target.is_empty() and (not matched or _roll("exposure") % 100 < _odds)
	var result: String = "Wrong channel. Correct band was %d." % answer()
	cache = -1
	if matched:
		if action == "listen":
			result = _listen()
		else:
			effect = scenario()
			result = RESULTS[effect] + " for 25s."
		if not effect.is_empty():
			effect_ip = target
			effect_left = DURATION
	if caught:
		result += "\nEXPOSED / " + _ops.diplomacy.exposed_spy(target)
	report = "%s / %s" % [name_tag(), result]
	used = true
	if not target.is_empty():
		heat = mini(45, heat + (28 if caught else 16))
	_cancel()
	_ops.alert("Signals [6] / %s / %s" % [name_tag(), "Exposed" if caught else ("Intel received" if matched and effect not in MODES else result)])
	_ops.game.terminal._output(report, "warn" if caught else "ok")
	AudioSynth.play("danger" if caught else ("hack" if matched else "message"))


func tick(delta: float) -> void:
	if _ops.paused or delta <= 0.0:
		return
	pilot.tick(delta)
	if cache >= 0 and cache not in _ops.expedition.known:
		cache = -1
		report += "\nCache claimed."
	if not effect.is_empty():
		effect_left -= delta
		if effect_left <= 0.00001 or (effect != "feed" and Commanders.peaceful("", effect_ip)):
			_ops.alert("Signals / %s / %s ended" % [Commanders.name_of(effect_ip), effect])
			_clear_effect()
	if not action.is_empty():
		countdown -= delta
		if countdown <= 0.00001:
			_resolve()
	remaining -= delta
	if remaining <= 0.00001:
		remaining = WINDOW
		round_id += 1
		heat = maxi(0, heat - 10)
		tuned = 0
		used = false
		pilot.held = false
		pilot.suggestion.clear()
		if not _ops.game.terminal.visible and not _ops.battle.won and _ops.defense.warning <= 0:
			_ops.game._message("Signals [6] / New intercept / " + TITLES[scenario()])


func snapshot() -> Dictionary:
	return {"target": target, "round": round_id, "remaining": remaining, "tuned": tuned, "used": used,
		"action": action, "countdown": countdown, "odds": _odds, "heat": heat, "report": report,
		"effect": effect, "source": effect_ip, "duration": effect_left, "cache": cache, "pilot": pilot.snapshot()}


func valid(data: Variant) -> bool:
	if not data is Dictionary or data.is_empty():
		return data is Dictionary
	if data.size() != 14 + int(data.has("pilot")) or not data.get("used") is bool or not data.get("report") is String or data.report.length() > 512:
		return false
	if not data.get("target") is String or not data.get("source") is String:
		return false
	if data.target not in CombatUnitAI.BASES and not (data.target == "" and CombatUnitAI.BASES.is_empty()):
		return false
	for pair: Array in [["round", 2147483647], ["tuned", 3], ["odds", 95], ["heat", 45]]:
		if not GameState._is_count(data.get(pair[0])) or data[pair[0]] > pair[1]:
			return false
	if not _ops._number(data.get("cache"), -1, Expedition.COUNT - 1) or data.cache != int(data.cache):
		return false
	if not _ops._number(data.get("remaining"), 0, WINDOW) or not _ops._number(data.get("countdown"), 0, LINK):
		return false
	if data.get("action") not in ["", "listen", "jam"] or data.countdown > data.remaining + 0.00001:
		return false
	if not pilot.valid(data.get("pilot", {}), data.action, data.target, data.used):
		return false
	if data.action == "":
		if data.countdown != 0 or data.odds != 0:
			return false
	elif data.used or data.tuned == 0 or data.countdown == 0 or (data.action == "jam" and data.target == ""):
		return false
	if not _ops._number(data.get("duration"), 0, DURATION):
		return false
	if data.get("effect") == "":
		return data.duration == 0 and data.source == ""
	return data.get("effect") in ["orders", "grid", "industry", "feed"] and data.duration > 0 and data.source in CombatUnitAI.BASES


func reset(data: Dictionary) -> void:
	target = data.get("target", NetworkSim.EAST if not CombatUnitAI.BASES.is_empty() else "")
	round_id = int(data.get("round", 0))
	remaining = float(data.get("remaining", WINDOW))
	tuned = int(data.get("tuned", 0))
	used = data.get("used", false)
	action = data.get("action", "")
	countdown = float(data.get("countdown", 0))
	_odds = int(data.get("odds", 0))
	heat = int(data.get("heat", 0))
	report = data.get("report", "")
	effect = data.get("effect", "")
	effect_ip = data.get("source", "")
	effect_left = float(data.get("duration", 0))
	cache = int(data.get("cache", -1))
	pilot.reset(data.get("pilot", {}))
	if not data.has("pilot") and tuned > 0:
		pilot.defer()
