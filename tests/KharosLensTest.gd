class_name KharosLensTest
extends "res://tests/BasinTest.gd"

const LEVELS: Array[float] = [17.0, 34.0, 52.0, 86.0, 144.0]
var mouse_error: float
var pinch_error: float
var ground_error: float
var orbit_error: float


func _ready() -> void:
	game.set_process(false)
	game.parser.set_process(false)
	AudioSynth.muted = true
	get_window().size = Vector2i(1440, 960)
	await get_tree().process_frame
	for key: int in SEEDS:
		for shelf: bool in [true, false]:
			_land(key, shelf)
			_survey()
			_plant()
			ops.paused = true
			if not _storm() or not _study():
				push_error("Camera failed %d %d" % [key, seam])
				get_tree().quit(1)
				return
			await get_tree().process_frame
	print("LENS ", [mouse_error, pinch_error, ground_error, orbit_error])
	if maxf(mouse_error, pinch_error) > 0.1 or maxf(ground_error, orbit_error) > 0.01:
		get_tree().quit(1)
		return
	print("Kharos camera passed / 40 mouse and pinch pairs, two seeds and lanes, 2880 orbit picks, pending orders, wheel, storm and sensor boundaries")
	get_tree().quit()


func _storm() -> bool:
	var events: PlanetEvents = ops.events
	events._remaining = PlanetEvents.DURATION[0] + 0.1
	events._apply_weather()
	if events._front.visible or " in " not in events.forecast() or events.travel_factor != 1.0:
		return false
	events.advance_weather(0.15)
	if not events._front.visible or " in " in events.forecast() or events.travel_factor >= 1.0:
		return false
	var age: float = events._front.clock
	OrbitUI.motion = false
	events.advance_weather(0.25)
	if events._front.clock != age:
		return false
	OrbitUI.motion = true
	events.advance_weather(0.25)
	return events._front.clock > age


func _touch(id: int, point: Vector2, down: bool) -> void:
	var event := InputEventScreenTouch.new()
	event.index = id
	event.position = point
	event.pressed = down
	game._input(event)


func _pinch(center: Vector2, reverse: bool) -> bool:
	var target: Vector2 = game.project(center)
	var offset := Vector2(57, 0)
	var shifted := center + Vector2(-14, 11)
	var spread := Vector2(116, 0).rotated(0.48)
	_touch(0, center - offset, true)
	_touch(1, center + offset, true)
	if not game._pinching:
		return false
	for index: int in [0, 1]:
		var drag := InputEventScreenDrag.new()
		drag.index = index
		drag.position = shifted + spread * (2 * index - 1)
		game._input(drag)
	_touch(int(reverse), shifted, false)
	_touch(int(not reverse), shifted, false)
	pinch_error = maxf(pinch_error, shifted.distance_to(game.screen(target)))
	ground_error = maxf(ground_error, game.project(shifted).distance_to(target))
	return not game._pinching and game._fingers.is_empty()


func _study() -> bool:
	ops.select_unit(worker)
	ops.squad.armed = "MOVE"
	var slot: int = worker.get_instance_id()
	var p: Vector2 = ops.vein(seam)
	var candidate: Vector2 = game._nearest(p)
	var start: Vector2 = worker.pos
	var route: PackedVector2Array = game.find_route(start, candidate, false)
	var cells: int = ops.vision.surveyed_cells()
	var center: Vector2 = game.hud.size * Vector2(0.62, 0.49)
	for reverse: bool in [false, true]:
		for distance: float in LEVELS:
			game.focus = p
			game.yaw = 0.37 + (PI if reverse else 0.0)
			game.zoom = distance
			game._camera(0.0)
			var target: Vector2 = game.project(center)
			var wheel := InputEventMouseButton.new()
			wheel.pressed = true
			wheel.position = center
			wheel.button_index = MOUSE_BUTTON_WHEEL_UP
			game._unhandled_input(wheel)
			game._camera(0.0)
			if game.zoom >= distance:
				return false
			mouse_error = maxf(mouse_error, center.distance_to(game.screen(target)))
			ground_error = maxf(ground_error, game.project(center).distance_to(target))
			game.zoom = distance
			game._camera(0.0)
			if not _pinch(center, reverse) or not ops.unit or ops.unit.get_instance_id() != slot or ops.squad.armed != "MOVE":
				return false
			game.zoom = distance
			for i: int in 72:
				game.yaw += TAU / 72
				game._camera(0.0)
				orbit_error = maxf(orbit_error, game.project(game.screen(p)).distance_to(p))
			if not ops.vision.sees(p) or ops.vision.surveyed_cells() != cells or route != game.find_route(start, candidate, false):
				return false
	game.wheel.show()
	var fixed: Vector2 = game.focus
	game.edge_pan = Vector2.RIGHT
	game._zoom(false, center)
	game._camera(0.1)
	game.wheel.hide()
	game.edge_pan = Vector2.ZERO
	if game.focus != fixed or game.zoom != LEVELS.back():
		return false
	ops.cancel()
	var tile: Vector2i = GridBuilder.HQ + Vector2i(-5, 1)
	var money: int = GameState.credits
	ops.blueprint("GeothermalTap")
	ops.place(tile, true)
	return ops.pinned and _pinch(center, false) and ops.pinned and ops.cursor == tile and GameState.credits == money
