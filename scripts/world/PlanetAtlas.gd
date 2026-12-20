class_name PlanetAtlas
extends Control

const PAPER: Shader = preload("res://scripts/world/PlanetAtlas.gdshader")
const GOLD: Color = Color("ffce81")
const IVORY: Color = Color("fff3db")
const FAINT: Color = Color("d3bda1")
const DARK: Color = Color("17100c")
const MARINE: Color = Color("91edda")
const RATES: Array[int] = [0, 25, 50, 100]

var hud: FieldHUD
var ops: FieldOperations:
	get: return hud.game.ops
var run: PlanetRun:
	get: return GameState.planets
var field: Rect2
var journal: Rect2
var controls: Dictionary = {}
var shown: Array[String] = []
var paper: TextureRect = TextureRect.new()
var ink: ShaderMaterial = ShaderMaterial.new()
var compact: bool
var charter: bool
var radio: bool = false
var log_page: int = 0
var past: Array[Dictionary] = []
var archived_chart: Dictionary = {}
var selected_crew: int = -1
var standings: bool
var research: bool
var confirmation: bool
var prompt: String = ""


func _init(parent: FieldHUD) -> void:
	hud = parent
	hide()
	name = "PlanetAtlas"
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	ink.shader = PAPER
	paper.material = ink
	paper.show_behind_parent = true
	paper.mouse_filter = Control.MOUSE_FILTER_IGNORE
	paper.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	paper.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(paper)
	for key: String in ["field", "galaxy", "missions", "standings", "tech", "locate", "solo", "allies", "pool", "conflict", "next", "pacts", "raid", "charter", "cruise", "depart", "tasks", "return", "call", "crew0", "crew1", "crew2", "crew3", "crew4", "crew5", "radio", "respond", "older", "newer", "drop", "star0", "star1", "star2"]:
		var button: FieldHUD.FieldKey = FieldHUD.FieldKey.new()
		button.mouse_default_cursor_shape = CURSOR_POINTING_HAND
		button.focus_mode = Control.FOCUS_NONE
		button.pressed.connect(_press.bind(key))
		controls[key] = button
		add_child(button)
	resized.connect(_layout)


func open() -> void:
	if not GameState.campaign:
		return
	hud.game._clear_touch()
	hud.game._cancel_drag()
	hud.game.edge_pan = Vector2.ZERO
	ops.cancel()
	if hud.expanded:
		hud.toggle_chart()
	confirmation = false
	research = false
	radio = false
	charter = run.frontier
	selected_crew = hud.game.dispatch.recommend() if charter and run.seals else -1
	standings = not charter and not run.result.is_empty()
	prompt = ""
	paper.texture = hud.survey
	ink.set_shader_parameter("visibility_map", ops.vision.mask)
	ink.set_shader_parameter("ochre", PlanetRun.ATLAS[run.biome])
	show()
	_layout()


func _layout() -> void:
	if not visible or size.x < 1:
		return
	compact = size.x < 1000
	if compact:
		journal = Rect2(12, size.y - 371, size.x - 24, 359)
		var span: float = minf(size.x - 44, journal.position.y - 88)
		field = Rect2((size.x - span) / 2, 62, span, span)
	else:
		journal = Rect2(size.x - 458, (size.y - 602) / 2 + 19, 424, 602)
		var span: float = minf(journal.position.x - 74, size.y - 132)
		field = Rect2((journal.position.x - span) / 2, (size.y - span) / 2 + 8, span, span)
	if ops.expedition.drop >= 0:
		var margin: float = 50 if compact else 36
		field.position.x += margin * 0.5
		field.size -= Vector2.ONE * margin
	ink.set_shader_parameter("bounds", Vector4(field.position.x / size.x, field.position.y / size.y, field.size.x / size.x, field.size.y / size.y))
	queue_redraw()


func _press(key: String) -> void:
	prompt = ""
	if key != "conflict":
		confirmation = false
	if key.begins_with("star"):
		_visit_star(key.right(1).to_int())
		return
	if key.begins_with("crew"):
		selected_crew = int(key.right(1))
		queue_redraw()
		return
	match key:
		"radio":
			radio = not radio
			if radio:
				# Keep the page stable if this charter settles during review.
				past = run.voyage.duplicate()
				if run.award > 0 and past and past[-1].number == run.number:
					past.pop_back()
				_turn_page(1 if past and not run.result and not run.choices and hud.game.dispatch.pending() < 0 else 0)
			queue_redraw()
		"older", "newer":
			_turn_page(log_page + (1 if key == "older" else -1))
			queue_redraw()
		"respond":
			hide()
			hud.game.dispatch.open_prompt()
		"call":
			if hud.game.dispatch.call_crew(selected_crew):
				hide()
		"field", "return": hide()
		"cruise":
			run.cruise = not run.cruise
			hud.game.transfer_left = 25.0
		"depart":
			hud.game.next_planet(hud.game.next_route())
		"charter", "missions", "standings", "tech", "tasks":
			radio = false
			charter = key == "charter"
			standings = key == "standings"
			research = key == "tech"
			hud.game.parser.set_process(not research)
			queue_redraw()
		"drop":
			var finds: Expedition = ops.expedition
			if finds.drop in finds.known and run.result.is_empty():
				if ops.squad.fighters().is_empty():
					_focus(finds.points[finds.drop])
					hud.game._message("Select a fighter and send it to the dead drop.")
				else:
					_recover(finds.points[finds.drop])
		"locate": _focus(ops.events.site)
		"solo", "allies":
			if ops.events.dispatch(key == "allies"):
				hide()
				hud.game.follow = true
			else:
				prompt = hud.game.notice
		"pool": run.pooling = RATES[(RATES.find(run.pooling) + 1) % RATES.size()]
		"pacts":
			hide()
			hud.toggle("diplomacy")
		"raid":
			hide()
			hud.toggle("raid")
		"conflict":
			if not confirmation:
				confirmation = true
			elif run.protected and run.result.is_empty():
				run.open_conflict = true
				confirmation = false
				ops.alert("Open conflict / alliances and treaties still stand.")
				hide()
		"next", "galaxy": hud.game.open_galaxy()


func _turn_page(page: int) -> void:
	log_page = clampi(page, 0, past.size())
	if log_page:
		var record: Dictionary = past[-log_page]
		archived_chart = Frontier.chart(Frontier.FIRST + int(record.biome), int(record.sector), int(record.bots))


func _focus(point: Vector2) -> void:
	if point.is_finite():
		hud.game.follow = false
		hud.game.focus = point
		hide()


func _map(pos: Vector2) -> Vector2:
	return field.get_center() + pos * (field.size.x / FieldVision.WIDTH)


func _gui_input(event: InputEvent) -> void:
	if radio and log_page:
		return
	if not event is InputEventMouseButton or not event.pressed or event.button_index != MOUSE_BUTTON_LEFT or not field.has_point(event.position):
		return
	if research:
		_focus((event.position - field.get_center()) * FieldVision.WIDTH / field.size.x)
		return
	var finds: Expedition = ops.expedition
	var best: float = INF
	var chosen: int = -1
	var show_stars: bool = charter and not radio and not run.result
	if ops.events.site.is_finite():
		var here: float = _map(ops.events.site).distance_to(event.position)
		if here <= 16:
			best = here
	for id: int in finds.known:
		var distance: float = _map(finds.points[id]).distance_to(event.position)
		if distance <= 12 and distance < best:
			chosen = id
			best = distance
	if show_stars:
		for id: int in finds.stars:
			var distance: float = _map(finds.points[id]).distance_to(event.position)
			if distance <= 14 and distance <= best:
				chosen = id
				best = distance
	if chosen < 0:
		_focus(ops.events.site if is_finite(best) else (event.position - field.get_center()) * FieldVision.WIDTH / field.size.x)
	elif show_stars and chosen in finds.stars:
		_visit_star(finds.stars.find(chosen))
	else:
		_recover(finds.points[chosen])


func _recover(point: Vector2) -> void:
	if ops.expedition.recover(point):
		hide()
		hud.game.follow = true
	else:
		prompt = hud.game.notice


func _text(at: Vector2, value: String, px: int, tint: Color = IVORY, font: Font = FieldHUD.MONO) -> void:
	draw_string(font, at.round(), value, HORIZONTAL_ALIGNMENT_LEFT, -1, px, tint)


func _button(key: String, title: String, box: Rect2, lit: bool = false, hint: String = "") -> void:
	shown.append(key)
	var button: FieldHUD.FieldKey = controls[key]
	button.visible = true
	button.position = box.position
	button.size = box.size
	button.text = title
	button.tooltip_text = hint
	var icon: int = {"charter":11, "missions":2, "standings":5, "tech":3, "galaxy":8, "field":15}.get(key, -1)
	var px: int = 12 if box.size.x < 97 else (14 if compact or box.size.x < 110 else 16)
	var width: float = FieldHUD.FACE.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	var tint: Color = DARK if lit else IVORY
	if icon >= 0:
		tint = OrbitUI.tab(self, button, icon, lit, GOLD)
	else:
		OrbitUI.key(self, button, GOLD, lit, lit)
	_text(box.get_center() + Vector2(-width * 0.5 + (12 if icon >= 0 else 0), px * 0.35), title, px, tint, FieldHUD.FACE)


func _pin(p: Vector2, radius: float, color: Color) -> void:
	var vertices: PackedVector2Array = [p + Vector2.UP * radius, p + Vector2.RIGHT * radius, p + Vector2.DOWN * radius, p + Vector2.LEFT * radius]
	draw_colored_polygon(vertices, color)
	vertices.append(vertices[0])
	draw_polyline(vertices, DARK, 1.8, true)


func _archive(record: Dictionary) -> void:
	var box: Rect2 = field
	if compact:
		box = Rect2((size.x - minf(620, size.x - 24)) * 0.5, 62, minf(620, size.x - 24), journal.position.y - 74)
	if box.size.y <= 0:
		return
	var small: bool = box.size.y < 430
	var src: Vector2 = Vector2((int(record.biome) % 3) * 512 + 4, (int(record.biome) / 3) * 512 + 4)
	var crop: float = minf(504, 504 * box.size.y / box.size.x)
	draw_texture_rect_region(FrontierDispatch.ART, box, Rect2(src + Vector2(0, (504 - crop) * 0.5), Vector2(504, crop)))
	draw_rect(box, Color(GOLD, 0.52), false, 1)
	var step: int = 78 if small else 108
	var count: int = 2 if record.choices > 2 else 1
	var height: float = count * step + (14 if small else 30)
	if box.size.y < height:
		return
	var top: float = box.end.y - height
	var shade: Color = Color("0d1019f5")
	var clear: Color = Color(shade, 0)
	draw_polygon(PackedVector2Array([Vector2(box.position.x, maxf(box.position.y, top - 75)), Vector2(box.end.x, maxf(box.position.y, top - 75)), Vector2(box.end.x, top), Vector2(box.position.x, top)]), PackedColorArray([clear, clear, shade, shade]))
	draw_rect(Rect2(box.position.x, top, box.size.x, height), shade)
	var inset: int = 16 if small else 30
	for i: int in count:
		var message: Dictionary = hud.game.dispatch.receipt(i, record)
		var heading: String = "CHARTER   /   " + archived_chart.mode.to_upper()
		var body: String = archived_chart.story
		if message:
			heading = "TAPE %s   /   %s" % ["B" if i else "A", FrontierDispatch.TAPES[int(record.tape)][1]]
			body = message.message
		var point: Vector2 = Vector2(box.position.x + inset, top + (18 if small else 26) + i * step)
		_text(point, heading, 12 if small else 14, GOLD)
		draw_multiline_string(FieldHUD.MONO, point + Vector2(0, 20 if small else 27), body, HORIZONTAL_ALIGNMENT_LEFT, box.size.x - 2 * inset, 12 if small else 15, 3, IVORY)


func _terrain() -> void:
	draw_rect(field, Color(GOLD, 0.62), false, 1)
	for i: int in (1 if compact else 8):
		var gap: float = i * field.size.x / 8.0
		draw_line(field.position + Vector2(gap, 0), field.end - Vector2(field.size.x - gap, 0), Color(IVORY, 0.075))
		draw_line(field.position + Vector2(0, gap), field.end - Vector2(0, field.size.y - gap), Color(IVORY, 0.075))
	if ops.expedition.stars and charter and not radio:
		_stars(ops.expedition)
	for i: int in ops.patches.size():
		if ops.known_ore(i):
			var point: Vector2 = ops.vein(i)
			var mineral: Color = KharosTerrain.MINERALS[run.terrain_id]
			_pin(_map(point), 4.5, mineral if ops.vision.sees(point) else mineral.darkened(0.42))
	for bot: UnitBase in ops.units:
		if bot.hp <= 0 or not ops.spotted(bot):
			continue
		var point: Vector2 = _map(bot.pos)
		if bot.faction.is_empty() and not bot.path.is_empty() and bot.state in ["MOVE", "SCOUT", "RAID", "LINK"]:
			draw_dashed_line(point, _map(bot.path[-1]), IVORY, 1.3, 5)
		draw_circle(point, 3.8, DARK)
		draw_circle(point, 2.4, Commanders.color(bot.faction))
	for ip: String in ops.battle.revealed:
		if ip in CombatUnitAI.BASES:
			_pin(_map(CombatUnitAI.BASES[ip]), 10, Commanders.color(ip))
	var home: Vector2 = _map(CombatUnitAI.HOME)
	draw_circle(home, 11, DARK)
	draw_circle(home, 10, MARINE, false, 1.4)
	_pin(home, 7, MARINE)
	for id: int in ops.expedition.known:
		var cache: Vector2 = _map(ops.expedition.points[id])
		_pin(cache, 10, GOLD)
		_pin(cache, 4, DARK)
	if ops.events.site.is_finite():
		var marker: Vector2 = _map(ops.events.site)
		draw_circle(marker, 25, Color(GOLD, 0.25))
		draw_circle(marker, 21, IVORY, false, 1)
		draw_circle(marker, 13, DARK)
		_pin(marker, 9, GOLD)
		_pin(marker, 4, IVORY)
		if not compact:
			var label: String = ops.events.title().to_upper()
			var w: float = label.length() * 8 + 24
			var start: Vector2 = Vector2(clampf(marker.x - w / 2, field.position.x, field.end.x - w), marker.y + (-53 if marker.y > field.get_center().y else 25))
			draw_rect(Rect2(start, Vector2(w, 27)), Color(DARK, 0.89))
			_text(start + Vector2(12, 18), label, 13, GOLD)
	if ops.expedition.stars and charter and not radio:
		_star_pins(ops.expedition)
	if ops.expedition.drop >= 0 and charter and not radio:
		_drop_card(ops.expedition)
		return
	var seen: String = "%d%% mapped" % ops.vision.coverage()
	var footer: String = seen + ("   /   Tap map to focus" if compact else "    /    Gold marks caches    /    Tap to focus")
	if ops.expedition.stars and charter and not radio:
		footer = "FIREBIRD   /   H Heart   W Wing   T Tail" if compact else "FIREBIRD    /    H  Heart      W  Wing      T  Tail"
	_text(field.position + Vector2(0, field.size.y + (18 if compact else 31)), footer, 12 if compact else 14, FAINT)


func _visit_star(slot: int) -> void:
	var finds: Expedition = ops.expedition
	if slot >= finds.stars.size() or run.result:
		return
	var id: int = finds.stars[slot]
	var point: Vector2 = finds.points[id]
	if finds.owners[id] == "-" and not ops.squad.fighters().is_empty():
		_recover(point)
	elif finds.owners[id] == "-" or finds.reading(id):
		_focus(point)
	else:
		hide()
		hud.toggle("diplomacy")
		hud.partner = finds.owners[id]


func _star_ink(id: int) -> Color:
	var finds: Expedition = ops.expedition
	if finds.owners[id] == "-":
		return GOLD
	return MARINE if finds.reading(id) else Color("ff896b")


func _stars(finds: Expedition) -> void:
	var t: float = run.elapsed if OrbitUI.motion else 0.0
	for i: int in finds.stars.size():
		var id: int = finds.stars[i]
		var other: int = finds.stars[i - 1]
		var start: Vector2 = _map(finds.points[other])
		var stop: Vector2 = _map(finds.points[id])
		var live: bool = finds.reading(id) and finds.reading(other)
		draw_line(start, stop, Color(DARK, 0.64), 3.5, true)
		if live:
			draw_line(start, stop, MARINE, 1.6, true)
			draw_circle(start.lerp(stop, fposmod(t * 0.28 + i * 0.33, 1.0)), 2.5, IVORY)
		else:
			draw_dashed_line(start, stop, GOLD, 1.3, 5)


func _star_pins(finds: Expedition) -> void:
	var t: float = run.elapsed if OrbitUI.motion else 0.0
	for i: int in finds.stars.size():
		var id: int = finds.stars[i]
		var at: Vector2 = _map(finds.points[id])
		var ink: Color = _star_ink(id)
		var radius: float = 11 if compact else 14
		draw_circle(at, radius + 5.0 + 1.8 * sin(2 * t + i), Color(ink, 0.20))
		draw_circle(at, radius, DARK)
		draw_circle(at, radius, ink, false, 1.4, true)
		_text(at + Vector2(-4, 5), Expedition.STAR_NAMES[i].left(1), 14, ink)
		if finds.reading(id):
			draw_arc(at, radius - 3, 0, TAU, 30, ink, 1.0, true)
		elif finds.owners[id] != "-":
			draw_line(at + Vector2(-6, 8), at + Vector2(6, -8), ink, 1.5, true)


func _readings(p: Vector2, width: float) -> void:
	var finds: Expedition = ops.expedition
	var w: float = (width - 12) / 3.0
	var send: bool = not ops.squad.fighters().is_empty()
	for i: int in finds.stars.size():
		var id: int = finds.stars[i]
		var owner: String = finds.owners[id]
		var label: String = Expedition.STAR_NAMES[i].to_upper()
		var status: String = "SEND" if send else "LOCATE"
		if owner == "":
			status = "YOURS"
		elif owner != "-":
			status = Commanders.name_of(owner).to_upper()
			if not finds.reading(id):
				status += " · TALK"
			elif ops.diplomacy.sharing(owner):
				status += " %ds" % ops.diplomacy.seconds(owner)
			else:
				status += " · ALLY"
		var key: String = "star%d" % i
		var button: FieldHUD.FieldKey = controls[key]
		shown.append(key)
		button.show()
		button.position = p + Vector2(i * (w + 6), 0)
		button.size = Vector2(w, 42 if compact else 47)
		var text: String = label + " / " + status
		button.tooltip_text = text
		if "accessibility_name" in button:
			button.set("accessibility_name", text)
		var ink: Color = _star_ink(id)
		OrbitUI.key(self, button, ink, false, false)
		var mark: Vector2 = button.position + Vector2(w - 18, 15)
		if finds.reading(id):
			draw_polyline(PackedVector2Array([mark + Vector2(-5, 0), mark + Vector2(-1, 4), mark + Vector2(6, -4)]), ink, 2.0, true)
		else:
			_pin(mark, 6, ink)
		_text(button.position + Vector2(12, 17), label, 14, ink, FieldHUD.FACE)
		_text(button.position + Vector2(12, 34), status, 12, IVORY)


func _drop_card(finds: Expedition) -> void:
	var owner: String = finds.owners[finds.drop]
	var open: bool = owner == "-" and run.result.is_empty()
	var tint: Color = MARINE if open or owner.is_empty() else FieldHUD.ORANGE
	var box: Rect2 = Rect2(12, field.end.y + 6, size.x - 24, 64) if compact else Rect2(field.position.x, field.end.y + 10, field.size.x, 76)
	if open:
		var marker: Vector2 = _map(finds.points[finds.drop])
		draw_circle(marker, 16, DARK)
		var phase: float = sin(run.elapsed * 2.5) if OrbitUI.motion else 0.0
		draw_circle(marker, 19.0 + phase * 2.0, Color(MARINE, 0.54), false, 1.3, true)
		draw_arc(marker, 15, -PI * 0.38, PI * 1.38, 40, MARINE, 2, true)
		_pin(marker, 10, GOLD)
		_pin(marker, 4, DARK)
	OrbitUI.plate(self, box, Color("10151dfa"), Color(tint, 0.65))
	var p: Vector2 = box.position + Vector2(12, 19 if compact else 24)
	var boost: String = Expedition.BOOSTS[finds.kit]
	var head: String = "%s   /   DEAD DROP   /   %s" % [finds.sender(), boost]
	var message: String = FrontierDispatch.DROP_NOTES[finds.ending]
	if open:
		var action: String = "LOCATE" if ops.squad.fighters().is_empty() else "RECOVER"
		var button: Rect2 = Rect2(box.end.x - 102, box.get_center().y - 22, 92, 44)
		_button("drop", action, button, true, "First fighter here wins " + boost + " for its fleet until departure.")
		if "accessibility_name" in controls.drop:
			controls.drop.accessibility_name = action + " / " + head + " / " + message
		if prompt:
			message = prompt
	else:
		var status: String = "RECOVERED" if owner.is_empty() else ("MISSED" if owner == "-" else Commanders.name_of(owner).to_upper() + " WON")
		head = "%s   /   %s   /   %s" % [finds.sender(), status, boost]
	_text(p, head, 12 if compact else 14, tint)
	var width: float = box.size.x - (122 if open else 24)
	draw_multiline_string(FieldHUD.MONO, p + Vector2(0, 18 if compact else 22), message, HORIZONTAL_ALIGNMENT_LEFT, width, 12 if compact else 13, 2, IVORY)
	if not compact and open and FieldHUD.MONO.get_string_size(message, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x < width:
		_text(p + Vector2(0, 41), "First fighter there keeps the upgrade until departure.", 12, FAINT)


func _progress(p: Vector2, width: float) -> void:
	var h: int = 16 if compact else 23
	var stock: String = "%d / %d" % [ceili(run.remaining), run.limit]
	_text(p, PlanetRun.ORES[run.terrain_id].to_upper() + "   /   %d CR" % run.ore_value, 14 if compact else 17, FAINT, FieldHUD.FACE)
	_text(p + Vector2(width - stock.length() * 9.1, 0), stock, 15, GOLD)
	draw_rect(Rect2(p + Vector2(0, 9), Vector2(width, 5)), Color("533e2a"))
	draw_rect(Rect2(p + Vector2(0, 9), Vector2(width * run.remaining / run.limit, 5)), GOLD)
	var note: String = "When reserves run dry, the biggest share wins."
	if run.result != "":
		note = "%s   /   Rank %d   /   +%d XP" % [run.result, run.placement(), run.award]
	elif run.remaining <= 0:
		note = "Last cargo due in %ds" % ceili(run.grace)
	elif run.open_conflict:
		note = "Lead output or seize the Vault and rival cores."
	if run.frontier and run.result.is_empty():
		note = Frontier.clock(run.effective_left) + "  " + run.progress(ops)
	_text(p + Vector2(0, 18 + h), note, 13, IVORY)


func _technologies(p: Vector2, width: float) -> void:
	_text(p, "FIELD TIME HELD    /    PLANETARY TECH", 13, MARINE)
	p.y += 18 if compact else 25
	_text(p, "Complete mission 02 to keep each upgrade.", 13, IVORY)
	for id: int in PlanetRun.WORLDS.size():
		var known: bool = run.has_tech(id)
		var tint: Color = MARINE if known else GOLD
		p.y += (31 if compact else 55) if id == 0 else (42 if compact else 72)
		var icon: Vector2 = p + Vector2(8, 2)
		OrbitUI.glyph(self, [9, 10, 11, 12, 13, 14][id], icon, 24, tint)
		if known:
			draw_circle(icon + Vector2(9, -11), 3, MARINE)
		_text(p + Vector2(25, 0), PlanetRun.TECH_NAMES[id].to_upper(), 15 if compact else 17, IVORY, FieldHUD.FACE)
		var planet: String = PlanetRun.WORLDS[id].to_upper()
		_text(p + Vector2(width - planet.length() * 7.9, 0), planet, 13, tint)
		var source: String = "ACTIVE" if known else str(PlanetEvents.QUESTS[id][1].title)
		_text(p + Vector2(25, 17 if compact else 23), source + "   /   " + PlanetRun.TECH_EFFECTS[id], 13, MARINE if known else FAINT)


func _missions(p: Vector2, width: float) -> void:
	var events: PlanetEvents = ops.events
	var advance: int = 23 if compact else 36
	_text(p, "EXPEDITION   %02d / 03" % mini(3, events.completed + 1), 13, GOLD)
	var tech: int = run.terrain_id
	var known: bool = run.has_tech(tech)
	var find: String = ("ACTIVE  " if known else "02  ·  ") + PlanetRun.TECH_NAMES[tech]
	_text(p + Vector2(width - FieldHUD.MONO.get_string_size(find, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x, 0), find, 13, MARINE if known else GOLD)
	_text(p + Vector2(0, advance + 2), events.title().to_upper(), 21 if compact else 28, IVORY, FieldHUD.FACE)
	_text(p + Vector2(0, advance * 2), events.brief() if run.result == "" else "Settled. Further expeditions grant no XP.", 12, FAINT)
	var w: float = (width - 16) / 3.0
	if events.site.is_finite() and run.result == "":
		var y: float = p.y + advance * 2 + (10 if compact else 21)
		var height: float = 35 if compact else 42
		_button("locate", "LOCATE", Rect2(p.x, y, w, height))
		if not events.recording():
			_button("solo", "SEND SOLO", Rect2(p.x + w + 8, y, w, height), true)
			_button("allies", "WITH ALLY", Rect2(p.x + (w + 8) * 2, y, w, height))
	var line: Vector2 = p + Vector2(0, 115 if compact else 179)
	_text(line, events.forecast().to_upper(), 16 if compact else 19, GOLD, FieldHUD.FACE)
	_text(line + Vector2(0, 21 if compact else 28), events.impact(), 14, IVORY)
	if not compact:
		_text(line + Vector2(0, 77), "CACHES    %d / %d" % [ops.expedition.owners.count(""), Expedition.COUNT], 15, MARINE)
		_text(line + Vector2(0, 105), "Tap a gold diamond to send a fighter.", 14, FAINT)
		var note: String = "Next landing   /   " + run.destination_name(run.planned) if run.planned >= 0 else "Allied expeditions pay both crews."
		_text(line + Vector2(0, 133), note, 14, FAINT)


func _ranking(p: Vector2, width: float) -> void:
	var gap: int = 17 if compact else 27
	var stat: int = 12 if compact else 14
	var roster: Array[int] = []
	for i: int in run.shares.size():
		roster.append(i)
	roster.sort_custom(func(a: int, b: int) -> bool: return run.shares[a] > run.shares[b])
	_text(p, "CREW               HAULED       SHARE", stat, FAINT)
	for n: int in roster.size():
		var id: int = roster[n]
		var at: Vector2 = p + Vector2(0, gap * (n + 1))
		var ally: bool = id > 0 and Commanders.allied("", Commanders.IPS[id - 1])
		_text(at, "%d  %s%s" % [run.placement(id), Commanders.NAMES[id], " +" if ally else ""], stat, Commanders.COLORS[id])
		_text(at + Vector2(stat * 11.4, 0), str(run.delivered[id]), stat)
		_text(at + Vector2(stat * 19.2, 0), str(run.shares[id]), stat, GOLD)
		var length: float = (width - 315) * run.shares[id] / maxi(1, run.shares.max())
		draw_rect(Rect2(at + Vector2(315, -8), Vector2(length, 5)), Commanders.COLORS[id])
	if not compact:
		if run.result != "":
			_text(p + Vector2(0, 241), "Next landing   /   +%d CR rank grant" % run.grant, 14, MARINE)
			var news: String = "Keep alliances and AEGIS orders."
			if run.award > 0 and run.level > run.rank and run.rank <= PlanetRun.RESEARCH.size():
				news = "Unlocked   /   " + PlanetRun.RESEARCH[run.rank - 1]
				if run.level > run.rank + 1 and run.rank < PlanetRun.RESEARCH.size():
					news += " + " + PlanetRun.RESEARCH[run.rank]
			_text(p + Vector2(0, 261), news, 14, MARINE)
		else:
			_text(p + Vector2(0, 241), "+  Allied crews split pooled output.", 14, FAINT)
			_text(p + Vector2(0, 261), "Changes apply to future deliveries.", 14, FAINT)
	if run.result.is_empty():
		var y: float = journal.end.y - (96 if compact else 142)
		_button("pool", "POOL   %d%%   >" % run.pooling, Rect2(p.x, y, width * 0.5 - 4, 35), false, "Divide this share of new loads equally with your allies.")
		if GameState.bot_count:
			_button("pacts", "DIPLOMACY", Rect2(p.x + width * 0.5 + 4, y, width * 0.5 - 4, 35))


func _draw() -> void:
	if not visible or not GameState.campaign:
		return
	shown.clear()
	if radio and log_page:
		_archive(past[-log_page])
	else:
		_terrain()
	draw_rect(Rect2(0, 0, size.x, 51), Color(DARK, 0.92))
	draw_line(Vector2(0, 51), Vector2(size.x, 51), Color(GOLD, 0.5))
	var title: String = run.title.to_upper()
	_text(Vector2(18, 33), title, 19 if compact else 23, IVORY, FieldHUD.FACE)
	var rank: String = "LV %d" % run.level if compact else "WORLD %02d    /    LEVEL %d    ·    %d / %d XP" % [run.number, run.level, run.xp % PlanetRun.RANK_STEP, PlanetRun.RANK_STEP]
	if not compact:
		_text(Vector2(size.x - 614, 32), rank, 14, GOLD)
	_button("galaxy", "GALAXY 8", Rect2(size.x - 212, 8, 99, 35))
	_button("field", "FIELD", Rect2(size.x - 106, 8, 92, 35))
	OrbitUI.plate(self, journal, Color("10151dfc"), GOLD)
	var width: float = journal.size.x - 36
	var p: Vector2 = journal.position + Vector2(18, 13 if compact else 22)
	var tab: float = (width - 18) / 4.0 if run.frontier else (width - 12) / 3.0
	var h: int = 34 if compact else 43
	var x: float = p.x
	if run.frontier:
		_button("charter", "CLAIM", Rect2(x, p.y, tab, h), charter)
		x += tab + 6
	_button("missions", "TASKS" if run.frontier else "MISSIONS", Rect2(x, p.y, tab, h), not charter and not standings and not research)
	_button("standings", "RANK" if run.frontier else "STANDINGS", Rect2(x + tab + 6, p.y, tab, h), standings)
	_button("tech", "TECH", Rect2(x + 2 * tab + 12, p.y, tab, h), research, "View planetary discoveries and hold field time.")
	if research:
		_technologies(p + Vector2(0, h + (23 if compact else 39)), width)
	elif charter:
		_claim(p + Vector2(0, h + 14), width)
	else:
		_journal(p, h, width)
	for id: String in controls:
		if id not in shown:
			controls[id].hide()


func _departure(p: Vector2, width: float, y: float, h: int) -> void:
	var game: RelayField = hud.game
	var route: String = game.course_name if game.course_name else run.destination_name(game.next_route())
	var auto: bool = ops.advisor.autoplay
	var status: String = "HOLD" if run.cruise else "RESUME"
	if game.transferring():
		status += " · %ds" % ceili(game.transfer_left)
	elif not run.saved:
		status = "SAVE ERROR"
	elif run.cruise:
		status = "ON HOLD"
	var gap: float = 131 if auto else 0
	_button("depart", "FLY TO " + route.to_upper(), Rect2(p.x, y, width - gap, h), true, "Launch now with your current AEGIS orders.")
	if auto:
		_button("cruise", status, Rect2(p.x + width - 124, y, 124, h), false, "Stop or resume automatic travel. P pauses the match.")
	if run.frontier and charter:
		_button("next", "CHANGE DESTINATION    [8]", Rect2(p.x, y - h - 6, width, h))
	elif not run.saved:
		_text(p + Vector2(0, y - p.y - 7), "Career save failed. Check local storage.", 12, FieldHUD.RED)


func _claim(p: Vector2, width: float) -> void:
	var info: Dictionary = run.chart
	var done: bool = not run.result.is_empty()
	var accent: Color = (MARINE if run.secured else FieldHUD.ORANGE) if done else info.tint
	var height: float = 56 if compact else 114
	var box: Rect2 = Rect2(p, Vector2(width, height))
	var record: Dictionary = past[-log_page] if radio and log_page > 0 else {}
	if not record:
		var frame: Vector2 = Vector2((run.biome % 3) * 512 + 4, (run.biome / 3) * 512 + 136)
		var band: float = height * 504 / width
		draw_texture_rect_region(FrontierDispatch.ART, box, Rect2(frame, Vector2(504, band)))
		var wash: Color = Color("10121df2")
		draw_polygon(PackedVector2Array([p, p + Vector2(width, 0), box.end, p + Vector2(0, height)]), PackedColorArray([wash, Color(wash, 0.06), Color(wash, 0.44), wash]))
	if radio:
		_radio_log(p, width, height, record)
		return
	_button("radio", "FLIGHT LOG", Rect2(box.end.x - 101, p.y + (9 if compact else 14), 92, 36), false, "Review this landing and the last eight Frontier results, decisions and rewards.")
	var title: String = ("CLAIM SECURED" if run.secured else "CLAIM LOST") if done else info.mode.to_upper()
	_text(p + Vector2(12, 17 if compact else 29), "SECTOR %03d   /   %s" % [info.sector, info.trait.to_upper()], 12, accent)
	_text(p + Vector2(12, 44 if compact else 70), title, 23 if compact else 29, IVORY, FieldHUD.FACE)
	var line: float = height + (19 if compact else 32)
	var detail: String = info.story
	var stars: bool = not ops.expedition.stars.is_empty()
	if stars:
		detail = "Firebird needs one star from you. Allies or live intel can supply the rest." if GameState.bot_count else "Tap a star to send a fighter. Heart, Wing and Tail trace the way home."
		if ops.expedition.star_count() == 3 and not ops.expedition.star_count(true):
			detail = "All three readings are borrowed. Recover five caches with your own crew."
		if prompt:
			detail = prompt
	if not done and info.path == Frontier.Path.SIEGE:
		var warning: String = ops.battle.challenge_status()
		if warning:
			detail = warning + ".\nDefend the outpost or negotiate a truce."
	if done:
		detail = Frontier.EPILOGUES[info.path] if run.secured else "The fleet leaves orbit with its survey logs. A new claim is already on the receiver."
		if run.firebird >= 0:
			detail = "The child names the constellation Firebird. Its tail points to a gap in the storm. The fleet slips through."
			if run.firebird > 0:
				detail = "Three stars light up on the bridge. Your partners call it Firebird. For one night every ship flies under its wings."
		if info.path == Frontier.Path.RUSH:
			detail = run._objectives(ops) + "\n" + detail
	draw_multiline_string(FieldHUD.MONO, p + Vector2(0, line), detail, HORIZONTAL_ALIGNMENT_LEFT, width, 12 if compact else 14, 3 if compact else 4, IVORY)
	line += 54 if compact else 87
	if done:
		_text(p + Vector2(0, line), "%s   /   +%d XP" % [run.result.to_upper(), run.award], 14 if compact else 19, accent, FieldHUD.FACE)
		var stats: String = "Streak %d   /   Best %d   /   Level %d" % [run.chain, run.best_chain, run.level]
		_text(p + Vector2(0, line + (22 if compact else 31)), stats, 13, GOLD)
		if not compact:
			_text(p + Vector2(0, line + 69), "CREW READY    /    " + FrontierDispatch.CREWS[info.path].to_upper() if run.secured else "CHARTER SEALS", 13, FAINT)
			_seals(p + Vector2(0, line + 104), width)
		if not run.saved:
			_text(p + Vector2(0, line + (42 if compact else 148)), "Career save failed. Check local storage.", 12, FieldHUD.RED)
		_departure(p, width, journal.end.y - (46 if compact else 68), 34 if compact else 43)
		return
	var step: int = 21 if compact else 33
	var clock: String = Frontier.clock(run.effective_left)
	var fraction: float = run.effective_left / (info.minutes * 60)
	var progress: String = clock + "   /   " + run.progress(ops)
	var goal: String = info.goal
	if stars:
		line -= 21 if compact else 24
		progress = clock + "  " + run.progress(ops)
	elif info.path == Frontier.Path.OBSERVATORY:
		goal = "Radar online + 5 caches + 2 expeditions"
	if run.holding_grid:
		var siege: bool = info.path == Frontier.Path.SIEGE
		var live: bool = Frontier.power_ready(ops, siege)
		accent = MARINE if live else GOLD
		goal = "Power 2 turrets + outpost" if siege else "Power radar + outpost"
		fraction = run.uplink / run.hold_target()
		progress = run.progress(ops)
		var time_left: String = ("DRY  " if run.remaining <= 0.0 else "LEFT  ") + clock
		var pace: String = "+1/s" if live else ("−0.5/s" if run.uplink > 0 else "WAITING")
		var urgent: bool = run.remaining <= 0.0 or run.effective_left < run.hold_target() - run.uplink
		draw_string(FieldHUD.MONO, p + Vector2(0, line), time_left, HORIZONTAL_ALIGNMENT_RIGHT, width, 13, FieldHUD.RED if urgent else IVORY)
		draw_string(FieldHUD.MONO, p + Vector2(0, line + step), pace, HORIZONTAL_ALIGNMENT_RIGHT, width, 13, accent)
	_text(p + Vector2(0, line), goal, 13, GOLD)
	_text(p + Vector2(0, line + step), progress, 13, accent)
	var bar: Vector2 = p + Vector2(0, line + step + (6 if compact and stars else 9))
	draw_rect(Rect2(bar, Vector2(width, 3)), Color("483d37"))
	draw_rect(Rect2(bar, Vector2(width * fraction, 3)), accent)
	if stars:
		_readings(bar + Vector2(0, 5 if compact else 15), width)
	else:
		_text(p + Vector2(0, line + step * 2 + 11), info.effect, 12, FAINT)
	var h: int = 35 if compact else 43
	var y: float = journal.end.y - (47 if compact else 68)
	var calling: bool = run.seals > 0 and run.crew < 0
	var who: int = selected_crew if calling else run.crew
	var label: String = "CHARTER SEALS    /    STREAK %d" % run.chain
	var hint: String = "Win a seal to call its crew on later planets."
	if who >= 0:
		label = ("ONE CALL   /   " if calling else "CALLED   /   ") + FrontierDispatch.CREWS[who].to_upper()
		hint = hud.game.dispatch.benefit(who)
	if not compact:
		_text(Vector2(p.x, y - 110), label, 13, GOLD)
	if not compact or who >= 0:
		_seals(Vector2(p.x, y - (43 if compact else 72)), width, calling)
	_text(Vector2(p.x, y - (8 if compact else 29)), hint, 12, MARINE if who >= 0 else FAINT)
	_button("tasks", "EXPEDITIONS", Rect2(p.x, y, width * 0.45 - 4, h))
	var action: Rect2 = Rect2(p.x + width * 0.45 + 4, y, width * 0.55 - 4, h)
	if calling and who >= 0:
		_button("call", "CALL " + FrontierDispatch.CREWS[who].to_upper(), action, true, "One crew per landing. " + hint)
	else:
		_button("return", "RETURN TO FIELD", action, true)


func _radio_log(p: Vector2, width: float, height: float, record: Dictionary) -> void:
	var dispatch: FrontierDispatch = hud.game.dispatch
	var info: Dictionary = archived_chart if record else run.chart
	var result: String = record.get("result", run.result)
	var crew: int = int(record.get("crew", run.crew))
	var tape: Array = FrontierDispatch.TAPES[int(record.get("tape", run.tape))]
	var origin: String = "LOG %d/%d" % [past.size() - log_page + 1, past.size()] if record else "CURRENT"
	_text(p + Vector2(12, 18 if compact else 28), "%s   /   SECTOR %03d" % [origin, info.sector], 12, GOLD)
	_text(p + Vector2(12, 44 if compact else 66), info.name.to_upper(), 19 if compact else 24, IVORY, FieldHUD.FACE)
	if log_page < past.size():
		_button("older", "OLDER", Rect2(p.x + width - 134, p.y + 10, 59, 36), false, "Previous Frontier landing")
	if log_page > 0:
		_button("newer", "NEWER" if log_page > 1 else "LIVE", Rect2(p.x + width - 69, p.y + 10, 59, 36), false, "Next landing")
	var status: String = "In progress"
	var tint: Color = GOLD
	if result:
		status = "%s +%d XP" % [result, record.get("award", run.award)]
		tint = MARINE if result in ["Charter fulfilled", "Cores secured"] else FieldHUD.ORANGE
	var summary: String = "%s · %s · %s" % [info.mode, Frontier.clock(record.get("elapsed", run.elapsed)), status]
	var progress: String = record.progress if record else run._objectives(ops)
	var contacted: bool = record.get("elapsed", run.elapsed) >= FrontierDispatch.TIMES[0]
	var byline: String = tape[0].to_upper() if contacted else "RADIO"
	if crew >= 0:
		byline += "   /   CREW   " + FrontierDispatch.CREWS[crew].to_upper()
	if not compact:
		var bots: int = int(record.get("bots", GameState.bot_count))
		var opponents: String = "SOLO" if not bots else ("1 RIVAL" if bots == 1 else "%d RIVALS" % bots)
		var conditions: String = "%s   /   %s   /   %d CR PER ORE" % [info.trait.to_upper(), opponents, record.get("price", info.price)]
		_text(p + Vector2(12, 98), conditions, 12, GOLD)
	if record:
		draw_line(p + Vector2(0, height), p + Vector2(width, height), Color(GOLD, 0.3))
	_text(p + Vector2(0, height + (17 if compact else 29)), summary, 12 if compact else 13, tint)
	_text(p + Vector2(0, height + (35 if compact else 54)), progress, 12 if compact else 13, IVORY)
	_text(p + Vector2(0, height + (55 if compact else 95)), byline, 12 if compact else 15, GOLD, FieldHUD.FACE)
	var row: int = 65 if compact else 108
	for i: int in 2:
		var pos: Vector2 = p + Vector2(0, height + (73 if compact else 123) + i * row)
		var entry: Dictionary = dispatch.receipt(i, record)
		var head: String = "TAPE %s   /   " % ("A" if i == 0 else "B")
		var action: String = "Charter ended" if result else "Due at " + Frontier.clock(FrontierDispatch.TIMES[i])
		var glyph: int = 8
		if entry:
			head += entry.author + "   /   " + Frontier.clock(entry.at)
			action = entry.action
			glyph = entry.icon
			_text(pos + Vector2(41, 37 if compact else 57), entry.outcome, 12, MARINE)
		elif not record and dispatch.pending() == i:
			head += "HELD" if dispatch.opened else "INCOMING"
			action = "Return to the field to reply"
		else:
			head += "NO REPLY" if result else "STANDBY"
		OrbitUI.glyph(self, glyph, pos + Vector2(15, 20), 27, MARINE if entry else FAINT)
		_text(pos + Vector2(41, 0), head, 12, GOLD if entry else FAINT)
		_text(pos + Vector2(41, 19 if compact else 30), action, 15 if compact else 17, IVORY, FieldHUD.FACE)
		if not i:
			var line: int = 46 if compact else 79
			draw_line(pos + Vector2(0, line), pos + Vector2(width, line), Color(GOLD, 0.3))
	var y: float = journal.end.y - (47 if compact else 68)
	var h: int = 35 if compact else 43
	var reply: bool = dispatch.pending() >= 0
	_button("radio", "BACK TO CLAIM", Rect2(p.x, y, width / 2 - 4, h), not reply)
	_button("respond" if reply else "return", "READ TAPE" if reply else "RETURN TO FIELD", Rect2(p.x + width / 2 + 4, y, width / 2 - 4, h), reply)


func _seals(p: Vector2, width: float, calling: bool = false) -> void:
	for i: int in Frontier.MODES.size():
		var earned: bool = (run.seals & (1 << i)) != 0
		var at: Vector2 = p + Vector2((i + 0.5) * width / 6, 0)
		var active: bool = i == (selected_crew if calling else (run.crew if run.crew >= 0 and not run.result else run.chart.path))
		hud_badge(at, [0, 3, 7, 12, 8, 11][i], earned, active)
		var key: String = "crew%d" % i
		var seal: FieldHUD.FieldKey = controls[key]
		shown.append(key)
		seal.position = at - Vector2(23, 23)
		seal.size = Vector2(46, 46)
		seal.visible = true
		seal.disabled = not (calling and earned)
		seal.text = Frontier.MODES[i]
		seal.tooltip_text = FrontierDispatch.CREWS[i] + "  /  " + hud.game.dispatch.benefit(i) if earned else "Win " + Frontier.MODES[i] + " to unlock " + FrontierDispatch.CREWS[i]
		if calling and earned and seal.is_hovered():
			draw_arc(at, 21, 0, TAU, 40, MARINE, 2.0, true)


func hud_badge(at: Vector2, glyph: int, earned: bool, active: bool) -> void:
	var color: Color = GOLD if earned else Color("8c8886")
	draw_circle(at, 19, Color(color, 0.12))
	draw_arc(at, 19, 0, TAU, 40, color, 1.2, true)
	OrbitUI.glyph(self, glyph, at, 22, color)
	if active:
		var spin: float = Time.get_ticks_msec() * 0.0015 if OrbitUI.motion else 0.0
		draw_arc(at, 23, spin, spin + PI * 1.6, 34, MARINE, 2.0, true)


func _journal(p: Vector2, h: int, width: float) -> void:
	_progress(p + Vector2(0, h + (24 if compact else 37)), width)
	var section: Vector2 = p + Vector2(0, 111 if compact else 164)
	if standings:
		if FieldOperations.kharos() and run.result == "Seams depleted" and run.placement() > 1:
			var behind: int = run.shares.max() - run.shares[0]
			_text(section, "%d behind · Next time, escort loads" % behind, 13, GOLD)
			section.y += 18
		_ranking(section, width)
	else:
		_missions(section, width)
	var y: float = journal.end.y - (46 if compact else 68)
	if run.result != "":
		if not compact or not standings or GameState.bot_count <= 6:
			_departure(p, width, y, h)
		else:
			_button("next", "CHOOSE NEXT PLANET    >", Rect2(p.x, y, width, h), true)
		if not run.saved:
			controls.next.tooltip_text = "Career save failed. Check local storage."
	elif prompt != "":
		_text(Vector2(p.x, y + 15), prompt.left(52), 12, GOLD)
	elif run.protected and GameState.bot_count:
		_button("conflict", "CONFIRM WAR" if confirmation else "OPEN CONFLICT", Rect2(p.x + width - 150, y, 150, h), confirmation)
		_text(Vector2(p.x, y + h * 0.62), "Unlocks war for all crews" if confirmation else "Peaceful settlement", 13, FieldHUD.RED if confirmation else MARINE)
	else:
		_text(Vector2(p.x, y + h * 0.62), "Open conflict" if run.open_conflict else "Solo settlement", 15, GOLD)
		if run.open_conflict:
			_button("raid", "RAID CONTROL", Rect2(p.x + width - 150, y, 150, h))
