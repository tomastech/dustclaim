class_name MatchSetup
extends Control

signal requested(load_checkpoint: bool, faction: int, seed_value: int, extent: int, bots: int, level: int, format_id: int, teams: Array, pacts: Array)
signal cancelled()
signal galaxy_requested()
signal practice_requested()

const FACE: Font = preload("res://assets/textures/ChakraPetch-Bold.ttf")
const MONO: Font = preload("res://assets/textures/JetBrainsMono.ttf")
const PANORAMA: Texture2D = preload("res://assets/textures/landing.png")
const LANDFALLS: Texture2D = preload("res://assets/textures/landfalls.png")
const SYMBOL: Texture2D = preload("res://assets/textures/signal.svg")
const INK: Color = Color("0c1018")
const LIGHT: Color = Color("fff2d9")
const MUTED: Color = Color("bec1c8")
const ORANGE: Color = Color("ffab55")
const GOLD: Color = Color("f5c27b")
const SIGNAL: Color = Color("ff675c")
enum Glyph { ORBIT, RAID, LAYERS, CREW, DIAL, SOLO, TEAM, PACT, DICE, DISK, SHIP }
const CRESTS: Array[Color] = [ORANGE, Color("d6acfc"), Color("86e6cf")]
const PATHS: Array[String] = ["CAMPAIGN", "SKIRMISH"]
const BRIEFS: Array[String] = ["Mine the seams. Share your haul with allies.", "Follow the Ghost Trail and unlock the Vault."]
const PERKS: Array[String] = ["10% less damage to units", "10% faster movement", "10% faster extraction"]
const OPTIONS: Array = [
	["Small", "Standard", "Large", "XL", "Titan"], ["0", "1", "2", "3", "4", "5", "6", "7"], ["Easy", "Normal", "Hard"]
]
const LABELS: Array[String] = ["MAP SIZE", "RIVALS", "DIFFICULTY"]
const MODES: Array[String] = ["INDEPENDENT", "TEAMS", "ALLIANCES"]
const TACTICS: Array[String] = [
	"Direct control + AEGIS", "Hunts ore crawlers", "Fortifies close to home", "Contests rich deposits",
	"Strikes from the side", "Pressures structures", "Picks off wounded units", "Expands to distant veins"
]
var settings: Array = [[], [], []]
var campaign: bool = true
var destination: int = 0
var frontier: bool:
	get: return campaign and destination >= Frontier.FIRST
var frontier_key: BaseButton
var _survey: Dictionary = {}
var _survey_key: Vector3i = Vector3i(-1, -1, -1)
var planet_number: int = 1
var rank_level: int = 1
var rank_xp: int = 0
var rank_goal: int = 150
var paths: Array[BaseButton] = []
var formats: Array[BaseButton] = []
var members: Array[BaseButton] = []
var links: Array[BaseButton] = []
var roster_key: BaseButton
var roster: bool
var selected: int
var mode: int
var groups: Array[int] = []
var pacts: Array[int] = []
const PACE: Array[String] = ["Light raids from 9m", "Regular raids from 7m", "Heavy raids from 6m 30s"]

var faction: int
var rules: Array[int] = [1, 2, 1]
var seed_value: int
var first: bool
var message: String
var buttons: Array[BaseButton] = []
var shuffle: BaseButton
var back: BaseButton
var load_key: BaseButton
var start: BaseButton
var galaxy: BaseButton
var drill: BaseButton
var web_canvas: JavaScriptObject
var presets: AegisPresets
var preset_slot: int = -1
var preset_prev: BaseButton
var preset_next: BaseButton
var elapsed: float = 0.0
var wind: Vector2 = Vector2.ZERO
var motion_key: BaseButton
var _new_view: float = 0.0


# Keep the browser mixer and UI running while a different seed is built.
class Landing extends Control:
	var fraction: float = 0.0
	var deadline: int = 0

	func checkpoint(value: float, force: bool = false) -> void:
		if not force and Time.get_ticks_usec() < deadline:
			return
		fraction = value
		queue_redraw()
		await get_tree().process_frame
		deadline = Time.get_ticks_usec() + 8500

	func _draw() -> void:
		var id: int = GameState.planets.biome
		var crop: Vector2 = size * (500.0 / maxf(size.x, size.y))
		var center: Vector2 = Vector2((id % 3) * 512 + 256, (id / 3) * 512 + 256)
		var area: Rect2 = Rect2(Vector2.ZERO, size)
		draw_texture_rect_region(LANDFALLS, area, Rect2(center - crop * 0.5, crop))
		draw_rect(area, Color(INK, 0.60))
		var width: float = minf(440, size.x - 64)
		var pos: Vector2 = (size - Vector2(width, 0)) * 0.5
		draw_string(FACE, pos, "MAKING LANDFALL", HORIZONTAL_ALIGNMENT_CENTER, width, 26, LIGHT)
		draw_rect(Rect2(pos + Vector2.DOWN * 24, Vector2(width, 3)), Color(LIGHT, 0.24))
		draw_rect(Rect2(pos + Vector2.DOWN * 24, Vector2(width * fraction, 3)), GOLD)


func _process(delta: float) -> void:
	if not visible or not OrbitUI.motion or roster or size.y <= 0:
		return
	elapsed += delta
	wind = wind.lerp((get_local_mouse_position() / size - Vector2(0.5, 0.5)).clamp(-Vector2.ONE, Vector2.ONE), 1.0 - exp(-delta * 4.0))
	queue_redraw()


func _motion() -> void:
	OrbitUI.motion = not OrbitUI.motion
	wind = Vector2.ZERO
	elapsed = 0.0
	_new_view = 0.0
	queue_redraw()


func _ready() -> void:
	hide()
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	for i: int in PATHS.size():
		paths.append(_key(PATHS[i] + ". " + BRIEFS[i], _choose_path.bind(i)))
	for i: int in 3:
		buttons.append(_key(CommandParser.FACTIONS[i] + "   " + PERKS[i], _choose.bind(-1, i)))
	for row: int in 3:
		for i: int in OPTIONS[row].size():
			settings[row].append(_key(LABELS[row] + "   " + OPTIONS[row][i], _choose.bind(row, i)))
	for i: int in MODES.size():
		formats.append(_key(MODES[i], _format.bind(i)))
	for i: int in Commanders.NAMES.size():
		members.append(_key(Commanders.NAMES[i], _select.bind(i)))
		links.append(_key("Set side for " + Commanders.NAMES[i], _assign.bind(i)))
	roster_key = _key("Toggle commanders and battlefield", _roster)
	shuffle = _key("Randomize map seed", _roll)
	back = _key("Back to game", cancelled.emit)
	load_key = _key("Load checkpoint", _submit.bind(true))
	start = _key("Start game", _submit.bind(false))
	if OS.has_feature("web"):
		var window: JavaScriptObject = JavaScriptBridge.get_interface("window")
		OrbitUI.motion = not window.matchMedia("(prefers-reduced-motion: reduce)").matches
	motion_key = _key("Toggle interface motion", _motion)
	galaxy = _key("Choose a planet on the galaxy map", galaxy_requested.emit)
	drill = _key("Practice on Kharos IV. Kinetix, temporary progress, no career changes.", practice_requested.emit)
	drill.tooltip_text = "Try the crossing with Kinetix. Practice leaves your campaign and save intact."
	frontier_key = _key("Toggle between original and frontier planets", _frontier)
	frontier_key.tooltip_text = "Switch between the original and frontier sectors. Open Galaxy for all destinations.   [F]"
	preset_prev = _key("Previous AEGIS preset", _cycle_preset.bind(-1))
	preset_next = _key("Next AEGIS preset", _cycle_preset.bind(1))
	resized.connect(queue_redraw)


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


func open(initial: bool) -> void:
	_new_view = elapsed
	first = initial
	preset_slot = -1
	back.visible = not first
	load_key.visible = first and FileAccess.file_exists(GameState.SAVE_PATH)
	faction = CommandParser.FACTIONS.find(GameState.syndicate)
	rules = [CampaignState.SIZES.find(GameState.map_size), GameState.bot_count, GameState.difficulty]
	mode = GameState.mode
	roster = false
	selected = 0
	groups.clear()
	if mode == Commanders.Mode.TEAMS:
		groups.assign(GameState.teams)
	pacts = GameState.pacts.duplicate()
	_resize_teams()
	_roll()
	show()
	start.grab_focus()


func _cycle_preset(step: int) -> void:
	if presets == null:
		return
	for i: int in AegisPresets.SLOTS + 1:
		preset_slot = posmod(preset_slot + step + 1, AegisPresets.SLOTS + 1) - 1
		if preset_slot == -1 or presets.filled(preset_slot):
			break
	start.grab_focus()
	queue_redraw()


func _choose_path(id: int) -> void:
	_new_view = elapsed
	campaign = id == 0
	start.grab_focus()
	report("")


func _frontier() -> void:
	destination += -Frontier.FIRST if frontier else Frontier.FIRST
	_new_view = elapsed
	report("")


func _chart() -> Dictionary:
	var key: Vector3i = Vector3i(destination, GameState.planets.next_sector, rules[1])
	if key != _survey_key:
		_survey_key = key
		_survey = Frontier.chart(key.x, key.y, key.z)
	return _survey


func _roll() -> void:
	var previous: int = seed_value
	seed_value = randi() & 0x7fffffff
	while seed_value == previous or seed_value == GameState.world_seed:
		seed_value = randi() & 0x7fffffff
	report("")


func report(text: String) -> void:
	message = text
	queue_redraw()


func _choose(row: int, index: int) -> void:
	report("")
	if row < 0:
		faction = index
		return
	var count: int = rules[1]
	rules[row] = index
	if row == 1 and index > CampaignState.MAX_BOTS[rules[0]]:
		while index > CampaignState.MAX_BOTS[rules[0]]:
			rules[0] += 1
		report("Map enlarged to fit %d bots." % index)
	if row == 0 and count > CampaignState.MAX_BOTS[index]:
		rules[1] = CampaignState.MAX_BOTS[index]
		report("This map fits up to %d bots." % rules[1])
	if rules[1] != count:
		_resize_teams()
		if rules[1] == 0:
			mode = Commanders.Mode.FREE


func _resize_teams() -> void:
	var total: int = rules[1] + 1
	groups.resize(total)
	pacts.resize(total)
	for i: int in total:
		if groups[i] < 1 or groups[i] > total:
			groups[i] = 1 + i % 2
		pacts[i] &= (1 << total) - 1
	selected = mini(selected, rules[1])


func _format(choice: int) -> void:
	if rules[1] == 0:
		return
	mode = choice
	if not roster and choice != Commanders.Mode.FREE:
		_roster()
	report("")


func _roster() -> void:
	roster = not roster
	selected = 0
	report("")


func _select(slot: int) -> void:
	if mode == Commanders.Mode.TEAMS:
		_assign(slot)
	else:
		selected = slot
		queue_redraw()


func _assign(slot: int) -> void:
	if mode == Commanders.Mode.TEAMS:
		groups[slot] = groups[slot] % (rules[1] + 1) + 1
	elif mode == Commanders.Mode.ALLIANCES and slot != selected:
		pacts[selected] ^= 1 << slot
		pacts[slot] ^= 1 << selected
	queue_redraw()


func _submit(checkpoint: bool) -> void:
	var seed_id: int = _chart().seed if frontier else seed_value
	requested.emit(checkpoint, faction, seed_id, CampaignState.SIZES[rules[0]], rules[1], rules[2], mode,
		groups if mode == Commanders.Mode.TEAMS else [], pacts if mode == Commanders.Mode.ALLIANCES else [])


func _input(event: InputEvent) -> void:
	if not visible or not is_processing() or not event is InputEventKey or not event.pressed or event.echo:
		return
	if event.keycode == KEY_F and campaign and not roster:
		get_viewport().set_input_as_handled()
		_frontier()
	elif event.keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		if roster:
			_roster()
		elif not first:
			cancelled.emit()


func _text(at: Vector2, value: String, px: int, tint: Color, font: Font = MONO) -> void:
	draw_string(font, at.round(), value, HORIZONTAL_ALIGNMENT_LEFT, -1, px, tint)


func _center(rect: Rect2, value: String, px: int, tint: Color) -> void:
	var length: float = FACE.get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	_text(rect.get_center() + Vector2(-length / 2.0, px * 0.34), value, px, tint, FACE)


func _tile(key: BaseButton, rect: Rect2, selected: bool, tint: Color = GOLD, primary: bool = false) -> void:
	key.position = rect.position
	key.size = rect.size
	OrbitUI.key(self, key, tint, selected, primary, not primary and key != galaxy and key != load_key and key != back)


func _crest(center: Vector2, id: int, color: Color, radius: float) -> void:
	var scale_factor: float = radius / 24.0
	for direction: int in [-1, 1]:
		draw_set_transform(center, 0, Vector2(direction, 1) * scale_factor)
		var alloy: Color = color if direction == -1 else color.darkened(0.24)
		match id:
			0:
				draw_colored_polygon([Vector2(1,-19), Vector2(14,-14), Vector2(11,10), Vector2(1,21), Vector2(1,12), Vector2(6,7), Vector2(8,-9), Vector2(1,-12)], alloy)
				for i: int in 3:
					var a: Vector2 = Vector2(16-i, -12+i*7)
					draw_colored_polygon([a, a+Vector2(12-i*3,-5), a+Vector2(8-i*3,2), a+Vector2(-1,5)], alloy)
			1:
				draw_colored_polygon([Vector2(1,-22), Vector2(24,7), Vector2(10,17), Vector2(14,6), Vector2(1,-10)], alloy)
				draw_colored_polygon([Vector2(1,21), Vector2(12,4), Vector2(2,7)], alloy)
				draw_line(Vector2(15,-13), Vector2(25,1), color, 1.7, true)
			2:
				for i: int in 2:
					var arm: Vector2 = Vector2(14, 10 if i == 0 else -10)
					draw_arc(arm, 8.7, 0, TAU, 6, alloy, 3, true)
					draw_line(arm * 0.6, Vector2.ZERO, alloy, 3, true)
				draw_line(Vector2(1,-21), Vector2(1,21), color, 1.4, true)
	draw_set_transform(center, 0, Vector2.ONE * scale_factor)
	_diamond(Vector2.ZERO, 7.5, INK)
	_diamond(Vector2.ZERO, 5.2, LIGHT)
	_diamond(Vector2.ZERO, 2.8, color)
	draw_set_transform(Vector2.ZERO)


func _glyph(at: Vector2, id: int, tint: Color) -> void:
	draw_set_transform(at.round())
	match id:
		Glyph.ORBIT:
			draw_arc(Vector2.ZERO, 7.5, 0, TAU, 26, tint, 1.7, true)
			draw_line(Vector2(-11,5), Vector2(11,-5), tint, 1.7, true)
			draw_circle(Vector2(9,-4), 2.5, tint)
		Glyph.RAID:
			for sign_x: int in [-1,1]:
				draw_line(Vector2(-7*sign_x,8), Vector2(8*sign_x,-8), tint, 2, true)
				draw_line(Vector2(-8*sign_x,2), Vector2(-2*sign_x,8), tint, 2, true)
		Glyph.LAYERS:
			draw_colored_polygon([Vector2(-9,-3), Vector2(0,-8), Vector2(9,-3), Vector2(0,1)], tint)
			draw_polyline([Vector2(-9,1), Vector2(0,6), Vector2(9,1)], tint, 1.5, true)
		Glyph.CREW:
			for i: int in range(-1, 2):
				var p: Vector2 = Vector2(7*i, -4 + abs(i)*3)
				draw_circle(p, 2.8 if i == 0 else 2.0, tint, true, -1, true)
				draw_arc(p + Vector2(0,7), 3.4 if i == 0 else 2.5, PI, TAU, 8, tint, 2, true)
		Glyph.DIAL:
			draw_arc(Vector2(0,3), 8, PI, TAU, 22, tint, 2, true)
			draw_line(Vector2(0,3), Vector2(5,-5), SIGNAL, 2, true)
			draw_circle(Vector2(0,3), 2, tint)
		Glyph.SOLO:
			draw_colored_polygon([Vector2(-8,8), Vector2(0,-9), Vector2(8,8), Vector2(0,4)], tint)
		Glyph.TEAM:
			for i: int in 2:
				var p: Vector2 = Vector2(i*7-8, -6+i*3)
				draw_rect(Rect2(p, Vector2(6,10)), tint)
				draw_line(p, p+Vector2(0,14), tint, 2)
		Glyph.PACT:
			for i: int in [-1,1]:
				draw_arc(Vector2(4*i,0), 5.9, 0, TAU, 20, tint, 2, true)
		Glyph.DICE:
			draw_set_transform(at, -0.3)
			draw_rect(Rect2(-8,-8,16,16), tint, false, 1.6, true)
			for i: int in 3:
				draw_circle(Vector2.ONE * (i-1)*4.0, 1.6, tint, true, -1, true)
		Glyph.DISK:
			draw_polyline([Vector2(-8,1),Vector2(-8,7),Vector2(8,7),Vector2(8,1)], tint, 2)
			draw_line(Vector2(0,-8),Vector2(0,2),tint,2)
			draw_polyline([Vector2(-5,-2), Vector2(0,3), Vector2(5,-2)], tint, 2, true)
		Glyph.SHIP:
			draw_colored_polygon([Vector2(-10,6), Vector2(0,-10), Vector2(10,6), Vector2(0,2)], tint)
			draw_line(Vector2(-6,9), Vector2(6,9), tint, 2)
	draw_set_transform(Vector2.ZERO)


func _caption(rect: Rect2, label: String, px: int, color: Color, icon: int) -> void:
	var w: float = FACE.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	if w + 35 <= rect.size.x:
		_glyph(rect.get_center() - Vector2(w * 0.5 + 6, 0), icon, color)
		rect.position.x += 14
	_center(rect, label, px, color)


func _draw_modes(area: Rect2, compact: bool) -> void:
	var stride: float = (area.size.x + 6) / 3.0
	for i: int in 3:
		var rect: Rect2 = Rect2(area.position + Vector2(i * stride, 0), Vector2(stride - 6, area.size.y))
		var key: BaseButton = formats[i]
		key.disabled = rules[1] == 0
		_tile(key, rect, i == mode and not key.disabled)
		_caption(rect, MODES[i], 14 if compact else 16, MUTED if key.disabled else (GOLD if mode == i else LIGHT), Glyph.SOLO + i)


func _waveform(origin: Vector2, width: float, color: Color) -> void:
	var bars: int = floori(width / 4.0)
	for i: int in bars:
		var phase: float = i * 0.39 - elapsed * 2.8
		var amp: float = absf(sin(phase) * cos(phase * 0.37 + 0.5) * sin(i * 1.17))
		var height: float = 1.5 + 9.0 * amp
		var at: Vector2 = origin + Vector2(4*i, 0)
		draw_line(at - Vector2(0, height), at + Vector2(0, height), SIGNAL if amp > 0.62 else color, 2.0)


func _draw_preset(area: Rect2, compact: bool) -> void:
	var empty: bool = presets == null or not range(AegisPresets.SLOTS).any(presets.filled)
	var title: String = "Standard" if empty else presets.title(preset_slot)
	var summary: String = "Save presets in-game with 4"
	var tint: Color = MUTED
	if not empty:
		var profile: Dictionary = presets.profile(preset_slot)
		var p: Dictionary = profile.priorities
		var limit: int = presets.opening_limit()
		if profile.reserve > limit:
			summary = "Refinery needs reserve at %d CR or less" % (limit - limit % 100)
			tint = ORANGE
		else:
			summary = "Exp %d  Def %d  Trade %d  Raid %d   %d CR" % [p.expansion, p.defense, p.trade, p.aggression, profile.reserve]
	var x: float = area.position.x
	var y: float = area.position.y
	for key: BaseButton in [preset_prev, preset_next]:
		key.disabled = empty
		if "accessibility_name" in key:
			key.set("accessibility_name", ("Previous" if key == preset_prev else "Next") + " AEGIS preset. Current " + title + ". " + summary)
		var rect: Rect2 = Rect2(x if key == preset_prev else area.end.x - 44, y, 44, area.size.y)
		_tile(key, rect, false)
		_center(rect, "<" if key == preset_prev else ">", 19, MUTED if empty else GOLD)
	_text(Vector2(x + 58, y + 19), "AEGIS  /  " + title, 15 if compact else 16, GOLD, FACE)
	_text(Vector2(x + 58, y + 38), summary, 12 if compact else 13, tint)
	var room: float = area.size.x - 132 - FACE.get_string_size("AEGIS  /  " + title, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x
	if room > 52.0:
		_waveform(Vector2(area.end.x - 56 - minf(room, 95), y + 13), minf(room, 95), Color(GOLD, 0.8))


func _draw_roster(x: float, top: float, width: float, compact: bool) -> void:
	_draw_modes(Rect2(x, top + 13, width, 42), compact)
	var instructions: Array[String] = [
		"Each commander lands independently.",
		"Tap a team number to cycle sides.",
		"Pick a name, then toggle their allies."
	]
	_text(Vector2(x, top + 81), instructions[mode], 13 if compact else 16, GOLD)
	if not compact:
		var caption: String = ["NO ALLIES", "SHARED SIGHT", "PACTS WITH  " + Commanders.NAMES[selected].to_upper()][mode]
		_text(Vector2(x + width - 193, top + 81), caption, 14, ORANGE, FACE)
	var step: int = 50 if compact else 52
	var button_width: float = 112 if compact else 190
	for i: int in rules[1] + 1:
		var rect: Rect2 = Rect2(x, top + 95 + step * i, width - button_width - 6, step - 5)
		var center: Vector2 = Vector2(x, rect.get_center().y)
		var tint: Color = Commanders.COLORS[i]
		var current: bool = mode == Commanders.Mode.ALLIANCES and selected == i
		members[i].disabled = mode == Commanders.Mode.FREE
		_tile(members[i], rect, current, tint)
		draw_line(center + Vector2(0, -13), center + Vector2(0, 13), tint, 3)
		if i == 0:
			_crest(center + Vector2(20, 0), faction, tint, 13)
		else:
			draw_arc(center + Vector2(20,0), 11, -PI/2, TAU - PI/2, 6, tint, 1.4, true)
			_text(center + Vector2(16, 5), str(i), 13, tint, FACE)
		var title: String = Commanders.NAMES[i].to_upper()
		var style: String = Commanders.TRAITS[i] + " " + Commanders.STYLES[i].to_lower()
		_text(center + Vector2(40, -1 if compact else 6), title, 17, tint, FACE)
		if compact:
			_text(center + Vector2(40, 15), style if i > 0 else CommandParser.FACTIONS[faction], 13, LIGHT)
		else:
			_text(center + Vector2(177, 5), Commanders.TRAITS[i], 15, LIGHT)
			_text(center + Vector2(360, 5), Commanders.STYLES[i].to_upper(), 16, tint, FACE)
			_text(center + Vector2(530, 5), TACTICS[i], 15, MUTED)
		var label: String = "PLAYER" if i == 0 else "BOT  %d" % i
		var active: bool = false
		if mode == Commanders.Mode.TEAMS:
			label = "TEAM %d   >" % groups[i]
			active = groups[i] == groups[0]
		elif mode == Commanders.Mode.ALLIANCES:
			active = (pacts[selected] & (1 << i)) != 0
			label = "SELECTED" if current else ("ALLY" if active else "RIVAL")
		var action: Rect2 = Rect2(rect.end.x + 6, rect.position.y, button_width, rect.size.y)
		links[i].disabled = current or mode == Commanders.Mode.FREE
		if "accessibility_name" in links[i]:
			links[i].set("accessibility_name", title + " " + label)
		_tile(links[i], action, active)
		_center(action, label, 15 if compact else 17, GOLD if active else (tint if current else LIGHT))


func _shade(rect: Rect2, a: Color, b: Color, vertical: bool = true) -> void:
	var points: PackedVector2Array = [rect.position, Vector2(rect.end.x, rect.position.y), rect.end, Vector2(rect.position.x, rect.end.y)]
	var colors: PackedColorArray = [a, a, b, b] if vertical else [a, b, b, a]
	draw_polygon(points, colors)


func _diamond(center: Vector2, radius: float, color: Color) -> void:
	draw_colored_polygon(PackedVector2Array([center + Vector2.UP * radius, center + Vector2.RIGHT * radius, center + Vector2.DOWN * radius, center + Vector2.LEFT * radius]), color)


func _header(x: float, compact: bool) -> void:
	var h: float = 49 if compact else 72
	draw_rect(Rect2(0, 0, size.x, h), Color("0c1018"))
	if not compact:
		for i: int in 10:
			var contour: PackedVector2Array = []
			for j: int in range(-10, ceili(size.x) + 10, 10):
				var t: float = (j - i * 6.0) * 0.023 + elapsed * 0.35
				contour.append(Vector2(j, h * 0.5 + 9.0 * sin(t) + 6.0 * cos(t * 0.37) + 4.5 * (i - 4.5)))
			draw_polyline(contour, Color(GOLD, 0.045), 1.0, true)
	var mark: float = 34 if compact else 52
	draw_texture_rect(SYMBOL, Rect2(x - 3, (h - mark) / 2, mark, mark), false)
	_text(Vector2(x + mark + 7, h / 2 + (6 if compact else 10)), "DUSTCLAIM", 19 if compact else 30, LIGHT, FACE)
	var level: String = "LV %d" % rank_level if compact else "LEVEL  %d" % rank_level
	var start_x: float = size.x - x - (156 if compact else 196)
	_text(Vector2(start_x, h * 0.5 + (0 if compact else -2)), level, 14 if compact else 16, GOLD, FACE)
	var xp: String = "%d / %d XP" % [rank_xp, rank_goal]
	_text(Vector2(size.x - x - MONO.get_string_size(xp, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x, h * 0.5 + (0 if compact else -2)), xp, 12, MUTED)
	var segment: float = (size.x - x - start_x) / 24
	var completion: float = 24 * float(rank_xp) / maxf(1, rank_goal)
	for i: int in 24:
		var bar: Rect2 = Rect2(start_x + i * segment, h * 0.5 + 7, segment - 1.5, 4)
		draw_rect(bar, Color("474035"))
		if completion > i:
			bar.size.x *= minf(1, completion - i)
			draw_rect(bar, GOLD)
	var stride: float = size.x / 2 if compact else 158.0
	var bottom: float = h + 40 if compact else h
	if compact:
		draw_rect(Rect2(0, h, size.x, bottom - h), Color("141921"))
	draw_line(Vector2(0, bottom), Vector2(size.x, bottom), Color(GOLD, 0.42))
	for i: int in 2:
		var key: BaseButton = paths[i]
		var rect: Rect2 = Rect2(size.x * 0.5 + (i - 1) * stride, h if compact else 0.0, stride, 40 if compact else h)
		key.position = rect.position
		key.size = rect.size
		var active: bool = campaign == (i == 0)
		if active or key.is_hovered() or key.has_focus():
			_shade(rect, Color(GOLD, 0.0), Color(GOLD, 0.15 if active else 0.09))
		if active:
			var c: Vector2 = Vector2(rect.get_center().x, bottom)
			draw_line(c - Vector2(stride * 0.4, 0), c + Vector2(stride * 0.4, 0), GOLD, 2.0)
			_diamond(c, 9.0, INK)
			_diamond(c, 6.0, GOLD)
			_diamond(c, 3.0, LIGHT)
		if key.has_focus():
			draw_polyline(OrbitUI.contour(rect.grow(-3), 9), MUTED, 1, true)
		_caption(rect, PATHS[i], 15 if compact else 18, LIGHT if active or key.is_hovered() else MUTED, Glyph.ORBIT if i == 0 else Glyph.RAID)


func _wake(area: Rect2) -> void:
	var color: Color = Color("ffd998")
	if frontier:
		color = _survey.tint
	elif campaign:
		color = [Color("ffcc80"), Color("ff893f"), Color("ddf9ff"), Color("ffe6a5"), Color("f5acff"), Color("8affe4")][destination]
	for i: int in 94:
		var depth: float = fmod(i * 0.4142, 1.0)
		var speed: float = (0.018 + depth * 0.058) * elapsed
		var u: float = fposmod(i * 0.618 + speed - wind.x * 0.04 * depth, 1.0)
		var v: float = fposmod(i * 0.191 - speed * 0.31 + 0.026 * sin(elapsed + i) - wind.y * 0.08, 1.0)
		var at: Vector2 = area.position + area.size * Vector2(u, v)
		var alpha: float = sin(v * PI) * sin(u * PI) * (0.62 + 0.34 * sin(i + elapsed * 1.5))
		if i % 4 == 0:
			draw_line(at, at + Vector2(9, -1) * depth, Color(color, alpha), 1.25, true)
		else:
			draw_circle(at, 0.72 + depth * 1.3, Color(color, alpha), true, -1, true)
			if depth > 0.67:
				draw_circle(at, 5.0, Color(color, alpha * 0.18), true, -1, true)
	if area.size.y < 190:
		return
	var t: float = fmod(0.39 + elapsed / 22.0, 1.0)
	var pos: Vector2 = area.position + area.size * Vector2(t, 0.37 + 0.18 * t) - wind * 10
	for n: int in 3:
		var ship: Vector2 = pos + Vector2(-absf(n - 1) * 40, (n - 1) * 14)
		var fade: float = smoothstep(0.13, 0.32, t) * (1.0 - smoothstep(0.70, 0.94, t))
		var tail: Vector2 = ship - Vector2(87, 12)
		draw_polygon(PackedVector2Array([tail, ship - Vector2(0, 1.4), ship + Vector2(0, 1.4)]), PackedColorArray([Color(color, 0.0), Color(color, 0.88 * fade), Color(color, 0.22 * fade)]))
		draw_colored_polygon(PackedVector2Array([ship + Vector2(16, 2), ship + Vector2(-3, -6), ship + Vector2(1, 0), ship + Vector2(-5, 5)]), Color(INK, fade))
		draw_circle(ship, 4.5, Color(color, 0.28 * fade), true, -1, true)
		draw_circle(ship, 1.8, Color(LIGHT, fade), true, -1, true)


func _landscape(x: float, split: float, bottom: float, compact: bool) -> void:
	var id: int = destination % Frontier.FIRST
	var y: float = 89 if compact else 72
	var width: float = size.x if compact else split + 44
	var area: Rect2 = Rect2(0, y, width, bottom - y)
	var art: Texture2D = LANDFALLS if campaign else PANORAMA
	var frame: Rect2 = Rect2(Vector2.ZERO, art.get_size())
	if campaign:
		frame = Rect2((id % 3) * 512 + 4, (id / 3) * 512 + 4, 504, 504)
	var enter: float = exp(-maxf(0, elapsed - _new_view) * 4.0) if OrbitUI.motion else 0.0
	var crop: Vector2 = area.size * minf(frame.size.x / width, frame.size.y / area.size.y) * (0.945 - 0.038 * enter + 0.012 * sin(elapsed * 0.47))
	var origin: Vector2 = (frame.size - crop) * Vector2(0.5 if campaign else 0.35, 0.38)
	var focus: Vector2 = Vector2(252, 205) if campaign else Vector2(452, 503)
	if not compact:
		origin.y = clampf(focus.y - crop.y * 0.48, 0, frame.size.y - crop.y)
	var drift: Vector2 = Vector2(sin(elapsed * 0.24), sin(elapsed * 0.31)) * 6.0 + wind * 14.0
	origin = (origin + drift).clamp(Vector2.ZERO, frame.size - crop)
	var accent: Color = _survey.tint if frontier else Color.WHITE
	draw_texture_rect_region(art, area, Rect2(frame.position + origin, crop), Color.WHITE.lerp(accent, 0.53))
	if frontier:
		_shade(area, Color(accent, 0.28), Color(accent, 0.0))
	if OrbitUI.motion:
		_wake(area)
	if enter > 0.005:
		draw_rect(area, Color(INK, 0.7 * enter))
	var clear: Color = Color(INK, 0)
	var height: float = area.size.y
	_shade(area, Color(INK, 0.1), Color(INK, 0.12))
	_shade(Rect2(0, bottom - height * 0.37, width, height * 0.37), clear, INK)
	if compact:
		_shade(area, Color(INK, 0.8), clear, false)
	else:
		_shade(Rect2(0, y, width, height * 0.38), Color(INK, 0.85), clear)
		_shade(Rect2(width * 0.79, y, width * 0.21, height), clear, INK, false)
		var pin: Vector2 = area.position + (focus - origin) * width / crop.x
		for i: int in range(-12, 13):
			var tick: Vector2 = Vector2(x * 0.5, y + height * 0.48 + 10 * i)
			draw_line(tick, tick + Vector2(11 if i % 4 == 0 else 4, 0), Color(LIGHT, 0.6 if i % 4 == 0 else 0.28))
		var pointer: Vector2 = Vector2(x * 0.5, pin.y)
		draw_line(pointer + Vector2(0, -6), pointer + Vector2(0, 6), SIGNAL, 3.0)
		draw_dashed_line(pointer + Vector2(9,0), pin - Vector2(51,0), Color(LIGHT, 0.42), 1.0, 4.0)
		var readout: Vector2 = Vector2(split - 123, minf(pin.y + 79, bottom - 157))
		var target: Vector2 = pin + Vector2(36, 36)
		draw_polyline([target, Vector2(target.x + readout.y - target.y, readout.y), readout], Color(LIGHT, 0.82), 1.1, true)
		draw_circle(readout, 9.0, Color(SIGNAL, 0.3), true, -1, true)
		draw_circle(readout, 4.0, SIGNAL, true, -1, true)
		draw_circle(readout, 1.4, LIGHT, true, -1, true)
		var code: String = "LZ / %02d" % planet_number if campaign else "RELAY"
		_shade(Rect2(readout + Vector2(9,-13), Vector2(83,25)), Color(INK, 0.89), Color(INK, 0.4), false)
		_text(readout + Vector2(16, 5), code, 13, LIGHT)
		var cycle: float = fmod(elapsed * 0.52, 1.0)
		var pulse: float = 1.0 - cycle
		draw_circle(pin, 22.0 + 74.0 * cycle, Color(LIGHT, pulse * 0.65), false, 1.4, true)
		draw_arc(pin, 32, 0.0, TAU, 60, Color(LIGHT, 0.5), 1.0, true)
		for i: int in 4:
			var a: float = TAU * i / 4.0 + elapsed * 0.34
			draw_arc(pin, 42, a - 0.51, a + 0.51, 24, GOLD, 1.8, true)
			var ray: Vector2 = Vector2.from_angle(a)
			draw_line(pin + ray * 37, pin + ray * 47, LIGHT, 1.0, true)
		_diamond(pin, 15, Color("4b2b15"))
		_diamond(pin, 12, GOLD)
		_diamond(pin, 6, LIGHT)
	var pos: Vector2 = Vector2(x, y + (28 if compact else 47))
	var chapter: String = "PLANET  %02d" % planet_number if campaign else "SINGLE MATCH"
	if frontier:
		chapter = "FRONTIER %02d" % _survey.sector
	if campaign and not compact:
		var supply: int = _survey.stock if frontier else PlanetRun.capacity(id, rules[1])
		chapter += "    /    %d %s" % [supply, PlanetRun.ORES[id].to_upper()]
		if GameState.planets.grant > 0:
			chapter += "    /    +%d CR" % GameState.planets.grant
	_diamond(pos + Vector2(6, -5), 6.0, GOLD)
	_text(pos + Vector2(22, 0), chapter, 13 if compact else mini(16, floori((split - x - 30) / (0.62 * chapter.length()))), GOLD)
	var planet: String = PlanetRun.WORLDS[id].to_upper() if campaign else "KHAROS IV"
	if frontier:
		planet = _survey.name.to_upper()
	var factor: float = minf(1, (split - x - 14) / 461.0)
	if campaign:
		var galaxy_box: Rect2 = Rect2(width - x - 102, y + 9, 102, 33) if compact else Rect2(x, y + 132, 166 * factor, 41)
		_tile(galaxy, galaxy_box, true)
		_caption(galaxy_box, "GALAXY  >" if compact else "GALAXY  8  >", 14 if compact else 17, GOLD, Glyph.ORBIT)
		var outer: Rect2 = Rect2(width - x - 214, y + 9, 107, 33) if compact else Rect2(x + 309 * factor, y + 132, 152 * factor, 41)
		var tint: Color = GOLD if frontier else CRESTS[2]
		OrbitUI.plate(self, outer, Color(INK, 0.85), tint)
		_tile(frontier_key, outer, false, tint)
		var label: String = "ORIGINAL" if frontier else "FRONTIER"
		_caption(outer, label if compact else label + "   F", 13 if compact else 16, tint, Glyph.LAYERS)
	var fx: Rect2 = Rect2(width - x - 65, bottom - 30, 65, 26) if compact else Rect2(x + 182 * factor, y + 132, 112 * factor, 41)
	motion_key.position = fx.position
	motion_key.size = fx.size
	OrbitUI.key(self, motion_key, GOLD, false, false, true)
	var lamp: Vector2 = Vector2(fx.position.x + (9 if compact else 12), fx.get_center().y)
	var diode: Color = SIGNAL if OrbitUI.motion else MUTED
	draw_circle(lamp, 7.0, Color(diode, 0.24), true, -1, true)
	draw_circle(lamp, 3.2, diode, true, -1, true)
	fx.position.x += 8
	_center(fx, ("FX ON" if compact else "MOTION ON") if OrbitUI.motion else ("FX OFF" if compact else "MOTION OFF"), 12 if compact else 14, LIGHT)
	var title_size: int = 31 if compact else 57
	var measure: float = FACE.get_string_size(planet, HORIZONTAL_ALIGNMENT_LEFT, -1, title_size).x
	title_size = mini(title_size, floori(title_size * (split - x - 24 if not compact else width - x * 2) / measure))
	_text(pos + Vector2(-1, 38 if compact else 61), planet, title_size, LIGHT, FACE)
	var brief: String = BRIEFS[0 if campaign else 1]
	var aim: String = "Claim the largest share in peace or at war." if campaign else "Raid the rival cores to secure the basin."
	if frontier:
		brief = "%s   /   %d min   /   %s" % [_survey.mode, _survey.minutes, _survey["trait"]]
		aim = _survey.goal
	elif compact and campaign and id != 0:
		brief = "%s   /   %s" % [KharosTerrain.LANDSCAPES[id], PlanetEvents.hazard_for(id)]
	elif rules[1] == 0:
		brief = "Survey the basin and mine its finite seams." if campaign else BRIEFS[1]
		aim = "Claim the planet on a solo expedition." if campaign else "Trace the hidden signal through the relays."
	if compact:
		var description: String = aim if frontier else (brief if brief.length() < 36 else KharosTerrain.LANDSCAPES[id])
		var px: int = mini(12, floori((width - x * 2 - 70) / (0.61 * description.length())))
		_text(Vector2(x, bottom - 8), description, px, LIGHT)
	else:
		if campaign:
			var y_stat: float = bottom - 123
			_shade(Rect2(0, y_stat - 17, split, 34), Color(INK, 0.82), Color(INK, 0.25), false)
			var interval: float = minf((split - x) / 3.2, 158)
			var forecast: String = PlanetEvents.hazard_for(_survey.hazard if frontier else id).to_upper()
			_glyph(Vector2(x + 9, y_stat), Glyph.DIAL, LIGHT)
			_text(Vector2(x + 30, y_stat + 5), forecast, 13, LIGHT)
			_diamond(Vector2(x + interval + 10, y_stat), 6.0, GOLD)
			_text(Vector2(x + interval + 26, y_stat + 5), "%d CR / ORE" % (_survey.price if frontier else PlanetRun.PRICE[id]), 13, LIGHT)
			var rate: int = _survey.rate if frontier else PlanetRun.YIELD_RATE[id]
			var gauge: Vector2 = Vector2(x + interval * 1.91, y_stat)
			draw_arc(gauge, 9.0, -PI * 0.5, PI * 1.5, 24, MUTED, 1, true)
			draw_arc(gauge, 9.0, -PI * 0.5, -PI * 0.5 + TAU * rate / 150.0, 24, GOLD, 3, true)
			_text(gauge + Vector2(20, 5), "%d%% EXTRACTION" % rate, 13, LIGHT)
		var marker: Vector2 = Vector2(x + 9, bottom - 74)
		for i: int in 2:
			_glyph(marker, Glyph.LAYERS if i == 0 else Glyph.SHIP, GOLD)
			var line: String = brief if i == 0 else aim
			var measure_line: float = FACE.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, 19).x
			var px: int = mini(19, floori(19 * (split - x - 50) / measure_line))
			_text(marker + Vector2(22, 6), line, px, LIGHT, FACE)
			marker.y += 35.0


func _factions(x: float, top: float, width: float, compact: bool, gap: float) -> void:
	_text(Vector2(x, top + 14), "SYNDICATE", 14, GOLD, FACE)
	if width >= 374:
		var title: String = CommandParser.FACTIONS[faction]
		_text(Vector2(x + width - MONO.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x, top + 14), title, 13, LIGHT)
	for i: int in 3:
		var tint: Color = CRESTS[i]
		var w: float = (width + 6.0) / 3.0
		var rect: Rect2 = Rect2(x + i * w, top + 22, w - 6, 90 if compact else 145 + gap * 4)
		var selected_faction: bool = i == faction
		var option: BaseButton = buttons[i]
		_tile(option, rect, false, tint)
		if selected_faction:
			_shade(rect, Color(tint, 0.0), Color(tint, 0.18))
			var anchor: Vector2 = Vector2(rect.get_center().x, rect.end.y - 1)
			var span: Vector2 = Vector2(rect.size.x * 0.38, 0)
			draw_line(anchor - span, anchor + span, tint, 2)
			_diamond(anchor, 6, INK)
			_diamond(anchor, 4, tint)
		var center: Vector2 = rect.get_center()
		var p: Vector2 = center + Vector2(0, -21 if compact else -22)
		if not compact:
			draw_circle(p, 35, Color(tint, 0.095 if selected_faction else 0.036), true, -1, true)
			draw_arc(p, 35, 0.0, TAU, 60, Color(tint, 0.41), 1, true)
			for j: int in 32:
				var ray: Vector2 = Vector2.from_angle(j * TAU / 32.0)
				draw_line(p + ray * 37, p + ray * (42 if j%4 == 0 else 39), Color(tint, 0.64 if selected_faction else 0.3), 1.0, true)
			if selected_faction:
				var a: float = elapsed * 0.48
				for j: int in 3:
					draw_arc(p, 37, a, a + 0.48, 10, tint, 2, true)
					a += TAU / 3.0
		_crest(p, i, tint if selected_faction or option.is_hovered() else tint.lerp(MUTED, 0.29), 17 if compact else 25)
		var name_box: Rect2 = Rect2(center + Vector2(0, 10 if compact else 32), Vector2.ZERO)
		_center(name_box, ["KINETIX", "CIPHER-VANE", "AETHER"][i], 15 if compact else 17, LIGHT)
		name_box.position.y += 19 if compact else 22
		_center(name_box, ["−10% dmg taken", "+10% speed", "+10% extraction"][i], 13, tint)


func _options(x: float, top: float, width: float, compact: bool, gap: float) -> void:
	var step: float = 60.0 if compact else 68.0 + gap
	var height: float = 36.0 if compact else 38.0 + gap * 0.65
	for row: int in 3:
		var pos: Vector2 = Vector2(x, top + row * step)
		_glyph(pos + Vector2(9, -5), Glyph.LAYERS + row, GOLD)
		_text(pos + Vector2(25, 0), LABELS[row], 14, GOLD, FACE)
		var hint: String
		match row:
			0: hint = "%d × %d m" % [CampaignState.SIZES[rules[0]] * 2, CampaignState.SIZES[rules[0]] * 2]
			1: hint = "Solo survey" if rules[1] == 0 else "%d commanders" % (rules[1] + 1)
			2: hint = "Solo survey" if rules[1] == 0 else ("Peaceful landing" if campaign else PACE[rules[2]])
		if row == 2 and frontier:
			if compact:
				hint = "%s  /  %d min" % [_survey.mode, _survey.minutes]
			elif _survey.path == Frontier.Path.SIEGE and rules[1] > 0:
				hint = "Open conflict"
		var line_end: float = width - MONO.get_string_size(hint, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x
		_text(pos + Vector2(line_end, 0), hint, 13, MUTED)
		var line_start: float = 39 + FACE.get_string_size(LABELS[row], HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x
		draw_line(pos + Vector2(line_start,-5), pos + Vector2(line_end-13,-5), Color(LIGHT,0.16))
		var w: float = (width + 6.0) / settings[row].size()
		if row == 1:
			var start_point: Vector2 = pos + Vector2(w * 0.5 - 3, 7 + height * 0.5)
			var end_point: Vector2 = start_point + Vector2(w * 7, 0)
			draw_line(start_point, end_point, Color(LIGHT, 0.19))
			draw_line(start_point, start_point + Vector2(w * rules[1], 0), GOLD, 1.8)
		for i: int in settings[row].size():
			var rect: Rect2 = Rect2(pos + Vector2(i * w, 7), Vector2(w - 6, height))
			var key: BaseButton = settings[row][i]
			key.disabled = row == 2 and rules[1] == 0
			var active: bool = rules[row] == i and not key.disabled
			_tile(key, rect, active and row == 2)
			var color: Color = MUTED if key.disabled else (GOLD if active else LIGHT)
			var center: Vector2 = rect.get_center()
			if row == 0:
				var bar: Vector2 = Vector2(center.x, rect.end.y - 2)
				var half: float = rect.size.x * 0.46
				var ink: Color = GOLD if active else Color(MUTED, 0.48)
				draw_line(bar - Vector2(half, 0), bar + Vector2(half, 0), ink)
				for tick: int in range(-2,3):
					var a: Vector2 = bar + Vector2(half * tick / 2, 0)
					draw_line(a, a - Vector2(0, 5 if tick == 0 else 2), ink)
				if active:
					_diamond(bar, 5.5, GOLD)
				rect.position.y -= 4
			elif row == 1:
				draw_circle(center, 15, GOLD if active else INK, true, -1, true)
				if not active:
					draw_arc(center, 13, 0, TAU, 30, Color(GOLD, 0.72) if i < rules[1] else Color(MUTED, 0.23), 1.1, true)
				color = INK if active else LIGHT
			else:
				var level_tint: Color = [CRESTS[2], GOLD, SIGNAL][i] if not key.disabled else MUTED
				var start_pos: Vector2 = center - Vector2(43 if i == 1 else 34, -6)
				for tick: int in 3:
					var bottom: Vector2 = start_pos + Vector2(tick * 6, 0)
					draw_line(bottom, bottom - Vector2(0, 6 + tick * 4), level_tint if i >= tick else Color(MUTED,0.28), 4.0)
				rect.position.x += 13
			var px: int = 13 if compact and row == 0 else (15 if compact or row == 0 else 16)
			_center(rect, OPTIONS[row][i].to_upper(), px, color)
	var y: float = top + 3 * step
	_glyph(Vector2(x+9, y-5), Glyph.PACT, GOLD)
	_text(Vector2(x+25, y), "STARTING SIDES", 14, GOLD, FACE)
	draw_line(Vector2(x+146,y-5),Vector2(x+width,y-5),Color(LIGHT,0.16))
	_draw_modes(Rect2(x, y + 7, width, height), compact)


func _draw() -> void:
	if frontier:
		_chart()
	var compact: bool = size.x < 900.0
	var margin: float = 18.0 if compact else clampf(size.x * 0.047, 56.0, 100.0)
	var width: float = size.x - margin * 2 if compact else minf(556, size.x * 0.409)
	var x: float = size.x - margin - width
	var gap: float = 0 if compact else maxf(0, (size.y - 750.0) / 12.0)
	var top: float = size.y - 559.0 if compact else 91.0 + gap
	var bottom: float = top + (502.0 if compact else 570.0 + 10 * gap)
	var left: float = margin
	var inner: float = size.x - margin * 2
	draw_rect(Rect2(Vector2.ZERO, size), INK)
	var grid_x: float = 0.0 if compact or roster else x - 20
	var grid_y: float = top - 4.0 if compact and not roster else 72.0
	var grid_area: Rect2 = Rect2(grid_x, grid_y, size.x - grid_x, bottom - grid_y)
	_shade(grid_area, Color("171b20"), INK)
	for line: int in range(int(grid_x), ceili(size.x), 30):
		draw_line(Vector2(line, grid_y), Vector2(line, bottom), Color(LIGHT, 0.025))
	for line: int in range(int(grid_y), int(bottom), 30):
		draw_line(Vector2(grid_x, line), Vector2(size.x, line), Color(LIGHT, 0.025))
	for key: BaseButton in buttons:
		key.visible = not roster
	for row: Array in settings:
		for key: BaseButton in row:
			key.visible = not roster
	for i: int in members.size():
		members[i].visible = roster and i <= rules[1]
		links[i].visible = members[i].visible
	shuffle.visible = not roster and not frontier
	motion_key.visible = not roster
	galaxy.visible = campaign and not roster
	frontier_key.visible = galaxy.visible
	preset_prev.visible = not roster
	preset_next.visible = not roster
	roster_key.disabled = rules[1] == 0
	var switcher: Rect2
	if roster:
		_draw_roster(left, (size.y - (760 if compact else 750)) / 2 + 95, inner, compact)
		switcher = Rect2(left, bottom - 68 if compact else bottom, width, 43 if compact else 58)
	else:
		_landscape(left, x, top - 4 if compact else bottom - 14, compact)
		_factions(x, top, width, compact, gap)
		_options(x, top + (132 if compact else 203 + gap * 4), width, compact, gap)
		_draw_preset(Rect2(x, bottom - (129 if compact else 67), width, 50 if compact else 44), compact)
		var seed_box: Rect2 = Rect2(left, bottom - 72, width * 0.54, 42) if compact else Rect2(left, bottom, minf(385.0, width - 18), 58)
		if frontier:
			_caption(seed_box, "FRONTIER  %010d" % _survey.seed, 14 if compact else 16, CRESTS[2], Glyph.LAYERS)
		else:
			_tile(shuffle, seed_box, false)
			_caption(seed_box, "%010d  /  REROLL" % seed_value if compact else "SEED  %010d     /    REROLL" % seed_value, 14 if compact else 16, LIGHT, Glyph.DICE)
		switcher = Rect2(seed_box.end.x + 7, seed_box.position.y, width - seed_box.size.x - 7, 42) if compact else Rect2(x, top + 460 + gap * 8, width, 35 + gap)
	_header(left, compact)
	drill.visible = first and campaign and destination == 0 and not roster
	if drill.visible:
		var short_header := compact and top < 280.0
		var width_px: float = web_canvas.clientWidth if web_canvas else get_window().size.x
		var key_height: float = clampf(ceilf(48.0 * size.x / maxf(1, width_px)), 48.0, 110.0)
		var lesson_key := Rect2(left, 172 if compact else 256, 180, key_height)
		if short_header:
			lesson_key = Rect2(left + 151, 0, 94, 48)
		OrbitUI.plate(self, lesson_key, Color(INK, 0.85), CRESTS[2])
		_tile(drill, lesson_key, false, CRESTS[2])
		if short_header:
			_center(lesson_key, "PRACTICE", 14, CRESTS[2])
		else:
			_caption(lesson_key, "PRACTICE  >", 16, CRESTS[2], Glyph.DIAL)
	_tile(roster_key, switcher, false)
	var label: String = "<  LANDING" if roster else ("ROSTER  >" if compact else "COMMANDER ROSTER    >")
	if roster:
		_center(switcher, label, 15, LIGHT)
	else:
		_caption(switcher, label, 15, MUTED if roster_key.disabled else LIGHT, Glyph.CREW)
	var secondary: BaseButton = load_key if first else back
	var action_width: float = (width - 10) / 2 if secondary.visible else width
	var primary: Rect2 = Rect2(x + width - action_width, bottom, action_width, 49 if compact else 58)
	if secondary.visible:
		var prev: Rect2 = Rect2(x, bottom, action_width, primary.size.y)
		_tile(secondary, prev, false)
		_caption(prev, "LOAD SAVE" if first else "BACK", 17, LIGHT, Glyph.DISK if first else Glyph.ORBIT)
	_tile(start, primary, false, ORANGE, true)
	_caption(primary, "MAKE LANDFALL   >" if campaign else "START MATCH   >", 17 if compact else 20, INK, Glyph.SHIP if campaign else Glyph.RAID)
	var status: String = message
	if status.is_empty() and not first:
		status = "Starting replaces unsaved progress."
	if not compact:
		draw_line(Vector2(left, bottom - 14), Vector2(left + inner, bottom - 14), Color(GOLD, 0.35))
	_text(Vector2(left, bottom - 8 if compact else bottom + 79), status, 13, ORANGE)
