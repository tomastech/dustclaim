class_name PlanOverlay
extends RefCounted

const COLORS: Dictionary = {"build": FieldHUD.SKY, "outpost": FieldHUD.MINT, "raid": FieldHUD.RED, "trade": FieldHUD.GOLD}
const TITLES: Dictionary = {"build": "BUILD", "outpost": "OUTPOST", "raid": "RAID", "trade": "TRADE"}
var hud: FieldHUD
var game: RelayField:
	get: return hud.game
var ops: FieldOperations:
	get: return game.ops
var plans: AegisPlans:
	get: return ops.advisor.plans
var key: FieldHUD.FieldKey
var tabs: Dictionary = {}
var approve: FieldHUD.FieldKey
var redirect: FieldHUD.FieldKey
var cancel: FieldHUD.FieldKey
var targets: Dictionary = {}
var _labels: Dictionary = {}
var _path: PackedVector2Array = []
var _partner: String = ""
var _navigation: int = -1
var _error: String = ""


func _init(parent: FieldHUD) -> void:
	hud = parent
	key = hud._button("", toggle)
	key.tooltip_text = "Review individual AEGIS orders  /  2"
	key.px = 13
	for kind: String in AegisPlans.KINDS:
		var tab: FieldHUD.FieldKey = hud._button("", review.bind(kind))
		tab.px = 13
		tabs[kind] = tab
	approve = hud._button("APPROVE", _approve, true)
	redirect = hud._button("REDIRECT", _edit)
	cancel = hud._button("CANCEL", _cancel)
	cancel.ink = FieldHUD.RED
	for button: FieldHUD.FieldKey in [approve, redirect, cancel]:
		button.px = 14
	for ip: String in Commanders.IPS:
		var button: FieldHUD.FieldKey = hud._button(Commanders.name_of(ip).to_upper(), _change.bind(ip))
		button.px = 13
		targets[ip] = button


func reset() -> void:
	_labels.clear()
	_partner = ""
	_path.clear()
	_error = ""


func toggle() -> void:
	hud.toggle("plans")
	if ops.menu == "plans" and not plans.pending.is_empty():
		for kind: String in plans.pending:
			if ops.advisor.standing.requires(kind):
				review(kind)
				return
		review(plans.pending.keys()[0])


func _point(kind: String, plan: Dictionary) -> Vector2:
	if not plan.code.is_empty():
		return ops.grid.center(plan.cell)
	if kind == "trade" and plan.ip not in ops.battle.revealed:
		return ops.convoys._dock("", plan.ip)
	return CombatUnitAI.BASES[plan.ip]


func review(kind: String) -> void:
	if kind not in plans.pending:
		return
	if ops.menu != "plans":
		hud.toggle("plans")
	plans.reviewing = kind
	plans.editing = false
	_error = ""
	game.follow = false
	var center: Vector2 = _point(kind, plans.pending[kind])
	game.focus = center + Vector2(-4, 0).rotated(-game.yaw)


func _approve() -> void:
	var kind: String = plans.reviewing
	if plans.approve(kind):
		ops.cancel()
		game._message("AEGIS / %s approved" % TITLES[kind])
	else:
		_error = "Order unavailable. Check current conditions."


func _cancel() -> void:
	var kind: String = plans.reviewing
	if kind not in plans.pending:
		return
	plans.cancel(kind)
	ops.cancel()
	game._message("Build skipped" if kind == "build" else "%s cancelled / deferred 90s" % TITLES[kind])


func _edit() -> void:
	plans.editing = not plans.editing
	_error = ""


func _change(ip: String, cell: Vector2i = Vector2i.ZERO) -> void:
	var kind: String = plans.reviewing
	_error = plans.redirect(kind, ip, cell)
	if _error.is_empty():
		review(kind)


func click(pixel: Vector2, right: bool) -> bool:
	if not ops.squad.armed.is_empty() or not ops.build.is_empty() or ops.menu not in ["", "plans"]:
		return false
	if not plans.editing:
		if not right and not hud.expanded:
			for kind: String in _labels:
				if _labels[kind].has_point(pixel) and kind in plans.pending:
					review(kind)
					return true
		return false
	if right:
		_edit()
		return true
	var chart: bool = game.minimap.has_point(pixel)
	var point: Vector2 = (pixel - hud._map_center) / hud._map_scale if chart else game.project(pixel)
	if plans.reviewing in ["build", "outpost"]:
		_change("", ops.grid.cell_at(point))
		return true
	for ip: String in ops.battle.revealed:
		var base: Vector2 = CombatUnitAI.BASES[ip]
		if (chart and hud._map(base).distance_to(pixel) < 10) or (not chart and (point.distance_to(base) <= 8 or game.screen(base, 4).distance_to(pixel) < 38)):
			_change(ip)
			return true
	_error = "Pick a mapped core or a name above."
	return true


func _hide() -> void:
	for button: FieldHUD.FieldKey in tabs.values():
		button.hide()
	for button: FieldHUD.FieldKey in targets.values():
		button.hide()
	approve.hide()
	redirect.hide()
	cancel.hide()


func panel() -> void:
	_hide()
	key.visible = hud.pause_ai.visible
	if key.visible:
		key.position = hud.receiver + Vector2(116, 9)
		key.size = Vector2(90, 30)
		key.text = "PLANS  [2]" if plans.pending.is_empty() else "PLANS  " + str(plans.pending.size()) + "  ›"
		key.ink = FieldHUD.MUTED if plans.pending.is_empty() else FieldHUD.SKY
		key.primary = plans.pending.keys().any(ops.advisor.standing.requires)
		if key.primary:
			key.text = "REVIEW  [2]"
	if ops.menu != "plans":
		return
	var kind: String = plans.reviewing
	var plan: Dictionary = plans.pending.get(kind, {})
	var other: bool = plans.editing and kind in ["trade", "raid"]
	var start: Vector2 = Vector2(14, 96) if hud.compact else Vector2(20, 80)
	var lead: Vector2 = start + Vector2(14, 0)
	hud.tray = Rect2(start, Vector2(364, 236 if not plan.is_empty() else 143))
	hud.close.position = start + Vector2(318, 8)
	hud.close.size = Vector2(34, 30)
	var count: int = 0
	if other:
		for ip: String in ops.battle.rivals:
			if ip != plan.ip and (kind == "trade" or ip in ops.battle.revealed):
				var option: FieldHUD.FieldKey = targets[ip]
				option.visible = true
				option.position = lead + Vector2(85 * (count % 4), 156 + 35 * (count >> 2))
				option.size = Vector2(81, 31)
				option.ink = hud._side(ip).lightened(0.35)
				count += 1
		hud.tray.size.y += 35 * ((count + 3) >> 2)
	hud._plate(hud.tray)
	hud._label(lead + Vector2(0, 29), "AEGIS   /   PLANS   [2]", FieldHUD.SKY, 18, FieldHUD.FACE)
	if plans.pending.is_empty():
		hud._label(lead + Vector2(0, 65), "No orders awaiting dispatch", FieldHUD.CREAM, 16, FieldHUD.FACE)
		hud._label(lead + Vector2(0, 94), "New sites appear when funds allow.", FieldHUD.MUTED, 13)
		hud._label(lead + Vector2(0, 118), "Full Auto adds trade routes and raids.", FieldHUD.MUTED, 13)
		return
	var width: float = 340.0 / plans.pending.size()
	var index: int = 0
	for slot: String in plans.pending:
		var tab: FieldHUD.FieldKey = tabs[slot]
		tab.visible = true
		tab.position = lead + Vector2(index * width, 47)
		tab.size = Vector2(width - 4, 33)
		tab.ink = COLORS[slot]
		tab.primary = ops.advisor.standing.requires(slot)
		tab.text = TITLES[slot] + ("  /  HELD" if slot == kind else "  %ds" % ceili(plans.pending[slot].seconds))
		if tab.primary or width < 100:
			tab.text = TITLES[slot]
		if slot == kind:
			hud.draw_rect(Rect2(tab.position + Vector2(0, 33), Vector2(tab.size.x, 2)), COLORS[slot])
		index += 1
	if plan.is_empty():
		hud._label(lead + Vector2(0, 115), "Select an order to hold it for review.", FieldHUD.MUTED, 13)
		return
	var tint: Color = COLORS[kind]
	var title: String = FieldOperations.LABELS[plan.code] if plan.ip.is_empty() else ("Export to " if kind == "trade" else "Attack ") + Commanders.name_of(plan.ip)
	var detail: String = "Your order" if plan.manual else "AEGIS"
	if not plan.code.is_empty():
		var price: int = ops.grid.cost(plan.code) if kind == "outpost" else ops.opening.site_price(plan.code, plan.cell)
		detail = "%d CR" % price
	elif kind == "raid":
		var squad: Array[UnitBase] = []
		if ops.advisor.pilot.raid_reason(plan.ip, squad).is_empty():
			detail = "%d fighters" % squad.size()
	elif plan.ip not in ops.battle.revealed:
		detail = "Unmapped"
	hud._label(lead + Vector2(0, 111), title.to_upper(), FieldHUD.CREAM, 19, FieldHUD.FACE)
	hud._label(lead + Vector2(336 - detail.length() * 8, 110), detail, tint, 13)
	var reason: String = ops.advisor.pilot.raid_why(plan.ip) if kind == "raid" else plan.why
	hud._label(lead + Vector2(0, 137), reason, FieldHUD.CREAM, 12)
	var denied: String = plans.reason(kind, plan.ip, plan.code, plan.cell)
	var hint: String = "Only this order held  /  %ds left" % ceili(plan.seconds)
	if plans.editing:
		hint = "Choose a name or mapped core." if other else "Pick clear ground on the map."
		if other and count == 0:
			hint = "No other targets available."
	elif ops.advisor.standing.requires(kind):
		hint = "Approval required. Closing keeps it held."
	elif plan.manual:
		hint = "Redirected / Approve or close to resume."
	if not denied.is_empty() and not plans.editing:
		hint = denied
	if not _error.is_empty():
		hint = _error
	hud._label(lead + Vector2(0, hud.tray.size.y - 64), hint.left(44), FieldHUD.ORANGE if not _error.is_empty() or not denied.is_empty() else FieldHUD.MUTED, 12)
	var x: int = 0
	for button: FieldHUD.FieldKey in [approve, redirect, cancel]:
		button.visible = true
		button.position = lead + Vector2(x, hud.tray.size.y - 49)
		button.size = Vector2(108, 36)
		x += 114
	approve.disabled = plans.editing or not denied.is_empty()
	redirect.text = "BACK" if plans.editing else "REDIRECT"


func _pad(center: Vector2, tint: Color, background: bool = false) -> bool:
	var corners: PackedVector2Array = []
	for corner: Vector2 in [Vector2(-3, -3), Vector2(3, -3), Vector2(3, 3), Vector2(-3, 3), Vector2(-3, -3)]:
		corners.append(game.screen(center + corner, 0.22))
	if background:
		var bounds := Rect2(corners[0], Vector2.ZERO)
		for corner: Vector2 in corners:
			bounds = bounds.expand(corner)
		if not hud.label_free(bounds.grow(2)):
			return false
	hud.draw_colored_polygon(corners.slice(0, 4), Color(tint, 0.22))
	hud.draw_polyline(corners, tint, 2.5, true)
	for step: int in [-1, 1]:
		for offset: Vector2 in [Vector2(step, 0), Vector2(0, step)]:
			var side: Vector2 = offset.orthogonal() * 3.0
			hud.draw_line(game.screen(center + offset - side, 0.22), game.screen(center + offset + side, 0.22), Color(tint, 0.6), 1.4)
	return true


func _route(kind: String, plan: Dictionary, point: Vector2, chart: bool, tint: Color) -> void:
	var start: Vector2 = CombatUnitAI.HOME
	var steps: PackedVector2Array = [point]
	if kind == "trade":
		start = ops.convoys._dock("", plan.ip)
		if _partner != plan.ip or _navigation != game.nav_frame:
			_partner = plan.ip
			_navigation = game.nav_frame
			_path = game.find_route(start, ops.convoys._dock(plan.ip, ""), false)
		steps = _path
	for end: Vector2 in steps:
		var hidden: bool = kind == "trade" and not ops.vision.explored(end)
		if hidden:
			end = point if plan.ip in ops.battle.revealed else start.move_toward(end, 12.0)
		var a: Vector2 = hud._map(start) if chart else game.screen(start, 0.32)
		var b: Vector2 = hud._map(end) if chart else game.screen(end, 0.32)
		if chart or hud._line_visible(a, b):
			hud.draw_dashed_line(a, b, Color(tint, 0.66 if hidden else 0.92), 2 if chart else 3, 5 if chart else 12, true)
			if not chart and a.distance_to(b) > 40:
				hud._chevron(start.move_toward(end, 5), start.direction_to(end), tint)
		if hidden:
			break
		start = end


func _flag(kind: String, point: Vector2, tint: Color, caption: String) -> void:
	var at: Vector2 = game.screen(point, 0.6)
	var w: float = 25.0 + 8.0 * caption.length()
	var top: Vector2 = at - Vector2(w / 2, 65)
	var area: Rect2 = Rect2(top, Vector2(w, 27))
	if not hud._frame.encloses(area) or area.end.y > hud.deck.position.y or area.intersects(game.marker):
		return
	if not hud.label_free(area) or not hud.label_free(Rect2(at - Vector2(4, 41), Vector2(8, 45)), true):
		return
	hud.tags.append(area.grow(3))
	_labels[kind] = area
	hud.draw_line(at, at - Vector2(0, 41), tint, 2.0)
	hud.draw_circle(at, 5, FieldHUD.INK)
	hud.draw_circle(at, 3, tint)
	hud.draw_rect(area, FieldHUD.INK)
	hud.draw_rect(Rect2(top, Vector2(4, 27)), tint)
	hud._label(top + Vector2(12, 18), caption, tint, 13)


func draw_orders(chart: bool) -> void:
	if not chart:
		_labels.clear()
	if not plans.pending.has("trade"):
		_partner = ""
	if not chart and (ops.build != "" or not game.tape.is_empty() or ops.menu not in ["", "plans", "advisor"]):
		return
	for kind: String in plans.pending:
		var plan: Dictionary = plans.pending[kind]
		var point: Vector2 = _point(kind, plan)
		var tint: Color = COLORS[kind]
		if kind != "build":
			_route(kind, plan, point, chart, tint)
		if chart:
			hud._mark(9, hud._map(point), 21 if hud.expanded else 14, tint)
			hud._mark(7, hud._map(point), 9, tint)
			continue
		if plan.code != "":
			var held := kind == "build" and ops.advisor.paused and plans.reviewing != kind and FieldOperations.kharos()
			if not _pad(point, tint, held and not ops.advisor.standing.requires(kind)):
				continue
		else:
			hud._ring(point, 7, tint)
		var timer: String = "HELD" if ops.advisor.paused or plans.reviewing == kind else "%ds" % ceili(plan.seconds)
		if ops.advisor.standing.requires(kind):
			timer = "ASK"
		_flag(kind, point, tint, TITLES[kind] + "  " + timer)
	if chart or not plans.editing:
		return
	if plans.reviewing in ["trade", "raid"]:
		for ip: String in ops.battle.revealed:
			hud._ring(CombatUnitAI.BASES[ip], 8, hud._side(ip))
		return
	var pointer: Vector2 = hud.get_viewport().get_mouse_position()
	if hud.covers(pointer) or game.minimap.has_point(pointer):
		return
	var cell: Vector2i = ops.grid.cell_at(game.project(pointer))
	var code: String = plans.pending[plans.reviewing].code
	var issue: String = ops.opening.site_reason(code, cell)
	_pad(ops.grid.center(cell), FieldHUD.MINT if issue.is_empty() else FieldHUD.RED)
