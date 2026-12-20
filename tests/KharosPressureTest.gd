class_name KharosPressureTest
extends "res://tests/RaidLaneTest.gd"

const PROFILES: Dictionary = {
	"KestrelScout": {"name": "Kestrel", "halt": 4.0, "limit": 1, "intent": "Scout at seam / Move the load"},
	"VanguardRover": {"name": "Vanguard", "halt": 2.5, "limit": 2, "intent": "Crossing threatened / Send an escort"},
	"BastionTank": {"name": "Bastion", "halt": 1.0, "limit": 3, "intent": "Intake threatened / Intercept now"}
}

var profile: Dictionary
var goal: Vector2
var intake: BuildingBase
var initial_hp: float
var waiting: float
var elapsed: float
var warning: float
var commitment: float
var incoming: float
var outgoing: float
var withdrawal: float
var returned: float
var receipt: float
var known: bool
var paired: bool


func _ready() -> void:
	if "--play" in args:
		if FileAccess.file_exists(GameState.SAVE_PATH):
			push_error("Use an isolated practice profile.")
			get_tree().quit(1)
			return
		var code: String = "KestrelScout" if "--light" in args else "VanguardRover" if "--line" in args else "BastionTank"
		response = ""
		for action: String in ["Unload", "Escort", "Reinforce", "Raid"]:
			if "--" + action.to_lower() in args:
				response = action
				break
		_prepare(code, "--reverse" in args, "--damaged" in args)
		process_priority = 1
		ops.paused = true
		return
	set_process(false)
	game.set_process(false)
	game.parser.set_process(false)
	AudioSynth.muted = true
	for code: String in PROFILES:
		for reverse: bool in [false, true]:
			for speed: int in [1, 4]:
				for action: String in ["Hold", "Unload", "Escort", "Raid", "Reinforce", "Damaged"]:
					if action == "Damaged" and code != "BastionTank":
						continue
					response = action
					_prepare(code, reverse, action == "Damaged")
					ops.speed = speed
					if not _trace(reverse):
						get_tree().quit(1)
						return
					await get_tree().process_frame
	_prepare("VanguardRover", false, false)
	Commanders.mark_truce("", NetworkSim.EAST, true)
	_follow(0.0)
	Commanders.mark_truce("", NetworkSim.EAST, false)
	if abort != "peace" or warning >= 0.0 or incoming >= 0.0:
		get_tree().quit(1)
		return
	print("Kharos pressure passed / three threats, four counters, two bearings and speeds, refinery recovery and truce")
	get_tree().quit()


func _prepare(code: String, reverse: bool, damaged: bool) -> void:
	_stage(SEEDS[int("--alternate" in args)], false, false)
	profile = PROFILES[code]
	intake = ops.grid.at(pad)
	if damaged:
		ops.grid.damage(intake, intake.hp - 120)
	raider.stop()
	raider.configure(game, code, refuge, NetworkSim.EAST)
	raider.align()
	initial_hp = raider.hp
	goal = ops.vein(seam)
	if code == "BastionTank":
		goal = intake.world_pos
	elif code == "VanguardRover":
		goal = goal.lerp(intake.world_pos, 0.45)
	var launched: bool = raider.travel(goal, "ATTACK_MOVE")
	assert(launched)
	waiting = -1.0
	elapsed = 0.0
	warning = -1.0
	commitment = -1.0
	incoming = -1.0
	outgoing = -1.0
	withdrawal = -1.0
	returned = -1.0
	receipt = -1.0
	known = false
	paired = false
	if reverse:
		game.yaw += PI
		game._camera(0.0)
	game._message("Practice / Defend the crossing")


func _process(_delta: float) -> void:
	if not ops.paused:
		_follow(game.simulation_delta)


func _respond() -> void:
	match response:
		"Unload":
			ops.return_to_base(worker)
		"Escort", "Reinforce":
			var group: Array[UnitBase] = [game.rover]
			if response == "Reinforce":
				for bot: UnitBase in ops.units:
					if bot.faction.is_empty() and bot.code == "VanguardRover" and bot != game.rover:
						group.append(bot)
						break
			paired = group.size() > 1
			ops.select_group(group)
			ops.squad.focus_fire(game, raider)
		"Raid":
			ops.select_unit(game.rover)
			ops.attack_site(outpost)


func _leave(reason: String) -> void:
	abort = reason
	withdrawal = elapsed
	raider.stop()
	raider.patrol = -1
	raider.travel(refuge, "RETURN")
	if reason == "load":
		ops.alert("Crawler lost / Rebuild and send an escort")
	elif reason == "plant":
		ops.alert("Refinery lost / Rebuild on the slab to unload")
	elif ops.spotted(raider):
		ops.alert("East pulling back / Recover the load")
	if response in ["Escort", "Reinforce"]:
		ops.hold()
	if response in ["Escort", "Reinforce", "Raid"] and is_instance_valid(worker) and worker.hp > 0.0:
		ops.return_to_base(worker)


func _follow(step: float) -> void:
	elapsed += step
	if receipt < 0 and GameState.planets.delivered.size() > 0 and GameState.planets.delivered[0] > 0:
		receipt = elapsed
	if not is_instance_valid(raider) or raider not in ops.units or returned > 0:
		return
	if withdrawal >= 0:
		if raider.pos.distance_to(refuge) < 1.0:
			returned = elapsed
			raider.stop()
			raider.state = "HOLD"
			raider.holding = true
		return
	if incoming < 0 and (not is_instance_valid(worker) or worker.hp < 90 or game.rover.hp < game.rover.maximum or raider.cooldown > 0):
		incoming = elapsed
	if outgoing < 0 and raider.hp < initial_hp:
		outgoing = elapsed
	if Commanders.peaceful("", raider.faction):
		_leave("peace")
	elif not is_instance_valid(worker) or worker.hp <= 0.0:
		_leave("load")
	elif not is_instance_valid(intake) or intake.hp <= 0.0:
		_leave("plant")
	elif raider.code != "BastionTank" and worker.cargo == 0 and raider.pos.distance_to(worker.pos) <= ops.vision.sensor_range(raider):
		_leave("empty")
	elif outpost.hp <= 0.0:
		_leave("base")
	elif initial_hp - raider.hp >= profile.limit * 28:
		_leave("repelled")
	elif raider.code == "KestrelScout" and incoming > 0:
		_leave("probe")
	elif elapsed >= 24.0 or (commitment > 0 and raider.pos.distance_to(goal) < 3.0):
		_leave("limit")
	if withdrawal >= 0:
		return
	if warning < 0.0 and ops.spotted(raider):
		warning = elapsed
		ops.alert("%s / %s" % [profile.name, profile.intent])
		AudioSynth.play("danger")
	elif warning > 0 and not acted and ops.spotted(raider):
		acted = true
		_respond()
	if commitment > 0:
		return
	if waiting < 0 and raider.pos.distance_to(goal) <= 39.0:
		raider.stop()
		raider.state = "HOLD"
		waiting = profile.halt
	if waiting > 0:
		waiting -= step
		if waiting <= 0:
			known = ops.spotted(raider)
			commitment = elapsed
			if raider.code == "BastionTank":
				raider.travel(goal, "ATTACK")
				raider.tactic = "Disrupt production"
				raider.objective = goal
			else:
				raider.travel(goal, "ATTACK_MOVE")


func _trace(reverse: bool) -> bool:
	for frame: int in 2700:
		game._process(1.0 / 60)
		_follow(game.simulation_delta)
		if returned > 0 and (response in ["Hold", "Damaged"] or receipt > 0):
			break
	print("TRACE ", [
		profile.name, reverse, ops.speed, response, warning, commitment, known, incoming,
		outgoing, withdrawal, abort, returned, receipt, worker.hp, game.rover.hp,
		raider.hp, intake.hp, GameState.planets.delivered[0]
	])
	if not known or warning <= 0.0 or commitment <= warning or withdrawal < commitment or returned < withdrawal:
		return false
	if incoming >= 0 and incoming - warning < ops.speed:
		return false
	if response == "Damaged":
		return abort == "plant" and _recover()
	if response == "Hold":
		if raider.code == "KestrelScout":
			return abort == "probe" and worker.hp < 90 and worker.hp > 0
		if raider.code == "VanguardRover":
			return abort == "load" and worker.hp == 0
		return abort == "limit" and intake.hp < intake.max_hp and intake.hp > 0
	if receipt < warning or GameState.planets.delivered[0] != 100 or worker.hp <= 0:
		return false
	if response == "Raid":
		return abort == "base"
	if response == "Unload":
		return abort in ["empty", "limit"]
	return abort == "repelled" and outgoing > warning and paired == (response == "Reinforce")


func _recover() -> bool:
	if worker.cargo != 100.0 or not ops.grid.place("SilicaRefinery", pad):
		return false
	var rebuilding: BuildingBase = ops.grid.at(pad)
	var start: float = elapsed
	for frame: int in 2200:
		game._process(1.0 / 60)
		_follow(game.simulation_delta)
		if rebuilding.remaining <= 0.0 and worker.holding:
			ops.return_to_base(worker)
		if receipt > 0.0:
			print("RECOVERED ", ops.speed, " ", receipt - start, " ", GameState.planets.delivered)
			return GameState.planets.delivered[0] == 100
	return false
