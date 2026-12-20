class_name RaidLaneTest
extends "res://tests/BasinTest.gd"

var raider: UnitBase
var refuge: Vector2
var outpost: Dictionary
var warned: bool
var abort: String
var response: String
var acted: bool


func _ready() -> void:
	if "--play" in args:
		if FileAccess.file_exists(GameState.SAVE_PATH):
			push_error("Use an isolated practice profile.")
			get_tree().quit(1)
			return
		for action: String in ["Unload", "Intercept", "Raid", "Late"]:
			if "--" + action.to_lower() in args:
				response = action
				break
		_stage(SEEDS[int("--alternate" in args)], "--shelf" in args, "--storm" in args)
		process_priority = 1
		ops.paused = true
		return
	set_process(false)
	game.set_process(false)
	game.parser.set_process(false)
	AudioSynth.muted = true
	for key: int in SEEDS:
		for shelf: bool in [true, false]:
			for storm: bool in [false, true]:
				for speed: int in [1, 4]:
					for action: String in ["Hold", "Unload", "Intercept", "Raid", "Late"]:
						response = action
						_stage(key, shelf, storm)
						ops.speed = speed
						if not _walk():
							get_tree().quit(1)
							return
						await get_tree().process_frame
	_stage(173, true, false)
	Commanders.mark_truce("", NetworkSim.EAST, true)
	_watch()
	Commanders.mark_truce("", NetworkSim.EAST, false)
	if abort != "truce" or warned or worker.hp != 90:
		get_tree().quit(1)
		return
	print("Raid lane passed / 80 approaches, ledgers, retreats and a ceasefire")
	get_tree().quit()


func _stage(key: int, shelf: bool, storm: bool) -> void:
	_land(key, shelf)
	_plant()
	GameState.planets.open_conflict = true
	if storm:
		ops.events._remaining = 26.0
		ops.events._apply_weather()
	var plant: Vector2 = home + (Vector2(-4, -30) if shelf else Vector2(24, 22))
	outpost = ops.industry._build(NetworkSim.EAST,"SilicaRefinery", 0.0, plant, seam, {"hp":168.0})
	ops._refresh()
	worker.pos = game._nearest(ops.vein(seam) + ops.vein(seam).direction_to(worker.pos) * 4.0)
	worker.align()
	worker.cargo = ops.extract_ore(seam, 100.0)
	worker.hp = 90.0
	ops.select_unit(worker)
	ops.hold()
	game.rover.pos = game._nearest(home + (Vector2(-11, -15) if shelf else Vector2(12, -5)))
	game.rover.align()
	GameState.rover = game.rover.pos
	ops.spawn("KestrelScout", game._nearest(home + (Vector2(5, -44) if shelf else Vector2(21, 32))))
	refuge = game._nearest(home + (Vector2(-16, -78) if shelf else Vector2(-6, 63)))
	raider = ops.spawn("BastionTank", refuge, NetworkSim.EAST)
	raider.hp = 340.0
	raider.heading = PI if shelf else 0.0
	raider.align()
	warned = false
	acted = false
	abort = ""
	ops.vision.refresh()
	ops._contacts()
	assert(not ops.spotted(raider) and ops.vision.sees(plant))
	var launched: bool = raider.travel(worker.pos,"ATTACK")
	assert(launched)
	game.focus = worker.pos + (Vector2(1, -14) if shelf else Vector2(-4, 13))
	game.zoom = 56
	game.yaw = 0.72 if shelf else 0.34
	game._camera(0)
	game._message("Practice / Protect the loaded crawler or strike East's refinery")


func _process(_delta: float) -> void:
	if not ops.paused:
		_watch()


func _watch() -> void:
	if not is_instance_valid(raider) or not abort.is_empty() or raider.hp <= 0.0 or raider not in ops.units:
		return
	if Commanders.peaceful("", raider.faction):
		abort = "truce"
	elif not is_instance_valid(worker) or worker.hp <= 0.0:
		abort = "loss"
	elif worker.cargo == 0.0:
		abort = "delivered"
	elif outpost.hp <= 0.0:
		abort = "base"
	elif raider.hp <= 260.0:
		abort = "repelled"
	if not abort.is_empty():
		raider.travel(refuge, "RETURN")
		if abort == "loss":
			ops.alert("Crawler lost before unloading / Move the load at first sight")
		elif ops.spotted(raider):
			ops.alert("East Bastion withdrawing")
		if response == "Intercept":
			ops.hold()
		if not response.is_empty() and is_instance_valid(worker) and worker.hp > 0 and worker.cargo > 0:
			ops.return_to_base(worker)
	elif not warned and ops.spotted(raider):
		warned = true
		ops.alert("East Bastion / Crawler threatened")
		AudioSynth.play("danger")
	elif warned and not acted:
		match response:
			"Late":
				if worker.hp == 90:
					return
				ops.return_to_base(worker)
			"Unload":
				ops.return_to_base(worker)
			"Intercept":
				ops.select_unit(game.rover)
				ops.squad.focus_fire(game, raider)
			"Raid":
				ops.select_unit(game.rover)
				ops.attack_site(outpost)
		acted = true


func _walk() -> bool:
	var weather: String = ops.events.forecast()
	var reveal: int = -1
	var hit: int = -1
	var strike: int = -1
	var breakoff: int = -1
	var receipt: int = -1
	var returned: int = -1
	var shots: int = -1
	var enter: int = -1
	var site_hit: int = -1
	for frame: int in range(1, 2701):
		game._process(1.0 / 60)
		_watch()
		if warned and reveal < 0:
			reveal = frame
		if worker.hp < 90 and hit < 0:
			hit = frame
		if outpost.hp < 168 and site_hit < 0:
			site_hit = frame
		if game.rover.hp < game.rover.maximum and strike < 0:
			strike = frame
		if raider.hp < 340 and shots < 0:
			shots = frame
		if raider.pos.distance_to(worker.pos) <= 21 and enter < 0:
			enter = frame
		if GameState.planets.delivered[0] > 0 and receipt < 0:
			receipt = frame
		if breakoff < 0 and abort != "":
			breakoff = frame
		if breakoff > 0 and raider.pos.distance_to(refuge) < 1.0 and returned < 0:
			returned = frame
		if returned > 0 and (worker.hp <= 0 or receipt > 0 and GameState.raw_silica == 0):
			break
	print("RUN ", [
		GameState.world_seed, seam, weather, ops.speed, response, reveal, enter, hit,
		strike, shots, site_hit, breakoff, abort, receipt, returned, worker.hp,
		game.rover.hp, raider.hp, outpost.hp, GameState.planets.delivered,
		GameState.credits, GameState.raw_silica
	])

	if reveal <= 0 or breakoff <= reveal or returned < breakoff or GameState.raw_silica != 0:
		return false
	if response in ["Hold", "Late"]:
		return abort == "loss" and hit > reveal and worker.hp <= 0 and receipt < 0 and GameState.planets.delivered[0] == 0 and GameState.credits == 1220
	if receipt < reveal or worker.hp != 90 or GameState.planets.delivered[0] != 100 or GameState.credits != 1520:
		return false
	match response:
		"Unload":
			return abort == "delivered" and receipt == breakoff
		"Intercept":
			return abort == "repelled" and shots > reveal and strike > reveal
		"Raid":
			return abort == "base" and site_hit > reveal and outpost.hp <= 0
	return false
