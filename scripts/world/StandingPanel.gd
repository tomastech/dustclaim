class_name StandingPanel
extends RefCounted

var hud: FieldHUD
var ops: FieldOperations:
	get: return hud.game.ops
var orders: AegisStandingOrders:
	get: return ops.advisor.standing
var open: FieldHUD.FieldKey
var buttons: Array[FieldHUD.FieldKey] = []
var sides: Dictionary = {}
var rules: Dictionary = {}
var spy: FieldHUD.FieldKey
var cyber: FieldHUD.FieldKey
var base: BuildingBase
var _defaults: bool = false


func _init(parent: FieldHUD) -> void:
	hud = parent
	open = hud._button("ORDERS  [3]", toggle)
	open.ink = FieldHUD.MINT
	open.px = 14
	open.tooltip_text = "Standing orders for spending, defense, attacks and approval"
	_key("<  AEGIS", hud.toggle.bind("advisor"))
	_key("−100", _funds.bind(-100), "Lower reserve by 100 CR")
	_key("+100", _funds.bind(100), "Raise reserve by 100 CR")
	_key("<", _cycle.bind(-1), "Previous base")
	_key("", _locate, "Show this base on the map")
	_key(">", _cycle.bind(1), "Next base or outpost default")
	_key("−", _guards.bind(-1), "Release one defender")
	_key("+", _guards.bind(1), "Reserve another defender")
	_key("PLANS  [2]", hud.plans.toggle)
	_key("−1K", _funds.bind(-1000), "Lower reserve by 1,000 CR")
	_key("+1K", _funds.bind(1000), "Raise reserve by 1,000 CR")
	for ip: String in Commanders.IPS:
		var key: FieldHUD.FieldKey = _key(Commanders.name_of(ip).to_upper(), _avoid.bind(ip), "Avoid raids and spying on " + Commanders.name_of(ip))
		key.ink = Commanders.color(ip).lightened(0.25)
		sides[ip] = key
	for kind: String in AegisPlans.KINDS:
		rules[kind] = _key(PlanOverlay.TITLES[kind], _require.bind(kind), "Wait for approval on each " + kind + " plan")
	spy = _key("", _spy, "Full Auto only. Intel listens. Support also jams during raids. Ask waits for approval in OPS [6].")
	cyber = _key("", _cyber, "Auto follows Full Auto. Guard blocks threats. Counter can use decoys. AEGIS respects your reserve.")


func _key(title: String, action: Callable, hint: String = "") -> FieldHUD.FieldKey:
	var key: FieldHUD.FieldKey = hud._button(title, action)
	key.tooltip_text = hint
	key.px = 14
	buttons.append(key)
	return key


func toggle() -> void:
	hud.toggle("standing")
	if ops.menu == "standing":
		_defaults = false
		base = ops.structure if is_instance_valid(ops.structure) and ops.structure.outpost else ops.grid.at(GridBuilder.HQ)


func pick(pixel: Vector2) -> bool:
	var hit: BuildingBase = ops.grid.at(ops.grid.cell_at(hud.game.project(pixel)))
	for site: BuildingBase in ops.grid.buildings:
		if (site.outpost or site.code == "CommandCore") and (hit == site or hud.game.screen(site.world_pos, 2.8).distance_to(pixel) <= 35):
			base = site
			_defaults = false
			return true
	return false


func _cycle(step: int) -> void:
	var sites: Array[BuildingBase] = [ops.grid.at(GridBuilder.HQ)]
	for site: BuildingBase in ops.grid.buildings:
		if site.outpost:
			sites.append(site)
	sites.append(null)
	base = sites[posmod(sites.find(base) + step, sites.size())]
	_defaults = base == null
	_locate()


func _locate() -> void:
	if is_instance_valid(base):
		hud.game.follow = false
		hud.game.focus = base.world_pos


func _funds(step: int) -> void:
	orders.reserve = clampi(orders.reserve + step, 0, AegisStandingOrders.MAX_RESERVE)
	ops.advisor.warnings.refresh()


func _guards(step: int) -> void:
	if _defaults or is_instance_valid(base):
		orders.set_guards(base, orders.guards(base) + step)
		ops.advisor.warnings.refresh()


func _avoid(ip: String) -> void:
	orders.set_avoid(ip, not orders.avoids(ip))
	ops.advisor.warnings.refresh()


func _require(kind: String) -> void:
	orders.set_required(kind, not orders.requires(kind))
	ops.advisor.warnings.refresh()


func _spy() -> void:
	var options: Array[String] = AegisStandingOrders.ESPIONAGE
	orders.set_espionage(options[(options.find(orders.espionage) + 1) % options.size()])


func _cyber() -> void:
	var options: Array[String] = AegisStandingOrders.CYBER
	orders.set_cyber(options[(options.find(orders.cyber) + 1) % options.size()])


func _place(key: FieldHUD.FieldKey, x: int, y: int, width: int, active: bool = false) -> void:
	key.visible = true
	key.primary = active
	key.position = hud.tray.position + Vector2(x, y)
	key.size = Vector2(width, 31)


func _label(x: int, y: int, value: String, tint: Color = FieldHUD.SKY, title: bool = true) -> void:
	hud._label(hud.tray.position + Vector2(x, y), value, tint, 15 if title else 12, FieldHUD.FACE if title else FieldHUD.MONO)


func panel() -> void:
	for key: FieldHUD.FieldKey in buttons:
		key.hide()
	open.visible = ops.menu == "advisor"
	if ops.menu != "standing":
		return
	if not _defaults and (not is_instance_valid(base) or base not in ops.grid.buildings):
		base = ops.grid.at(GridBuilder.HQ)
	if is_instance_valid(base):
		hud._ring(base.world_pos, 8, FieldHUD.MINT)
	var top: int = 96 if hud.compact else 75
	var gap: int = clampi(int((hud.menu_bottom() - top - 420) / 4.0), 0, 22)
	hud.tray = Rect2(hud.size.x - 404, top, 388, 412 + gap * 4)
	hud._plate(hud.tray)
	hud.close.position = hud.tray.position + Vector2(343, 9)
	hud.close.size = Vector2(34, 31)
	hud._label(hud.tray.position + Vector2(15, 30), "STANDING ORDERS   [3]", FieldHUD.CREAM, 18, FieldHUD.FACE)
	_place(buttons[0], 247, 9, 89)
	var y: int = 52 + gap
	_label(15, y + 20, "CR RESERVE")
	_place(buttons[9], 119, y, 40)
	_place(buttons[1], 163, y, 46)
	_label(219, y + 21, "%7d" % orders.reserve, FieldHUD.MINT, false)
	_place(buttons[2], 279, y, 46)
	_place(buttons[10], 329, y, 44)
	var spare: int = GameState.credits - orders.reserve
	var budget: String = "%d CR above reserve" % spare if spare >= 0 else "%d CR below reserve" % -spare
	if "build" in ops.advisor.plans.pending:
		var plan: Dictionary = ops.advisor.plans.pending.build
		if spare < ops.opening.site_price(plan.code, plan.cell):
			budget += "  /  Build held"
	_label(15, y + 47, budget, FieldHUD.MUTED if spare > 0 else FieldHUD.ORANGE, false)
	y += 70 + gap
	_label(15, y, "BASE DEFENDERS")
	_label(207, y, "Pick a base on the map", FieldHUD.MUTED, false)
	var n: int = orders.guards(base)
	buttons[4].text = "POST DEFAULT" if _defaults else ("HEADQUARTERS" if not base.outpost else "POST  %d, %d" % [base.cell.x, base.cell.y])
	_place(buttons[3], 15, y + 9, 31)
	_place(buttons[4], 50, y + 9, 142)
	_place(buttons[5], 196, y + 9, 31)
	_place(buttons[6], 245, y + 9, 39)
	_label(304, y + 30, str(n), FieldHUD.MINT)
	_place(buttons[7], 334, y + 9, 39)
	var ai: FieldAdvisor = ops.advisor
	var note: String = "Applies to new and unconfigured outposts."
	if ai.paused or not ai.enabled.defense:
		note = "AEGIS paused" if ai.paused else "Enable Defense in AEGIS to station guards."
	elif not _defaults:
		var here: int = ai.garrisons.arrived(base)
		var total: int = ai.garrisons.count(base)
		note = "%d on site  /  %d moving  /  %d needed" % [here, total - here, maxi(0, n - total)]
	_label(15, y + 56, note, FieldHUD.MUTED, false)
	y += 80 + gap
	_label(15, y, "NO RAIDS OR SPYING")
	_label(206, y, "Self-defense allowed", FieldHUD.MUTED, false)
	var i: int = 0
	var step: int = 364 / maxi(4, ops.battle.rivals.size())
	var px: int = 12 if step < 60 else 14
	for ip: String in ops.battle.rivals:
		var side: FieldHUD.FieldKey = sides[ip]
		if side.px != px:
			side.px = px
		_place(side, 15 + i * step, y + 9, step - 6, orders.avoids(ip))
		i += 1
	if i == 0:
		_label(15, y + 33, "Solo survey", FieldHUD.MUTED, false)
	spy.text = "SPY   /   %s   >" % orders.espionage.to_upper()
	cyber.text = "CYBER  /  %s  >" % orders.cyber.to_upper()
	spy.ink = FieldHUD.MUTED if orders.espionage == "off" else FieldHUD.MINT
	cyber.ink = FieldHUD.MUTED if orders.cyber == "off" else FieldHUD.MINT
	_place(spy, 15, y + 47, 176)
	_place(cyber, 197, y + 47, 176)
	y += 99 + gap
	_label(15, y, "REQUIRE MY APPROVAL")
	_label(214, y, "Signal Desk  [6]", FieldHUD.MUTED, false)
	i = 0
	for kind: String in AegisPlans.KINDS:
		_place(rules[kind], 15 + i * 91, y + 9, 85, orders.requires(kind))
		i += 1
	hud.presets.open.position = hud.tray.position + Vector2(15, y + 49)
	hud.presets.open.size = Vector2(112, 31)
	_label(139, y + 70, "Orange is on", FieldHUD.ORANGE, false)
	_place(buttons[8], 251, y + 49, 122)
