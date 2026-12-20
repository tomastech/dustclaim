class_name KharosLesson
extends RefCounted

# Keep the player's progress through the examples on this visit only.
var guiding := false
var skip: BaseButton
var action: BaseButton
var _dismissed := false
var _used_orders := false
var _offered := false
var _example := false
var _command := ""
var _pressed := ""
var _share := 0
var _worker: UnitBase
var _probe: UnitBase
var _clock := 0.0
var _repay := 0.0
var _outcome := ""


func reset(ops: FieldOperations) -> void:
	guiding = GameState.practice and not _dismissed
	_example = false
	_offered = false
	_command = ""
	_pressed = ""
	_worker = null
	_probe = null
	_share = 0
	_clock = 0.0
	_repay = 0.0
	_outcome = ""
	if skip:
		skip.hide()
		action.hide()
		if "accessibility_name" in ops.game.hud.fold:
			ops.game.hud.fold.set("accessibility_name", "")
	if not GameState.practice or skip:
		return
	skip = _button(ops.game.hud, KEY_F3, _dismiss.bind(ops))
	action = _button(ops.game.hud, KEY_F2, _activate.bind(ops))
	action.button_down.connect(func() -> void: _pressed = _command)
	ops.cargo_delivered.connect(_credit)
	ops.game.wheel_focus_ended.connect(_orders)


func _button(hud: FieldHUD, key: Key, handler: Callable) -> BaseButton:
	var button := BaseButton.new()
	hud.fold.add_child(button)
	button.focus_mode = Control.FOCUS_NONE
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var event := InputEventKey.new()
	event.keycode = key
	button.shortcut = Shortcut.new()
	button.shortcut.events = [event]
	button.pressed.connect(handler)
	button.hide()
	return button


func _orders() -> void:
	if GameState.practice:
		_used_orders = true


func _dismiss(ops: FieldOperations) -> void:
	if available(ops.game.hud) and _clock <= 0.0:
		_skip()


func _skip() -> void:
	guiding = false
	_dismissed = true
	_share = 0
	_command = ""
	skip.hide()
	action.hide()


func _credit(receipt: Dictionary) -> void:
	if not GameState.practice or receipt.share <= 0 or _offered:
		return
	_offered = true
	_share = receipt.share
	_worker = instance_from_id(receipt.unit) as UnitBase


func _interrupted(hud: FieldHUD) -> bool:
	var ops := hud.game.ops
	if not hud.reports.is_empty() or hud.breach_visible() or not ops.battle.reactions.is_empty():
		return true
	for bot: UnitBase in ops.units:
		if bot != _probe and bot.enemy() and ops.spotted(bot):
			return true
	return false


func available(hud: FieldHUD) -> bool:
	var game := hud.game
	return GameState.practice and not (_clock > 0.0 and _outcome) and hud.fold.visible and not hud.expanded and not hud.world.visible \
		and not game.wheel.visible and not game.setup.visible and not game.terminal.visible \
		and game.ops.menu.is_empty() and game.ops.build.is_empty() and not game.ops.battle.relay.active() \
		and GameState.planets.result.is_empty() and not _interrupted(hud)


func _cue(ops: FieldOperations) -> Array:
	if _clock > 0.0:
		return ["DRILL   /   %d s" % ceili(_clock), "Move crawler clear", ""] if not _outcome else []
	if _share > 0 and is_instance_valid(_worker) and _worker.hp > 0 and not _worker.carrier:
		return ["+%d SHARE" % _share, "Dodge one shot" if guiding else "Intake complete", "DRILL"]
	if not guiding:
		return []
	var plant: BuildingBase
	for building: BuildingBase in ops.grid.buildings:
		if building.code == "SilicaRefinery":
			plant = building
			if plant.remaining <= 0.0:
				break
	if not plant:
		if not _used_orders:
			return ["ORDERS  /  OPTIONAL", "Tap wheel, then Cancel" if ops.game.hud.touch else "Tap ` then Esc to close", ""]
		if _example:
			return ["%d CR" % (ops.grid.cost("Foundation") + ops.grid.cost("SilicaRefinery")), "Pad + refinery", "BACK"]
		return ["BUILD", "Choose Refinery", "COST"]
	if plant.remaining > 0.0:
		return ["REFINERY   /   %d s" % ceili(plant.remaining), "Crawler comes with it", ""]
	var bot: UnitBase = ops.unit
	if not bot or bot.code != "CrawlerHarvester":
		return ["FIRST HAUL", "Choose Crawler" if ops.structure == plant else "Select a crawler", ""]
	match bot.state:
		"SEEK_SILICA":
			return ["ON THE WAY", "Loading starts at ore", ""]
		"HARVESTING":
			return ["LOADING", "Full bins return home", ""]
		"RETURN_TO_REFINERY", "UNLOADING":
			return ["INTAKE", "Delivery earns share", ""]
	if bot.cargo > 0.0:
		return ["CARGO ABOARD", "Choose Unload", ""]
	return ["CRAWLER", "Choose Harvest", ""]


func _card(hud: FieldHUD) -> Array:
	var cue: Array = _cue(hud.game.ops) if available(hud) else []
	_command = cue[2] if not cue.is_empty() and not hud.folded else ""
	skip.visible = not cue.is_empty() and not hud.folded and _clock == 0.0
	action.visible = not _command.is_empty()
	return cue


func draw(hud: FieldHUD) -> bool:
	var cue := _card(hud)
	if "accessibility_name" in hud.fold:
		var title: String = "" if cue.is_empty() else cue[0] + ". " + cue[1]
		if hud.fold.get("accessibility_name") != title:
			hud.fold.set("accessibility_name", title)
	if cue.is_empty():
		return false
	var p: Vector2 = hud.fold.position
	hud.fold.tooltip_text = "" if hud.touch else "Toggle practice details"
	hud._label(p + Vector2(35, 25), cue[0], hud.GOLD, 17, hud.FACE)
	if hud.folded:
		return true
	hud._label(p + Vector2(15, 56), cue[1], hud.CREAM, 16)
	if skip.visible:
		_paint(hud, skip, "SKIP", 264, "Skip practice tips")
	if action.visible:
		var label: String = "Start one-shot practice drill" if _command == "DRILL" else "Toggle example cost"
		_paint(hud, action, _command, 190, label)
	return true


func _paint(hud: FieldHUD, button: BaseButton, text: String, x: int, description: String) -> void:
	button.position = Vector2(x - 2, 3) if hud.narrow_phone else Vector2(x, 6)
	button.size = Vector2(70, 69) if hud.narrow_phone else Vector2(66, 63)
	if "accessibility_name" in button:
		button.set("accessibility_name", description)
	var rect := Rect2(hud.fold.position + button.position, button.size)
	var hover := button.is_hovered() and not hud.touch
	var ink: Color = hud.MINT if button == action else hud.MUTED
	OrbitUI.plate(hud, rect, hud.SKY if hover else hud.GLASS, ink)
	if hover:
		ink = Color("101825")
	var width := hud.FACE.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x
	hud._label(rect.get_center() + Vector2(-width * 0.5, 6 if hud.touch else -1), text, ink, 16, hud.FACE)
	if not hud.touch:
		hud._label(rect.get_center() + Vector2(-8, 18), "F2" if button == action else "F3", ink, 13)


func _activate(ops: FieldOperations) -> void:
	# Pointer gestures produce button_down. Keyboard shortcuts emit pressed directly.
	var stale := not _pressed.is_empty() and _command != _pressed
	_pressed = ""
	if not available(ops.game.hud) or stale or not _command:
		return
	var cue := _cue(ops)
	if cue.is_empty() or cue[2] != _command:
		return
	if _command != "DRILL":
		_example = not _example
		return
	var flank := _flank(ops)
	if not flank.is_finite():
		ops.alert("Drill needs a healthy crawler in open ground.")
		return
	ops.select_unit(_worker)
	ops.game.focus = _worker.pos
	_probe = ops.spawn("KestrelScout", flank, "peer")
	_probe.holding = true
	_probe.state = "HOLD"
	_probe.cooldown = 60.0
	_probe.face(_worker.pos - flank, 1.0)
	guiding = true
	_clock = 5.0
	_outcome = ""
	ops.alert("Drill / Move your crawler away from the scout.")
	AudioSynth.play("danger")


func _flank(ops: FieldOperations) -> Vector2:
	if _worker.hp < 100.0 or _worker.hostile() or _worker.carrier:
		return Vector2.INF
	for i: int in 16:
		var p := ops.game._nearest(_worker.pos + Vector2.RIGHT.rotated(i * TAU / 16) * 9.4)
		if p.distance_to(CombatUnitAI.HOME) < 14 or not ops.vision.sees(p) or p.distance_to(_worker.pos) < 6.0:
			continue
		if ops.battle._target(p, 10.0, "peer", false) != _worker or ops.battle._target(p, 12.0, "peer", false, true):
			continue
		return p
	return Vector2.INF


func tick(ops: FieldOperations, simulation_delta: float) -> void:
	if _clock <= 0.0:
		return
	_clock -= simulation_delta / ops.speed
	if _clock < 0.00001:
		_clock = 0.0
	if _outcome:
		if _clock == 0.0:
			_finish(ops)
		return
	if not is_instance_valid(_probe) or _probe.hp < _probe.maximum:
		_outcome = "Scout repelled"
	elif not is_instance_valid(_worker) or _worker.hp < 100 or _worker.carrier or _worker.hostile() \
			or not ops.spotted(_probe) or _interrupted(ops.game.hud) or not GameState.planets.result.is_empty():
		_outcome = "Drill stopped"
	elif _worker.pos.distance_to(_probe.pos) > _probe.config.range_m:
		_outcome = "Crawler clear"
	elif _clock > 0.0:
		_probe.face(_worker.pos - _probe.pos, simulation_delta)
		return
	elif ops.battle._target(_probe.pos, _probe.config.range_m, "peer", false) == _worker:
		# Permit a single ordinary shot at this worker only. Repay exactly its damage.
		var health := _worker.hp
		_probe.cooldown = 0.0
		ops.battle.combat(_probe)
		_probe.cooldown = 60.0
		_repay = health - _worker.hp
		if _repay > 0.0:
			_outcome = "Hit / Hull restored"
			_clock = 0.65
			return
		_outcome = "Shot missed"
	else:
		_outcome = "Crawler covered"
	_finish(ops)


func _finish(ops: FieldOperations) -> void:
	if _repay > 0.0 and is_instance_valid(_worker) and _worker.hp > 0.0:
		_worker.hp = minf(_worker.maximum, _worker.hp + _repay)
	if is_instance_valid(_probe) and _probe.hp > 0.0:
		ops.destroy(_probe, "")
	_probe = null
	_repay = 0.0
	_clock = 0.0
	_share = 0
	_skip()
	if not _interrupted(ops.game.hud):
		ops.alert(_outcome + " / Drill over")
