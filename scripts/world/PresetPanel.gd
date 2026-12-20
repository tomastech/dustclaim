class_name PresetPanel
extends RefCounted

var hud: FieldHUD
var ops: FieldOperations:
	get: return hud.game.ops
var library: AegisPresets:
	get: return hud.game.presets
var open: FieldHUD.FieldKey
var warning: FieldHUD.FieldKey
var indicator: FieldHUD.FieldKey
var editor: LineEdit = LineEdit.new()
var _slots: Array[FieldHUD.FieldKey] = []
var _keys: Array[FieldHUD.FieldKey] = []
var _priorities_key: FieldHUD.FieldKey
var _orders_key: FieldHUD.FieldKey
var _standard_key: FieldHUD.FieldKey
var _switch_key: FieldHUD.FieldKey
var _switch_keys: Array[FieldHUD.FieldKey] = []
var _steps: Array[FieldHUD.FieldKey] = []
var _targets: Dictionary = {}
var _back: FieldHUD.FieldKey
var _pin: FieldHUD.FieldKey
var _restore: FieldHUD.FieldKey
var _revision: int = -1
var _save_key: FieldHUD.FieldKey
var _apply_key: FieldHUD.FieldKey
var _delete_key: FieldHUD.FieldKey
var _selected: int = 0
var _live: int
var _confirm: String = ""
var _feedback: String = ""
var _preview: Dictionary = {}


func _init(parent: FieldHUD) -> void:
	hud = parent
	open = hud._button("PRESETS  4", toggle)
	open.ink = FieldHUD.SKY
	open.px = 13
	warning = hud._button("", _resolve, true)
	warning.px = 14
	indicator = hud._button("", switches)
	indicator.px = 13
	indicator.tooltip_text = "Review or override automatic preset changes"
	for i: int in AegisPresets.SLOTS:
		_slots.append(_key(_select.bind(i)))
	_priorities_key = _key(_priorities)
	_orders_key = _key(hud.standing.toggle)
	_standard_key = _key(_use.bind(AegisPresets.STANDARD))
	_switch_key = _key(switches)
	_switch_key.px = 13
	_switch_key.ink = FieldHUD.SKY
	_switch_key.tooltip_text = "Choose when to switch presets automatically [5]"
	_back = _auto_key(toggle)
	for kind: String in AegisPresets.CONDITIONS:
		_targets[kind] = [_auto_key(_cycle.bind(kind, -1)), _auto_key(_cycle.bind(kind, 1)), _auto_key(_cycle.bind(kind, 1))]
	for step: int in [-1000, -100, 100, 1000]:
		_steps.append(_auto_key(_threshold.bind(step)))
	_pin = _auto_key(_hold)
	_pin.tooltip_text = "Hold or resume preset changes only"
	_restore = _auto_key(_revert)
	_restore.tooltip_text = "Restore and hold the previous strategy"
	_save_key = _key(_save)
	_save_key.tooltip_text = "Save your current live settings into the selected slot"
	_apply_key = _key(_apply)
	_delete_key = _key(_delete)
	_delete_key.ink = FieldHUD.RED
	editor.name = "PresetName"
	editor.placeholder_text = "Preset name"
	editor.max_length = AegisPresets.NAME_LENGTH
	editor.add_theme_font_override("font", FieldHUD.MONO)
	editor.add_theme_font_size_override("font_size", 14)
	editor.add_theme_color_override("font_color", FieldHUD.CREAM)
	editor.add_theme_color_override("caret_color", FieldHUD.MINT)
	editor.tooltip_text = "Name for the current priorities and standing orders"
	editor.text_submitted.connect(_submit)
	editor.text_changed.connect(_changed)
	editor.hide()
	hud.add_child(editor)


func _key(action: Callable) -> FieldHUD.FieldKey:
	var key: FieldHUD.FieldKey = hud._button("", action)
	key.px = 14
	_keys.append(key)
	return key


func _auto_key(action: Callable) -> FieldHUD.FieldKey:
	var key: FieldHUD.FieldKey = hud._button("", action)
	key.px = 14
	_switch_keys.append(key)
	return key


func switches() -> void:
	editor.release_focus()
	hud.toggle("switches")
	_feedback = ""
	_live = library.active_slot()


func _cycle(kind: String, step: int) -> void:
	var options: Array[int] = [AegisPresets.OFF]
	for i: int in AegisPresets.SLOTS:
		if library.filled(i):
			options.append(i)
	options.append(AegisPresets.DEFEND)
	options.append(AegisPresets.STANDARD)
	var index: int = posmod(options.find(library.rule(kind)) + step, options.size())
	_feedback = library.set_rule(kind, options[index])


func _threshold(step: int) -> void:
	_feedback = library.set_threshold(clampi(library.threshold + step, 100, AegisPresets.MAX_THRESHOLD))


func _hold() -> void:
	library.set_hold(not library.hold)
	_feedback = ""


func _revert() -> void:
	library.restore_now()
	_feedback = ""


func toggle() -> void:
	hud.toggle("presets")
	if ops.menu == "presets":
		_live = library.active_slot()
		var index: int = 0
		while index < AegisPresets.SLOTS and library.filled(index):
			index += 1
		_select(_live if _live >= 0 else index % AegisPresets.SLOTS)


func _select(slot: int) -> void:
	_selected = slot
	_feedback = ""
	_confirm = ""
	_preview = library.profile(slot) if library.filled(slot) else library.current()
	editor.release_focus()
	editor.text = library.title(slot) if library.filled(slot) else "Preset %d" % (slot + 1)


func _changed(_value: String) -> void:
	_confirm = ""
	_feedback = ""


func _submit(_value: String) -> void:
	editor.release_focus()
	_save()


func _save() -> void:
	editor.release_focus()
	if library.filled(_selected) and _confirm != "save":
		_confirm = "save"
		_feedback = "Replace %s with live rules?" % library.title(_selected)
		return
	var error: String = library.save(_selected, editor.text)
	_confirm = ""
	if not error.is_empty():
		_feedback = error
		return
	_live = _selected
	_select(_selected)
	_feedback = "Saved %s on this device." % library.title(_live)


func _delete() -> void:
	editor.release_focus()
	if _confirm != "delete":
		_confirm = "delete"
		_feedback = "Delete %s and its switches?" % library.title(_selected)
		return
	var error: String = library.remove(_selected)
	_confirm = ""
	if not error.is_empty():
		_feedback = error
		return
	_live = library.active_slot()
	_select(_selected)
	_feedback = "Preset deleted. Linked switches cleared."


func _apply() -> void:
	_use(_selected)


func _use(slot: int) -> void:
	if not library.apply(slot):
		return
	_live = slot
	_select(_selected)
	_feedback = "%s active. %s" % [library.title(slot), "Switches held." if library.hold else "Mode unchanged."]


func _priorities() -> void:
	if ops.menu != "advisor":
		hud.toggle("advisor")
	hud.page = 1


func _resolve() -> void:
	match ops.advisor.warnings.key:
		6: ops.game.signals_view()
		2: hud.plans.toggle()
		3:
			if ops.menu != "standing":
				hud.standing.toggle()
		KEY_I: _priorities()


func _place(key: FieldHUD.FieldKey, label: String, x: int, y: int, width: int, active: bool = false) -> void:
	key.position = hud.tray.position + Vector2(x, y)
	key.size = Vector2(width, 31)
	key.text = label
	key.primary = active
	key.show()


func _label(x: int, y: int, value: String, color: Color = FieldHUD.CREAM) -> void:
	hud._label(hud.tray.position + Vector2(x, y), value, color, 12)


func _summary(y: int) -> void:
	var p: Dictionary = _preview.priorities
	var i: int = 0
	for key: String in FieldAdvisor.DEFAULTS:
		var x: int = 15 + i * 92
		_label(x, y, key.capitalize(), FieldHUD.MUTED)
		_label(x, y + 15, FieldHUD.LEVELS[int(p[key])], FieldHUD.MINT if p[key] > 0 else FieldHUD.ORANGE)
		i += 1
	_label(15, y + 33, "%d CR reserve   /   HQ %d   /   Posts %d" % [_preview.reserve, _preview.hq, _preview.posts])
	var asked: PackedStringArray = []
	for kind: String in _preview.ask:
		asked.append(PlanOverlay.TITLES[kind])
	_label(15, y + 49, "Ask     " + (", ".join(asked) if asked else "None"))
	var rivals: PackedStringArray = []
	for ip: String in _preview.avoid:
		rivals.append(Commanders.name_of(ip))
	_label(15, y + 65, "Avoid   " + (" ".join(rivals) if rivals else "None"))
	_label(15, y + 81, "Spy     %s    /    Cyber  %s" % [_preview.espionage.capitalize(), _preview.cyber.capitalize()], FieldHUD.MINT)


func _switch_panel(gap: int) -> void:
	hud._label(hud.tray.position + Vector2(15, 30), "AUTO-SWITCH   [5]", FieldHUD.CREAM, 18, FieldHUD.FACE)
	_place(_back, "<   PRESETS   4", 212, 9, 123)
	var active: String = library.active_rule
	var status: String = "STANDBY"
	if library.hold:
		status = "HELD"
	elif ops.advisor.paused or ops.paused:
		status = "PAUSED"
	elif library.clearing > 0.0:
		status = "CLEAR IN %ds" % ceili(AegisPresets.CLEAR_TIME - library.clearing)
	elif not active.is_empty():
		status = "ACTIVE"
	_label(15, 61, "LIVE   " + library.title(_live), FieldHUD.MINT)
	_label(255, 61, status, FieldHUD.ORANGE if library.hold else FieldHUD.SKY)
	_label(15, 82, "First match wins. Changes save automatically.", FieldHUD.MUTED)
	_label(15, 106 + gap, "WHEN", FieldHUD.SKY)
	_label(150, 106 + gap, "USE PRESET", FieldHUD.SKY)
	var y: int = 114 + gap
	var count: int = 0
	var defend: bool = false
	for kind: String in AegisPresets.CONDITIONS:
		var slot: int = library.rule(kind)
		var armed: bool = slot != AegisPresets.OFF
		defend = defend or slot == AegisPresets.DEFEND
		if armed:
			count += 1
		var row: Array = _targets[kind]
		_label(15, y + 20, AegisPresets.LABELS[kind], FieldHUD.ORANGE if kind == active else FieldHUD.CREAM)
		_place(row[0], "<", 150, y, 34)
		row[1].ink = FieldHUD.MINT if armed else FieldHUD.MUTED
		var target: String = library.title(slot) if armed else "OFF"
		if slot >= 0:
			target = "%02d  %s" % [slot + 1, target]
		row[1].px = 11 if target.length() > 15 else 14
		_place(row[1], target, 189, y, 145, kind == active)
		_place(row[2], ">", 339, y, 34)
		for key: FieldHUD.FieldKey in row:
			key.disabled = not library.readable
		y += 37
	y += gap
	_label(15, y + 20, "Below %d CR" % library.threshold, FieldHUD.SKY)
	for i: int in _steps.size():
		_place(_steps[i], ["−1K", "−100", "+100", "+1K"][i], 150 + 57 * i, y, 52)
		_steps[i].disabled = not library.readable or (library.threshold == 100 and i < 2) or (library.threshold == AegisPresets.MAX_THRESHOLD and i > 1)
	y += 52 + gap
	var info: String = "Higher rows take priority when rules overlap."
	if not active.is_empty():
		info = "%s  /  Back to %s" % [AegisPresets.LABELS[active], library.previous_title()]
	elif library.hold:
		info = "Resume to check conditions again."
	elif count == 0:
		info = "Choose Defend or a preset you saved with 4."
	_label(15, y, info)
	_label(15, y + 18, "Holding a preset only pauses switches." if library.hold else "Previous settings return after 8s clear.", FieldHUD.MUTED)
	y += 30 + gap
	_place(_pin, "RESUME SWITCHES" if library.hold else "HOLD SWITCHES", 15, y, 176, library.hold)
	_place(_restore, "REVERT & HOLD", 197, y, 176, not active.is_empty())
	_restore.disabled = active.is_empty()
	var footer: String = "Editing live settings holds your changes."
	if defend:
		footer = "Defend  /  Defense high, expansion and raids off"
	if not library.readable:
		footer = "Unreadable presets. File left untouched."
	elif not _feedback.is_empty():
		footer = _feedback
	_label(15, y + 53, footer.left(48), FieldHUD.ORANGE if not _feedback.is_empty() or not library.readable else FieldHUD.MUTED)


func _banner() -> void:
	indicator.visible = hud.pause_ai.visible and (library.hold or not library.active_rule.is_empty())
	if not indicator.visible:
		return
	var y: float = hud.control_card.end.y + (68 if warning.visible else 5)
	indicator.position = Vector2(hud.control_card.position.x, y)
	indicator.size = Vector2(hud.control_card.size.x, 31)
	if hud.compact:
		indicator.position = Vector2(128, maxf(y, hud.chart_key.position.y + 38))
		indicator.size.x = hud.size.x - 140
	var reason: String = "Switches held" if library.hold else AegisPresets.LABELS[library.active_rule]
	if library.clearing > 0.0 and not library.hold:
		reason = "Clear in %ds" % ceili(AegisPresets.CLEAR_TIME - library.clearing)
	indicator.ink = FieldHUD.GOLD if library.hold else FieldHUD.MINT
	indicator.text = "%s   /   %s    [5] >" % [reason, library.title(_live)]


func panel() -> void:
	var notice: AegisWarnings = ops.advisor.warnings
	if library.revision != _revision:
		_revision = library.revision
		_live = library.active_slot()
		if _confirm == "save":
			_confirm = ""
			_feedback = "Live settings changed. Check before saving."
		if ops.menu == "presets" and not library.filled(_selected):
			_preview = library.current()
	warning.visible = hud.pause_ai.visible and not notice.message.is_empty()
	if warning.visible:
		warning.position = hud.control_card.position + Vector2(0, hud.control_card.size.y + 5)
		warning.size = Vector2(hud.control_card.size.x, 33)
		warning.text = "!   " + notice.message + "   >"
		warning.tooltip_text = notice.detail
		var line: Vector2 = warning.position + Vector2(0, warning.size.y)
		hud.draw_rect(Rect2(line, Vector2(warning.size.x, 25)), FieldHUD.GLASS)
		hud._label(line + Vector2(10, 17), notice.detail, FieldHUD.CREAM, 11)
	_banner()
	open.visible = ops.menu == "advisor" or ops.menu == "standing"
	if ops.menu != "switches":
		for key: FieldHUD.FieldKey in _switch_keys:
			key.hide()
	if ops.menu != "presets":
		editor.hide()
		for key: FieldHUD.FieldKey in _keys:
			key.hide()
	if ops.menu not in ["presets", "switches"]:
		return
	var top: int = 96 if hud.compact else 75
	var gap: int = clampi(int((hud.menu_bottom() - top - 420) / 4.0), 0, 20)
	hud.tray = Rect2(hud.size.x - 404, top, 388, 412 + 4 * gap)
	hud._plate(hud.tray)
	hud.close.position = hud.tray.position + Vector2(343, 9)
	hud.close.size = Vector2(34, 31)
	if ops.menu == "switches":
		_switch_panel(gap)
		return
	hud._label(hud.tray.position + Vector2(15, 30), "PRESETS   [4]", FieldHUD.CREAM, 18, FieldHUD.FACE)
	_place(_priorities_key, "PRIORITIES", 146, 9, 100)
	_place(_orders_key, "ORDERS", 252, 9, 83)
	var y: int = 47 + gap
	_label(15, y + 20, "LIVE  " + library.title(_live), FieldHUD.MINT)
	_place(_switch_key, "AUTO-SWITCH  5", 176, y, 109, not library.active_rule.is_empty() or library.hold)
	_place(_standard_key, "STANDARD", 291, y, 82)
	y += 39
	for i: int in _slots.size():
		var label: String = library.title(i) if library.filled(i) else "+  EMPTY"
		_slots[i].px = 11 if label.length() > 12 else 14
		_slots[i].ink = FieldHUD.CREAM if library.filled(i) else FieldHUD.MUTED
		_place(_slots[i], "%02d    " % (i + 1) + label, 15 + 182 * (i % 2), y + 36 * (i >> 1), 176, _selected == i)
	var saved: bool = library.filled(_selected)
	y += 121 + gap
	_summary(y)
	y += 91 + gap
	editor.position = hud.tray.position + Vector2(15, y)
	editor.size = Vector2(218, 31)
	editor.show()
	_place(_save_key, "REPLACE?" if _confirm == "save" else "SAVE LIVE", 240, y, 133, not saved or _confirm == "save")
	_place(_apply_key, "APPLY SELECTED", 15, y + 38, 218, saved)
	_place(_delete_key, "DELETE?" if _confirm == "delete" else "DELETE", 240, y + 38, 133, _confirm == "delete")
	_apply_key.disabled = not saved
	_delete_key.disabled = not saved or not library.readable
	_save_key.disabled = not library.readable
	var status: String = _feedback
	if not library.readable:
		status = "Unreadable presets. File left untouched."
	elif status.is_empty():
		status = notice.detail if not notice.detail.is_empty() else ("Preview above. Save Live copies your rules." if saved else "Name this slot to save your current rules.")
	_label(15, y + 94 + gap, status.left(48), FieldHUD.ORANGE if not _confirm.is_empty() or not library.readable or status == notice.detail else FieldHUD.MUTED)
