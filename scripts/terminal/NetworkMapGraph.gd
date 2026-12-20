class_name NetworkLinks
extends Control

signal selected(ip: String)

const MONO: Font = preload("res://assets/textures/JetBrainsMono.ttf")
const MINT: Color = Color("7fe3bf")
const AMBER: Color = Color("ff9956")
const SLOTS: Array[Vector2] = [
	Vector2(0.17, 0.48), Vector2(0.46, 0.22), Vector2(0.48, 0.78),
	Vector2(0.79, 0.75), Vector2(0.15, 0.82), Vector2(0.74, 0.21), Vector2(0.88, 0.48)
]
const LABELS: Array[String] = ["HOME", "SUNDIAL", "MESA", "WEST", "EAST", "ARCHIVE", "VAULT"]

var addresses: Array[String] = []
var path: Array[String] = []
var hovered: int = -1


func _ready() -> void:
	for bar: ScrollBar in get_parent().find_children("*", "ScrollBar", true, false):
		bar.modulate.a = 0.0
		bar.mouse_filter = MOUSE_FILTER_IGNORE


func refresh(proxies: Array[String], target: String) -> void:
	var archive: String = NetworkSim.nodes[NetworkSim.SUNDIAL].next
	addresses = [NetworkSim.home_ip, NetworkSim.SUNDIAL, NetworkSim.MESA, NetworkSim.WEST, NetworkSim.EAST, archive, NetworkSim.nodes[archive].next]
	for i: int in range(2, GameState.bot_count):
		addresses.append(Commanders.IPS[i])
	path = [NetworkSim.home_ip]
	if not target.is_empty():
		path.append_array(proxies)
		path.append(target)
	elif NetworkSim.current_ip != NetworkSim.home_ip:
		path.append_array(NetworkSim.route)
		path.append(NetworkSim.current_ip)
	queue_redraw()


func _point(i: int) -> Vector2:
	if NetworkSim.known.size() == 1:
		return Vector2([0.5, 0.21, 0.77, 0.86, 0.31][i], [0.46, 0.26, 0.19, 0.63, 0.74][i]) * size
	if addresses.size() > SLOTS.size():
		return Vector2((i % 3 + 0.5) * size.x / 3.0, floori(i / 3.0) * size.y / 4.0 + size.y * 0.09)
	return SLOTS[i] * size


func _draw() -> void:
	if addresses.is_empty():
		return
	for x: int in range(10, int(size.x), 18):
		for y: int in range(10, int(size.y), 18):
			draw_rect(Rect2(x, y, 2, 2), Color("283036"))
	if NetworkSim.known.size() == 1:
		for radius: int in [41, 79, 113]:
			draw_arc(_point(0), float(radius), 0.0, TAU, 96, Color("24373a"), 1.0, true)
		for index: int in range(1, 5):
			if addresses[index] not in NetworkSim.nodes:
				continue
			draw_dashed_line(_point(0), _point(index), Color("49535c"), 1.0, 5.0)
			_diamond(_point(index), 6.0, Color("58616a"))
	else:
		for ip: String in NetworkSim.known:
			for neighbor: String in NetworkSim.nodes[ip].links:
				if neighbor in NetworkSim.known:
					draw_line(_point(addresses.find(ip)), _point(addresses.find(neighbor)), Color("415057"), 1.6, true)
		for i: int in range(1, path.size()):
			draw_dashed_line(_point(addresses.find(path[i - 1])), _point(addresses.find(path[i])), MINT, 2.0, 6.0)
	for ip: String in NetworkSim.known:
		var i: int = addresses.find(ip)
		var pos: Vector2 = _point(i).round()
		var host: Dictionary = NetworkSim.nodes[ip]
		var active: bool = ip == NetworkSim.current_ip
		var tint: Color = MINT if i == 0 or host.running_daemons.has("proxy") else AMBER
		if host.kind == "core" and not host.running_daemons.has("proxy"):
			tint = Commanders.color(ip)
		if hovered == i:
			tint = Color.WHITE
		if active:
			draw_circle(pos, 24.0, Color(tint, 0.09))
			draw_arc(pos, 19.0, 0.0, TAU, 36, Color(tint, 0.65), 1.0, true)
		_diamond(pos, 13.0 if active else 10.0, tint)
		draw_rect(Rect2(pos - Vector2(3, 3), Vector2(6, 6)), tint)
		var y: float = pos.y + (35.0 if active else 27.0)
		if y > size.y - 2.0:
			y = pos.y - 19.0
		var label: String = LABELS[i] if i < LABELS.size() else Commanders.name_of(ip).to_upper()
		draw_string(MONO, Vector2(pos.x - 42.0, y), label, HORIZONTAL_ALIGNMENT_CENTER, 84, 13, tint)


func _diamond(pos: Vector2, radius: float, color: Color) -> void:
	var x: Vector2 = Vector2.RIGHT * radius
	var y: Vector2 = Vector2.DOWN * radius
	var points: PackedVector2Array = PackedVector2Array([pos + x, pos + y, pos - x, pos - y])
	draw_colored_polygon(points, Color("10181e"))
	points.append(pos + x)
	draw_polyline(points, color, 2.0, true)


func _gui_input(event: InputEvent) -> void:
	if not event is InputEventMouse:
		return
	var index: int = -1
	for ip: String in NetworkSim.known:
		var i: int = addresses.find(ip)
		if Rect2(_point(i) - Vector2(32, 22), Vector2(64, 62)).has_point(event.position):
			index = i
			break
	if index != hovered:
		hovered = index
		mouse_default_cursor_shape = CURSOR_POINTING_HAND if index >= 0 else CURSOR_ARROW
		tooltip_text = addresses[index] if index >= 0 else ""
		queue_redraw()
	if index >= 0 and event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		selected.emit(addresses[index])


func _notification(what: int) -> void:
	if what == NOTIFICATION_MOUSE_EXIT and hovered >= 0:
		hovered = -1
		queue_redraw()
