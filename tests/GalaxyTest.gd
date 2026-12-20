class_name GalaxyTest
extends Node

@onready var game: RelayField = $TacticalWorld
@onready var ops: FieldOperations = game.ops
@onready var chart: GalaxyMap = game.galaxy
@onready var run: PlanetRun = GameState.planets


func _old_save() -> void:
	assert(GameState.write_local(PlanetRun.PROFILE, JSON.stringify({"worlds": 2, "xp": 280})))
	run.read_profile()
	assert(run.level == 2 and run.last == 1 and run.visited == 3 and run.suggested() == 2)
	assert(GameState.start_game("Kinetix Corp", 173, 192, 2, 1, true, 0, [], [], true, 0))
	var old: Array[Vector3] = KharosTerrain.VEINS.duplicate()
	assert(GameState.save_game().begins_with("Saved"))
	var copy: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(GameState.SAVE_PATH))
	var planet: Dictionary = copy.world.planet
	for key: String in ["biome", "legacy", "rank", "planned"]:
		planet.erase(key)
	planet.remaining = float(PlanetRun.capacity(2, 2))
	copy.world.field.events.erase("target")
	copy.checksum = JSON.stringify(copy.world).sha256_text()
	assert(GameState.write_local(GameState.SAVE_PATH, JSON.stringify(copy)))
	var outcome: String = GameState.load_game()
	assert(outcome.begins_with("Loaded"), outcome)
	assert(run.legacy and run.biome == 2 and run.rank == 1 and run.limit == 9300)
	assert(old == KharosTerrain.VEINS and ops.events.title() == "Broken Compass")
	assert(GameState.save_game().begins_with("Saved") and GameState.load_game().begins_with("Loaded"))
	assert(run.legacy and KharosTerrain.VEINS == old)
	var bad: Dictionary = run.snapshot()
	for id: Variant in [-1, 6, 1.5, "Ember"]:
		bad.biome = id
		assert(not run.valid(bad, 2))
	bad.biome = 2
	bad.rank = 8
	assert(not run.valid(bad, 2))
	bad.rank = 1
	bad.planned = Frontier.END
	assert(not run.valid(bad, 2))
	assert(not GameState.start_game("Kinetix Corp", 173, 144, 0, 1, true, 0, [], [], true, Frontier.END))
	assert(run.biome == 2 and run.legacy)


func _choose() -> void:
	game.open_setup()
	game.setup.seed_value = 173
	assert(game.setup.destination == 2)
	game.setup.motion_key.pressed.emit()
	assert(not OrbitUI.motion)
	game.setup.galaxy.pressed.emit()
	assert(not game.setup.is_processing() and chart.flight == 1.0)
	var scan: InputEventKey = InputEventKey.new()
	scan.keycode = KEY_S
	scan.pressed = true
	chart._input(scan)
	assert(not chart.scanner.button_pressed and not chart.globe.material.get_shader_parameter("scan"))
	chart._input(scan)
	assert(chart.scanner.button_pressed and chart.globe.material.get_shader_parameter("scan"))
	var wheel: InputEventMouseButton = InputEventMouseButton.new()
	wheel.button_index = MOUSE_BUTTON_WHEEL_UP
	wheel.pressed = true
	chart._gui_input(wheel)
	assert(chart.choice == 1 and chart.flight == 1.0)
	var drag: InputEventMouseMotion = InputEventMouseMotion.new()
	drag.relative = Vector2.RIGHT * 18
	drag.button_mask = MOUSE_BUTTON_MASK_LEFT
	chart.rotating = true
	chart._gui_input(drag)
	assert(chart.turn < 0 and chart.choice == 1)
	chart.keys[1].pressed.emit()
	chart.close_key.pressed.emit()
	assert(not chart.visible and game.setup.destination == 2 and game.setup.is_processing())
	game.setup.motion_key.pressed.emit()
	assert(OrbitUI.motion)
	game.setup.galaxy.pressed.emit()
	chart.keys[4].pressed.emit()
	chart.unlock_key.pressed.emit()
	assert(chart.research and chart.choice == 4)
	chart.survey_key.pressed.emit()
	chart.go.pressed.emit()
	assert(game.setup.destination == 4 and game.setup.visible)
	game.setup.start.pressed.emit()
	assert(run.biome == 4 and run.number == 3 and not run.legacy and run.rank == 2)
	assert(KharosTerrain.biome == 4 and ops.events.title() == PlanetEvents.quest_for(4))
	assert(run.limit == 7800 and run.ore_value == 5)
	var before: Dictionary = ops.events.snapshot()
	game.hud.world.open()
	game.hud.world.controls.tech.pressed.emit()
	game._process(0.25)
	assert(game.hud.world.research and before == ops.events.snapshot() and not game.parser.is_processing())
	game.hud.world.controls.field.pressed.emit()
	assert(game.parser.is_processing() and not game.hud.world.visible)
	game.open_galaxy()
	game._process(0.25)
	chart.keys[3].pressed.emit()
	chart.go.pressed.emit()
	assert(not chart.visible and run.biome == 4 and before == ops.events.snapshot())
	assert(run.planned == 3)
	assert(GameState.save_game().begins_with("Saved"))
	ops.advisor.set_autoplay(true)
	ops.advisor.set_priority("trade", 0)
	run.remaining = 0.0
	run.tick(ops, 60.0)
	assert(run.level == 3 and run.rank == 2 and run.last == 4 and run.visited == 19)
	var career: PlanetRun = PlanetRun.new()
	career.read_profile()
	assert(career.suggested() == 5 and career.visited == 19)
	game.hud.world.open()
	game.hud.world.controls.next.pressed.emit()
	assert(chart.visible and chart.choice == 3)
	chart.keys[2].pressed.emit()
	chart.go.pressed.emit()
	assert(run.number == 4 and run.rank == 3 and run.biome == 2 and not game.hud.world.visible)
	assert(ops.advisor.autoplay and ops.advisor.priorities.trade == 0)
	assert(is_equal_approx(ops.expedition.extraction(game.rover), 1.15 * 1.15))
	assert(GameState.load_game().begins_with("Loaded"))
	assert(run.rank == 2 and run.level == 3 and run.biome == 4 and KharosTerrain.biome == 4 and run.planned == 3)
	run.finish(ops, "Seams depleted")
	assert(run.award == 0 and run.visited == 19)


func _economy() -> void:
	for id: int in PlanetRun.WORLDS.size():
		run.xp = id * PlanetRun.RANK_STEP
		assert(GameState.start_game("Kinetix Corp", 173, 144, 2, 1, true, 0, [], [], true, id))
		assert(run.rank == id + 1 and run.limit == PlanetRun.RESERVES[id] * 3)
		assert(GameState.power_mw == (75 if id >= 4 else 50))
		assert(is_equal_approx(GameState.foundry_speed, 1.2 if id >= 5 else 1.0))
		assert(is_equal_approx(run.drill_rate(false), PlanetRun.YIELD_RATE[id] * 0.01))
		assert(is_equal_approx(run.drill_rate(true), run.drill_rate(false) * (1.15 if run.rank >= 3 else 1.0)))
		GameState.structures.SilicaRefinery = 1
		GameState.raw_silica = 20
		var funds: int = GameState.credits
		ops._industry(1.0)
		assert(GameState.credits - funds == 20 * PlanetRun.PRICE[id])
		var rival: Dictionary = ops.battle.rivals[NetworkSim.EAST]
		var balance: int = rival.credits
		ops.industry._deliver(NetworkSim.EAST, 20.0)
		assert(rival.credits - balance == 20 * PlanetRun.PRICE[id])
		ops.diplomacy.receive(NetworkSim.EAST, "", "silica")
		assert(run.delivered[Commanders.index(NetworkSim.EAST)] == 20)
		assert(rival.credits - balance == (20 + Diplomacy.CARGO) * PlanetRun.PRICE[id])
	assert(GameState.start_game("Kinetix Corp", 173, 192, 2, 1))
	assert(run.rank == 0 and GameState.power_mw == 50 and GameState.foundry_speed == 1.0)
	assert(run.ore_value == 3 and run.drill_rate(true) == 1.0)


func _ready() -> void:
	get_tree().quit(1)
	for path: String in [GameState.SAVE_PATH, PlanetRun.PROFILE]:
		if FileAccess.file_exists(path) or FileAccess.file_exists(path + ".tmp"):
			push_error("Use an empty test directory.")
			return
	AudioSynth.muted = true
	_old_save()
	_choose()
	_economy()
	print("Galaxy selection, legacy terrain, level rewards, six ore markets, travel and replay protection passed")
	get_tree().quit(0)
