class_name FieldWheelTest
extends Node

@onready var game: RelayField = $TacticalWorld
@onready var ops: FieldOperations = game.ops
@onready var dial: FieldWheel = game.wheel
var worker: UnitBase


func _key(code: Key, press := true, shift := false) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.pressed = press
	event.shift_pressed = shift
	get_viewport().push_input(event, true)


func _tap(p: Vector2, down: bool, index := 0, canceled := false) -> void:
	var event := InputEventScreenTouch.new()
	event.position = p
	event.index = index
	event.pressed = down
	event.canceled = canceled
	get_viewport().push_input(event, true)


func _mouse(p: Vector2, down: bool) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = down
	event.position = p
	get_viewport().push_input(event, true)


func _toggle() -> void:
	_key(KEY_QUOTELEFT)
	_key(KEY_QUOTELEFT, false)
	assert(game.wheel_focused and dial.visible)


func _sector(i: int) -> Vector2:
	if dial.list:
		return dial._cell(i).get_center() * dial.scale
	return (dial.center + Vector2.UP.rotated(i * dial.STEP) * dial.radius * 0.67) * dial.scale


func _check(speed: int) -> void:
	ops.paused = speed == 0
	ops.speed = maxi(1, speed)
	ops.select_unit(game.rover)
	ops.blueprint("SilicaRefinery")
	var tile := GridBuilder.HQ + Vector2i.LEFT * 5
	ops.pin_site(tile)
	game._process(0)
	var credits: int = GameState.credits
	_toggle()
	game._process(0.1)
	assert(is_equal_approx(game.simulation_delta, 0.0 if ops.paused else 0.02))
	_key(KEY_RIGHT)
	assert(dial.selected == 0)
	_key(KEY_ENTER)
	assert(not dial.visible and not game.wheel_focused and ops.squad.armed == "MOVE" and ops.build == "")
	_key(KEY_ESCAPE)
	assert(ops.build == "SilicaRefinery" and ops.squad.armed == "" and ops.pinned and ops.cursor == tile)
	_toggle()
	_key(KEY_ESCAPE)
	assert(ops.build == "SilicaRefinery" and GameState.credits == credits)
	_key(KEY_ASCIITILDE, true, true)
	_key(KEY_ASCIITILDE, false, true)
	assert(dial.list and dial.visible and dial.type_scale == 2.0)
	var point := _sector(1)
	_mouse(point, true)
	_mouse(point, false)
	assert(ops.squad.armed == "ATTACK" and game.drag_button == MOUSE_BUTTON_NONE)
	game.hud.bar._dispatch("ATTACK")
	assert(ops.build == "SilicaRefinery" and ops.pinned and ops.cursor == tile)
	game._process(0.0)
	var icon := dial.launcher.get_rect().get_center()
	assert(not dial.launcher.get_rect().has_point(game.hud.size * 0.5))
	_tap(icon, true)
	if speed == 4:
		dial.present(dial.actions, Rect2(0, 0, 750, 290), dial.center)
		assert(dial.list and dial.type_scale == 1.0)
	dial.started -= 320
	_tap(icon, false)
	assert(dial.list and dial.visible and dial.type_scale == 2.0)
	assert(dial._row() >= 48)
	_key(KEY_ESCAPE)
	assert(not dial.visible and ops.build == "SilicaRefinery")
	game._process(0.0)
	_tap(icon, true)
	_tap(icon, false)
	assert(game.wheel_focused)
	_tap(_sector(0), true)
	_tap(_sector(1), true, 1)
	_tap(icon, false, 1)
	_tap(point, false)
	assert(not dial.visible and not game.wheel_focused and dial.fingers.is_empty() and ops.build != "")
	_toggle()
	_key(KEY_P)
	assert(not game.wheel_focused and not dial.visible and ops.paused == (speed > 0))
	_key(KEY_P)
	assert(ops.speed == maxi(1, speed) and ops.paused == (speed == 0) and ops.advisor.paused)
	_toggle()
	_key(KEY_V)
	assert(ops.squad.armed == "MOVE" and not game.wheel_focused and not dial.visible)
	ops.cancel()
	assert(game.rover.path.is_empty() and GameState.credits == credits)
	print("Field wheel ", speed, " / restored preview, clock, list, camera ownership, second finger and shortcut")


func _sweep() -> void:
	ops.select_unit(game.rover)
	_key(KEY_QUOTELEFT)
	if not dial.list:
		for angle: float in [0.0, 24.0, 28.0, 0.0]:
			var motion := InputEventMouseMotion.new()
			motion.position = (dial.origin + Vector2.UP.rotated(deg_to_rad(angle)) * 220) * dial.scale
			get_viewport().push_input(motion, true)
			assert(dial.selected == (1 if angle == 28 else 0))
		_key(KEY_QUOTELEFT, false)
		assert(ops.squad.armed == "MOVE" and not game.wheel_focused)
	else:
		_key(KEY_ESCAPE)
	ops.cancel()
	_toggle()
	game._notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
	assert(not dial.visible)
	_toggle()
	game._resize()
	assert(not dial.visible)
	_toggle()
	ops.select_group([])
	game._process(0.0)
	assert(not dial.visible and not game.wheel_focused)


func _shot(label: String) -> void:
	if OS.get_environment("PLATES").is_empty():
		return
	for i: int in 3:
		await RenderingServer.frame_post_draw
	var pic := get_viewport().get_texture().get_image()
	assert(pic.save_png(OS.get_environment("PLATES").path_join(label + ".png")) == OK)


func _unload() -> void:
	ops.paused = true
	var cell := GridBuilder.HQ + Vector2i.DOWN * 5
	assert(ops.grid.place("Foundation", cell) and ops.grid.place("SilicaRefinery", cell))
	ops.grid.tick(60)
	worker = ops.units[-1]
	worker.cargo = 72.0
	ops.select_unit(worker)
	ops.hold()
	game.follow = false
	game.focus = worker.pos
	game._process(0)
	await _shot("Launcher")
	for stale: bool in [true, false]:
		game.notice_seconds = 0.0
		game._process(0)
		var icon := dial.launcher.get_rect().get_center()
		_tap(icon, true)
		_tap(icon, false)
		assert(game.wheel_focused and dial.actions[6].label == "Unload")
		dial._focus(6)
		await _shot("Choice")
		var point := _sector(6)
		_tap(point, true)
		_tap(point, false)
		assert(dial.confirming and dial.visible and not game.wheel_focused and worker.holding)
		await _shot("Decision")
		if stale:
			worker.cargo = 0.0
		var accept := dial._confirm_box().get_center() * dial.scale
		_tap(accept, true)
		_tap(accept, false)
		assert(not dial.visible and not game.wheel_focused)
		if stale:
			assert(worker.holding and worker.path.is_empty())
			worker.cargo = 72.0
		else:
			assert(worker.state == "RETURN_TO_REFINERY" and worker.cargo == 72.0)


func _ready() -> void:
	game.set_process(false)
	game.parser.set_process(false)
	AudioSynth.muted = true
	for stem: AudioStreamPlayer in AudioSynth._score:
		stem.stop()
	assert(GameState.start_game("Kinetix Corp", 173, 192, 2, 1, true, 0, [], [], true, 0))
	ops.advisor.set_paused(true)
	game.hud.folded = true
	await get_tree().process_frame
	await get_tree().process_frame
	for speed: int in [0, 1, 2, 4]:
		OrbitUI.motion = speed != 4
		_check(speed)
	_sweep()
	await _unload()
	print("Field wheel, keyboard, touch, list, interrupts, guarded unload and placement recovery passed")
	get_tree().quit()
