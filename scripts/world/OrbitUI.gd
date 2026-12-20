class_name OrbitUI
extends RefCounted

const PALE: Color = Color("fff7e4")
const NIGHT: Color = Color("11141c")
const GLYPHS: Texture2D = preload("res://assets/textures/survey_marks.svg")
const SIGNAL: Color = Color("ff4652")
static var motion: bool = true


static func glyph(host: CanvasItem, index: int, p: Vector2, width: float, tint: Color) -> void:
	var extent: Vector2 = Vector2.ONE * width
	host.draw_texture_rect_region(GLYPHS, Rect2((p - extent * 0.5).round(), extent), Rect2(index * 72, 0, 72, 72), tint)


static func tab(host: Control, button: BaseButton, index: int, active: bool, accent: Color) -> Color:
	var box: Rect2 = button.get_rect()
	var hot: bool = button.is_hovered() or button.has_focus()
	var tint: Color = accent if active else (PALE if hot else Color("b9c3cf"))
	if hot or active:
		host.draw_rect(box, Color(tint, 0.14 if hot else 0.07))
	host.draw_rect(Rect2(box.position, Vector2(box.size.x, 3.0 if active else 1.0)), Color(tint, 1.0 if active else 0.4))
	if button.has_focus():
		host.draw_rect(box, Color(tint, 0.76), false)
	glyph(host, index, box.get_center() + Vector2(-box.size.x * 0.35, 1), 18 if box.size.x < 140 else 23, tint)
	return tint


static func contour(box: Rect2, cut: float) -> PackedVector2Array:
	var a: Vector2 = box.position
	var b: Vector2 = box.end
	var r: float = minf(cut, minf(box.size.y, box.size.x) * 0.4)
	return PackedVector2Array([a + Vector2(r, 0), Vector2(b.x, a.y), b - Vector2(0, r),
		b - Vector2(r, 0), Vector2(a.x, b.y), a + Vector2(0, r), a + Vector2(r, 0)])


static func plate(host: CanvasItem, box: Rect2, tint: Color, edge: Color) -> void:
	var shape: PackedVector2Array = contour(box, 14)
	host.draw_colored_polygon(shape, tint)
	host.draw_polyline(shape, Color(edge, 0.29), 1.0, true)
	host.draw_line(shape[5], shape[6], edge, 1.6, true)
	host.draw_line(shape[6], shape[6] + Vector2(20, 0), edge, 1.6, true)
	host.draw_line(shape[2], shape[3], Color(edge, 0.85), 1.6, true)


static func key(host: Control, button: BaseButton, accent: Color, active: bool, primary: bool = false, bare: bool = false) -> void:
	var box: Rect2 = button.get_rect()
	var hot: bool = not button.disabled and (button.is_hovered() or button.has_focus())
	var down: bool = button.is_pressed() and not button.disabled
	var solid: bool = primary and not button.disabled
	var light: Color = PALE if down else accent
	var fill: Color = NIGHT.lerp(light, 0.20 if active else 0.045)
	var intensity: float = 1.0 if hot else 0.0
	if motion and (hot or button.has_meta(&"heat")):
		intensity = move_toward(float(button.get_meta(&"heat", 0.0)), intensity, minf(host.get_process_delta_time() * 8.0, 0.65))
		if intensity > 0.0:
			button.set_meta(&"heat", intensity)
		else:
			button.remove_meta(&"heat")
		if intensity > 0.0 and intensity < 1.0:
			host.queue_redraw()
	var shape: PackedVector2Array = contour(box, 13 if solid else 4)
	if solid:
		host.draw_colored_polygon(shape, light)
	elif not bare or hot or active or intensity > 0.0:
		fill = fill.lerp(light, 0.13 * intensity + (0.18 if down else 0.0))
		fill.a = 0.40 if button.disabled else (0.80 if bare else 0.95)
		host.draw_colored_polygon(shape, fill)
	if solid or button.has_focus() or down:
		host.draw_polyline(shape, Color(PALE, 0.94 if button.has_focus() else 0.42), 1.3, true)
	elif hot:
		host.draw_line(shape[5], shape[6], Color(light, 0.84), 1.5, true)
	var center: Vector2 = Vector2(box.get_center().x, box.end.y - 1.0)
	var reach: Vector2 = Vector2(maxf(2, box.size.x * 0.5 - 10.0), 0)
	if not solid:
		if not bare:
			host.draw_line(center - reach, center + reach, Color(light, 0.08 if button.disabled else 0.24), 1.0)
		if active or intensity > 0.0:
			reach *= maxf(0.65 if active else 0.0, intensity)
			host.draw_line(center - reach, center + reach, Color(light, 1.0 if active else intensity), 2.0)
	if hot and solid:
		host.draw_line(shape[3] + Vector2(-box.size.x * 0.33 * intensity, -4), shape[3] + Vector2(-2, -4), Color(NIGHT, 0.6), 2.0)
