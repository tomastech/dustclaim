class_name SignalPanel
extends Control

const AMBER: Color = TerminalOS.ORANGE
const PALE: Color = TerminalOS.WHITE
const MINT: Color = TerminalOS.MINT
const DIM: Color = TerminalOS.MUTED
const RED: Color = Color("ff8179")
const RULE: Color = TerminalOS.LINE
const FACE: Font = TerminalOS.FACE
const MONO: Font = TerminalOS.MONO
const BRIEFS: Dictionary = {
	"orders": "A dispatcher reads out crew names. Listen for the next raid or jam the roll call to hold reinforcements.",
	"grid": "The night crew is testing the gun relays. Listen for patrols or jam the test to silence the guns.",
	"industry": "A foreman calls for empty hoppers. Listen for freight or jam the line to stop ore processing and construction."
}

@onready var shell: TerminalOS = get_parent()
var keys: Dictionary = {}
var feedback: String = ""
var _expires: float = 0.0
var small: bool
var _elapsed: float = 0.0


func _ready() -> void:
	for key: String in ["shell", "pause", "prev", "next", "tune 1", "tune 2", "tune 3", "listen", "jam", "abort", "guard", "decoy", "repair", "watch", "locate", "authorize", "skip"]:
		var button: Button = Button.new()
		add_child(button)
		keys[key] = button
		button.focus_mode = FOCUS_NONE
		button.pressed.connect(_press.bind(key))
		_style(key, false)
	keys.prev.tooltip_text = "Previous commander"
	keys.next.tooltip_text = "Next commander"
	keys.guard.tooltip_text = "Stop the incoming outage."
	keys.decoy.tooltip_text = "Stop the outage, reveal the attacker and delay their next wave by up to 30s."
	keys.repair.tooltip_text = "Restore the affected system immediately."
	keys.watch.tooltip_text = "Override automatic defense until your next preset or cyber order. AEGIS respects the credit reserve."
	keys.authorize.tooltip_text = "Authorize this intercept only. Raid approval stays separate."
	keys.skip.tooltip_text = "Keep this tape for manual use until the next window."
	keys.listen.tooltip_text = "Read force strength, credits and raid plans. Find a cache during exploration or track patrols and convoys during combat."


func _style(key: String, lit: bool) -> void:
	var button: Button = keys[key]
	shell._style(button, lit)
	button.add_theme_font_override("font", MONO)
	button.add_theme_font_size_override("font_size", 14)
	button.add_theme_stylebox_override("disabled", shell._box(TerminalOS.INK, RULE))
	button.add_theme_color_override("font_disabled_color", Color("82909e"))
	button.set_meta("lit", lit)


func _press(key: String) -> void:
	var ops: FieldOperations = GameState.field
	var desk: SignalDesk = ops.signals
	match key:
		"pause":
			ops.paused = not ops.paused
			queue_redraw()
		"locate":
			ops.game.follow = false
			if desk.cache >= 0:
				ops.game.focus = ops.expedition.points[desk.cache]
			elif desk.effect == "feed":
				ops.game.focus = CombatUnitAI.BASES[desk.effect_ip]
			ops.game.field_view()
		"prev", "next":
			var rivals: Array = ops.battle.rivals.keys()
			var index: int = rivals.find(desk.target) + (-1 if key == "prev" else 1)
			shell._submit("target " + rivals[index % rivals.size()])
		_:
			shell._submit(key)


func reply(verb: String, result: String) -> void:
	var desk: SignalDesk = GameState.field.signals
	var normal: bool = verb == desk.action or result == desk.command("ops") or result.begins_with("Channel ") or (verb == "authorize" and desk.pilot.automatic)
	feedback = "" if normal else result
	_expires = 5.0
	_elapsed = 0.0
	queue_redraw()


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	if not feedback.is_empty():
		_expires -= delta
		if _expires <= 0.0:
			feedback = ""
	_elapsed += delta
	if _elapsed >= 0.1:
		_elapsed = 0.0
		queue_redraw()
		if not small:
			shell.queue_redraw()


func _key(key: String, title: String, x: float, y: float, w: float, h: float, enabled: bool = true, lit: bool = false) -> void:
	var button: Button = keys[key]
	if button.get_meta("lit") != lit:
		_style(key, lit)
	button.text = title
	button.disabled = not enabled
	var px: int = 12 if small else 15
	if button.get_theme_font_size("font_size") != px:
		button.add_theme_font_size_override("font_size", px)
	shell._place(button, x, y, w, h)


func _label(x: float, y: float, value: String, color: Color = PALE, px: int = 15, font: Font = MONO) -> void:
	draw_string(font, Vector2(x, y).round(), value, HORIZONTAL_ALIGNMENT_LEFT, -1, px, color)


func _draw() -> void:
	var ops: FieldOperations = GameState.field
	if not ops or not ops.signals:
		return
	small = size.x < 890
	var left: float = 14 if small else 24
	var w: float = size.x - left * 2
	var desk: SignalDesk = ops.signals
	var cut: float = w if small else roundf(w * 0.57)
	var side: float = left if small else left + cut + 48
	var span: float = size.x - side - left
	for i: int in 7:
		var height: float = [6, 14, 24, 11, 19, 9, 4][i]
		draw_rect(Rect2(left + i * 4, 24 - height / 2, 2, height), AMBER)
	_label(left + 36, 30, "SIGNAL DESK", PALE, 16 if small else 21, FACE)
	var clock: String = "%02d:%02d" % [floori(ceili(desk.remaining) / 60.0), ceili(desk.remaining) % 60]
	if small:
		_label(left + 151, 29, clock, AMBER, 14)
	else:
		_label(left + 236, 29, "INTERCEPT  %02d    /    %s    /    HEAT  %02d" % [desk.round_id + 1, clock, desk.heat], AMBER)
		if shell.parser.trace_left > 0.0:
			_label(side, 29, "TRACE %ds" % ceili(shell.parser.trace_left), RED)
	var bw: float = 78 if small else 115
	_key("pause", "RESUME" if ops.paused else "PAUSE", size.x - left - 2 * bw - 8, 7, bw, 33, true, ops.paused)
	_key("shell", ">_ SHELL", size.x - left - bw, 7, bw, 33)
	if not small:
		draw_line(Vector2(side - 24, 48), Vector2(side - 24, size.y), RULE)
	var divider: float = roundf(size.y * 0.57)
	_intercept(ops, left, cut, divider if small else size.y)
	_defense(ops, side, divider if small else 48.0, span, 137 if small else divider - 48)
	_report(desk, side, divider + (137 if small else 0), span)


func _intercept(ops: FieldOperations, x: float, w: float, bottom: float) -> void:
	var desk: SignalDesk = ops.signals
	var mode: String = desk.scenario()
	var locked: bool = not desk.action.is_empty() or desk.used
	var relation: String = "RIVAL"
	if desk.target.is_empty():
		relation = "PUBLIC"
	elif Commanders.allied("", desk.target):
		relation = "ALLY"
	elif Commanders.truce("", desk.target):
		relation = "TRUCE"
	elif GameState.planets.protected:
		relation = "NEUTRAL"
	var target: String = "%s  /  %s" % [desk.name_tag().to_upper(), relation]
	var inset: float = 36 if small else 45
	var y: float = 57 if small else 70
	var selectable: bool = not locked and ops.battle.rivals.size() > 1
	_key("prev", "<", x, y, inset, 32, selectable)
	_key("next", ">", x + w - inset, y, inset, 32, selectable)
	_label(x + inset + 12, y + 22, target, MINT if relation in ["ALLY", "TRUCE"] else AMBER, 13 if small else 16)
	var title: String = SignalDesk.TITLES[mode]
	draw_string(FACE, Vector2(x, y + 23), title.to_upper(), HORIZONTAL_ALIGNMENT_RIGHT, w - inset - 12, 14 if small else 20, PALE)
	var wave: Rect2 = Rect2(x, y + (40 if small else 52), w, bottom - (271 if small else 370))
	_tape(wave, desk.tape())
	y = wave.end.y
	_label(x, y + (19 if small else 30), "Match a channel. " + SignalDesk.HINTS[mode], PALE, 13 if small else 17)
	y += 27 if small else 45
	var bw: float = (w - 16) / 3
	for i: int in 3:
		var key: String = "tune %d" % (i + 1)
		_key(key, "%d / %s" % [i + 1, desk.band(i + 1)], x + (bw + 8) * i, y, bw, 32 if small else 43, not locked, desk.tuned == i + 1)
	y += 50 if small else 72
	var lock: String = desk.jam_lock()
	var risk: String = "Exposure if matched   /   Wrong channel always exposes you."
	if small:
		risk = "Exposure odds below. Wrong channel = 100%."
	if relation in ["ALLY", "TRUCE"]:
		risk = "Spying risks trade and your pact. Wrong = 100%." if small else "Exposure risks trust, trade and your pact. Wrong = 100%."
	if desk.target.is_empty():
		risk = "Public tape. A wrong channel wastes this intercept."
	if desk.used:
		risk = "Tape spent. Next intercept in %ds." % ceili(desk.remaining)
	elif desk.effect_left > 0:
		risk = "Channel occupied for %ds." % ceili(desk.effect_left)
	elif not desk.action.is_empty():
		risk = "%s%s  /  %.1fs  /  %s" % ["AEGIS " if desk.pilot.automatic else "", desk.action.to_upper(), desk.countdown, "Paused" if ops.paused else "Transmitting"]
		draw_rect(Rect2(x, y + 6, w * (1.0 - desk.countdown / SignalDesk.LINK), 3), AMBER)
	_label(x, y, risk, AMBER if relation in ["ALLY", "TRUCE"] else DIM, 11 if small else 15)
	y += 14 if small else 19
	var ready: bool = not locked and desk.tuned > 0 and desk.effect_left <= 0 and desk.remaining >= SignalDesk.LINK
	var half: float = (w - 8) * 0.5
	var height: float = 34 if small else 46
	_key("listen", "LISTEN   %d%%" % desk.risk("listen"), x, y, half, height, ready, ready)
	keys.abort.visible = not desk.action.is_empty()
	keys.jam.visible = desk.action.is_empty()
	if keys.abort.visible:
		_key("abort", "ABORT", x + half + 8, y, half, height, true, true)
	else:
		_key("jam", "JAM   %d%%" % desk.risk("jam"), x + half + 8, y, half, height, ready and lock.is_empty())
	y += height + (18 if small else 27)
	var lead: String = "Intel + cache lead" if ops.battle.peace_left() > 0 else "Intel + patrol and convoy feed for 25s"
	if desk.target.is_empty():
		lead = "Locate an unclaimed cache"
	_label(x, y, lead, MINT, 12 if small else 15)
	var result: String = SignalDesk.RESULTS[mode] + " for 25s"
	_label(x, y + (17 if small else 24), lock if lock else result, DIM if lock else AMBER, 12 if small else 15)
	keys.jam.tooltip_text = result


func _tape(rect: Rect2, tape: String) -> void:
	draw_rect(rect, Color("0b1518"))
	draw_rect(rect, Color("334b4b"), false)
	var step: float = rect.size.x / 6.0
	var points: PackedVector2Array = []
	for i: int in 24:
		var axis: float = rect.position.x + i * step / 4.0
		draw_line(Vector2(axis, rect.position.y), Vector2(axis, rect.end.y), Color("25403e") if i % 4 == 0 else Color("152928"))
	for i: int in 6:
		var x: float = rect.position.x + i * step
		var high: bool = tape[i] == "1"
		var y: float = rect.position.y + rect.size.y * (0.18 if high else 0.55)
		points.append(Vector2(x, y))
		points.append(Vector2(x + step, y))
		_label(x + step * 0.5 - 5, rect.end.y - (5 if small else 11), tape[i], PALE, 13 if small else 19)
	draw_polyline(points, Color(MINT, 0.12), 7.0)
	draw_polyline(points, MINT, 2.0)
	var desk: SignalDesk = GameState.field.signals
	var fraction: float = desk.countdown / SignalDesk.LINK if desk.action else desk.remaining / SignalDesk.WINDOW
	var head: float = rect.position.x + rect.size.x * (1.0 - fraction)
	draw_line(Vector2(head, rect.position.y), Vector2(head, rect.end.y), Color(AMBER, 0.6), 1.5)
	draw_rect(Rect2(head - 3, rect.position.y, 6, 4), AMBER)


func _defense(ops: FieldOperations, x: float, y: float, w: float, h: float) -> void:
	var d: SignalDefense = ops.defense
	var attack: bool = d.warning > 0
	var down: bool = d.outage > 0
	var ink: Color = RED if attack or down else MINT
	if small:
		draw_line(Vector2(x, y), Vector2(x + w, y), RULE)
	var top: float = y + (24 if small else 36)
	_label(x, top, "CYBER DEFENSE", ink, 17 if small else 21, FACE)
	_label(x + (149 if small else 191), top, "%d CR" % GameState.credits, DIM, 12 if small else 14)
	var bw: float = 112 if small else 130
	_key("watch", "WATCH  " + ("ON" if d.auto_guard else "OFF"), x + w - bw, top - 22, bw, 30, true, d.auto_guard)
	var state: String = "No incoming threats"
	if attack or down:
		state = "%s / %s %s %ds" % [Commanders.name_of(d.source), d.kind, "offline for" if down else "hit in", ceili(d.warning + d.outage)]
	var line: float = top + (28 if small else h * 0.21)
	_label(x, line, state, ink, 14 if small else 19)
	var meter: float = d.warning / SignalDefense.WARNING if attack else d.outage / SignalDefense.DURATION
	draw_rect(Rect2(x, line + 8, w, 3), RULE)
	draw_rect(Rect2(x, line + 8, w * meter, 3), ink)
	var width: float = (w - 12) / 3
	var row: float = line + (18 if small else 28)
	for i: int in 3:
		var verb: String = ["guard", "decoy", "repair"][i]
		var price: int = [SignalDefense.GUARD_COST, SignalDefense.DECOY_COST, SignalDefense.REPAIR_COST][i]
		var active: bool = (down if i == 2 else attack) and GameState.credits >= price
		_key(verb, "%s %d" % [verb.to_upper(), price], x + (width + 6) * i, row, width, 32 if small else 42, active, active)
	var hint: String = "Guard blocks. Decoy also reveals and delays."
	if d.auto_guard:
		var mode: String = "Counter" if ops.advisor.standing.cyber == "counter" else "Guard"
		hint = "%s at 5s  /  Reserve %d CR" % [mode, ops.advisor.standing.reserve]
		if ops.advisor.paused or not ops.advisor.enabled.defense:
			hint = "AEGIS paused" if ops.advisor.paused else "Watch on hold. Enable Defense in AEGIS."
		elif attack or down:
			var order: String = d.response()
			if order.is_empty():
				hint = "Recovery imminent" if down and d.outage <= 5.0 else "Reserve blocks response. Manual control available."
			else:
				hint = "AEGIS / %s %s" % [order.to_upper(), "now" if down else "with 5s left"]
	_label(x, row + (53 if small else 70), hint, DIM, 11 if small else 13)
	if not small:
		_label(x, row + 94, "22s warning   /   18s outage if unanswered", DIM, 13)
		var news: String = ops.battle.rival_signals.headline()
		if news:
			_label(x, row + 122, "LAST RX   " + news, AMBER, 13)


func _report(desk: SignalDesk, x: float, y: float, w: float) -> void:
	draw_line(Vector2(x, y), Vector2(x + w, y), RULE)
	var px: int = 12 if small else 15
	var pending: Dictionary = desk.pilot.suggestion
	keys.authorize.visible = not pending.is_empty()
	keys.skip.visible = not pending.is_empty()
	keys.locate.visible = pending.is_empty() and (desk.cache >= 0 or desk.effect == "feed")
	if not pending.is_empty():
		var title: String = "AEGIS  /  %s %s" % [pending.verb.to_upper(), desk.name_tag().to_upper()]
		_label(x, y + (23 if small else 33), title, AMBER, 17 if small else 20, FACE)
		var why: String = "Support arriving raiders. " + SignalDesk.RESULTS[desk.scenario()] + " for 25s." if pending.verb == "jam" else "Check their strength and next raid before choosing a target."
		draw_multiline_string(MONO, Vector2(x, y + (41 if small else 64)), "%d%% exposure. %s" % [desk.risk(pending.verb), why], HORIZONTAL_ALIGNMENT_LEFT, w, px, -1, PALE)
		var half: float = (w - 8) * 0.5
		var row: float = y + (73 if small else 115)
		_key("authorize", "AUTHORIZE", x, row, half, 36, true, true)
		_key("skip", "SKIP TAPE", x + half + 8, row, half, 36)
		if not small:
			_label(x, row + 66, "Choose another channel to take over.", DIM, 14)
		return
	_label(x, y + (24 if small else 36), "FIELD REPORT", AMBER, 16 if small else 20, FACE)
	_key("locate", "LOCATE >", x + w - 105, y + (3 if small else 12), 105, 29)
	if desk.effect_left > 0:
		_label(x + 156, y + (23 if small else 35), "%s %ds" % [desk.effect.to_upper(), ceili(desk.effect_left)], MINT, px)
	var report: String = desk.report
	if report.is_empty():
		report = BRIEFS[desk.scenario()] if desk.target else "A survey drone is still calling home. Match its signal to find a cache."
		report += "\nOne attempt per 90s."
	if not feedback.is_empty():
		report = feedback
	draw_multiline_string(MONO, Vector2(x, y + (45 if small else 69)), report, HORIZONTAL_ALIGNMENT_LEFT, w, px, -1, RED if "EXPOSED" in report else PALE)
	if not small:
		var ops: FieldOperations = GameState.field
		var mode: String = ops.advisor.standing.espionage.to_upper()
		var state: String = "Full Auto required" if not ops.advisor.autoplay else "Ready on field"
		if ops.advisor.paused or not ops.advisor.priorities.aggression or mode == "OFF":
			state = "Suspended"
		elif desk.pilot.automatic:
			state = "Transmitting"
		elif desk.used:
			state = "Tape spent"
		elif desk.pilot.held:
			state = "Manual control"
		_label(x, size.y - 13, "AEGIS  /  %s  /  %s" % [mode, state], MINT, 14)
