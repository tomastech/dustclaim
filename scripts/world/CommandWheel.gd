class_name CommandWheel
extends Control

signal chosen(index: int)
signal dismissed

const NIGHT := Color("101c21")
const BASE := Color("213239")
const BRASS := Color("cdab72")
const FOCUS := Color("ffd388")
const BONE := Color("f7f1dc")
const READY := Color("8ce1c9")
const MUTED := Color("b0bfc2")
const STEP := TAU / 8.0
const DEAD := 0.39

var actions: Array[Dictionary]
var center: Vector2
var radius: float
var list: bool
var area: Rect2
var selected := -1
var type_scale := 1.0
var confirming := false


func _ready() -> void:
	focus_mode = Control.FOCUS_ALL
	hide()


func present(entries: Array[Dictionary], safe: Rect2, anchor: Vector2, text_scale := 1.0, as_list := false) -> void:
	assert(entries.size() == 8)
	actions = entries
	selected = -1
	confirming = false
	type_scale = clampf(text_scale, 1.0, 2.0)
	radius = minf(196 if safe.size.x >= 900 else 158, minf(safe.size.x, safe.size.y) * 0.5 - 8)
	list = as_list or radius < 146 or type_scale > 1.08
	var extent := Vector2.ONE * (radius + 6.0)
	if list:
		extent = Vector2(minf(safe.size.x * 0.5, 245.0), minf(safe.size.y * 0.5, 146 + 38 * (type_scale - 1)))
	center = anchor.clamp(safe.position + extent, safe.end - extent).round()
	area = Rect2(center - extent, extent * 2)
	show()
	grab_focus()
	_focus(-1)


func confirm(index: int) -> void:
	assert(actions[index].enabled and actions[index].intent == "confirm")
	confirming = true
	_focus(index)


func invalidate(reason: String) -> void:
	confirming = false
	for entry: Dictionary in actions:
		entry.enabled = false
		entry.reason = reason
	_focus(selected)


func _row() -> float:
	return area.size.y / 5.0


func _cell(i: int) -> Rect2:
	var span := Vector2(area.size.x * 0.5, _row())
	return Rect2(area.position + Vector2(span.x * (i % 2), span.y * (1 + floori(i / 2.0))), span)


func hit(point: Vector2) -> int:
	if not area.has_point(point):
		return -1
	if list:
		for i: int in 8:
			if _cell(i).has_point(point):
				return i
		return -1
	var offset := point - center
	if offset.length() < radius * DEAD or offset.length() > radius:
		return -1
	return posmod(roundi((offset.angle() + PI * 0.5) / STEP), 8)


func _focus(i: int) -> void:
	selected = i
	var title := "Cancel"
	if i >= 0:
		var action := actions[i]
		title = action.label + ". " + (action.detail if action.enabled else action.reason)
	if "accessibility_name" in self:
		set("accessibility_name", ("Confirm " if confirming else "") + title)
	queue_redraw()


func _activate(i: int) -> void:
	if i < 0:
		dismissed.emit()
	else:
		_focus(i)
		if actions[i].enabled:
			chosen.emit(i)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed:
		match event.keycode:
			KEY_ESCAPE: dismissed.emit()
			KEY_ENTER, KEY_KP_ENTER, KEY_SPACE:
				if not event.echo:
					_activate(selected)
			KEY_LEFT, KEY_UP, KEY_RIGHT, KEY_DOWN:
				if not confirming:
					var next: bool = event.keycode in [KEY_RIGHT, KEY_DOWN]
					_focus(posmod(selected + (1 if next else -1), 8) if selected >= 0 else (0 if next else 7))
			_: return
		accept_event()
	elif event is InputEventMouseMotion and not confirming:
		var i := hit(event.position)
		if i != selected:
			_focus(i)
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and not event.pressed:
		if confirming:
			_activate(selected if _confirm_box().has_point(event.position) else -1)
		else:
			_activate(hit(event.position))
		accept_event()


func _text(value: String, p: Vector2, px: int, tint: Color, font: Font = FieldHUD.FACE, span := INF) -> void:
	var factor := maxf(scale.x, 1)
	var size_px := roundi(px * type_scale * factor)
	var width := font.get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, size_px).x
	if width > span * factor:
		size_px = floori(size_px * span * factor / width)
		width = font.get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, size_px).x
	draw_set_transform(p, 0, Vector2.ONE / factor)
	draw_string(font, Vector2(-width * 0.5, (font.get_ascent(size_px) - font.get_descent(size_px)) * 0.5).round(), value, HORIZONTAL_ALIGNMENT_LEFT, -1, size_px, tint)
	draw_set_transform(Vector2.ZERO)


func _icon(id: int, p: Vector2, diameter: int, tint: Color) -> void:
	if id >= CommandBar.SURVEY:
		OrbitUI.glyph(self, id - CommandBar.SURVEY, p, diameter, tint)
	else:
		var span := Vector2.ONE * diameter
		draw_texture_rect_region(FieldHUD.COMMAND_MARKS, Rect2((p - span * 0.5).round(), span), Rect2(id * 64, 0, 64, 64), tint)


func _sector(i: int) -> void:
	var action := actions[i]
	var hot := selected == i
	var angle := i * STEP - PI * 0.5
	var mid := Vector2.from_angle(angle)
	var a := angle - STEP * 0.5 + 0.012
	var b := angle + STEP * 0.5 - 0.012
	var inner := radius * DEAD + 3
	var outer := radius - 8
	var shape := PackedVector2Array()
	for r: float in [outer, inner]:
		for j: int in 17:
			shape.append(center + Vector2.from_angle(lerpf(a, b, (j if r == outer else 16 - j) / 16.0)) * r)
	var edge := FOCUS if hot else BRASS
	var ink := NIGHT if hot else (BONE if action.enabled else MUTED)
	draw_colored_polygon(shape, (FOCUS if action.enabled else MUTED) if hot else (BASE if action.enabled else NIGHT))
	if action.enabled:
		draw_arc(center, radius - 4, a, b, 24, edge, 4 if hot else 2, true)
	else:
		for k: int in 6:
			var start := a + (b - a) * k / 6
			draw_arc(center, radius - 4, start, start + STEP * 0.065, 4, edge, 3 if hot else 1.5, true)
	draw_line(center + mid * (outer - 4), center + mid * (radius + 1), edge, 2, true)
	if hot:
		var tip := center + mid * inner
		var cross := mid.orthogonal() * 8.0
		draw_colored_polygon([tip + cross, tip - mid * 10, tip - cross], FOCUS)
	var p := center + mid * radius * 0.685
	var compact := radius < 177
	_icon(action.glyph, p - Vector2(0, 10), 27 if compact else 36, ink if hot or not action.enabled else READY)
	_text(action.label, p + Vector2(0, 14 if compact else 20), 15 if compact else 18, ink)


func _confirm_box() -> Rect2:
	return Rect2(center + Vector2(0, 12), Vector2(area.size.x * 0.5, 56))


func _draw() -> void:
	if actions.is_empty():
		return
	var current: Dictionary = actions[selected] if selected >= 0 else {}
	var message: String = (current.detail if current.enabled else current.reason) if selected >= 0 else ""
	if confirming:
		var box := Rect2(center - Vector2(area.size.x * 0.5, 68), Vector2(area.size.x, 136))
		OrbitUI.plate(self, box, NIGHT, BRASS)
		_text(current.label, center - Vector2(0, 48), 17, BONE)
		_text(message, center - Vector2(0, 12), 14, READY)
		var yes := _confirm_box()
		draw_rect(yes.grow(-3), FOCUS)
		_text("Confirm", yes.get_center(), 15, NIGHT)
		_text("Cancel", yes.get_center() - Vector2(yes.size.x, 0), 15, BONE)
	elif list:
		OrbitUI.plate(self, area, NIGHT, BRASS)
		var top := area.position + Vector2(16, _row() * 0.5)
		_text("Cancel", top + Vector2(34 * type_scale, 0), 14, FOCUS)
		var left := 16 + 64 * type_scale
		var span := area.size.x - left - 12
		_text(message, area.position + Vector2(left + span * 0.5, _row() * 0.5), 12, READY, FieldHUD.FACE, span)
		for i: int in 8:
			var box := _cell(i).grow(-2)
			var ink := NIGHT if i == selected else (BONE if actions[i].enabled else MUTED)
			var highlight := FOCUS if actions[i].enabled else MUTED
			draw_rect(box, highlight if i == selected else BASE)
			if not actions[i].enabled:
				draw_dashed_line(box.position, Vector2(box.end.x, box.position.y), ink, 2, 6)
			var icon := box.size.x >= 125 * type_scale
			if icon:
				_icon(actions[i].glyph, box.position + Vector2(24, box.size.y * 0.5), 24, ink)
			_text(actions[i].label, box.get_center() + Vector2(16 if icon else 0, 0), 16, ink, FieldHUD.FACE, box.size.x - (48 if icon else 12))
	else:
		draw_circle(center, radius, NIGHT, true, -1, true)
		draw_arc(center, radius * DEAD, 0, TAU, 96, BRASS, 1.5, true)
		for i: int in 8:
			_sector(i)
		if selected < 0:
			_icon(CommandBar.SURVEY + 15, center - Vector2(0, 12), 30, FOCUS)
			_text("Cancel", center + Vector2(0, 15), 17, BONE)
		else:
			_text(current.label, center - Vector2(0, 19), 18, FOCUS)
			_text(message, center + Vector2(0, 1), 13, READY if current.enabled else BONE)
			_text("× Cancel", center + Vector2(0, 24), 13, MUTED)
