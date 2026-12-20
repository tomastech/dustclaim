class_name FieldWheel
extends CommandWheel

const HOTKEY := &"field_wheel"
const NONE := -4
const KEYBOARD := -3
const MOUSE := -2
const MARGIN := deg_to_rad(5.0)

var game: RelayField
var launcher := BaseButton.new()
var held := NONE
var origin := Vector2.ZERO
var started := 0
var swept := false
var _resolved := false
var previous: Control
var target: Dictionary
var fingers: Dictionary


func attach(field: RelayField) -> void:
	game = field
	if not InputMap.has_action(HOTKEY):
		InputMap.add_action(HOTKEY)
		var key := InputEventKey.new()
		key.keycode = KEY_QUOTELEFT
		InputMap.action_add_event(HOTKEY, key)
		var shifted := InputEventKey.new()
		shifted.keycode = KEY_ASCIITILDE
		InputMap.action_add_event(HOTKEY, shifted)
	launcher.name = "FieldOrders"
	launcher.hide()
	launcher.tooltip_text = "Orders  ·  Tap `    /    Hold the dial or Shift + ` for large text"
	launcher.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	launcher.focus_mode = Control.FOCUS_CLICK
	if "accessibility_name" in launcher:
		launcher.set("accessibility_name", "Open field orders. Hold for the large-text list.")
	launcher.draw.connect(_launcher)
	launcher.mouse_entered.connect(launcher.queue_redraw)
	launcher.mouse_exited.connect(launcher.queue_redraw)
	launcher.pressed.connect(func() -> void: open_at(launcher.get_rect().get_center(), NONE))
	game.hud.add_child(launcher)
	game.hud.add_child(self)
	chosen.connect(_choose)
	dismissed.connect(game.end_wheel_focus)
	game.wheel_focus_ended.connect(close)


func _launcher() -> void:
	var p := launcher.size * 0.5
	var r := p.x - 2
	var ink := FOCUS if launcher.is_hovered() else BRASS
	launcher.draw_circle(p, r, NIGHT, true, -1, true)
	for i: int in 8:
		var a := i * STEP
		launcher.draw_arc(p, r - 2, a - 0.31, a + 0.31, 8, ink, 2.0, true)
		var v := Vector2.from_angle(a)
		launcher.draw_line(p + v * (r * 0.48), p + v * (r * 0.70), READY if i == 6 else ink, 2.0, true)
	launcher.draw_circle(p, r * 0.25, ink, false, 1.5, true)


func refresh() -> void:
	if not target.is_empty() and game.ops.squad.armed != target.op:
		target = {}
	if visible and (not game._wheel_allowed() or game._opened_paused != game.ops.paused):
		game.end_wheel_focus()
	if visible and actions[0].actors != game.ops.squad.actor_ids():
		game._message("Selection changed. Choose again.")
		game.end_wheel_focus()
	launcher.visible = not visible and game._wheel_allowed()
	if launcher.visible:
		var box := game.hud.wheel_rect()
		launcher.position = box.position
		launcher.size = box.size


func open_at(point: Vector2, device: int, as_list := false) -> bool:
	if game.drag_button != MOUSE_BUTTON_NONE or not game._fingers.is_empty() or not game.begin_wheel_focus():
		return false
	previous = get_viewport().gui_get_focus_owner()
	held = device
	started = Time.get_ticks_msec()
	swept = false
	launcher.hide()
	var hud := game.hud
	scale = Vector2.ONE * hud.wheel_scale
	size = hud.size / scale
	origin = point / scale
	var safe := Rect2(Vector2.ZERO, size)
	# Reserve a late alert too. The dial must not move under a held finger.
	var top := ((94.0 if hud.compact else 80.0) + hud.alert_height() + 5.0) / scale.y
	safe.position.y = minf(top, maxf(0, size.y - 248))
	safe.size.y -= safe.position.y
	var anchor := origin
	if size.x < 520:
		var high := game.selected and game.screen(game.ops.squad.center()).y > hud.size.y * 0.50
		anchor.y = 0 if high else size.y - game.hud.deck.size.y / scale.y - 174
	elif device != KEYBOARD:
		anchor = Vector2(size.x * 0.78, size.y * 0.51)
	elif game.selected:
		var victim := game.screen(game.ops.squad.center()) / scale
		if victim.distance_to(anchor) < 188 and size.x > 845:
			anchor.x += 220 if victim.x < size.x * 0.5 else -220
	present(hud.bar.wheel_actions(), safe, anchor, 2.0 if as_list else 1.0, as_list)
	AudioSynth.play("open")
	return true


func _focus(i: int) -> void:
	if i >= 0 and i != selected:
		AudioSynth.play("focus")
	super._focus(i)


func _activate(i: int) -> void:
	if i >= 0 and not actions[i].enabled:
		super._focus(i)
		AudioSynth.play("disabled")
		return
	super._activate(i)


func close() -> void:
	held = NONE
	if visible:
		if not _resolved:
			AudioSynth.play("cancel")
		_resolved = false
		hide()
		confirming = false
		actions = []
		if is_instance_valid(previous) and previous.is_visible_in_tree() and previous.focus_mode != Control.FOCUS_NONE:
			previous.grab_focus()
		previous = null


func _choose(index: int) -> void:
	_resolved = true
	var request := actions[index]
	var bar := game.hud.bar
	if confirming:
		bar.confirm_action(request)
		game.end_wheel_focus()
		return
	if not bar.release_action(request):
		game.end_wheel_focus()
		return
	if request.intent == "target":
		target = request
	var choices := actions
	var prior := previous
	game.end_wheel_focus()
	if request.intent == "confirm":
		actions = choices
		previous = prior
		confirm(index)
		show()
		grab_focus()


func _aim(point: Vector2) -> void:
	var offset := point / scale - origin
	if offset.length() < radius * DEAD:
		_focus(-1)
		return
	swept = true
	var angle := offset.angle() + PI * 0.5
	if selected == -1 or absf(angle_difference(selected * STEP, angle)) > STEP * 0.5 + MARGIN:
		_focus(posmod(roundi(angle / STEP), 8))


func _release() -> void:
	var source := held
	held = NONE
	if swept:
		if selected >= 0 and not actions[selected].enabled:
			_resolved = true
			AudioSynth.play("disabled")
			game._message(actions[selected].reason)
			game.end_wheel_focus()
		else:
			_activate(selected)
	elif Time.get_ticks_msec() - started >= 300:
		if source == KEYBOARD and not list:
			game.end_wheel_focus()
		elif source != KEYBOARD and type_scale < 2.0:
			present(actions, area, center, 2.0, true)


func cancel_target() -> bool:
	if target.is_empty() or game.ops.squad.armed != target.op:
		return false
	game.hud.bar.cancel_action(target)
	AudioSynth.play("cancel")
	target = {}
	return true


func _key(event: InputEventKey) -> bool:
	if not event.ctrl_pressed and not event.meta_pressed and not event.alt_pressed and event.is_action(HOTKEY):
		if event.echo:
			return visible
		if event.pressed:
			if not visible:
				return open_at(get_viewport().get_mouse_position(), KEYBOARD, event.shift_pressed)
			game.end_wheel_focus()
		elif held == KEYBOARD:
			_release()
		return true
	if not event.pressed:
		return false
	if visible:
		if event.keycode in [KEY_ESCAPE, KEY_ENTER, KEY_KP_ENTER, KEY_SPACE, KEY_UP, KEY_DOWN, KEY_LEFT, KEY_RIGHT]:
			held = NONE
			_gui_input(event)
			return true
		if event.keycode not in [KEY_SHIFT, KEY_ALT, KEY_CTRL, KEY_META]:
			game.end_wheel_focus()
	elif event.keycode == KEY_ESCAPE and game.ops.menu.is_empty() and not game.hud.world.visible:
		return cancel_target()
	return false


func capture(event: InputEvent) -> bool:
	if event is InputEventKey:
		return _key(event)
	if event is InputEventScreenTouch:
		if not visible and fingers.is_empty() and (not event.pressed or not _launch(event.position, event.index)):
			return false
		if event.pressed:
			fingers[event.index] = true
		else:
			fingers.erase(event.index)
		if fingers.size() > 1 or event.canceled:
			game.end_wheel_focus()
		elif not event.pressed and visible:
			_lift(event.position, event.index)
		return true
	if event is InputEventScreenDrag:
		if fingers.has(event.index):
			if visible:
				_motion(event.position)
			return true
		return false
	if not event is InputEventMouse:
		return false
	if event.device < 0:
		return visible or not fingers.is_empty()
	if event is InputEventMouseButton:
		if not visible:
			return event.pressed and event.button_index == MOUSE_BUTTON_LEFT and _launch(event.position, MOUSE)
		if event.canceled or event.button_index == MOUSE_BUTTON_RIGHT:
			game.end_wheel_focus()
		elif not event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			_lift(event.position, MOUSE)
		return true
	elif event is InputEventMouseMotion and visible:
		_motion(event.position)
	return visible


func _launch(point: Vector2, device: int) -> bool:
	return launcher.is_visible_in_tree() and launcher.get_rect().has_point(point) and open_at(point, device)


func _motion(point: Vector2) -> void:
	if not confirming:
		if held != NONE and not list:
			_aim(point)
		else:
			_focus(hit(point / scale))


func _lift(point: Vector2, device: int) -> void:
	if held == device:
		if not list:
			_aim(point)
		_release()
	elif confirming:
		_activate(selected if _confirm_box().has_point(point / scale) else -1)
	else:
		_activate(hit(point / scale))
