class_name CommandWheelTest
extends Node

@onready var game: RelayField = $TacticalWorld
@onready var ops: FieldOperations = game.ops
@onready var bar: CommandBar = game.hud.bar
var wheel := CommandWheel.new()
var result := -2
var screen := Rect2()
var worker: UnitBase
var plant: BuildingBase


func _key(code: Key) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.pressed = true
	wheel._gui_input(event)


func _tap(point: Vector2) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.position = point
	wheel._gui_input(event)


func _test() -> bool:
	for safe: Rect2 in [Rect2(0, 0, 1440, 960), Rect2(0, 47, 320, 719), Rect2(47, 0, 750, 369), Rect2(0, 0, 450, 760)]:
		for scale_factor: float in [1.0, 2.0]:
			wheel.present(bar.wheel_actions(), safe, safe.end, scale_factor)
			assert(safe.grow(0.5).encloses(wheel.area))
			assert(wheel.list == (scale_factor == 2.0))
			var width := minf(wheel._row(), wheel.area.size.x * 0.5) if wheel.list else wheel.radius * (1 - wheel.DEAD)
			assert(width >= 48)
			for i: int in 8:
				var p := wheel._cell(i).get_center() if wheel.list else wheel.center + Vector2.UP.rotated(i * wheel.STEP) * wheel.radius * 0.685
				for j: int in 24:
					assert(wheel.hit(p + Vector2.RIGHT.rotated(j * TAU / 24) * 24) == i)
				_key(KEY_RIGHT)
				assert(wheel.selected == i)
			print("Layout ", safe.size, " type ", scale_factor, " reach ", 0 if wheel.list else wheel.radius * 0.685, " minimum depth ", width)
			_key(KEY_ENTER)
			assert(result == 7)
			_key(KEY_ESCAPE)
			assert(result == -1)
			_tap(wheel.center if not wheel.list else wheel.area.position + Vector2(30, 20))
			assert(result == -1)
			_tap(wheel._cell(6).get_center() if wheel.list else wheel.center - Vector2.RIGHT * 100)
			assert(result == 6)
			wheel.confirm(6)
			result = -2
			_tap(wheel._confirm_box().get_center())
			assert(result == 6 and wheel.confirming)
			wheel.invalidate("Unit lost")
			result = -2
			_key(KEY_ENTER)
			assert(result == -2 and not wheel.confirming)
	return true


func _shot(label: String) -> void:
	await RenderingServer.frame_post_draw
	assert(get_viewport().get_texture().get_image().save_png("user://" + label + ".png") == OK)


func _samples() -> void:
	var panel := screen.grow(-8)
	if screen.size.x > screen.size.y and screen.size.y <= 450:
		panel = Rect2(47, 0, screen.size.x - 94, screen.size.y - 21)
	elif screen.size.x < screen.size.y:
		panel = Rect2(0, 47, screen.size.x, screen.size.y - 81)
	var anchor := screen.size * (Vector2(0.78, 0.47) if screen.size.x > screen.size.y else Vector2(0.63, 0.32))
	ops.select_unit(worker)
	wheel.present(bar.wheel_actions(), panel, anchor)
	wheel._focus(6)
	await _shot("Loaded")
	wheel.confirm(6)
	await _shot("Confirm")
	wheel.present(bar.wheel_actions(), panel, anchor, 2.0)
	wheel._focus(6)
	await _shot("List")
	ops.select_group([worker, game.rover])
	wheel.present(bar.wheel_actions(), panel, anchor)
	wheel._focus(6)
	await _shot("Mixed")
	ops.defense.kind = "foundry"
	ops.defense.outage = 3.0
	ops.select_building(plant)
	wheel.present(bar.wheel_actions(), panel, anchor)
	wheel._focus(5)
	await _shot("Offline")
	ops.defense.outage = 0.0
	ops.select_group([])
	wheel.present(bar.wheel_actions(), panel, anchor)
	wheel._focus(7)
	await _shot("Empty")
	ops.select_unit(worker)
	wheel.present(bar.wheel_actions(), panel, anchor)
	wheel._focus(6)
	ops.destroy(worker, "")
	wheel.invalidate("Unit lost")
	await _shot("Lost")
	print("Samples ", OS.get_user_data_dir())


func _ready() -> void:
	AudioSynth.muted = true
	for stem: AudioStreamPlayer in AudioSynth._score:
		stem.stop()
	assert(GameState.start_game("Kinetix Corp", 173, 192, 2, 1, true, 0, [], [], true, 0))
	ops.paused = true
	ops.advisor.set_paused(true)
	game.hud.folded = true
	var cell := GridBuilder.HQ + Vector2i.LEFT * 5
	assert(ops.grid.place("Foundation", cell) and ops.grid.place("BotFoundry", cell))
	plant = ops.grid.at(cell)
	cell = GridBuilder.HQ + Vector2i.DOWN * 5
	assert(ops.grid.place("Foundation", cell) and ops.grid.place("SilicaRefinery", cell))
	ops.grid.tick(60)
	worker = ops.units[-1]
	worker.cargo = 72.0
	ops.select_unit(worker)
	var layer := CanvasLayer.new()
	layer.layer = 20
	add_child(layer)
	layer.add_child(wheel)
	wheel.chosen.connect(func(i: int): result = i)
	wheel.dismissed.connect(func(): result = -1)
	screen = Rect2(Vector2.ZERO, Vector2(get_window().size))
	wheel.size = screen.size
	wheel.scale = get_viewport().get_visible_rect().size / screen.size
	if not _test():
		get_tree().quit(1)
		return
	if "--capture" in OS.get_cmdline_user_args():
		OrbitUI.motion = not "--still" in OS.get_cmdline_user_args()
		await _samples()
		await get_tree().create_timer(0.3).timeout
	print("Ring, list, keyboard, touch-sized targets, cancellation and lost selection passed")
	get_tree().quit(0)
