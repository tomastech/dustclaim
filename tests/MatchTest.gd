class_name MatchTest
extends Node

@onready var game: RelayField = $TacticalWorld
@onready var ops: FieldOperations = game.ops
@onready var menu: MatchSetup = game.setup


func _layout() -> Array:
	return [CombatUnitAI.HOME, CombatUnitAI.BASES.duplicate(), KharosTerrain.VEINS.duplicate(),
		ops.expedition.points.duplicate(), ops.expedition.kinds.duplicate(), game.terrain.height_at(32, -40)]


func _start(extent: int, bots: int, level: int, id: int) -> void:
	game.open_setup()
	var first: int = menu.seed_value
	menu.shuffle.pressed.emit()
	assert(menu.seed_value != first and menu.seed_value != GameState.world_seed)
	menu.buttons[id].pressed.emit()
	menu.settings[0][CampaignState.SIZES.find(extent)].pressed.emit()
	menu.settings[1][bots].pressed.emit()
	menu.settings[2][level].pressed.emit()
	menu.start.pressed.emit()
	assert(not menu.visible and game.hud.visible and GameState.generated)
	assert(GameState.syndicate == CommandParser.FACTIONS[id] and GameState.world_seed == menu.seed_value)
	assert(GameState.bot_count == bots and ops.battle.rivals.size() == bots and CombatUnitAI.BASES.size() == bots)
	assert(GameState.difficulty == level and GameState.map_size == extent and FieldVision.SIZE == extent)
	assert(ops.grid.center(GridBuilder.HQ) == CombatUnitAI.HOME and NetworkSim.coordinates(NetworkSim.home_ip) == GridBuilder.HQ)
	assert(game.navigation.region.size.x == 2 * extent - 3 and ops.vision.mask.get_width() == extent)
	var mesh: NavigationMesh = game.get_node("Navigation").navigation_mesh
	var stride: int = extent / 2 + 1
	var blocked: Dictionary = {}
	for strip: Rect2i in game._terrain_rows:
		for z: int in range(strip.position.y, strip.end.y):
			blocked[Vector2i(strip.position.x, z)] = true
	var cells: Dictionary = {}
	for i: int in mesh.get_polygon_count():
		var polygon: PackedInt32Array = mesh.get_polygon(i)
		var end: int = -1
		for vertex: int in polygon:
			if vertex >= (polygon[0] / stride + 1) * stride:
				end = vertex - stride
				break
		for index: int in range(polygon[0], end):
			assert(not cells.has(index))
			cells[index] = true
	for z: int in stride - 1:
		for x: int in stride - 1:
			var center: Vector2i = Vector2i(x, z) * 4 - Vector2i.ONE * (extent - 2)
			assert(cells.has(z * stride + x) != blocked.has(center))
	assert(ops.vision.sees(CombatUnitAI.HOME) and ops.expedition.teams.size() == bots + 1)
	assert(KharosTerrain.VEINS.size() == 35 and ops.expedition.points.size() == Expedition.COUNT)
	for ip: String in [NetworkSim.EAST, NetworkSim.WEST]:
		assert(NetworkSim.nodes.has(ip) == CombatUnitAI.BASES.has(ip))
		if ip in CombatUnitAI.BASES:
			var core: Vector2 = CombatUnitAI.BASES[ip]
			assert(core.distance_to(CombatUnitAI.HOME) > 130 and NetworkSim.coordinates(ip) == ops.grid.cell_at(core))
			assert(not ops.vision.sees(core) and not game.find_route(game.rover.pos, core, false).is_empty())
	for actor: Dictionary in NetworkSim.nodes.values():
		for address: String in actor.links:
			assert(NetworkSim.nodes.has(address))
	for point: Vector2 in ops.expedition.points:
		assert(maxf(absf(point.x), absf(point.y)) < extent and game._nearest(point) == point)
	assert(ops.battle.peace_left() == (0.0 if bots == 0 else CombatUnitAI.FRONT_TIMES[level]))
	assert(ops.valid(JSON.parse_string(JSON.stringify(ops.snapshot()))))


func _camera() -> void:
	var mouse: InputEventMouseMotion = InputEventMouseMotion.new()
	mouse.position = Vector2(1, game.hud.size.y / 2)
	var initial: Vector2 = game.focus
	game._input(mouse)
	game._camera(0.1)
	assert(game.focus.x < initial.x)
	var edge: Vector2 = game.focus
	game._notification(NOTIFICATION_WM_WINDOW_FOCUS_OUT)
	game._camera(0.1)
	assert(game.focus == edge)
	assert(game._edge_direction(game.hud.size / 2).is_zero_approx())
	assert(game._edge_direction(game.hud.size + Vector2(15, 20)).length() <= 1.00001)
	game.open_setup()
	var peace: float = ops.battle.peace_left()
	game._input(mouse)
	game._process(0.1)
	assert(game.focus == edge and ops.battle.peace_left() == peace)
	menu.back.pressed.emit()
	assert(not menu.visible and game.hud.visible)


func _finger(index: int, point: Vector2, down: bool) -> void:
	var event: InputEventScreenTouch = InputEventScreenTouch.new()
	event.index = index
	event.position = point
	event.pressed = down
	game._input(event)


func _gestures() -> void:
	ops.paused = true
	game.hud.arm("MOVE")
	var middle: Vector2 = game.hud.size * 0.5
	var half: Vector2 = Vector2.RIGHT * 65
	var initial: float = game.zoom
	for trial: int in 4:
		game.zoom = initial
		game._camera(0)
		var heading: float = game.yaw
		var point: Vector2 = game.project(middle)
		var mouse: InputEventMouseButton = InputEventMouseButton.new()
		mouse.device = -1
		mouse.button_index = MOUSE_BUTTON_LEFT
		mouse.pressed = true
		mouse.position = middle - half
		game._unhandled_input(mouse)
		assert(game.drag_button == MOUSE_BUTTON_LEFT)
		_finger(3, middle - half, true)
		_finger(8, middle + half, true)
		assert(game._pinching and game.drag_button == MOUSE_BUTTON_NONE)
		var midpoint: Vector2 = middle + Vector2(24, -23)
		for index: int in [3, 8]:
			var drag: InputEventScreenDrag = InputEventScreenDrag.new()
			drag.index = index
			drag.position = midpoint + half.rotated(0.55) * (-1.6 if index == 3 else 1.6)
			game._input(drag)
		assert(absf(game.zoom - initial / 1.6) < 0.001 and game.yaw > heading + 0.3)
		assert(game.screen(point).distance_to(midpoint) < 0.1)
		if trial == 2:
			game._resize()
		elif trial == 3:
			game._notification(NOTIFICATION_WM_WINDOW_FOCUS_OUT)
		mouse.pressed = false
		mouse.position = midpoint
		game._input(mouse)
		_finger(3 if trial == 0 else 8, midpoint, false)
		assert(game._pinching == (trial < 2))
		_finger(8 if trial == 0 else 3, midpoint, false)
		assert(not game._pinching and game._fingers.is_empty() and ops.paused)
		assert(ops.squad.armed == "MOVE" and ops.squad.members == [game.rover] and game.rover.path.is_empty())
	ops.cancel()
	ops.paused = false


func _ready() -> void:
	get_tree().quit(1)
	if FileAccess.file_exists(GameState.SAVE_PATH) or FileAccess.file_exists(GameState.SAVE_PATH + ".tmp"):
		push_error("Checkpoint exists. Use an empty test directory.")
		return
	AudioSynth.muted = true
	_start(240, 1, 0, 1)
	_camera()
	_gestures()
	for i: int in 85:
		game._process(0.1)
	var before: Array = _layout()
	var match_seed: int = GameState.world_seed
	assert(GameState.save_game().begins_with("Saved"))
	_start(144, 0, 1, 2)
	for i: int in 15:
		game._process(0.1)
	assert(before != _layout() and ops.battle.rivals.is_empty())
	game.open_setup(true)
	menu.load_key.pressed.emit()
	assert(not menu.visible and _layout() == before and GameState.world_seed == match_seed)
	assert(GameState.map_size == 240 and GameState.bot_count == 1 and GameState.difficulty == 0)
	assert(ops.valid(JSON.parse_string(JSON.stringify(ops.snapshot()))))
	_start(192, 2, 2, 0)
	game.parser.submit("new 1 173 confirm")
	var same: Array = _layout()
	game.parser.submit("new 1 174 confirm")
	var other: Array = _layout()
	for i: int in same.size():
		assert(same[i] != other[i])
	game.parser.submit("new 1 173 confirm")
	assert(same == _layout())
	# A malformed checkpoint must leave the running layout and network usable.
	var document: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(GameState.SAVE_PATH))
	document.world.network.nodes.clear()
	document.checksum = JSON.stringify(document.world).sha256_text()
	var bad: FileAccess = FileAccess.open(GameState.SAVE_PATH, FileAccess.WRITE)
	bad.store_string(JSON.stringify(document))
	bad.close()
	assert(not GameState.load_game().begins_with("Loaded"))
	assert(_layout() == same and GameState.map_size == 192 and NetworkSim.nodes.has(NetworkSim.WEST))
	assert(ops.valid(JSON.parse_string(JSON.stringify(ops.snapshot()))))
	assert(DirAccess.remove_absolute(GameState.SAVE_PATH) == OK)
	# A dock cut off by buildings must be usable immediately when a lane reopens.
	var origin: Vector2i = Vector2i(12, 0)
	game.navigation.fill_solid_region(Rect2i(-4, -4, 20, 9), false)
	game.navigation.fill_solid_region(Rect2i(-1, -1, 3, 3), true)
	game.navigation.set_point_solid(Vector2i.ZERO, false)
	assert(game._sealed_goal(origin, Vector2i.ZERO))
	assert(game.find_route(Vector2(origin), Vector2.ZERO, false).is_empty())
	game.navigation.set_point_solid(Vector2i.UP, false)
	assert(not game._sealed_goal(origin, Vector2i.ZERO))
	assert(not game.find_route(Vector2(origin), Vector2.ZERO, false).is_empty())
	print("Setup, generated layouts, active factions, difficulty, pinch anchor, twist, lift order, focus, resize, cross-size loading and rollback passed")
	get_tree().quit(0)
