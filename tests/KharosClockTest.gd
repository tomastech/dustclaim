class_name KharosClockTest
extends Node

@onready var game: RelayField = $TacticalWorld
@onready var ops: FieldOperations = game.ops
@onready var run: PlanetRun = GameState.planets
var exits: int = 0


func _start(destination: int = 0) -> void:
	assert(GameState.start_game("Kinetix Corp", 173, 192, 2, 1, true, 0, [], [], true, destination))
	ops.advisor.set_paused(true)


func _focus(speed: float) -> bool:
	_start()
	ops.speed = speed
	var start: float = ops.battle.clock
	var weather: float = ops.events._remaining
	var wind: float = game.terrain.exposure
	game.rover.cooldown = 2.0
	game.parser.trace_left = 3.0
	assert(game.begin_wheel_focus() and not game.begin_wheel_focus())
	var consumed: float = 0.0
	for frame: int in 300:
		game._process(1.0 / 60.0)
		game.parser._process(1.0 / 60.0)
		consumed += game.simulation_delta
	assert(game.wheel_focused and ops.speed == speed and ops.advisor.paused)
	assert(is_equal_approx(consumed, 1.0) and is_equal_approx(ops.battle.clock - start, 1.0))
	assert(is_equal_approx(game.rover.cooldown, 1.0) and is_equal_approx(weather - ops.events._remaining, 1.0))
	assert(is_equal_approx(game.terrain.exposure - wind, 1.0))
	assert(is_equal_approx(game.parser.trace_left, 2.0))
	game._process(1.5)
	assert(is_equal_approx(game.simulation_delta, 0.05))
	ops.paused = true
	game._process(0.1)
	assert(not game.wheel_focused and game.simulation_delta == 0.0)
	assert(game.begin_wheel_focus())
	for frame: int in 50:
		game._process(0.1)
		game.parser._process(0.1)
	assert(is_equal_approx(game.parser.trace_left, 2.0))
	game.parser.trace_left = 0.0
	assert(game.wheel_focused and game.simulation_delta == 0.0)
	assert(is_equal_approx(ops.battle.clock - start, 1.05))
	game.end_wheel_focus()
	assert(ops.paused and ops.speed == speed)
	ops.paused = false
	game._process(0.01)
	assert(is_equal_approx(game.simulation_delta, speed * 0.01))
	assert(is_equal_approx(ops.battle.clock - start, 1.05 + speed * 0.01))
	print("Clock ", speed, "x / 300 frames ", consumed, " / long frame 0.05 / pause 0 / first release ", game.simulation_delta)
	return true


func _edges() -> bool:
	_start()
	var before: int = exits
	assert(game.begin_wheel_focus())
	game._notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
	game.end_wheel_focus()
	assert(exits == before + 1 and game.begin_wheel_focus())
	game._resize()
	assert(not game.wheel_focused and game.begin_wheel_focus())
	game.terminal_view()
	assert(not game.wheel_focused and not game.begin_wheel_focus())
	game.field_view()
	assert(game.begin_wheel_focus())
	ops.menu = "build"
	game._process(0.01)
	assert(not game.wheel_focused and not game.begin_wheel_focus())
	ops.menu = ""
	assert(game.begin_wheel_focus())
	ops.battle.relay.connected = true
	game._process(0.01)
	assert(not game.wheel_focused and not game.begin_wheel_focus())
	ops.battle.relay.connected = false
	assert(game.begin_wheel_focus())
	assert(GameState.save_game().begins_with("Saved"))
	assert(GameState.load_game().begins_with("Loaded"))
	assert(not game.wheel_focused and game.simulation_delta == 0.0)
	assert(game.begin_wheel_focus())
	game.open_setup()
	assert(not game.wheel_focused and not game.begin_wheel_focus())
	game._close_setup()
	_start(1)
	assert(not game.begin_wheel_focus())
	_start(Frontier.FIRST)
	assert(not game.begin_wheel_focus())
	return true


func _terminal_reset() -> bool:
	_start()
	game.terminal_view()
	var terminal := game.terminal
	var lines := terminal.log_view
	NetworkSim.known.append(game.ips[3])
	var planner: RivalSiting = ops.industry._siting
	var saved: Dictionary = ops.industry.snapshot()
	var access: Dictionary = planner._access.duplicate()
	var main: Dictionary = planner._main.duplicate(true)
	var frontier: Dictionary = planner._frontier.duplicate()
	var remote: Dictionary = planner._remote.duplicate(true)
	assert(saved.sites.size() == 2 and access.size() > 2)
	planner._epoch -= 1
	assert(ops.industry.valid(saved) and planner._epoch != KharosTerrain.epoch)
	var invalid: Dictionary = saved.duplicate(true)
	invalid.sites[0].x += 0.5
	assert(not ops.industry.valid(invalid))
	invalid.sites[0].x = "invalid"
	assert(not ops.industry.valid(invalid) and planner._access == access)
	planner.refresh()
	game.parser.submit("save")
	assert("Saved locally" in lines.get_parsed_text() and game.sites.has(3))
	game.parser.submit("new 1 951060807")
	assert(GameState.world_seed == 173 and game.sites.has(3))
	game.parser.submit("new 1 951060807 confirm")
	assert(GameState.world_seed == 951060807 and not game.sites.has(3))
	assert(lines.get_parsed_text().count("New link established") == 1)
	var original: String = FileAccess.get_file_as_string(GameState.SAVE_PATH)
	var bad: Dictionary = JSON.parse_string(original)
	bad.world.field.industry.sites[0].x += 0.5
	bad.checksum = JSON.stringify(bad.world).sha256_text()
	assert(GameState.write_local(GameState.SAVE_PATH, JSON.stringify(bad)))
	game.parser.submit("load")
	assert("Current world retained" in lines.get_parsed_text())
	assert(GameState.world_seed == 951060807 and not game.sites.has(3))
	assert(GameState.write_local(GameState.SAVE_PATH, original))
	for same_seed: bool in [false, true]:
		assert((GameState.world_seed == 173) == same_seed)
		game.parser.submit("load")
		assert(GameState.world_seed == 173 and game.sites.has(3))
		assert(planner._epoch == KharosTerrain.epoch and planner._access == access)
		assert(planner._main == main and planner._frontier == frontier and planner._remote == remote)
		assert(lines.get_parsed_text().count("Loaded world 173") == 1)
		assert(not game._launching and not ops.rebuilding and not game.hud.visible)
		assert(terminal.visible and terminal.entry.has_focus())
		assert(game._navigation_epoch == KharosTerrain.epoch)
		for i: int in [1, 2, 3]:
			assert(game.sites[i].position == game.ground(RelayField.LOCATIONS[i]))
		game.parser.submit("status")
		assert("Seed 173" in lines.get_parsed_text())
	assert(GameState.write_local(GameState.SAVE_PATH, "{}"))
	game.parser.submit("load")
	assert("Invalid save file" in lines.get_parsed_text() and game.sites.has(3))
	game.field_view()
	game.action()
	assert(game.destination == 1 and not game.route.is_empty())
	return true


func _cutoff(due: float, speed: float) -> bool:
	_start()
	ops.speed = speed
	ops.opening.reset({}, false)
	var cell: Vector2i = GridBuilder.HQ + Vector2i(-4, 4)
	assert(ops.grid.place("Foundation", cell) and ops.grid.place("SilicaRefinery", cell))
	ops.grid.tick(30)
	var hauler: UnitBase = ops.units.back()
	assert(hauler.code == "CrawlerHarvester")
	hauler.stop()
	hauler.cargo = 100
	hauler.mine = 0
	hauler.state = "UNLOADING"
	hauler.timer = due
	run.remaining = 0.0
	ops.patches.fill(0.0)
	run.grace = 0.023
	assert(game.begin_wheel_focus())
	var start: float = ops.battle.clock
	game._process(0.2)
	assert(run.result == "Seams depleted" and not game.wheel_focused)
	assert(is_equal_approx(game.simulation_delta, 0.023) and is_equal_approx(ops.battle.clock - start, 0.023))
	assert(run.delivered[0] == (100 if due <= 0.023 else 0))
	assert(not game.begin_wheel_focus())
	var credited: int = run.delivered[0]
	game._process(0.05)
	assert(run.delivered[0] == credited)
	return true


func _ready() -> void:
	get_tree().quit(1)
	if FileAccess.file_exists(GameState.SAVE_PATH) or FileAccess.file_exists(PlanetRun.PROFILE):
		return
	AudioSynth.muted = true
	game.set_process(false)
	game.wheel_focus_ended.connect(func() -> void: exits += 1)
	for speed: float in [1.0, 2.0, 4.0]:
		assert(_focus(speed))
	assert(_edges())
	assert(_terminal_reset())
	for speed: float in [1.0, 2.0, 4.0]:
		for due: float in [0.022, 0.023, 0.024]:
			assert(_cutoff(due, speed))
	print("Kharos focus, zero pause, exit, reset, local scope and 9 cutoff deliveries passed")
	get_tree().quit(0)
