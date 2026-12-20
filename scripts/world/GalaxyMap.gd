class_name GalaxyMap
extends Control

signal chosen(destination: int)
signal dismissed()

const SKY: Shader = preload("res://scripts/world/Galaxy.gdshader")
const GOLD: Color = Color("ffce81")
const MILK: Color = Color("fff3db")
const MUTED: Color = Color("d3bda1")
const MINT: Color = Color("91edda")
const DARK: Color = Color("151011")
const SURFACE: Texture2D = preload("res://assets/textures/orbital.png")
const AIR: Array[Color] = [Color("ffce81"), Color("ff6420"), Color("ccf2ff"), Color("fee6a0"), Color("f788e5"), Color("65f2cd")]
const ABBREV: Array[String] = ["KHAROS", "EMBER", "NACRE", "MERIDIAN", "VESPER", "GLASS"]
const ROUTES: Array[String] = ["RUSH", "RELICS", "SURVEY", "GRID", "TRADE", "SIEGE"]
const FACE: Font = MatchSetup.FACE
const MONO: Font = MatchSetup.MONO

var choice: int
var frontier: bool = false
var systems: Array[Dictionary] = []
var original_key: BaseButton
var frontier_key: BaseButton
var destination: int:
	get: return choice + (keys.size() if frontier else 0)
var atmosphere: Color:
	get: return systems[choice].tint if frontier else AIR[choice]
var landing: bool
var research: bool
var bots: int
var sky: ColorRect
var globe: ColorRect
var pivot: Vector2
var radius: float = 0.0
var rotating: bool = false
var turn: float = 0.0
var flight: float = 1.0
var elapsed: float = 0.0
var spheres: Array[ColorRect] = []
var keys: Array[BaseButton] = []
var scanner: BaseButton
var close_key: BaseButton
var survey_key: BaseButton
var unlock_key: BaseButton
var go: BaseButton
var career: PlanetRun:
	get: return GameState.planets


func _ready() -> void:
	hide()
	name = "GalaxyMap"
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	sky = _art(-1)
	sky.show_behind_parent = true
	sky.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	globe = _art(0)
	globe.show_behind_parent = true
	globe.material.set_shader_parameter("closeup", true)
	for id: int in PlanetRun.WORLDS.size():
		spheres.append(_art(id))
		keys.append(_key(PlanetRun.WORLDS[id], _select.bind(id)))
	original_key = _key("Original planets", _sector.bind(false))
	frontier_key = _key("Frontier planets", _sector.bind(true))
	original_key.tooltip_text = "Revisit the six original worlds  /  F"
	frontier_key.tooltip_text = "Six new destinations after each settlement  /  F"
	scanner = _key("Toggle orbital scan", _scan)
	scanner.tooltip_text = "Switch between natural color and orbital telemetry   /   S"
	scanner.toggle_mode = true
	scanner.button_pressed = true
	globe.material.set_shader_parameter("scan", true)
	close_key = _key("Back", _close)
	survey_key = _key("Planet survey", _page.bind(false))
	unlock_key = _key("Level unlocks", _page.bind(true))
	go = _key("Choose destination", _confirm)
	resized.connect(queue_redraw)


func _art(id: int) -> ColorRect:
	var rect: ColorRect = ColorRect.new()
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var ink: ShaderMaterial = ShaderMaterial.new()
	ink.shader = SKY
	ink.set_shader_parameter("world", id)
	if id >= 0:
		ink.set_shader_parameter("atlas", SURFACE)
		ink.set_shader_parameter("air", AIR[id])
	rect.material = ink
	add_child(rect)
	return rect


func _key(title: String, action: Callable) -> BaseButton:
	var key: BaseButton = BaseButton.new()
	key.mouse_default_cursor_shape = CURSOR_POINTING_HAND
	if "accessibility_name" in key:
		key.set("accessibility_name", title)
	add_child(key)
	key.pressed.connect(action)
	key.mouse_entered.connect(queue_redraw)
	key.mouse_exited.connect(queue_redraw)
	key.focus_entered.connect(queue_redraw)
	key.focus_exited.connect(queue_redraw)
	return key


func open(id: int, rivals: int, planning: bool) -> void:
	landing = planning
	bots = rivals
	show()
	choice = id % keys.size()
	_sector(id >= keys.size())


func _sector(generated: bool) -> void:
	frontier = generated
	rotating = false
	systems.clear()
	for id: int in keys.size():
		if frontier:
			systems.append(Frontier.chart(id + keys.size(), career.next_sector, bots))
		_surface(spheres[id], id)
		var title: String = systems[id].name + "  /  " + systems[id].mode if frontier else PlanetRun.WORLDS[id]
		keys[id].tooltip_text = title
		if "accessibility_name" in keys[id]:
			keys[id].set("accessibility_name", title)
	_select(choice)
	keys[choice].grab_focus()


func _surface(disc: ColorRect, id: int) -> void:
	var ink: ShaderMaterial = disc.material as ShaderMaterial
	var signature: Vector3 = Vector3.ZERO
	if frontier:
		var seed_value: int = systems[id].seed
		signature = Vector3(seed_value & 1023, (seed_value >> 10) & 1023, (seed_value >> 20) & 1023) / 1024.0
	ink.set_shader_parameter("world", id)
	ink.set_shader_parameter("air", systems[id].tint if frontier else AIR[id])
	ink.set_shader_parameter("signature", signature)
	ink.set_shader_parameter("animation", 1.0 if OrbitUI.motion else 0.0)


func _select(id: int) -> void:
	choice = id
	turn = 0.0
	flight = 0.0 if OrbitUI.motion else 1.0
	_surface(globe, choice)
	sky.material.set_shader_parameter("air", atmosphere)
	_page(false)


func _process(delta: float) -> void:
	if not visible or not OrbitUI.motion:
		return
	elapsed += delta
	flight = minf(1.0, flight + delta * 2.5)
	queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT:
			rotating = event.pressed and pivot.distance_to(event.position) <= radius
		elif event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			_select(posmod(choice + (1 if event.button_index == MOUSE_BUTTON_WHEEL_DOWN else -1), keys.size()))
			keys[choice].grab_focus()
	elif rotating and event is InputEventMouseMotion:
		rotating = (event.button_mask & MOUSE_BUTTON_MASK_LEFT) != 0
		if rotating:
			turn -= event.relative.x / maxf(radius * 4.0, 1.0)
			queue_redraw()


func _scan() -> void:
	globe.material.set_shader_parameter("scan", scanner.button_pressed)
	queue_redraw()


func _page(unlocks: bool) -> void:
	research = unlocks
	queue_redraw()


func _close() -> void:
	hide()
	dismissed.emit()


func _confirm() -> void:
	if research:
		_page(false)
	else:
		hide()
		chosen.emit(destination)


func _input(event: InputEvent) -> void:
	if not visible or not event is InputEventKey or not event.pressed or event.echo:
		return
	match event.keycode:
		KEY_ESCAPE, KEY_8: _close()
		KEY_LEFT, KEY_UP, KEY_RIGHT, KEY_DOWN:
			_select(posmod(choice + (-1 if event.keycode in [KEY_LEFT, KEY_UP] else 1), keys.size()))
			keys[choice].grab_focus()
		KEY_S:
			scanner.button_pressed = not scanner.button_pressed
			_scan()
		KEY_U: _page(not research)
		KEY_F: _sector(not frontier)
		KEY_ENTER, KEY_KP_ENTER:
			if not keys.has(get_viewport().gui_get_focus_owner()):
				return
			_confirm()
		KEY_TAB:
			var order: Array[BaseButton] = [keys[choice], original_key, frontier_key, scanner, survey_key, unlock_key, go, close_key]
			var at: int = order.find(get_viewport().gui_get_focus_owner())
			order[posmod(at + (-1 if event.shift_pressed else 1), order.size())].grab_focus()
		_: return
	get_viewport().set_input_as_handled()


func _text(at: Vector2, value: String, px: int, tint: Color, font: Font = MONO) -> void:
	draw_string(font, at.round(), value, HORIZONTAL_ALIGNMENT_LEFT, -1, px, tint)


func _button(key: BaseButton, box: Rect2, title: String, active: bool = false) -> void:
	key.position = box.position
	key.size = box.size
	var px: int = 14 if box.size.y < 42 else 17
	var width: float = FACE.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	var tint: Color = MILK
	var offset: float = 15
	if key == go:
		OrbitUI.key(self, key, GOLD, true, true)
		tint = DARK
		offset = -11
		OrbitUI.glyph(self, 13, box.get_center() + Vector2(width * 0.5 + 13, 0), 23, DARK)
	elif key == close_key:
		OrbitUI.key(self, key, GOLD, false, false, true)
		OrbitUI.glyph(self, 15, box.position + Vector2(15, 17), 21, GOLD)
	else:
		tint = OrbitUI.tab(self, key, 4 if key == survey_key else 6, active, GOLD)
	_text(box.get_center() + Vector2(offset - width * 0.5, px * 0.36), title, px, tint, FACE)


func _system(area: Rect2, compact: bool) -> void:
	var strip: float = 79 if compact else 140
	var span: float = minf(area.size.x, area.size.y - strip)
	var settle: float = 1.0 - pow(1.0 - flight, 3.0)
	pivot = area.position + Vector2(area.size.x * 0.5, (area.size.y - strip) * 0.49)
	radius = span * (0.36 if compact else 0.385) * (0.86 + 0.14 * settle)
	sky.material.set_shader_parameter("star", Vector3(pivot.x, pivot.y, span))
	sky.material.set_shader_parameter("viewport", size)
	globe.size = Vector2.ONE * radius * 2.64
	globe.position = pivot - globe.size / 2
	globe.material.set_shader_parameter("angle", turn + (1.0 - settle) * 0.07)
	globe.material.set_shader_parameter("progress", flight)
	var accent: Color = atmosphere.lightened(0.25)
	for k: int in 2:
		var ellipse: PackedVector2Array = []
		var tilt: float = -0.31 if k == 0 else 0.53
		var scale_orbit: Vector2 = Vector2(1.40, 0.45) if k == 0 else Vector2(1.24, 0.74)
		for j: int in 145:
			var dot: Vector2 = Vector2.from_angle(j * TAU / 144.0) * scale_orbit
			if dot.y < 0 and dot.length() < 1:
				if ellipse.size() > 1:
					draw_polyline(ellipse, Color(accent, 0.24), 1.0, true)
				ellipse.clear()
				continue
			ellipse.append(pivot + dot.rotated(tilt) * radius)
		if ellipse.size() > 1:
			draw_polyline(ellipse, Color(accent, 0.34 if k == 0 else 0.18), 1.0, true)
		var orbit: Vector2 = Vector2.from_angle((elapsed * (0.20 + 0.13 * k) + 0.28 + k * 2.0)) * scale_orbit
		if orbit.y > 0 or orbit.length() > 1.0:
			var beacon: Vector2 = pivot + orbit.rotated(tilt) * radius
			draw_circle(beacon, 8, Color(accent, 0.25), true, -1, true)
			draw_circle(beacon, 3.1, MILK, true, -1, true)
	for i: int in 72:
		var axis: Vector2 = Vector2.from_angle(TAU * i / 72.0 + elapsed * 0.017)
		var at: Vector2 = pivot + axis * (radius + 12)
		draw_line(at, at + axis * (8.0 if i % 6 == 0 else 2.5), Color(accent, 0.65 if i % 6 == 0 else 0.31), 1, true)
	_scan_overlay(area, compact)
	_route(Rect2(area.position.x, area.end.y - strip, area.size.x, strip), compact)


func _scan_overlay(area: Rect2, compact: bool) -> void:
	var live: bool = scanner.button_pressed
	var tint: Color = OrbitUI.SIGNAL if live else MILK
	scanner.position = area.position + Vector2(6, 8)
	scanner.size = Vector2(93 if compact else 112, 38)
	var switch_at: Vector2 = scanner.position + Vector2(20, 19)
	if scanner.has_focus() or scanner.is_hovered():
		draw_rect(scanner.get_rect(), Color(tint, 0.18))
		draw_rect(scanner.get_rect(), tint, false)
	draw_circle(switch_at, 16, Color(tint, 0.13))
	draw_arc(switch_at, 15, -1.5, 3.9, 36, tint, 1.4, true)
	OrbitUI.glyph(self, 7, switch_at, 21, tint)
	_text(switch_at + Vector2(23, 5), ("SCAN" if live else "COLOR") + ("" if compact else "  S"), 14, MILK, FACE)
	if not live:
		return
	var spokes: int = 72 if compact else 144
	for i: int in spokes:
		var dir: Vector2 = Vector2.from_angle(i * TAU / spokes)
		var pulse: float = sin(i * 0.25 + elapsed * 1.56)
		var length: float = (0.13 + 0.062 * pulse) * radius
		var point: Vector2 = pivot + dir * (radius + 7)
		draw_dashed_line(point, point + dir * length, Color(MILK, 0.3 + 0.17 * pulse), 1.0, 1.7, false, true)
	var gap: float = area.size.x * 0.5 - radius
	if gap < (83 if compact else 116):
		return
	for k: int in 2:
		var side: float = 1.0 if k else -1.0
		var value: int = PlanetRun.PRICE[choice] if k else PlanetRun.YIELD_RATE[choice]
		if frontier:
			value = systems[choice].price if k else systems[choice].rate
		var fill: float = minf(1.0, value / (5.0 if k else 150.0))
		var dial: Vector2 = pivot + Vector2(side * (radius + gap * 0.61), side * radius * (0.32 if compact else 0.55))
		var anchor: Vector2 = pivot + side * Vector2(0.52, 0.19) * radius
		var r: float = 23 if compact else 33
		var target: Vector2 = dial - Vector2(side * (r + 6), 0)
		draw_polyline(PackedVector2Array([anchor, anchor + Vector2(side * absf(anchor.y - dial.y), dial.y - anchor.y), target]), Color(MILK, 0.57), 1.0, true)
		draw_circle(anchor, 13 + 3 * sin(elapsed * 3.0), Color(tint, 0.23), true, -1, true)
		draw_circle(anchor, 7, tint, true, -1, true)
		draw_circle(anchor, 2, MILK)
		draw_circle(dial, r + 4, Color("090e15cf"), true, -1, true)
		draw_arc(dial, r, 2.35, 7.07, 60, Color(MILK, 0.25), 3.0, true)
		draw_arc(dial, r, 2.35, 2.35 + fill * 4.72, 60, MILK, 2.6, true)
		draw_arc(dial, r + 4, 2.25 + fill * 4.72, 2.45 + fill * 4.72, 5, tint, 2.5, true)
		var txt: String = str(value) + ("" if k else "%")
		draw_string(FACE, dial + Vector2(-41, 5), txt, HORIZONTAL_ALIGNMENT_CENTER, 82, 14 if compact else 21, MILK)
		draw_string(MONO, dial + Vector2(-42, r + 8), "CR / ORE" if k else "MINING", HORIZONTAL_ALIGNMENT_CENTER, 84, 11 if compact else 13, MILK)


func _route(box: Rect2, compact: bool) -> void:
	var step: float = box.size.x / keys.size()
	var origin: int = 0 if frontier else (career.last if landing else career.biome)
	var points: PackedVector2Array = []
	for id: int in keys.size():
		var u: float = (id + 0.5) / keys.size()
		points.append(box.position + Vector2(u * box.size.x, (0.32 + 0.16 * sin(PI * u)) * box.size.y))
	for id: int in range(1, points.size()):
		var path: bool = origin >= 0 and id > mini(origin, choice) and id <= maxi(origin, choice)
		draw_dashed_line(points[id - 1], points[id], Color(GOLD, 0.88 if path else 0.27), 1.4, 4.0, true, true)
	for id: int in keys.size():
		var at: Vector2 = points[id]
		var selected: bool = id == choice
		var key: BaseButton = keys[id]
		var hot: bool = key.is_hovered() or key.has_focus()
		var tint: Color = GOLD if selected else (MILK if hot else Color("c2c5d0"))
		var r: float = (17.0 if compact else 28.0) * (1.24 if selected else (1.10 if hot else 1.0))
		var disc: ColorRect = spheres[id]
		disc.size = Vector2.ONE * r * 2.64
		disc.position = at - disc.size * 0.5
		key.position = at - Vector2(step * 0.49, 26 if compact else 48)
		key.size = Vector2(step * 0.98, 71 if compact else 108)
		draw_circle(at, r + 2, DARK, true, -1, true)
		draw_circle(at, r + 5, Color(tint, 0.9 if hot or selected else 0.18), false, 1.0, true)
		if selected:
			for corner: int in 4:
				var a: float = corner * PI / 2.0 + elapsed * 0.32
				draw_arc(at, r + 8, a - 0.27, a + 0.27, 8, GOLD, 2.0, true)
		if (frontier and career.planned == id + keys.size()) or (not frontier and career.visited & (1 << id)):
			draw_circle(at - Vector2(0, r + 5), 3.4, MINT, true, -1, true)
		var title: String = ABBREV[id] if compact else PlanetRun.WORLDS[id].to_upper()
		if frontier:
			title = ROUTES[systems[id].path] if compact else systems[id].name.to_upper()
		var px: int = 12 if compact else 15
		var width: float = FACE.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
		if width > step - 4:
			px = floori(px * (step - 4) / width)
			width = FACE.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
		_text(at + Vector2(-width * 0.5, 43 if compact else 62), title, px, tint, FACE)
		if frontier and not compact:
			draw_string(MONO, at + Vector2(-step / 2, 79), ROUTES[systems[id].path], HORIZONTAL_ALIGNMENT_CENTER, step, 11, MINT if selected else MUTED)


func _survey(pos: Vector2, compact: bool) -> void:
	var id: int = choice
	var tint: Color = AIR[id].lightened(0.24)
	var status: String = "SETTLED" if career.visited & (1 << id) else "UNSETTLED"
	if not landing and not career.frontier and career.biome == id and career.result == "":
		status = "CURRENT"
	if not landing and career.planned == id:
		status = "PLANNED"
	_text(pos, PlanetRun.WORLDS[id].to_upper(), 28 if compact else 41, MILK, FACE)
	pos.y += 21 if compact else 29
	_text(pos, "%s    /    %s" % [KharosTerrain.LANDSCAPES[id], status], 13 if compact else 15, tint)
	var owned: bool = career.has_tech(id)
	var tags: Array[String] = [PlanetRun.ORES[id], PlanetEvents.hazard_for(id), PlanetEvents.quest_for(id), PlanetRun.TECH_NAMES[id]]
	var details: Array[String] = [
		"%d ore   ·   %d CR/unit   ·   %d%% mining" % [PlanetRun.capacity(id, bots), PlanetRun.PRICE[id], PlanetRun.YIELD_RATE[id]],
		PlanetEvents.impact_for(id), "First of three expeditions   /   Solo or allied",
		("Active" if owned else "Finish " + str(PlanetEvents.QUESTS[id][1].title)) + "   /   " + PlanetRun.TECH_EFFECTS[id]]
	for row: int in 4:
		pos.y += 43 if compact else 75
		var ink: Color = MINT if row == 3 else GOLD
		if row == 1:
			ink = Color("ff7874")
		OrbitUI.glyph(self, row, pos + Vector2(11, -6), 18 if compact else 22, ink)
		_text(pos + Vector2(30, 0), ["SEAM", "HAZARD", "QUEST", "TECH"][row], 12 if compact else 14, ink)
		_text(pos + Vector2(102, 0), tags[row], 17 if compact else 22, MILK, FACE)
		_text(pos + Vector2(0, 17 if compact else 24), details[row], 12 if compact else 13, Color("cbd0d9"))
		if row < 3 and not compact:
			draw_line(pos + Vector2(0, 43), pos + Vector2(367, 43), Color(ink, 0.14), 1, true)


func _frontier_survey(pos: Vector2, width: float, compact: bool) -> void:
	var world: Dictionary = systems[choice]
	var ink: Color = atmosphere.lightened(0.35)
	var heading: String = world.name.to_upper()
	var title_size: int = 27 if compact else 40
	var measure: float = FACE.get_string_size(heading, HORIZONTAL_ALIGNMENT_LEFT, -1, title_size).x
	title_size = mini(title_size, floori(title_size * width / measure))
	_text(pos, heading, title_size, MILK, FACE)
	var tag: String = "PLANNED" if not landing and career.planned == destination else KharosTerrain.LANDSCAPES[choice].to_upper()
	_text(pos + Vector2(0, 21 if compact else 27), "SECTOR %02d   /   F-%02d   /   %s" % [career.next_sector, choice + 1, tag], 13, ink)
	draw_multiline_string(FACE, pos + Vector2(0, 42 if compact else 58), world.story, HORIZONTAL_ALIGNMENT_LEFT, width, 14 if compact else 16, 3, Color("dddfe6"))
	var details: Array[String] = [
		world.goal, world.effect, PlanetEvents.impact_for(world.hazard),
		"%d ore   ·   %d CR/unit   ·   %d%% mining" % [world.stock, world.price, world.rate]]
	var names: Array[String] = [world.mode, world["trait"], PlanetEvents.hazard_for(world.hazard), PlanetRun.ORES[choice]]
	var y: float = pos.y + (103 if compact else 142)
	for row: int in 4:
		if compact and row == 2:
			continue
		var color: Color = [GOLD, MINT, Color("ff7874"), GOLD][row]
		OrbitUI.glyph(self, [2, 3, 1, 0][row], Vector2(pos.x + 10, y - 6), 18 if compact else 22, color)
		_text(Vector2(pos.x + 29, y), names[row].to_upper(), 15 if compact else 18, color, FACE)
		if row == 0:
			var won: bool = (career.seals & (1 << int(world.path))) != 0
			_text(Vector2(pos.x + width - 179, y), "SEAL EARNED" if won else "SEAL OPEN", 12, GOLD if won else MUTED)
			_text(Vector2(pos.x + width - 58, y), "%2d MIN" % world.minutes, 14, MILK)
		elif row == 3 and compact:
			var hazard: String = names[2].to_upper()
			_text(Vector2(pos.x + width - hazard.length() * 8, y), hazard, 13, Color("ff938b"))
		_text(Vector2(pos.x, y + (16 if compact else 20)), details[row], 12 if compact else 13, MILK)
		if row < 3 and not compact:
			draw_line(Vector2(pos.x, y + 34), Vector2(pos.x + width, y + 34), Color(color, 0.19))
		y += 42 if compact else 66


func _sectors(top: float, compact: bool) -> void:
	var w: float = minf(116, (size.x - 180) * 0.5) if compact else 163.0
	var x: float = 6 if compact else maxf(221, size.x * 0.45 - w)
	for key: BaseButton in [original_key, frontier_key]:
		var outer: bool = key == frontier_key
		var active: bool = frontier == outer
		var color: Color = MINT if outer else GOLD
		var box: Rect2 = Rect2(x, 5 if compact else 13, w - 4, top - (10 if compact else 26))
		key.position = box.position
		key.size = box.size
		OrbitUI.key(self, key, color, active, false, false)
		var center: Vector2 = box.get_center()
		var title: String = "FRONTIER" if outer else "ORIGINAL"
		var tint: Color = color if active or key.is_hovered() or key.has_focus() else MILK
		if not compact:
			OrbitUI.glyph(self, 13 if outer else 8, center - Vector2(57, 0), 19, tint)
			center.x += 8
		draw_string(FACE, center + Vector2(-60, 5), title, HORIZONTAL_ALIGNMENT_CENTER, 120, 14 if compact else 17, tint)
		x += w
	if not compact and x < size.x - 393:
		_text(Vector2(x + 4, top * 0.5 + 5), "[F]", 13, MUTED)


func _research(pos: Vector2, compact: bool) -> void:
	var step: int = 46 if compact else 71
	for i: int in PlanetRun.RESEARCH.size():
		var unlocked: bool = career.level >= i + 2
		var at: Vector2 = pos + Vector2(0, i * step - 7)
		var color: Color = MINT if unlocked else MUTED
		_text(at, "LV %02d" % (i + 2), 14, color)
		_text(at + Vector2(68, 0), PlanetRun.RESEARCH[i], 17 if compact else 19, MILK, FACE)
		_text(at + Vector2(0, 18 if compact else 24), PlanetRun.BENEFITS[i], 13, color)
		_text(at + Vector2(280, 0), "READY" if unlocked else "LOCKED", 12, color)


func _draw() -> void:
	if not visible or size.x < 1:
		return
	var compact: bool = size.x < 960
	var top: float = 52 if compact else 72
	var pane: Rect2 = Rect2(12, size.y - 379, size.x - 24, 367) if compact else Rect2(size.x - 448, (size.y - 600) / 2 + 20, 416, 600)
	var area: Rect2 = Rect2(8, top + 8, size.x - 16, pane.position.y - top - 28) if compact else Rect2(18, top + 4, pane.position.x - 34, size.y - top - 64)
	_system(area, compact)
	draw_rect(Rect2(0, 0, size.x, top), Color("0d111ac9"))
	draw_line(Vector2(0, top), Vector2(size.x, top), Color(GOLD, 0.46))
	if not compact:
		draw_texture_rect(MatchSetup.SYMBOL, Rect2(26, 11, 50, 50), false)
		_text(Vector2(92, top * 0.5 + 8), "GALAXY", 27, MILK, FACE)
	_sectors(top, compact)
	var level: String = "LV %d" % career.level
	if not compact or size.x >= 575:
		level += "   %d / %d XP" % [career.xp % PlanetRun.RANK_STEP, PlanetRun.RANK_STEP]
	var right: int = 362 if not compact else (285 if size.x >= 575 else 169)
	_text(Vector2(size.x - right, top * 0.5 + (1 if compact else 5)), level, 12 if compact else 16, GOLD)
	_button(close_key, Rect2(size.x - 102, top * 0.5 - 17, 89, 34), "BACK")
	var count: int = 9 if compact and size.x < 575 else (20 if compact else 30)
	for i: int in count:
		var x0: float = size.x - right + (0 if compact else -7) + i * 6
		draw_rect(Rect2(x0, 35 if compact else 51, 4, 3), GOLD if (career.xp % PlanetRun.RANK_STEP) * count >= (i + 1) * PlanetRun.RANK_STEP else Color(GOLD, 0.22))
	if not compact:
		_text(Vector2(36, size.y - 24), "Drag to rotate    /    Arrows to browse    /    U for unlocks", 13, MUTED)
		draw_line(pane.position + Vector2(-11, 24), Vector2(pane.position.x - 11, pane.end.y - 20), Color(MUTED, 0.25), 1.0)
		var notch: Vector2 = pane.position + Vector2(-11, 119)
		draw_line(notch, notch + Vector2(0, 47), atmosphere, 3.0)
	var x: float = pane.position.x + 18
	var w: float = pane.size.x - 36
	var h: float = 36 if compact else 45
	var dy: float = pane.position.y + (13 if compact else 19)
	_button(survey_key, Rect2(x, dy, w / 2 - 4, h), "SURVEY", not research)
	_button(unlock_key, Rect2(x + w / 2 + 4, dy, w / 2 - 4, h), "UNLOCKS", research)
	var pos: Vector2 = Vector2(x, dy + h + (40 if compact else 65))
	if research:
		_research(pos, compact)
	elif frontier:
		_frontier_survey(pos, w, compact)
	else:
		_survey(pos, compact)
	if research and frontier:
		var count_seals: int = 0
		for mode: int in Frontier.MODES.size():
			count_seals += (career.seals >> mode) & 1
		var stats: String = "%d/6 SEALS    /    CHAIN %d    /    BEST %d" % [count_seals, career.chain, career.best_chain]
		_text(Vector2(x, pane.end.y - (64 if compact else 88)), stats, 12 if compact else 14, MINT)
	elif not compact and research:
		var next: int = career.level - 1
		var note: String = "All rank rewards unlocked" if next >= PlanetRun.RESEARCH.size() else "Next   /   %s at level %d" % [PlanetRun.RESEARCH[next], next + 2]
		_text(Vector2(x, pane.end.y - 105), note, 14, MINT)
		_text(Vector2(x, pane.end.y - 83), "Rank rewards activate at landfall.", 13, MUTED)
	var title: String = systems[choice].name if frontier else PlanetRun.WORLDS[choice]
	var action: String = "SET DESTINATION" if landing else ("SETTLE " + title.to_upper() if career.result != "" else "PLAN NEXT LANDING")
	_button(go, Rect2(x, pane.end.y - h - 17, w, h), "VIEW SURVEY" if research else action, true)
