class_name RouteTest
extends Node

@onready var game: RelayField = $Main
@onready var ops: FieldOperations = game.ops


func _key(code: Key) -> void:
	var event: InputEventKey = InputEventKey.new()
	event.keycode = code
	event.pressed = true
	game._unhandled_input(event)


func _run(seconds: int) -> void:
	for frame: int in seconds * 20:
		game._process(0.05)


func _ready() -> void:
	get_tree().quit(1)
	AudioSynth.muted = true
	ops.select_group([game.rover, ops.units[1]])
	_key(KEY_J)
	game._click(game.screen(Vector2(5, 1)), false)
	game._click(game.hud._map(Vector2(6, 14)), false)
	game._click(game.hud._map(Vector2(16, 10)), false)
	assert(ops.squad.draft.size() == 3)
	_key(KEY_ENTER)
	var other: UnitBase = ops.units[1]
	assert(game.rover.circuit.size() == 3 and other.circuit.size() == 3)
	for i: int in 3:
		assert(game.rover.circuit[i].distance_to(other.circuit[i]) >= 4)
	ops.select_unit(other)
	ops.hold()
	assert(other.circuit.is_empty() and other.holding)
	var turns: int = 0
	var last: int = game.rover.waypoint
	for frame: int in 440:
		game._process(0.05)
		if last != game.rover.waypoint:
			last = game.rover.waypoint
			turns += 1
	assert(turns >= 4)
	var saved: Dictionary = JSON.parse_string(JSON.stringify(ops.snapshot()))
	assert(ops.valid(saved))
	ops.reset(saved)
	assert(game.rover.state == "CIRCUIT" and game.rover.circuit.size() == 3)
	saved.units[0].circuit[0][1] = -191
	assert(not ops.valid(saved))
	game._click(game.hud._map(Vector2(4, 17)), true)
	assert(game.rover.state == "MOVE" and game.rover.circuit.is_empty())
	_key(KEY_J)
	game._click(game.hud._map(Vector2(14, 14)), false)
	_key(KEY_ESCAPE)
	assert(ops.squad.draft.is_empty() and game.rover.state == "MOVE")
	game.parser.submit("new 1 173 classic confirm")
	GameState.credits = 6000
	var west: Vector2i = Vector2i(22, 32)
	var south: Vector2i = Vector2i(27, 37)
	for cell: Vector2i in [west, south]:
		assert(ops.grid.place("Foundation", cell) and ops.grid.place("BotFoundry", cell))
	ops.grid.tick(60)
	var plant: BuildingBase = ops.grid.at(south)
	ops.select_building(plant)
	_key(KEY_L)
	_run(1)
	assert(ops.squad.armed == "RALLY")
	game._click(game.hud._map(Vector2(18, 30)), false)
	var goal: Vector2 = plant.rally
	assert(goal.is_finite() and not ops.grid.at(west).rally.is_finite())
	ops.train("VanguardRover")
	saved = JSON.parse_string(JSON.stringify(ops.snapshot()))
	assert(ops.valid(saved))
	ops.reset(saved)
	ops._industry(24)
	var recruit: UnitBase = ops.units.back()
	assert(recruit.state == "ASSEMBLE" and recruit.path[-1] == goal)
	assert(recruit.pos.distance_to(ops.grid.center(south)) < 9)
	saved = JSON.parse_string(JSON.stringify(ops.snapshot()))
	assert(ops.valid(saved))
	ops.reset(saved)
	recruit = ops.units.back()
	_run(15)
	assert(recruit.pos.distance_to(goal) < 1 and recruit.state == "IDLE")
	plant = ops.grid.at(south)
	ops.select_building(plant)
	game._click(game.hud._map(plant.world_pos), true)
	assert(not plant.rally.is_finite())
	print("Looping map patrols, formations, manual override and saved foundry rallies passed")
	get_tree().quit(0)
