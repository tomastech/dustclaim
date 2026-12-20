class_name TerminalOS
extends Control

signal field_requested()

const MONO: Font = preload("res://assets/textures/JetBrainsMono.ttf")
const FACE: Font = preload("res://assets/textures/ChakraPetch-Bold.ttf")
const LOGO: Texture2D = preload("res://assets/textures/signal.svg")
const INK: Color = Color("130f0c")
const PANEL: Color = Color("1c1613")
const BAND: Color = Color("30261d")
const LINE: Color = Color("674e35")
const ORANGE: Color = Color("ffab55")
const WHITE: Color = Color("f5eee1")
const MINT: Color = Color("80e6bc")
const MUTED: Color = Color("cfbba2")
const TONES: Dictionary = {"plain": Color("d3dde2"), "input": ORANGE, "warn": Color("ff8179"), "ok": MINT, "dim": MUTED}
const COMMANDS: Array[String] = ["triangulate", "inject_bomb", "raid", "aegis", "ai", "join", "leave", "pvp", "help", "scan", "whois", "crack", "bounce", "proxy", "disconnect", "ls", "cat", "rm", "download", "upload", "trace_log", "scrub_log", "spoof_log", "base64", "caesar", "decode", "status", "clear", "load", "save", "new"]

@onready var parser: CommandParser = $CommandParser
@onready var entry: LineEdit = $Command
@onready var log_view: RichTextLabel = $Log
@onready var links: NetworkLinks = $NetworkMapGraph/Links

var console: Rect2
var graph: Rect2
var trail: Rect2
var history: Array[String] = []
var cursor: int = 0
var stage: int = 0
var narrow: bool = false
var previous_second: int = -1
var desk: SignalPanel = SignalPanel.new()


func _ready() -> void:
	$Field.visible = get_tree().current_scene != self
	for button: Button in [$Field, $Save, $Load, $Clear]:
		_style(button)
	_style($Run, true)
	for i: int in range(5):
		var quick: Button = Button.new()
		$Shortcuts.add_child(quick)
		_style(quick)
		quick.pressed.connect(_shortcut.bind(quick))
	$Job.add_theme_stylebox_override("fill", _box(ORANGE))
	$Job.add_theme_stylebox_override("background", _box(LINE))
	$Objective.add_theme_color_override("font_color", Color("d3dde2"))
	$Trace.add_theme_color_override("font_color", ORANGE)
	$Trace.add_theme_font_size_override("font_size", 14)
	entry.add_theme_stylebox_override("normal", StyleBoxEmpty.new())
	entry.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	entry.add_theme_color_override("font_color", WHITE)
	entry.add_theme_color_override("font_placeholder_color", Color("93a0ac"))
	entry.add_theme_color_override("caret_color", MINT)
	entry.add_theme_font_size_override("font_size", 18)
	links.selected.connect(_select)
	desk.hide()
	add_child(desk)
	parser.desk_reply.connect(_desk_reply)
	visibility_changed.connect(_focus_command)
	entry.focus_entered.connect(queue_redraw)
	entry.focus_exited.connect(queue_redraw)
	resized.connect(_layout)
	_layout()
	_refresh()
	_output(">  KHAROS OS   /   Terminal 01", "input")
	_output("Uplink established. Welcome back, operator.", "ok")
	_output("", "plain")
	_output("Sundial has gone silent. A signal is still coming from the mine.", "plain")
	_output("Find the relay and recover the lost blueprint.", "plain")
	_output("", "plain")
	_output("Run scan to find nearby nodes. Type help for commands.", "dim")
	_focus_command()


func _focus_command() -> void:
	if is_visible_in_tree():
		entry.grab_focus()
	elif entry.has_focus():
		entry.release_focus()


func _return_to_field() -> void:
	field_requested.emit()


func _box(fill: Color, outline: Color = Color.TRANSPARENT) -> StyleBoxFlat:
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = outline
	style.set_border_width_all(1)
	style.corner_radius_top_left = 10
	style.corner_radius_bottom_right = 10
	style.corner_detail = 1
	return style


func _style(button: Button, primary: bool = false) -> void:
	var normal: StyleBoxFlat = _box(ORANGE) if primary else _box(BAND, LINE)
	normal.content_margin_left = 12.0
	normal.content_margin_right = 12.0
	button.add_theme_stylebox_override("normal", normal)
	button.add_theme_stylebox_override("hover", _box(Color("ffb781")) if primary else _box(Color("28333d"), MUTED))
	button.add_theme_stylebox_override("pressed", _box(MINT) if primary else _box(LINE, ORANGE))
	button.add_theme_color_override("font_color", INK if primary else Color("c4cfd6"))
	button.add_theme_color_override("font_hover_color", INK if primary else WHITE)
	button.add_theme_color_override("font_pressed_color", INK if primary else MINT)
	button.add_theme_font_size_override("font_size", 17 if primary else 14)
	button.mouse_default_cursor_shape = CURSOR_POINTING_HAND


func _place(node: Control, x: float, y: float, width: float, height: float) -> void:
	node.position = Vector2(x, y).round()
	node.size = Vector2(width, height).round()


func _layout() -> void:
	narrow = size.x < 900.0
	var pad: float = 14.0 if narrow else 24.0
	var header: float = 62.0 if narrow else 70.0
	_place($Field, size.x - pad - 240, (header - 34) / 2, 90, 34)
	_place($Save, size.x - pad - 142, (header - 34) / 2, 67, 34)
	_place($Load, size.x - pad - 67, (header - 34) / 2, 67, 34)
	var top: float = header
	var side: float = roundf(size.x * 0.32)
	if narrow:
		trail = Rect2(pad, top, size.x - pad * 2, 106)
		console = Rect2(pad, top + 118, size.x - pad * 2, size.y - top - 118 - pad)
	else:
		console = Rect2(pad, top, size.x - pad * 3 - side, size.y - top - pad)
		graph = Rect2(size.x - pad - side, top, side, console.size.y - 150)
		trail = Rect2(graph.position.x, graph.end.y + 16, side, 134)
		_place($NetworkMapGraph, graph.position.x + 1, top + 47, side - 2, graph.size.y - 48)
	$NetworkMapGraph.visible = not narrow and not desk.visible
	for control: Control in [$Clear, $Objective, $Shortcuts, $Trace, log_view]:
		control.visible = not desk.visible
	if desk.visible:
		console = Rect2(pad, top, size.x - pad * 2, size.y - top - pad)
		_place(desk, pad, top, console.size.x, console.size.y - 84)
	var x: float = console.position.x
	var y: float = console.position.y
	var right: float = console.end.x
	var bottom: float = console.end.y
	_place($Objective, trail.position.x + 19, trail.position.y + 49, trail.size.x - 38, trail.size.y - 55)
	_place($Clear, right - 86, y + 9, 72, 30)
	_place(log_view, x + 20, y + 65, console.size.x - 36, console.size.y - 207)
	_place($Shortcuts, x + 18, bottom - 116, console.size.x - 36, 32)
	_place($Trace, right - 207, y + 13, 105, 24)
	_place($Job, x + 18, bottom - 78, console.size.x - 36, 4)
	_place(entry, x + 53, bottom - 64, console.size.x - 186, 42)
	_place($Run, right - 116, bottom - 68, 98, 50)
	_update_shortcuts()
	queue_redraw()


func _text(at: Vector2, value: String, tint: Color = WHITE, height: int = 16, font: Font = MONO) -> void:
	draw_string(font, at.round(), value, HORIZONTAL_ALIGNMENT_LEFT, -1, height, tint)


func _panel(rect: Rect2) -> void:
	draw_rect(rect, PANEL)
	draw_rect(Rect2(rect.position, Vector2(rect.size.x, 47)), BAND)
	draw_rect(rect, LINE, false)
	draw_line(rect.position + Vector2(0, 47), Vector2(rect.end.x, rect.position.y + 47), LINE)


func _draw() -> void:
	if not is_node_ready():
		return
	draw_rect(Rect2(Vector2.ZERO, size), INK)
	var pad: float = console.position.x
	var mid: float = 31.0 if narrow else 35.0
	var brand: int = 18 if narrow else 31
	var x: float = pad
	if not narrow:
		draw_texture_rect(LOGO, Rect2(pad - 4, mid - 22, 44, 44), false)
		x += 49
	_text(Vector2(x, mid + brand * 0.34), "DUSTCLAIM", WHITE, brand, FACE)
	if size.x >= 1100.0:
		_telemetry(Vector2(size.x - 770, mid))
	_panel(console)
	_prompt()
	if desk.visible:
		return
	var head: Vector2 = console.position + Vector2(19, 30)
	_text(head, ">_", ORANGE, 20, FACE)
	var compact: bool = console.size.x < 600.0
	if not compact:
		_text(head + Vector2(34, 0), "TERMINAL", WHITE, 18, FACE)
	var local: bool = NetworkSim.current_ip == NetworkSim.home_ip
	var tag: String = "LOCAL" if local else "ROOT"
	var dot: Vector2 = head + Vector2(39 if compact else 157, -6)
	draw_circle(dot, 4, MINT)
	_text(dot + Vector2(13, 5), ("" if compact else tag + "  ") + NetworkSim.current_ip, MINT, 14)
	if not narrow:
		_panel(graph)
		var pin: Vector2 = graph.position + Vector2(27, 24)
		var triangle: PackedVector2Array = PackedVector2Array([pin + Vector2(0,-8), pin + Vector2(-8,6), pin + Vector2(8,6), pin + Vector2(0,-8)])
		draw_polyline(triangle, ORANGE, 1.5, true)
		for p: Vector2 in triangle:
			draw_circle(p, 3.5, ORANGE)
		_text(graph.position + Vector2(52, 30), "NETWORK MAP", WHITE, 18, FACE)
		_text(Vector2(graph.end.x - 104, graph.position.y + 29), "%02d NODES" % NetworkSim.known.size(), MUTED, 14)
	draw_rect(trail, Color("211c1a"))
	draw_rect(trail, Color("59402f"), false)
	draw_rect(Rect2(trail.position, Vector2(3, trail.size.y)), ORANGE)
	var cassette: Vector2 = trail.position + Vector2(20, 19)
	draw_rect(Rect2(cassette, Vector2(24,16)), ORANGE, false, 2.0)
	for dx: int in [6, 18]:
		draw_circle(cassette + Vector2(dx, 7), 2.6, ORANGE)
	draw_line(cassette + Vector2(6, 14), cassette + Vector2(18, 14), ORANGE, 3.0)
	_text(trail.position + Vector2(56, 34), "GHOST TRAIL", ORANGE, 19, FACE)
	for n: int in range(3):
		draw_rect(Rect2(trail.end.x - 94 + n * 26, trail.position.y + 24, 21, 6), MINT if stage == 3 else (ORANGE if n <= stage else Color("5e4739")))


func _prompt() -> void:
	var prompt: Rect2 = Rect2(console.position.x + 18, console.end.y - 68, console.size.x - 144, 50)
	draw_rect(prompt, Color("0c1116"))
	draw_rect(prompt, Color("537c73") if entry.has_focus() else LINE, false)
	_text(prompt.position + Vector2(13, 33), ">", MINT, 24, FACE)


func _telemetry(p: Vector2) -> void:
	draw_rect(Rect2(p - Vector2(8,8), Vector2(16,16)), ORANGE, false, 2)
	draw_rect(Rect2(p - Vector2(3,3), Vector2(6,6)), ORANGE)
	for i: int in [-1, 0, 1]:
		for side: int in [-1, 1]:
			draw_line(p + Vector2(i * 5, side * 8), p + Vector2(i * 5, side * 11), ORANGE, 2)
			draw_line(p + Vector2(side * 8, i * 5), p + Vector2(side * 11, i * 5), ORANGE, 2)
	_text(p + Vector2(23, 6), "%d MHz" % GameState.effective_cpu_mhz)
	for dx: int in [146, 286, 432]:
		draw_line(p + Vector2(dx, -11), p + Vector2(dx, 11), LINE)
	var bolt: Vector2 = p + Vector2(181, 0)
	draw_colored_polygon(PackedVector2Array([bolt + Vector2(5,-12), bolt + Vector2(-9,2), bolt + Vector2(-1,2), bolt + Vector2(-5,12), bolt + Vector2(9,-2), bolt + Vector2(1,-2)]), ORANGE)
	_text(p + Vector2(201, 6), "%d MW" % GameState.power_mw)
	var coin: Vector2 = p + Vector2(321, 0)
	draw_arc(coin, 9.0, 0, TAU, 8, ORANGE, 2.0, true)
	_text(coin + Vector2(-4, 5), "C", ORANGE, 14, FACE)
	_text(p + Vector2(341, 6), "%d CR" % GameState.credits)


func _output(text: String, tone: String) -> void:
	log_view.push_color(TONES[tone])
	log_view.add_text(text + "\n")
	log_view.pop()
	while log_view.get_paragraph_count() > 320:
		log_view.remove_paragraph(0)
	if log_view.is_visible_in_tree():
		log_view.scroll_to_line(maxi(log_view.get_line_count() - 1, 0))


func _desk_reply(verb: String, result: String) -> void:
	if not GameState.field or not is_visible_in_tree():
		return
	if desk.visible != (verb != "shell"):
		desk.visible = verb != "shell"
		_layout()
		_progress(parser.job, $Job.value)
	if desk.visible:
		desk.reply(verb, result)


func _submit(line: String) -> void:
	entry.clear()
	_focus_command()
	if line.strip_edges().is_empty():
		return
	if history.is_empty() or history.back() != line:
		history.append(line)
		if history.size() > 80:
			history.pop_front()
	cursor = history.size()
	if desk.visible and line.strip_edges().get_slice(" ", 0).to_lower() not in SignalDesk.VERBS:
		_desk_reply("shell", "")
	parser.submit(line)


func _run() -> void:
	_submit(entry.text)


func prefill(line: String) -> void:
	entry.text = line
	_focus_command()
	entry.caret_column = entry.text.length()


func _input(event: InputEvent) -> void:
	if not is_visible_in_tree() or not event is InputEventKey or not event.pressed:
		return
	if event.keycode == KEY_ESCAPE and $Field.visible:
		get_viewport().set_input_as_handled()
		_return_to_field()
		return
	if not entry.has_focus():
		return
	if event.keycode in [KEY_UP, KEY_DOWN]:
		cursor = clampi(cursor + (-1 if event.keycode == KEY_UP else 1), 0, history.size())
		prefill(history[cursor] if cursor < history.size() else "")
		get_viewport().set_input_as_handled()
	elif event.keycode == KEY_TAB and not event.shift_pressed and not entry.text.is_empty():
		var tokens: PackedStringArray = entry.text.split(" ")
		var choices: PackedStringArray = PackedStringArray(COMMANDS)
		choices.append_array(SignalDesk.VERBS)
		if tokens.size() > 1:
			var host: String = NetworkSim.home_ip if tokens[0] == "upload" else NetworkSim.current_ip
			choices = PackedStringArray(NetworkSim.nodes[host].files.keys())
			if tokens[0] in ["whois", "bounce", "crack", "raid"]:
				choices = PackedStringArray(NetworkSim.known)
			elif tokens[0] == "target":
				choices.clear()
				for ip: String in CombatUnitAI.BASES:
					choices.append(Commanders.name_of(ip).to_lower())
			elif tokens[0] == "tune":
				choices = PackedStringArray(["1", "2", "3"])
			elif tokens[0] == "cat":
				choices.append("access.log")
		var matches: Array[String] = []
		for choice: String in choices:
			if choice.begins_with(tokens[-1]):
				matches.append(choice)
		if matches.size() == 1:
			tokens[-1] = matches[0]
			prefill(" ".join(tokens))
		elif matches.size() > 1:
			_output("   ".join(matches), "dim")
		get_viewport().set_input_as_handled()


func _select(ip: String) -> void:
	var command: String = entry.text.strip_edges().get_slice(" ", 0).to_lower()
	if ip == NetworkSim.home_ip:
		_submit("status")
	elif command == "bounce":
		prefill(entry.text.strip_edges() + " " + ip)
	elif command in ["crack", "whois"]:
		prefill(command + " " + ip)
	else:
		prefill("crack " + ip if NetworkSim.current_ip == NetworkSim.home_ip else "whois " + ip)


func _shortcut(button: Button) -> void:
	_submit(button.text)


func _update_shortcuts() -> void:
	var actions: Array[String] = ["scan", "ls", "status", "trace_log", "help"]
	if NetworkSim.current_ip != NetworkSim.home_ip:
		actions = ["ls", "scan", "scrub_log", "disconnect", "help"]
	if not parser.job.is_empty():
		actions = ["disconnect"]
	if GameState.field:
		if actions.size() == 1:
			actions.append("ops")
		else:
			actions[2 if NetworkSim.current_ip == NetworkSim.home_ip else 1] = "ops"
	for i: int in range($Shortcuts.get_child_count()):
		var button: Button = $Shortcuts.get_child(i)
		button.visible = i < actions.size() and (not narrow or i < 4)
		if button.visible:
			button.text = actions[i]


func _progress(label: String, fraction: float) -> void:
	if desk.visible:
		label = ""
	if $Job.visible != (not label.is_empty()):
		$Job.visible = not label.is_empty()
		_update_shortcuts()
	$Job.value = fraction
	$Run.text = "RUN" if label.is_empty() else "%d%%" % roundi(fraction * 100)
	$Run.disabled = not label.is_empty()
	entry.placeholder_text = "Enter command..." if label.is_empty() else label.capitalize() + " in progress..."


func _process(_delta: float) -> void:
	var second: int = ceili(parser.trace_left)
	if second != previous_second:
		previous_second = second
		$Trace.text = "TRACE  %02d:%02d" % [floori(second / 60.0), second % 60] if second > 0 else ""


func _refresh() -> void:
	var local: bool = NetworkSim.current_ip == NetworkSim.home_ip
	$Save.disabled = not local or not parser.job.is_empty()
	$Load.disabled = $Save.disabled
	links.refresh(parser.hops, parser.target)
	_update_shortcuts()
	var archive: String = NetworkSim.nodes[NetworkSim.SUNDIAL].next
	var vault: String = NetworkSim.nodes[archive].next
	var ip: String = NetworkSim.current_ip
	stage = 0
	if "skycrane_t3.bp" in GameState.vaulted_blueprints:
		stage = 3
		$Objective.text = "SkyCrane blueprint secured. Return home and save your campaign." if not local else "SkyCrane blueprint secured. Use save to keep your progress."
	elif NetworkSim.SUNDIAL not in NetworkSim.known:
		$Objective.text = "Scan the network for Sundial, a missing Aether-Silica relay."
	else:
		var goal: String = NetworkSim.SUNDIAL
		if archive in NetworkSim.known and parser.tier() >= 2:
			goal = archive
			stage = 1
		if vault in NetworkSim.known and parser.tier() >= 3:
			goal = vault
			stage = 2
		if local:
			$Objective.text = "Open %s with crack %s." % [NetworkSim.nodes[goal].name, goal]
		elif ip != goal:
			$Objective.text = "Run scrub_log, then disconnect. Your next link is %s." % NetworkSim.nodes[goal].name
		elif goal == vault:
			$Objective.text = "Recover the blueprint with download skycrane_t3.bp"
		elif NetworkSim.nodes[goal].next in NetworkSim.known:
			$Objective.text = "Install the upgrade with download cracker_v%d.bin" % (stage + 2)
		else:
			$Objective.text = "Run cat ghost.log here. Solve the recording, then enter decode <ip>."
	queue_redraw()
