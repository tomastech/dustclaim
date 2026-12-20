class_name KharosRecoveryTest
extends "res://tests/KharosPressureTest.gd"

@onready var hud: FieldHUD = game.hud
@onready var bar: CommandBar = hud.bar


func _ready() -> void:
	set_process(false)
	game.set_process(false)
	game.parser.set_process(false)
	AudioSynth.muted = true
	for stem: AudioStreamPlayer in AudioSynth._score:
		stem.stop()
	OrbitUI.motion = false
	assert(_commands())
	for mode: String in ["Rescue", "Escort", "Hauler", "Plant", "Early", "Dry"]:
		for speed: int in [1, 4]:
			GameState.planets.xp = 0
			assert(_lane(mode, speed))
			await get_tree().process_frame
	print("Kharos recovery passed. Live Locate, repair, escort, load, rebuild and final defence at both speeds.")
	get_tree().quit(0)


func _away() -> void:
	game.focus = home + Vector2(-60, -43)
	game.zoom = 21
	game._camera(0.0)
	ops.select_unit(game.rover)
	ops.menu = "build"


func _commands() -> bool:
	_prepare("VanguardRover", false, false)
	_away()
	var source := Vector2(-72, 81)
	assert(not ops.vision.sees(source))
	ops.battle._hit(worker, 10.0, NetworkSim.EAST, source)
	var card := hud.reports[0]
	var pick := bar._choice("locate")
	var first := worker.pos
	assert(ops.return_to_base(worker))
	for frame: int in 60:
		game._process(1.0 / 60.0)
	card.refresh()
	assert(first.distance_to(worker.pos) > 1.0 and card.point == worker.pos)
	assert(bar.release_action(pick) and game.focus == worker.pos and ops.menu == "build")
	assert(ops.unit == game.rover and not ops.vision.sees(source))
	_away()
	ops.battle._damage_home(NetworkSim.EAST, intake, 960)
	assert(ops.recovery_hint(hud.reports[0]) == "Fix · 180 CR")
	var stale := bar._choice("locate")
	hud.damage_key.button_down.emit()
	var previous := game.focus
	hud.age_reports(9)
	ops.battle._damage_home(NetworkSim.EAST, intake, 1)
	hud.damage_key.pressed.emit()
	assert(previous == game.focus and hud.reports.size() == 1)
	assert(not bar.release_action(stale) and ops.menu == "build" and ops.unit == game.rover)
	ops.select_building(intake)
	var cost := ops.grid.repair_cost(intake)
	var money := GameState.credits
	GameState.credits = cost - 10
	assert(bar._choice("work").reason == "Need 10 CR" and ops.recovery_hint(hud.reports[0]) == "Fix · need 10 more CR")
	GameState.credits = money
	var fix := bar._choice("work")
	assert(bar.release_action(fix) and bar.confirm_action(fix) and not bar.confirm_action(fix))
	assert(GameState.credits == money - cost and intake.hp == intake.max_hp)
	hud.age_reports(0.1)
	assert(hud.reports[0].health == 100)
	ops.grid.damage(intake, intake.max_hp)
	ops.select_unit(worker)
	ops.hold()
	var unload := bar._choice("work")
	assert(unload.reason == "No refinery" and not bar.release_action(unload) and worker.holding)
	hud.age_reports(9)
	worker.hp = worker.maximum
	worker.cargo = 0.0
	var drone := ops.spawn("SkyCraneDrone", game.rover.pos)
	ops.select_unit(drone)
	ops.hold()
	ops.battle._hit(game.rover, 400, NetworkSim.EAST, source)
	assert(ops.recovery_hint(hud.reports[0]) == "SkyCrane · Rescue")
	var lift := bar._choice("work")
	assert(drone.holding and bar.release_action(lift) and bar.confirm_action(lift))
	ops.battle.airlift(drone, 0.1)
	assert(drone.passenger == game.rover and ops.recovery_hint(hud.reports[0]) == "Airlift in progress")
	return true


func _unload() -> bool:
	ops.select_unit(worker)
	var choice := bar._choice("work")
	return choice.op == "unload" and bar.release_action(choice) and bar.confirm_action(choice) and not worker.holding


func _lane(mode: String, speed: int) -> bool:
	var final := mode in ["Early", "Dry"]
	var heavy := final or mode == "Plant"
	response = ""
	_prepare("BastionTank" if heavy else "VanguardRover", false, heavy)
	ops.speed = speed
	var run := GameState.planets
	if mode in ["Rescue", "Escort"]:
		worker.hp = 500
	if mode == "Escort":
		game.rover.stop()
		game.rover.pos = game._nearest(worker.pos + Vector2(-3, 5))
		game.rover.hp = 19
		game.rover.align()
		ops.select_unit(game.rover)
		ops.hold()
	if final:
		# A last load can still change the order when the defence begins.
		run.deliver("", 3975)
		run.deliver(NetworkSim.EAST, 4025)
		run.remaining = 0
		run.grace = 20.0
	_away()
	var first := -1.0
	var rebuilt := -1.0
	var saved := false
	var hint := ""
	var first_load := -1.0
	for frame: int in 3000:
		game._process(1.0 / 60.0)
		_follow(game.simulation_delta)
		if first_load < 0 and run.delivered[0] > (3975 if final else 0):
			first_load = elapsed
		if mode == "Early" and warning > 0 and not saved:
			assert(_unload())
			saved = true
		if first < 0 and not hud.reports.is_empty():
			first = elapsed
			var report := hud.reports[0]
			hint = ops.recovery_hint(report)
			if mode in ["Rescue", "Escort"]:
				assert(ops.menu == "build" and worker.holding)
				if mode == "Rescue":
					assert(report.victim == worker and hint == "Unload · 100 ore")
				else:
					assert(report.commander and report.health == 0 and hint.begins_with("Reserve"))
				hud.locate_damage()
				assert(ops.menu == "build" and ops.speed == speed and worker.holding)
				assert(_unload())
			if mode == "Dry":
				assert(report.health == 0 and hint.begins_with("20 s build"))
		if mode == "Hauler" and abort == "load" and rebuilt < 0:
			var loss := hud.reports[0]
			assert(loss.health == 0 and loss.cargo == 100 and ops.recovery_hint(loss).contains("600 CR"))
			ops.blueprint("SilicaRefinery")
			var rear := GridBuilder.HQ + Vector2i(-4, 4)
			assert(ops.reason(rear).is_empty())
			ops.place(rear)
			assert(GameState.credits == 620 and ops.structure.remaining == 20.0)
			rebuilt = elapsed
		if mode == "Plant" and returned > 0 and rebuilt < 0:
			assert(abort == "plant" and pad in ops.grid.slabs)
			ops.blueprint("SilicaRefinery")
			assert(ops.reason(pad).is_empty())
			ops.place(pad)
			assert(GameState.credits == 620 and ops.structure.remaining == 20.0)
			rebuilt = elapsed
		if mode == "Hauler" and rebuilt > 0 and elapsed - rebuilt >= 20.1:
			var replacement := ops.units.back() as UnitBase
			assert(replacement.code == "CrawlerHarvester" and replacement.hp == replacement.maximum)
			break
		if mode == "Plant" and rebuilt > 0 and not saved and ops.closest_plant(worker.pos):
			assert(_unload())
			saved = true
		if final and run.result:
			break
		if not final and receipt > 0 and (mode != "Escort" or ops.respawn == 0.0):
			break
	print("RECOVERY ", [mode, speed, warning, first, hint, abort, returned, rebuilt, first_load, run.delivered[0], GameState.credits, elapsed])
	if final:
		return run.result == "Seams depleted" and ((run.placement() == 1 and run.shares[0] == 4075) if saved else (run.placement() == 2 and run.shares[0] == 3975))
	if mode == "Hauler":
		return abort == "load" and run.delivered[0] == 0
	if mode == "Escort":
		assert(game.rover.hp == game.rover.maximum and game.rover.visible)
	if mode == "Plant":
		assert(rebuilt > 0 and receipt - rebuilt > 20.0)
	return first > warning and receipt > first and worker.hp > 0 and run.delivered[0] == 100
