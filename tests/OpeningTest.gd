class_name OpeningTest
extends Node

@onready var game: RelayField = $TacticalWorld
@onready var ops: FieldOperations = game.ops
@onready var plan: OpeningPlan = ops.opening


func _new() -> void:
	game.parser.submit("new 1 173 classic confirm")


func _run(seconds: float) -> void:
	for step: int in range(roundi(seconds * 20.0)):
		game._process(0.05)


func _key(code: Key) -> void:
	var event: InputEventKey = InputEventKey.new()
	event.pressed = true
	event.keycode = code
	game._unhandled_input(event)


func _save() -> Dictionary:
	var data: Dictionary = JSON.parse_string(JSON.stringify(ops.snapshot()))
	assert(ops.valid(data))
	return data


func _layout() -> void:
	var grid: GridBuilder = ops.grid
	for biome: int in PlanetRun.WORLDS.size():
		assert(GameState.start_game("Kinetix Corp", 173, 144, 0, 1, true, 0, [], [], true, biome))
		GameState.credits = 20000
		ops.blueprint("Foundation")
		var hint: Vector2 = plan.suggest(ops.build, CombatUnitAI.HOME)
		assert(hint.is_finite() and ops.reason(grid.cell_at(hint)).is_empty())
		ops.cancel()
		var first: Vector2i = plan.next_cell()
		assert(first != OpeningPlan.NONE and grid.place("Foundation", first))
		assert(plan.suggest("SilicaRefinery", CombatUnitAI.HOME) == grid.center(first))
		var coverage: int = 0
		for code: String in ["SilicaRefinery", "GeothermalTap", "PulseTurret", "BotFoundry", "RadarArray", "PulseTurret", "GeothermalTap"]:
			var cell: Vector2i = plan._pad(code)
			assert(cell != OpeningPlan.NONE, "%d / %s" % [biome, code])
			if code == "PulseTurret":
				coverage = plan._unprotected().size()
			if code != "SilicaRefinery":
				assert(grid.place("Foundation", cell))
			assert(grid.place(code, cell))
			grid.tick(30.0)
			if code == "SilicaRefinery":
				ops.advisor.set_priority("defense", 3)
				assert(plan._needs_turret(grid.at(cell)))
				ops.advisor.set_priority("defense", 2)
			if code == "PulseTurret":
				assert(plan._unprotected().size() < coverage)
		for b: BuildingBase in grid.buildings:
			if b.code in ["SilicaRefinery", "BotFoundry"]:
				assert(plan._exits(b.world_pos) > 0)
				assert(not ops.dock_path(game.rover.pos, b.world_pos).is_empty() or game.rover.pos.distance_to(b.world_pos) <= 8.5)


func _ready() -> void:
	get_tree().quit(1)
	AudioSynth.muted = true
	_layout()
	_new()
	assert(plan.queue == OpeningPlan.ORDER and ops.advisor.enabled.defense and not ops.advisor.paused)
	_key(KEY_0)
	var delay: float = plan.link_delay
	_run(9.0)
	assert(ops.advisor.paused and not ops.paused and plan.link_delay == delay)
	assert(game.rover.state == "IDLE" and ops.grid.buildings.size() == 1)
	assert(ops.industry.sites[0].remaining < 20.0)
	game.hud._promote(2)
	assert(plan.queue[0] == "PulseTurret")
	game.hud._revise(true)
	assert(plan.queue.back() == "PulseTurret")
	game.hud._revise(false)
	assert("BotFoundry" not in plan.queue and plan.queue[0] == "SilicaRefinery")
	var data: Dictionary = _save()
	ops.reset(data)
	assert(ops.advisor.paused and plan.queue == ["SilicaRefinery", "GeothermalTap", "PulseTurret"])
	data.opening.queue.append("SilicaRefinery")
	assert(not ops.valid(data))
	data.opening.queue.pop_back()
	data.opening.delay = INF
	assert(not ops.valid(data))
	_key(KEY_0)
	_run(4.3)
	assert(game.rover.state == "LINK" and not game.route.is_empty())
	_key(KEY_0)
	data = _save()
	ops.reset(data)
	var start: Vector2 = game.rover.pos
	_run(3.0)
	assert(game.rover.pos == start and game.rover.state == "LINK" and ops.advisor.paused)
	_key(KEY_N)
	assert(game.rover.state == "SCOUT" and not game.route.is_empty() and game.destination == -1)
	_run(1.6)
	assert(game.rover.pos != start)
	_key(KEY_X)
	assert(game.rover.holding and game.route.is_empty())
	_key(KEY_0)
	_run(3.0)
	assert(game.rover.holding and ops.grid.buildings.size() == 2)
	var plant: BuildingBase = ops.grid.buildings[1]
	assert(plant.code == "SilicaRefinery" and not plant.unstable and GameState.credits == 1220)
	_key(KEY_0)
	_run(30.0)
	assert(plant.powered and ops.grid.buildings.size() == 2 and game.rover.holding)
	_key(KEY_0)
	_run(21.0)
	assert(GameState.structures.get("GeothermalTap") == 1 and ops.grid.buildings.size() == 4)
	_save()
	_new()
	_key(KEY_X)
	_run(4.5)
	assert(game.rover.holding and plan.link_delay == 0.0)
	_new()
	_run(12.0)
	assert(game.rover.state != "LINK" and game.rover.pos.distance_to(game.LOCATIONS[1]) <= 9.0)
	assert(game.parser.job.is_empty() and NetworkSim.current_ip == NetworkSim.home_ip)
	_run(39.0)
	assert(GameState.structures.get("SilicaRefinery") == 1 and GameState.structures.get("PulseTurret") == 1)
	assert(GameState.structures.get("GeothermalTap") == 1 and plan.queue == ["BotFoundry"])
	data = _save()
	data.erase("opening")
	data.advisor.enabled.defense = false
	ops.reset(data)
	assert(plan.queue.is_empty() and not ops.advisor.enabled.defense and plan.link_delay == 0.0)
	_new()
	ops.move_selected(Vector2(5, 8))
	_run(5.0)
	assert(plan.link_delay == 0.0 and game.rover.state != "LINK")
	_new()
	_key(KEY_P)
	game.signals_view()
	game.field_view()
	_run(5.0)
	assert(ops.paused and plan.link_delay == 4.0)
	game.hud.autoplay_key.pressed.emit()
	assert(ops.advisor.autoplay and not ops.paused)
	_run(7.0)
	assert(plan.link_delay == 0.0 and ops.grid.buildings.size() >= 2)
	_key(KEY_P)
	game.hud.resume_match.pressed.emit()
	assert(not ops.paused and ops.advisor.autoplay)
	print("Assisted opening, saved plans, pause, reordering, overrides, redeployment and legacy settings passed")
	get_tree().quit(0)
