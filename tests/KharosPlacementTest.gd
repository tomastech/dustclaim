class_name KharosPlacementTest
extends Node

@onready var game: RelayField = $TacticalWorld
@onready var ops: FieldOperations = game.ops
@onready var grid: GridBuilder = ops.grid
@onready var bar: CommandBar = game.hud.bar
var starts: Array[Array] = []


func _photo(label: String) -> void:
	if "--capture" not in OS.get_cmdline_user_args():
		return
	game._camera(0)
	ops.renderer.sync(ops.units, game.camera, game.hud.size, 0)
	game.hud.queue_redraw()
	await RenderingServer.frame_post_draw
	assert(get_viewport().get_texture().get_image().save_png("user://" + label + ".png") == OK)


func _finger(index: int, point: Vector2, down: bool) -> void:
	var event := InputEventScreenTouch.new()
	event.index = index
	event.position = point
	event.pressed = down
	game._input(event)


func _rotate() -> void:
	var pivot := game.hud.size * 0.5
	var yaw := game.yaw
	for index: int in [0, 1]:
		_finger(index, pivot + Vector2(70 * (2 * index - 1), 0), true)
	for index: int in [0, 1]:
		var drag := InputEventScreenDrag.new()
		drag.index = index
		drag.position = pivot + Vector2(70 * (2 * index - 1), 0).rotated(0.7)
		game._input(drag)
	for index: int in [0, 1]:
		_finger(index, pivot, false)
	assert(absf(game.yaw - yaw) > 0.4 and not game._pinching)


func _pin(code: String, tile: Vector2i) -> CommandBar.Action:
	game._camera(0)
	var money: int = GameState.credits
	ops.blueprint(code)
	ops.place(tile, true)
	assert(ops.pinned and ops.ghost.visible and ops.cursor == tile and GameState.credits == money)
	bar._profile("Link")
	for key: CommandBar.Action in bar.keys:
		if key.visible and key.op == "place":
			return key
	assert(false)
	return null


func _commit(key: CommandBar.Action, code: String, tile: Vector2i) -> void:
	assert(not key.disabled and ops.reason(tile).is_empty())
	var count := starts.size()
	var money: int = GameState.credits
	var price := grid.cost(code)
	key.button_down.emit()
	key.pressed.emit()
	assert(GameState.credits == money - price and starts.size() == count + 1 and starts.back() == [code, tile, price])
	assert(ops.build.is_empty() and not ops.pinned)


func _ready() -> void:
	game.set_process(false)
	game.parser.set_process(false)
	AudioSynth.muted = true
	for stem: AudioStreamPlayer in AudioSynth._score:
		stem.stop()
	OrbitUI.motion = false
	assert(GameState.start_game("Kinetix Corp", 173, 192, 2, 1, true, 0, [], [], true, 0))
	grid.construction_started.connect(func(code: String, cell: Vector2i, price: int): starts.append([code, cell, price]))
	game.hud.touch = true
	game.hud.narrow_phone = get_window().size.x < 360
	game.follow = false
	ops.paused = true
	ops.vision.refresh()
	ops._contacts()
	var rear := GridBuilder.HQ + Vector2i(-4, 4)
	var front := GridBuilder.HQ + Vector2i(-1, 4)
	var tap := GridBuilder.HQ + Vector2i(-5, 0)
	game.focus = grid.center(rear)
	game.zoom = 34.0
	game.yaw = 0.37
	game._camera(0)
	var mask := game.terrain._history._pixels.duplicate()
	var key := _pin("SilicaRefinery", GridBuilder.HQ)
	assert(key.disabled)
	await _photo("Occupied")
	key = _pin("SilicaRefinery", front)
	assert(not key.disabled and grid.needs_pad("SilicaRefinery", front))
	key.button_down.emit()
	game.hud.toggle_chart()
	bar._profile("Link")
	assert(key.disabled)
	key.pressed.emit()
	assert(starts.is_empty() and ops.pinned and ops.cursor == front)
	game.hud.toggle_chart()
	bar._profile("Link")
	assert(not key.disabled)
	var deck := game.hud.deck
	game.hud.deck = Rect2(game.screen(grid.center(front)) - Vector2.ONE * 10, Vector2.ONE * 20)
	bar._profile("Link")
	assert(key.disabled)
	game.hud.deck = deck
	bar._profile("Link")
	assert(not key.disabled)
	await _photo("Forward")
	ops.cancel()
	key = _pin("GeothermalTap", tap)
	assert(not key.disabled and grid.power_after("GeothermalTap") == 200)
	await _photo("Power")
	key = _pin("Foundation", rear)
	await _photo("Grade")
	_rotate()
	assert(ops.cursor == rear and ops.pinned)
	await _photo("Turned")
	var move := bar.wheel_actions()[0]
	assert(bar.release_action(move))
	bar.cancel_action(move)
	assert(ops.pinned and ops.cursor == rear and ops.build == "Foundation")
	key = _pin("Foundation", rear)
	key.button_down.emit()
	GameState.credits = 179
	key.pressed.emit()
	assert(starts.is_empty() and ops.pinned and GameState.credits == 179)
	await _photo("Shortfall")
	GameState.credits = 2000
	ops.cancel()
	ops.history.tick(ops, 0.3)
	assert(ops.history.worksites.is_empty() and game.terrain._history._pixels == mask)
	key = _pin("Foundation", rear)
	_commit(key, "Foundation", rear)
	for tile: Vector2i in grid._tiles("Foundation", rear):
		assert(tile in grid.slabs)
	key = _pin("SilicaRefinery", rear)
	assert(not grid.needs_pad("SilicaRefinery", rear))
	var point := grid.center(rear)
	var lane := ops.approach(point)
	assert(lane.is_finite() and not lane.is_zero_approx())
	await _photo("Paved")
	var blockers: Array[UnitBase] = []
	for side: Vector2 in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
		blockers.append(ops.spawn("KestrelScout", point + side * 7))
	assert(ops.approach(point) == Vector2.ZERO and ops.reason(rear).is_empty())
	await _photo("Apron")
	for bot: UnitBase in blockers:
		bot.hide()
	assert(ops.approach(point) == lane)
	key.button_down.emit()
	var block := ops.spawn("KestrelScout", point)
	key.pressed.emit()
	assert(starts.size() == 1 and ops.pinned and GameState.credits == 1820)
	block.hide()
	key = _pin("SilicaRefinery", rear)
	var projected := grid.power_after("SilicaRefinery")
	_commit(key, "SilicaRefinery", rear)
	assert("SilicaRefinery" not in ops.opening.queue)
	var plant := grid.at(rear)
	for tile: Vector2i in grid._tiles("SilicaRefinery", rear):
		assert(grid.at(tile) == plant)
	grid.tick(20)
	ops.history.tick(ops, 0.3)
	assert(GameState.power_mw == projected and projected == 10)
	var crawler := ops.units.back() as UnitBase
	crawler.pos = game._nearest(point + Vector2.DOWN * 7)
	crawler.align()
	key = _pin("PulseTurret", tap)
	assert(grid.power_after("PulseTurret") == -5 and not key.disabled)
	await _photo("Low")
	ops.cancel()
	grid.damage(plant, 960)
	assert(grid.repair_cost(plant) == 180 and grid.repair(plant))
	assert(starts.size() == 2 and GameState.credits == 1040)
	var slope := GridBuilder.HQ
	var rise := 0.0
	for x: int in range(-9, 10):
		for z: int in range(-9, 10):
			var cell := GridBuilder.HQ + Vector2i(x, z)
			if ops.vision.sees(grid.center(cell)) and not grid.basalt(cell):
				var grade := grid.site_relief(cell, 3)
				if grade > rise:
					slope = cell
					rise = grade
	assert(rise > 0.01)
	game.focus = grid.center(slope)
	assert(_pin("GeothermalTap", slope).disabled)
	await _photo("Slope")
	assert(GameState.credits == 1040 and starts.size() == 2)
	game.focus = grid.center(tap)
	key = _pin("GeothermalTap", tap)
	_commit(key, "GeothermalTap", tap)
	grid.tick(10)
	assert(GameState.credits == 740 and GameState.power_mw == 160)
	assert(_pin("GeothermalTap", tap).disabled)
	ops.cancel()
	key = _pin("ConcreteSlab", front)
	_commit(key, "ConcreteSlab", front)
	assert(GameState.credits == 720 and starts.size() == 4 and front in grid.slabs)
	print("Kharos placement passed. Four starts, 1100 CR construction, 180 CR repair, 720 CR left. Rise ", rise)
	get_tree().quit(0)
