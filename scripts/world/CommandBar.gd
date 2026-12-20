class_name CommandBar
extends RefCounted

const SURVEY: int = 24
const GOLD: Color = Color("ffd288")
const MINT: Color = Color("81ead0")
const ICE: Color = Color("b0d7fa")
const HOT: Color = Color("ff7967")
const PAPER: Color = Color("fff4df")
const DIM: Color = Color("aaaeb8")
const NIGHT: Color = Color("0d1119f7")
const COMPASS: Array[String] = ["MOVE", "ATTACK", "stop", "PATROL", "build", "train", "work", "locate"]
const VERBS: Array[String] = ["Move", "Attack", "Hold", "Patrol", "Build", "Train", "Work", "Locate"]
const ICONS: Array[int] = [0, 1, 14, 5, 9, SURVEY + 10, SURVEY, 10]
const SHORT: Dictionary = {
	"ConcreteSlab":"Slab", "Foundation":"Pad 3×3", "SilicaRefinery":"Refinery", "GeothermalTap":"Tap", "BotFoundry":"Foundry", "RadarArray":"Radar", "PulseTurret":"Turret", "Outpost":"Outpost",
	"CrawlerHarvester":"Crawler", "SkyCraneDrone":"SkyCrane", "SpectreSaboteur":"Spectre", "VanguardRover":"Vanguard", "BastionTank":"Bastion", "KestrelScout":"Kestrel"
}

class Action extends BaseButton:
	var op: String
	var title: String
	var detail: String
	var glyph: int
	var tint: Color
	var hotkey: String
	var active: bool
	var fraction: float
	var timer: float
	var heat: float
	var order: Dictionary
	var held_order: Dictionary
	var held_action: Dictionary


var hud: FieldHUD
var ops: FieldOperations:
	get: return hud.game.ops
var keys: Array[Action] = []
var launch: Array[Action] = []
var queue: Array[Action] = []
var focus: Action
var count: int
var rail: Rect2
var queue_rect: Rect2
var hover: BaseButton
var tip_title: String
var tip_body: String
var tip_time: float
var tick: float


func _init(parent: FieldHUD) -> void:
	hud = parent
	focus = _key()
	for i: int in 10:
		keys.append(_key())
	for i: int in 3:
		launch.append(_key())
	for i: int in FieldOperations.QUEUE_LIMIT:
		var b: Action = _key()
		queue.append(b)


func _key() -> Action:
	var b: Action = Action.new()
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.pressed.connect(_press.bind(b))
	b.button_down.connect(_remember.bind(b))
	b.hide()
	hud.add_child(b)
	return b


func _remember(b: Action) -> void:
	b.held_order = b.order
	b.held_action = {}
	if FieldOperations.kharos() and b.op != "cancel":
		var id: String = "work" if b.op == "repair" or (b.op == "primary" and b.title in ["Unload", "Harvest", "Rescue"]) else b.op
		b.held_action = _choice(id) if id in COMPASS else {"id": id, "label": b.title}
		if id == "place" and ops.pinned:
			b.held_action.merge({"ghost":ops.ghost.get_instance_id(), "tile":ops.cursor, "price":ops.grid.cost(ops.build), "after":ops.grid.power_after(ops.build)})


func _foundry() -> BuildingBase:
	var plant: BuildingBase = ops.structure
	if is_instance_valid(plant) and plant.code == "BotFoundry" and plant.remaining <= 0:
		return plant
	return _plant("BotFoundry")


func _plant(code: String) -> BuildingBase:
	for b: BuildingBase in ops.grid.buildings:
		if b.code == code and b.remaining <= 0:
			return b
	return null


func wheel_actions() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	if FieldOperations.kharos():
		for id: String in COMPASS:
			result.append(_choice(id))
	return result


func _choice(id: String) -> Dictionary:
	var index: int = COMPASS.find(id)
	var ids: PackedInt64Array = ops.squad.actor_ids()
	var site: BuildingBase = ops.structure if is_instance_valid(ops.structure) else null
	var actor: UnitBase = ops.unit if ids.size() == 2 and not ids.has(0) else null
	var action: Dictionary = {
		"id": id, "op": id, "label": VERBS[index], "glyph": ICONS[index], "intent": "target",
		"cost": 0, "detail": "", "reason": "", "phase": "open", "actors": ids,
		"site": site.get_instance_id() if site else 0, "destination": 0,
		"preview": ops.build, "pinned": ops.pinned, "cursor": ops.cursor, "armed": ops.squad.armed, "menu": ops.menu
	}
	match id:
		"MOVE", "stop", "ATTACK", "PATROL":
			if ids.size() == 1 or ids.has(0):
				action.reason = "Select units"
			elif id in ["ATTACK", "PATROL"] and ops.squad.fighters().is_empty():
				action.reason = "Pick a fighter"
			elif id == "PATROL" and ops.squad.armed == "PATROL":
				action.reason = "Editing route"
			if id == "stop":
				action.intent = "confirm"
				action.detail = "%d selected" % ops.squad.members.size()
			elif id == "ATTACK" and actor and actor.code == "SpectreSaboteur":
				action.detail = "Scramble"
				action.glyph = 23
			elif id == "ATTACK" and actor and actor.code == "BastionTank":
				action.detail = "Siege"
			elif id in ["ATTACK", "PATROL"]:
				var count := ops.squad.fighters().size()
				action.detail = "1 fighter" if count == 1 else "%d fighters" % count
		"build":
			action.intent = "panel"
			action.detail = "%d CR" % GameState.credits
		"train":
			action.intent = "panel"
			var plant: BuildingBase = _foundry()
			if not ops.training_hold().is_empty():
				action.op = "queue"
				action.label = "Queue"
				action.detail = "%d paid · Refund" % ops.orders.size()
			elif not plant:
				action.reason = "Need foundry"
			else:
				action.destination = plant.get_instance_id()
				action.detail = "%d queued" % ops.orders.size()
				if ops.defense.offline("foundry") and ops.menu != "train":
					action.reason = "Offline"
		"work":
			action.intent = "confirm"
			if site and site in ops.grid.buildings:
				action.op = "repair"
				action.label = "Repair"
				action.glyph = 20
				action.cost = ops.grid.repair_cost(site)
				action.detail = "%d CR" % action.cost
				if not action.cost:
					action.reason = "Full health"
				elif action.cost > GameState.credits:
					action.reason = "Need %d CR" % (action.cost - GameState.credits)
			elif actor and actor.code == "CrawlerHarvester":
				if actor.cargo > 0:
					action.op = "unload"
					action.label = "Unload"
					action.glyph = 12
					action.detail = "%d ore" % ceili(actor.cargo)
					var plant: BuildingBase = ops.closest_plant(actor.pos)
					if plant:
						action.destination = plant.get_instance_id()
					else:
						action.reason = "No refinery"
				else:
					action.op = "HARVEST"
					action.label = "Harvest"
					action.intent = "target"
					action.detail = "Pick a seam"
			elif actor and actor.air:
				action.op = "rescue"
				action.label = "Rescue"
				action.glyph = SURVEY + 11
				action.detail = "Auto lifts"
			else:
				action.reason = "Pick a worker"
		"locate":
			action.intent = "focus"
			var risk: Vector2 = hud.leading_risk()
			if hud.breach_leads():
				action.op = "breach"
				action.detail = "Breach"
				action.destination = ops.hazard.center
			elif risk.is_finite() or not hud.reports.is_empty():
				action.op = "damage"
				if risk.is_finite():
					action.detail = "Outpost"
					action.destination = risk
				else:
					var report := hud.reports[hud.damage_index()]
					report.refresh()
					action.incident = report.get_instance_id()
					action.detail = "Destroyed" if report.health == 0 and not report.transfer else "Under fire"
					action.destination = report.point
			elif site or (ids.size() > 1 and not ids.has(0)):
				action.detail = "Selection"
			else:
				action.detail = "Home"
	action.enabled = action.reason.is_empty()
	return action


func _valid(action: Dictionary, offer_foundry := false) -> bool:
	var now: Dictionary = _choice(action.id)
	var reason: String = action.reason if not action.enabled else now.reason
	if offer_foundry and action.id == "train" and action.destination == 0 and now.destination == 0:
		reason = ""
	if not FieldOperations.kharos() or action.actors != now.actors or action.site != now.site:
		reason = "Selection changed. Choose again."
	elif action.op != now.op or action.cost != now.cost or action.get("incident", 0) != now.get("incident", 0):
		reason = "Action changed. Choose again."
	elif not action.has("incident") and action.destination != now.destination:
		reason = "Action changed. Choose again."
	elif action.armed != now.armed or action.preview != now.preview or action.menu != now.menu:
		reason = "Order changed. Choose again."
	if reason.is_empty():
		return true
	hud.game._message(reason)
	return false


func release_action(action: Dictionary) -> bool:
	if action.phase != "open":
		return false
	action.phase = "closed"
	if not _valid(action):
		return false
	action.phase = action.intent
	if action.intent != "confirm":
		if action.intent == "target" and ops.squad.armed == action.op:
			return true
		_dispatch(action.op)
	return true


func confirm_action(action: Dictionary) -> bool:
	if action.phase != "confirm":
		return false
	action.phase = "closed"
	if not _valid(action):
		return false
	_dispatch(action.op)
	return true


func cancel_action(action: Dictionary) -> void:
	if action.phase == "target" and ops.squad.armed == action.op and action.actors == ops.squad.actor_ids():
		ops.cancel()
		if action.preview != "":
			ops.blueprint(action.preview)
			ops.cursor = action.cursor
			if action.pinned:
				ops.pin_site(action.cursor)
	action.phase = "closed"


func _press(b: Action) -> void:
	var held: Dictionary = b.held_action
	b.held_action = {}
	if not held.is_empty():
		if not held.has("actors"):
			if b.op != held.id or b.title != held.label:
				hud.game._message("Action changed. Choose again.")
				return
			if b.op == "place":
				if not ops.pinned or held.get("ghost") != ops.ghost.get_instance_id() or held.tile != ops.cursor \
						or held.price != ops.grid.cost(ops.build) or held.after != ops.grid.power_after(ops.build) or not _site_visible():
					hud.game._message("Site changed. Review before placing.")
					return
				ops.place(held.tile)
				return
		elif held.id != "work" and b.op != held.id:
			hud.game._message("Action changed. Choose again.")
			return
		elif not _valid(held, true):
			return
		elif held.id == "work":
			_dispatch(held.op if held.op != "HARVEST" else "primary")
			return
	_dispatch(b.op, b.held_order)
	b.held_order = {}


func _dispatch(op: String, held_order: Dictionary = {}) -> void:
	if op == ops.squad.armed and op in ["MOVE", "ATTACK"] and hud.game.wheel.cancel_target():
		return
	match op:
		"MOVE", "ATTACK", "PATROL", "SCOUT", "CAPTURE", "RALLY": hud.arm(op)
		"HARVEST":
			ops.cancel()
			ops.squad.armed = op
			hud.game._message("Choose a known deposit.")
		"unload":
			if not ops.return_to_base(ops.unit):
				hud.game._message("Refinery route blocked.")
		"rescue":
			ops.unit.holding = false
			ops.unit.stop()
		"locate": hud._locate(ops.structure.world_pos if is_instance_valid(ops.structure) else (ops.squad.center() if ops.unit else CombatUnitAI.HOME))
		"breach": hud.locate_breach()
		"damage": hud.locate_damage()
		"site": hud.return_to_site()
		"formation": hud.cycle_formation()
		"focus": hud._focus_selection()
		"stop": ops.hold()
		"repair":
			if is_instance_valid(ops.structure) and ops.grid.repair(ops.structure):
				AudioSynth.play("ready")
		"back": ops.cancel()
		"all": ops.select_army()
		"regroup": ops.move_selected(ops.squad.center(), Vector2.UP.rotated(-hud.game.yaw))
		"redeploy": ops.redeploy()
		"primary": hud._primary()
		"link": hud.game.action()
		"upgrade": ops.advisor.upgrade()
		"tech":
			hud.world.open()
			hud.world._press("tech")
		"chart": hud.toggle_chart()
		"ops": hud.game.signals_view()
		"advisor", "build", "units", "raid": hud.toggle(op)
		"train", "queue":
			if ops.menu == "train":
				ops.cancel()
			elif FieldOperations.kharos() and not ops.training_hold().is_empty():
				hud.toggle("train")
			else:
				var foundry: BuildingBase = _foundry()
				if is_instance_valid(foundry):
					ops.select_building(foundry)
					hud.toggle("train")
				else:
					ops.blueprint("BotFoundry")
		"workers":
			var plant: BuildingBase = _foundry()
			if plant:
				ops.train("CrawlerHarvester", plant)
		"depot":
			var depot: BuildingBase = _plant("SilicaRefinery")
			if depot:
				ops.select_building(depot)
				hud._focus_selection()
			else:
				ops.blueprint("SilicaRefinery")
		"cancel":
			if not ops.cancel_training(held_order):
				hud.game._message("That order is no longer queued.")
		"PulseTurret", "GeothermalTap", "SilicaRefinery", "Outpost", "RadarArray", "Foundation":
			ops.blueprint(op)


func _describe(b: Action, op: String, title: String, detail: String, glyph: int, tint: Color, hotkey: String = "") -> void:
	if b.op != op:
		b.heat = 0.0
		b.op = op
	if b.title != title or b.detail != detail:
		b.title = title
		b.detail = detail
		if "accessibility_name" in b:
			b.set("accessibility_name", title + ". " + detail)
	b.glyph = glyph
	b.tint = tint
	b.hotkey = hotkey
	b.disabled = false
	b.active = false
	b.fraction = -1
	b.timer = -1
	b.show()


func _add(op: String, title: String, glyph: int, detail: String, tint: Color = PAPER, hotkey: String = "") -> Action:
	var b: Action = keys[count]
	count += 1
	_describe(b, op, title, detail, glyph, tint, hotkey)
	b.active = ops.squad.armed == op or ops.menu == op
	return b


func _tech(id: int) -> void:
	if not GameState.campaign:
		return
	var known: bool = GameState.planets.active_tech(id)
	var source: String = "Active" if known else "%s · %s" % [PlanetRun.WORLDS[id], PlanetEvents.QUESTS[id][1].title]
	_add("tech", "Tech", SURVEY + 3, "%s · %s\n%s. Open the technology log." % [PlanetRun.TECH_NAMES[id], PlanetRun.TECH_EFFECTS[id], source], MINT if known else GOLD)


func _upgrade() -> void:
	var ai: FieldAdvisor = ops.advisor
	if ai.tier == 3:
		_add("advisor", "AEGIS III", 19, "Maximum tier. Set automatic defense, repair and scouting.", MINT, "I")
	else:
		var gain: String = "Automatic hauling, wider defense and recall." if ai.tier == 1 else "Scouting, repairs and coordinated defense."
		var key: Action = _add("upgrade", "Upgrade", 8, "Upgrade AEGIS to tier %d · %d CR\n%s" % [ai.tier + 1, ai.cost(), gain], GOLD)
		key.disabled = GameState.credits < ai.cost()


func _blueprint(code: String, glyph: int) -> void:
	_add(code, SHORT[code], glyph, "Place %s · %d CR\n%s." % [FieldOperations.LABELS[code], ops.grid.cost(code), FieldHUD.DESCRIPTIONS[code]], GOLD)


func _link(label: String) -> void:
	var name: String = label.get_slice("  ", 0).strip_edges()
	var key: Action = _add("link", name, 21, "Vanguard relay · " + label.strip_edges() + "\nContinue the current signal task.", MINT, "F")
	key.disabled = not hud.game.parser.job.is_empty() or hud.game.destination == hud.game.goal
	if not hud.game.parser.job.is_empty():
		key.fraction = hud.game.parser.elapsed / hud.game.parser.duration

func _attack(fighter: UnitBase, mixed: bool) -> void:
	var spec: Dictionary = fighter.config
	var pulse: bool = not mixed and fighter.code == "SpectreSaboteur"
	var name: String = "Attack"
	var desc: String = "Mixed squad · ring tracks the next weapon ready."
	if not mixed:
		name = "Scramble" if pulse else ("Siege" if fighter.code == "BastionTank" else "Attack")
		var effect: String = "Flip a robot for %d s" % spec.scramble_seconds if pulse else "%d damage per hit" % spec.damage
		desc = "%s · %d m · %.2f s reload" % [effect, spec.range_m, spec.cooldown_seconds]
	desc += "\nTap a target or ground. Drag to face on attack-move." if hud.touch else "\nTarget a hostile or choose ground to attack-move."
	var gun: Action = _add("ATTACK", name, 23 if pulse else 1, desc, HOT, "C")
	if fighter.cooldown > 0.0:
		gun.timer = fighter.cooldown
		gun.fraction = 1.0 - fighter.cooldown / float(spec.cooldown_seconds)
		gun.detail += "\nReloading. You can still issue orders."


func _mobile(bot: UnitBase, link: String) -> void:
	var group: bool = ops.squad.members.size() > 1
	var fighter: UnitBase
	var mixed: bool = false
	for member: UnitBase in ops.squad.members:
		if not SquadOrders.fighter(member):
			continue
		if fighter and fighter.code != member.code:
			mixed = true
		if not fighter or member.cooldown < fighter.cooldown:
			fighter = member
	_add("MOVE", "Move", 0, "Tap to move. Drag from the destination to set facing." if hud.touch else "Pick ground or right-click to move. Right-drag sets facing.", MINT, "V")
	if fighter:
		_attack(fighter, mixed)
		_add("SCOUT", "Scout", 2, "Reveal a location. Return after contact or on arrival.", GOLD, "G")
		if ops.squad.armed == "PATROL":
			var loop: Action = _add("primary", "Start", 5, "Start the patrol loop. Place 2–8 points first.", MINT, "J")
			loop.disabled = ops.squad.draft.size() < 2
		else:
			_add("PATROL", "Patrol", 5, "Tap 2–8 points, then tap Start." if hud.touch else "Choose 2–8 waypoints. Press J again to start the loop.", MINT, "J")
		if hud._foes > 0:
			_add("CAPTURE", "Claim", 6, "Clear the outpost turret and occupy its refinery for 6 seconds.", MINT, "K")
	elif not group and bot.code == "CrawlerHarvester":
		var full: bool = bot.cargo > 0
		if full and FieldOperations.kharos() and not ops.closest_plant(bot.pos):
			_add("primary", "No plant", 12, "Unload needs a working refinery. Cargo stays aboard.", HOT).disabled = true
		else:
			_add("primary", "Unload" if full else "Harvest", 12 if full else SURVEY, "Deliver %d ore to the nearest refinery." % roundi(bot.cargo) if full else "Send this crawler to a reachable deposit.", MINT)
		_add("depot", "Refinery", SURVEY + 10, "Focus your refinery or place one if none is operating.", GOLD)
		_tech(5)
	elif not group and bot.air:
		_add("primary", "Rescue", SURVEY + 11, "Resume automatic lifts for threatened harvesters and damaged allies.", MINT)
		_add("depot", "Refinery", SURVEY + 10, "Locate a refinery or build one for your harvesters.", GOLD)
		_tech(0)
	if group:
		_add("formation", SquadOrders.FORMATIONS[ops.squad.formation], [3, 7, 8][ops.squad.formation], "Change formation for the next order. Line, wedge or column.", GOLD, "Z")
		_add("regroup", "Regroup", 4, "Form up around the squad’s center using the current formation.", MINT)
	elif fighter:
		if bot == hud.game.rover:
			_link(link)
		else:
			_add("raid", "Raids" if hud._foes else "Intel", 18, "Review revealed cores, trace intel or launch a paid raid.", ICE, "R")
		_tech(0 if bot.code == "KestrelScout" else (2 if bot.code == "BastionTank" else 4))
	_add("stop", "Hold", 14, "Stop selected robots and hold their position.", PAPER, "X")
	_add("redeploy", "Retask", 13, "Ask AEGIS for a new job for each selected robot.", GOLD, "N").disabled = not SquadOrders.available(bot)


func _building(site: BuildingBase) -> void:
	if site.remaining <= 0.0:
		match site.code:
			"CommandCore":
				_upgrade()
				_add("ops", "Signals", 23, "Manage espionage and countermeasures.", ICE, "6")
				_add("chart", "Chart", SURVEY + 7, "Inspect explored terrain and contacts.", MINT, "Tab")
				_blueprint("Outpost", 6)
				_tech(2)
			"BotFoundry":
				_add("RALLY", "Rally", 6, "Pick a deployment point for this foundry. Click its footprint to clear.", MINT, "L")
				_tech(1)
				if GameState.power_mw < 0:
					_blueprint("GeothermalTap", SURVEY + 12)
			"SilicaRefinery":
				_add("primary", "Crawler", 10, "Select and follow the nearest available crawler.", MINT)
				var plant: BuildingBase = _foundry()
				if plant:
					var reason: String = ops.training_reason("CrawlerHarvester", plant)
					var price: int = GameState.units_buildings.units.CrawlerHarvester.cost_credits
					_add("workers", "Recruit", 20, "Queue a crawler · %d CR\n%s" % [price, reason if reason else "Uses the shared production line."], GOLD).disabled = not reason.is_empty()
				_blueprint("Outpost", 6)
				_tech(5)
			"GeothermalTap":
				_blueprint("GeothermalTap", SURVEY + 12)
				_blueprint("RadarArray", 23)
				_upgrade()
			"RadarArray":
				_add("chart", "Chart", SURVEY + 7, "Open the sector chart. Current radar reach is %d m when online." % GameState.units_buildings.buildings.RadarArray.range_m, MINT, "Tab")
				_add("raid", "Intel", SURVEY + 9, "Review trace and raid targets.", ICE, "R")
				_add("ops", "Signals", 23, "Review countermeasures and intercepts.", GOLD, "6")
				_tech(0)
			"PulseTurret":
				var spec: Dictionary = GameState.units_buildings.buildings.PulseTurret
				var ready: bool = ops.turret_ready(site)
				var guard: Action = _add("advisor", "Guard" if ready else "Offline", 19, "Automatic fire · %d m · %d damage\nConfigure AEGIS defensive support." % [spec.range_m, spec.damage], MINT if ready else HOT, "I")
				guard.timer = ops.battle.sentries.get(site, 0.0)
				if guard.timer > 0.0:
					guard.fraction = 1.0 - guard.timer / float(spec.cooldown_seconds)
				_blueprint("PulseTurret", 1)
				_blueprint("GeothermalTap", SURVEY + 12)
				_upgrade()
	var cost: int = ops.grid.repair_cost(site)
	var fix: Action = _add("repair", "Fix %d" % cost if cost else "Repair", 20, "Restore full integrity and stop decay · %d CR" % cost if cost else "Structure at full integrity.", GOLD)
	fix.disabled = cost == 0 or cost > GameState.credits
	if FieldOperations.kharos() and cost > GameState.credits:
		_describe(fix, "repair", "Need %d" % (cost - GameState.credits), "Repair costs %d CR. Need %d more CR." % [cost, cost - GameState.credits], 20, HOT)
		fix.disabled = true
	_add("all", "Army", 4, "Select all available combat robots.")


func _site_visible() -> bool:
	var pixel := hud.game.screen(ops.grid.center(ops.cursor))
	return not hud.expanded and not hud.game.minimap.has_point(pixel) and not hud.covers(pixel) \
			and (not hud._frame.has_area() or hud._frame.has_point(pixel))


func _profile(link: String) -> void:
	count = 0
	if not ops.build.is_empty():
		_add("back", "Cancel", SURVEY + 15, "Leave placement without spending credits.", HOT, "Esc")
		if hud.site_saved():
			_add("site", "Site", 4, "Return to the build site. Keep placement active.", MINT)
		elif ops.pinned:
			var denial: String = ops.reason(ops.cursor)
			if not _site_visible():
				denial = "Bring the pinned site into view to place it."
			var place := _add("place", "Place", 9, denial if denial else "Place here · %d CR" % ops.grid.cost(ops.build), MINT)
			place.disabled = not denial.is_empty()
		if ops.build not in GridBuilder.PAVING and ops.build != "Outpost":
			_blueprint("Foundation", 9)
	elif is_instance_valid(ops.structure):
		_building(ops.structure)
	elif is_instance_valid(ops.unit) and SquadOrders.available(ops.unit):
		_mobile(ops.unit, link)
	else:
		_add("all", "Army", 4, "Select all available combat robots.", MINT)
		_link(link)
		_upgrade()
		_add("chart", "Chart", SURVEY + 7, "Open your terrain and contact map.", ICE, "Tab")
		_blueprint("Outpost", 6)
		_tech(0)
	for i: int in range(count, keys.size()):
		keys[i].hide()

func _icon(index: int, p: Vector2, width: float, color: Color) -> void:
	if index >= SURVEY:
		OrbitUI.glyph(hud, index - SURVEY, p, width, color)
	else:
		hud._emblem(index, p, width, color)


func _text(p: Vector2, width: float, label: String, color: Color, px: int, font: Font = FieldHUD.FACE) -> void:
	while px > 10 and font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > width:
		px -= 1
	hud.draw_string(font, Vector2(p.x - width * 0.5, p.y).round(), label, HORIZONTAL_ALIGNMENT_CENTER, width, px, color)


func _hint(b: BaseButton, title: String, detail: String) -> void:
	if hud.touch:
		return
	if b.is_hovered() or b.get_rect().has_point(hud.get_local_mouse_position()):
		if b != hover or title != tip_title:
			tip_time = 0.0
		hover = b
		tip_body = detail
		tip_title = title


func tooltip() -> void:
	if hud.touch or hud.world.visible or (hud.tray.has_area() and hover is Action and hover in launch):
		hover = null
		return
	if not hover or not hover.visible or not hover.get_rect().has_point(hud.get_local_mouse_position()):
		hover = null
		return
	tip_time += hud.get_process_delta_time()
	if tip_time < 0.23:
		return
	var w: float = minf(336, hud.size.x - 20)
	var h: float = 49 + FieldHUD.MONO.get_multiline_string_size(tip_body, HORIZONTAL_ALIGNMENT_LEFT, w - 24, 13).y
	var origin: Vector2 = hover.position - Vector2((w - hover.size.x) * 0.5, h + 10)
	origin.x = clampf(origin.x, 10, hud.size.x - w - 10)
	if FieldOperations.kharos():
		var edge := hud.tray.position.y if hover is FieldHUD.FieldKey else hud.deck.position.y
		origin.y = minf(origin.y, edge - h - 6)
		if hud.game.wheel.launcher.visible and Rect2(origin, Vector2(w, h)).intersects(hud.wheel_rect()):
			origin.x = maxf(10, hud.wheel_rect().position.x - w - 6)
	var rect: Rect2 = Rect2(origin.round(), Vector2(w, h))
	if FieldOperations.kharos() and (hud.breach_key.visible or hud.damage_key.visible):
		var lead := hud.breach_key if hud.breach_key.visible else hud.damage_key
		if rect.intersects(lead.get_rect()):
			return
	hud.draw_rect(rect, Color("0d1119"))
	hud.draw_rect(rect, Color(GOLD, 0.55), false)
	hud.draw_rect(Rect2(rect.position, Vector2(32, 3)), GOLD)
	hud.draw_string(FieldHUD.FACE, rect.position + Vector2(12, 23), tip_title, HORIZONTAL_ALIGNMENT_LEFT, w - 24, 16, GOLD)
	hud.draw_multiline_string(FieldHUD.MONO, rect.position + Vector2(12, 46), tip_body, HORIZONTAL_ALIGNMENT_LEFT, w - 24, 13, -1, PAPER)


func _animate(b: Action, box: Rect2) -> float:
	b.position = box.position.round()
	b.size = box.size.round()
	var target: float = 1.0 if not hud.touch and b.is_hovered() and not b.disabled else 0.0
	b.heat = move_toward(b.heat, target, hud.get_process_delta_time() * 9.0) if OrbitUI.motion else target
	_hint(b, b.title.to_upper() + ("   [" + b.hotkey + "]" if b.hotkey else ""), b.detail)
	return b.heat


func _socket(box: Rect2, tint: Color, heat: float, active: bool) -> void:
	var face := OrbitUI.contour(box, 6)
	var upper := Color("242e36").lerp(tint, 0.39 if active else heat * 0.19)
	var lower := Color("10151d").lerp(tint, 0.13 if active else heat * 0.06)
	hud.draw_polygon(face, PackedColorArray([upper, upper, lower, lower, lower, upper, upper]))
	hud.draw_polyline(face, Color(tint, 0.92 if active else 0.23 + heat * 0.55), 1.0, true)
	hud.draw_line(face[0], face[1], Color(tint, 1.0 if active else 0.35 + heat * 0.4), 2 if active else 1)


func _action(b: Action, box: Rect2) -> void:
	var heat: float = _animate(b, box)
	var short := box.size.y < 60
	var r: float = minf(30 if hud.handheld else (16 if short else 19), box.size.x * 0.37) + heat * 1.5
	var p: Vector2 = Vector2(box.get_center().x, box.get_center().y - (13 if hud.handheld else (7 if short else 9))).round()
	var color: Color = DIM if b.disabled else b.tint.lerp(Color.WHITE, heat * 0.65)
	var rim := box.grow_individual(-2, -3 if short else -5, -2, -3 if short else -5)
	_socket(rim, color, heat, b.active)
	if b.active:
		hud.draw_rect(Rect2(rim.position + Vector2(6, 0), Vector2(rim.size.x - 6, 3)), FieldHUD.ORANGE)
	if b.is_pressed():
		p.y += 1
	hud.draw_circle(p, r + 1, NIGHT, true, -1, true)
	hud._emblem(24, p, roundf(r * 2), Color("898987") if b.disabled else Color.WHITE)
	_icon(b.glyph, p, roundf(r * 1.28), color)
	if heat > 0.01 or b.active:
		hud.draw_arc(p, r + 1, -PI * 0.5, -PI * 0.5 + TAU * (1.0 if b.active else heat), 36, color, 1.5, true)
	if b.fraction >= 0:
		_progress(p, r, b.fraction, color)
	if not hud.handheld and not hud.touch and b.hotkey and box.size.x > 54:
		var cap := Rect2(rim.end.x - 9 - b.hotkey.length() * 7, rim.position.y + 1, 8 + b.hotkey.length() * 7, 15)
		hud.draw_rect(cap, NIGHT)
		_text(cap.get_center() + Vector2(0, 4), cap.size.x, b.hotkey, GOLD if not b.disabled else DIM, 11, FieldHUD.MONO)
	var label: String = b.title.to_upper()
	if box.size.x < 57.0:
		match label:
			"SCRAMBLE": label = "FLIP"
			"REGROUP": label = "GATHER"
			"READ TAPE": label = "READ"
			"DOWNLOAD": label = "GET"
			"SCRUB + EXIT": label = "EXIT"
			"EN ROUTE": label = "LINK"
	if b.timer > 0.0:
		var timer := "%.1f s" % maxf(b.timer, 0.1) if b.timer < 10.0 else "%d s" % ceili(b.timer)
		if b.op == "ATTACK":
			hud.draw_rect(Rect2(p - Vector2(r, 9), Vector2(r * 2, 18)), NIGHT)
			_text(p + Vector2(0, 5), r * 2, timer, PAPER, 13)
		else:
			label = timer
	var px: int = 21 if hud.handheld else (17 if hud.narrow_phone else (12 if hud.compact else 13))
	var baseline := 42 if hud.handheld else 26
	if hud.compact:
		px = 17 if hud.narrow_phone else 15
		if short:
			baseline = 21
	_text(box.get_center() + Vector2(0, baseline), box.size.x - 2, label, color if b.timer > 0 or b.active or b.disabled else PAPER, px)


func _progress(p: Vector2, r: float, fraction: float, tint: Color) -> void:
	var end: float = -PI * 0.5 + TAU * clampf(fraction, 0.0, 1.0)
	hud.draw_circle(p, r, Color(tint, 0.14), false, 3, true)
	hud.draw_arc(p, r, -PI * 0.5, end, 38, tint, 2.6, true)
	hud.draw_circle(p + Vector2.from_angle(end) * r, 2.1, PAPER)


func _launcher(i: int, box: Rect2) -> void:
	var b: Action = launch[i]
	var local := FieldOperations.kharos()
	var train: bool = i == 1
	var missing: bool = train and not _foundry()
	var op: String = ["build", "train", "units"][i]
	var price: int = ops.grid.cost("BotFoundry")
	var hint: String = [
		"Choose a structure, compare costs and place it on basalt.",
		"Place a Bot Foundry · %d CR. A completed foundry unlocks robot production." % price if missing else "Select a foundry to train new robots. All foundries share one production line.",
		"Find a specific robot or building, then center the camera on it."
	][i]
	var pending := train and not ops.orders.is_empty()
	var status := ""
	if pending:
		var eta := ops.training_eta()
		status = ops.training_hold() if is_inf(eta) else ("Paused" if ops.paused else "%ds" % ceili(eta))
		status = "%d queued · %s" % [ops.orders.size(), status]
		hint = status + " · " + FieldOperations.LABELS[ops.orders[0].code] + "\n" + hint
	_describe(b, op, ["Build", "Foundry" if missing else "Train", "Roster"][i], hint, [9, SURVEY + 10, 10][i], [GOLD, MINT, ICE][i], ["B", "", "U"][i])
	if pending and local and not ops.training_hold().is_empty():
		_describe(b, op, "Queue", status + "\nOpen the queue. Select a paid order to refund it.", SURVEY + 10, HOT)
	elif train and local and not missing and ops.defense.offline("foundry") and ops.menu != "train":
		_describe(b, op, "Offline", "Foundry offline. Training resumes in %ds." % ceili(ops.defense.outage), SURVEY + 10, HOT)
		b.disabled = true
	if not hud.compact:
		box = box.grow_side(SIDE_TOP, -19 if hud.handheld else -14)
	var heat: float = _animate(b, box)
	var active: bool = ops.menu == op or (missing and ops.build == "BotFoundry")
	if local and ops.build != "" and ops.menu.is_empty():
		active = i == (1 if missing and ops.build == "BotFoundry" else 0)
	b.active = active
	var color: Color = b.tint.lerp(PAPER, heat * 0.5)
	var compact: bool = hud.compact
	var p: Vector2 = box.get_center() - Vector2(0, 12 if hud.handheld else (7 if compact else 9))
	if active:
		var shape: PackedVector2Array = OrbitUI.contour(box.grow(-1), 10)
		hud.draw_colored_polygon(shape, color)
		hud.draw_polyline(shape, PAPER, 1.4, true)
		color = Color("211912")
	else:
		_socket(box.grow(-1), b.tint, heat, false)
	var diameter: float = (55 if hud.handheld else (27 if compact else 35)) + roundf(heat * 3.0)
	if pending and compact:
		p.x -= 5
	hud._emblem(24, p, diameter, Color.WHITE)
	_icon(b.glyph, p, roundf(diameter * 0.65), b.tint.lerp(PAPER, heat))
	if train and not ops.orders.is_empty():
		_progress(p, roundf(diameter * 0.5), ops.training_progress(), color)
		if pending and compact:
			var badge := p + Vector2(20, -4)
			hud.draw_circle(badge, 10, NIGHT, true, -1, true)
			_text(badge + Vector2(0, 5), 18, str(ops.orders.size()), MINT, 15)
	if train and not compact:
		var caption := "BASE OPERATIONS" if not pending else "%s  /  %s" % [str(SHORT[ops.orders[0].code]).to_upper(), status.to_upper()]
		_text(Vector2(p.x, box.position.y - 5), box.size.x * 3 - 10, caption, MINT if pending else GOLD, 15 if hud.handheld else 12)
	var baseline: int = 37 if hud.handheld else (17 if compact else 23)
	_text(box.get_center() + Vector2(0, baseline), box.size.x - 2, b.title.to_upper(), color, 20 if hud.handheld else (15 if hud.narrow_phone or local and compact else (12 if compact else 14)))
	if not compact and not hud.handheld and not hud.touch and b.hotkey:
		hud._label(box.position + Vector2(box.size.x - 15, 15), b.hotkey, color, 11)


func _portrait(box: Rect2, code: String, hp: float, heat: float, progress: float) -> void:
	var side := box.size.y - 14
	var scope := Rect2(box.position + Vector2(7, 7), Vector2.ONE * side)
	var p := scope.get_center()
	_socket(scope, MINT, heat, false)
	for i: int in range(1, 6):
		var offset := i * side / 6
		hud.draw_line(scope.position + Vector2(offset, 1), scope.position + Vector2(offset, side - 1), Color(MINT, 0.09))
		hud.draw_line(scope.position + Vector2(1, offset), scope.position + Vector2(side - 1, offset), Color(MINT, 0.09))
	hud.draw_arc(p, side * 0.43, 0, TAU, 48, Color(MINT, 0.32), 1.0, true)
	var half := side * (0.66 + 0.03 * heat) if hud.icons.has(code) else side * 0.34
	hud.draw_texture_rect(hud.icons.get(code, FieldHUD.LOGO), Rect2(p - Vector2.ONE * half, Vector2.ONE * half * 2), false)
	if progress >= 0:
		_progress(p, side * 0.47, progress, GOLD)
	if hp < 0:
		return
	var health := clampf(hp, 0, 1)
	var tone := HOT if health < 0.3 else (GOLD if health < 0.65 else MINT)
	var track := Rect2(box.position.x + box.size.y, box.end.y - 14, box.size.x - box.size.y - 61, 6)
	hud.draw_rect(track.grow(2), NIGHT)
	hud.draw_rect(track, Color(tone, 0.24))
	hud.draw_rect(Rect2(track.position, Vector2(track.size.x * health, 6)), tone)
	for i: int in range(1, 10):
		hud.draw_rect(Rect2(track.position + Vector2(roundf(track.size.x * i / 10), 0), Vector2(2, 6)), NIGHT)
	_text(track.end + Vector2(27, 1), 48, "%d%% HP" % ceili(health * 100), tone, 11, FieldHUD.MONO)


func _identity(box: Rect2) -> void:
	var bot: UnitBase = ops.unit
	var site: BuildingBase = ops.structure
	var code: String = ops.build
	var title: String = "Command"
	var state: String = "Select a unit"
	var detail: String = "Focus your Vanguard or select a unit on the field."
	var hp: float = -1
	var progress: float = -1
	var tint: Color = MINT
	if code != "":
		title = FieldOperations.LABELS[code]
		state = "%d CR" % ops.grid.cost(code)
		detail = FieldHUD.DESCRIPTIONS[code] + ". Click terrain to place. Right-click cancels."
		if FieldOperations.kharos():
			var after := ops.grid.power_after(code)
			state += " › %+d MW" % after
			if after < 0 or GameState.credits < ops.grid.cost(code):
				tint = HOT
		if code == "Outpost":
			code = "SilicaRefinery"
	elif is_instance_valid(site):
		code = site.code
		title = "Forward outpost" if site.outpost else FieldOperations.LABELS[code]
		hp = site.hp / site.max_hp
		var spec: Dictionary = GameState.units_buildings.buildings[code]
		detail = "%d / %d HP · %+d MW\n%s. Click to center." % [ceili(site.hp), site.max_hp, spec.power_mw, FieldHUD.DESCRIPTIONS.get(code, "Base headquarters")]
		state = "%d HP · %+d MW" % [ceili(site.hp), spec.power_mw]
		if site.remaining > 0.0:
			progress = site.build_progress()
			state = site.build_text()
			tint = GOLD
		elif site.unstable:
			state = "Decay · %d%%" % ceili(hp * 100)
			tint = HOT
		elif code == "BotFoundry":
			state = "%d / 5 · %d%% rate" % [ops.orders.size(), roundi(GameState.foundry_speed * 100)]
			if not ops.training_hold().is_empty():
				state = ops.training_hold()
				tint = HOT
		elif code == "SilicaRefinery":
			state = "%d raw · %d CR/u" % [GameState.raw_silica, GameState.planets.ore_value]
		elif code == "PulseTurret":
			state = "Online · %d m" % spec.range_m
		var offline := not site.powered
		if code == "PulseTurret":
			offline = not ops.turret_ready(site)
		if site.remaining == 0 and not site.unstable and offline:
			state = "Offline" if site.powered and GameState.power_mw >= 0 else "No power"
			tint = HOT
		if site.remaining <= 0 and site.hp < site.max_hp:
			if code in ["BotFoundry", "SilicaRefinery", "PulseTurret"] or site.unstable or not site.powered:
				detail += "\n" + state
			state = "%d/%d HP" % [ceili(site.hp), site.max_hp]
			if site.unstable:
				state += " · Decay"
			elif offline:
				state += " · Off"
			elif not hud.handheld:
				state += " · %d%%" % site.hp_percent()
			if hp < 0.4:
				tint = HOT
	elif is_instance_valid(bot):
		code = bot.code
		var n: int = ops.squad.members.size()
		title = "%02d selected" % n if n > 1 else FieldOperations.LABELS[code]
		var health: float = 0.0
		var total: float = 0
		for member: UnitBase in ops.squad.members:
			health += member.hp
			total += member.maximum
		hp = health / maxf(total, 1)
		state = SquadOrders.FORMATIONS[ops.squad.formation] if n > 1 else bot.state.replace("_", " ")
		if state == "IDLE":
			state = "Hold" if bot.holding else "Ready"
			if not bot.holding and SquadOrders.fighter(bot) and bot.cooldown > 0.0:
				state = "Reload %.1fs" % maxf(bot.cooldown, 0.1)
		if n == 1 and code == "CrawlerHarvester":
			state = str({"RETURN_TO_REFINERY":"Return", "SEEK_SILICA":"Seek", "HARVESTING":"Mine", "WAIT FOR REFINERY":"No plant"}.get(bot.state, state)) + " · %d%%" % roundi(bot.cargo_ratio() * 100.0)
		elif n == 1 and bot == hud.game.rover and not bot.visible:
			state = "Return · %d s" % ceili(ops.respawn)
		elif n == 1 and bot == hud.game.rover and NetworkSim.current_ip != NetworkSim.home_ip:
			state = "Trace · %d s" % ceili(hud.game.parser.trace_left)
		elif n == 1 and ops.advisor.is_responding(bot):
			state = "AI · " + state
		if n > 1 and bot.state != "IDLE":
			state += " · " + bot.state.replace("_", " ")
		detail = "%d / %d HP\n%s. Click to follow." % [ceili(health), total, FieldHUD.DESCRIPTIONS[code] if n == 1 else "Squad health"]
	if ops.squad.armed != "":
		state = "Patrol · %d/8" % ops.squad.draft.size() if ops.squad.armed == "PATROL" else ops.squad.armed + " · Target"
		tint = GOLD
	_describe(focus, "focus", title, state + "\n" + detail, 4, MINT, "Space")
	focus.disabled = ops.build != ""
	var heat: float = _animate(focus, box)
	var tight := box.size.x < 160
	var r: float = (18 if tight else 21) if hud.compact else (28 if hud.raised_map else 33)
	var p: Vector2 = box.position + Vector2(r + 7, box.size.y * 0.5)
	var text_at: Vector2 = p + Vector2(r + (5 if tight else 10), -2)
	if hud.compact:
		hud._medallion(code, p, r + heat, hp, true)
		if progress >= 0:
			_progress(p, r + 2, progress, GOLD)
	else:
		_portrait(box, code, hp, heat, progress)
		text_at.x = box.position.x + box.size.y
	var space: float = box.end.x - text_at.x - 6
	var label: String = title.to_upper()
	var px: int = 21 if hud.handheld else (14 if hud.compact else 16)
	var local := FieldOperations.kharos()
	if hud.compact:
		px = 16
		if tight:
			label = SHORT.get(code, title).to_upper() if ops.squad.members.size() <= 1 or ops.build else "%d UNITS" % ops.squad.members.size()
			if ops.squad.armed == "PATROL":
				state = "Patrol %d/8" % ops.squad.draft.size()
			elif ops.squad.armed:
				state = ops.squad.armed
			elif ops.squad.members.size() > 1 and not ops.build:
				state = SquadOrders.FORMATIONS[ops.squad.formation]
	if not hud.compact:
		var section := "FIELD ORDERS"
		if ops.build:
			section = "PLACEMENT"
		elif is_instance_valid(site):
			section = "STRUCTURE"
		elif is_instance_valid(bot):
			section = "UNIT ORDERS" if ops.squad.members.size() == 1 else "SQUAD ORDERS"
		text_at.y += 7 if hp < 0 else -1
		hud._label(text_at - Vector2(0, 24 if hud.handheld else 19), section, tint, 15 if hud.handheld else 12, FieldHUD.FACE)
	while px > 11 and FieldHUD.FACE.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > space:
		px -= 1
	hud.draw_string(FieldHUD.FACE, text_at.round(), label, HORIZONTAL_ALIGNMENT_LEFT, space, px, PAPER)
	var detail_px: int = 18 if hud.handheld else 12
	if local and not hud.handheld:
		detail_px = clampi(floori(space / (0.61 * maxi(state.length(), 1))), 12, 14)
	var limit: int = int(space / (11.0 if hud.handheld else 7.3))
	hud.draw_string(FieldHUD.MONO, (text_at + Vector2(0, detail_px + 5)).round(), state.to_upper().left(limit), HORIZONTAL_ALIGNMENT_LEFT, space, detail_px, tint)


func draw(link: String) -> void:
	if OrbitUI.motion and not ops.paused:
		tick += hud.get_process_delta_time()
	_profile(link)
	var rows: int = 2 if hud.narrow_phone and count > 5 else 1
	if hud.narrow_phone:
		hud.fit_orders(rows)
	var deck: Rect2 = hud.deck
	var slim: bool = hud.compact
	var flank := slim and rows == 1 and count >= 8 and keys[count - 1].op == "redeploy" and deck.size.x / hud.wheel_scale < 44 * count + 10
	var side: float = 220.0
	var identity_width: float = 228.0
	if slim:
		side = clampf(deck.size.x * 0.42, 166, 202)
		identity_width = deck.size.x - side - (122 if flank else 0)
	elif hud.handheld:
		side = 276 if hud.raised_map else 302
		identity_width = 224 if hud.raised_map else 264
	var bottom: float = 63.0 if hud.narrow_phone else (55.0 if slim else 0.0)
	var bay: Rect2 = Rect2(deck.end.x - side, deck.position.y, side, bottom if slim else deck.size.y)
	var portrait: Rect2 = Rect2(deck.position, Vector2(identity_width, bay.size.y))
	rail = Rect2(Vector2(deck.position.x if slim else portrait.end.x, deck.position.y + bottom), Vector2(deck.size.x if slim else bay.position.x - portrait.end.x, deck.size.y - bottom))
	var crew := Rect2(deck.position, Vector2(bay.position.x - deck.position.x - 5, bay.size.y))
	OrbitUI.plate(hud, crew, Color("101e24fa"), MINT)
	OrbitUI.plate(hud, bay, Color("261d18fa"), GOLD)
	if slim:
		OrbitUI.plate(hud, rail, NIGHT, MINT)
	else:
		hud.draw_rect(rail.grow_individual(0, -1, -6, -1), NIGHT)
		hud.draw_line(rail.position + Vector2(0, 10), Vector2(rail.position.x, rail.end.y - 10), Color(MINT, 0.36))
	_identity(portrait)
	var main := count
	if flank:
		main -= 2
		for i: int in 2:
			_action(keys[main + i], Rect2(portrait.end.x + i * 55, portrait.position.y, 55, bottom))
	var columns: int = ceili(float(main) / rows)
	var pitch: float = minf(116.0 if hud.handheld else 82.0, (rail.size.x - 10) / columns)
	var height: float = rail.size.y / rows
	for i: int in main:
		var row: int = 1 if i >= columns else 0
		var length: int = columns if row == 0 else count - columns
		var x: float = rail.get_center().x + (i % columns - length * 0.5) * pitch
		_action(keys[i], Rect2(x, rail.position.y + row * height, pitch, height))
	for i: int in launch.size():
		var w: float = (side - 8.0) / 3.0
		_launcher(i, Rect2(bay.position + Vector2(4 + i * w, 4), Vector2(w - 1, bay.size.y - 8)))
	_production()


func _production() -> void:
	queue_rect = Rect2()
	var show: bool = not hud.expanded and not hud.aiming and ops.menu in ["", "train"] and hud.game.tape.is_empty()
	if FieldOperations.kharos() and ops.menu.is_empty():
		show = false
	var n: int = ops.orders.size() if show else 0
	for i: int in range(n, queue.size()):
		queue[i].hide()
	if n == 0 and not (show and ops.menu == "train"):
		return
	var edge: float = hud.deck.position.y - 5
	var span: float = 119 + n * 45
	var left: float = hud.deck.end.x - span if hud.compact else FieldHUD.MAP_GUTTER
	queue_rect = Rect2(left, edge - 51, span, 51)
	OrbitUI.plate(hud, queue_rect, NIGHT, MINT)
	var eta: float = ops.training_eta()
	var state: String = ops.training_hold() if is_inf(eta) else "%d s" % ceili(eta)
	if n == 0:
		state = "Idle"
	elif ops.paused and not is_inf(eta):
		state = "Paused " + state
	_text(queue_rect.position + Vector2(57, 19), 107, "QUEUE   %d/%d" % [n, FieldOperations.QUEUE_LIMIT], MINT, 13)
	_text(queue_rect.position + Vector2(57, 38), 107, state, PAPER, 13, FieldHUD.MONO)
	for i: int in n:
		var b: Action = queue[i]
		var order: Dictionary = ops.orders[i]
		var code: String = order.code
		b.order = order
		var price: int = GameState.units_buildings.units[code].cost_credits
		var detail: String = "Click to cancel and refund %d CR.\n%s" % [price, "In production · " + state if i == 0 else "Waiting for the previous order."]
		_describe(b, "cancel", FieldOperations.LABELS[code], detail, 11, HOT)
		var heat: float = _animate(b, Rect2(left + 111 + i * 45, edge - 48, 44, 44))
		var p: Vector2 = b.get_rect().get_center()
		hud.draw_circle(p, 20, Color("232a34"), true, -1, true)
		if i == 0:
			_progress(p, 20, ops.training_progress(), MINT)
		if not hud.touch and b.is_hovered():
			_text(p + Vector2(0, 7), 36, "×", HOT, 26)
		else:
			var rise: float = sin(tick * 3.6) * 1.7 if i == 0 and is_finite(eta) else 0.0
			hud.draw_texture_rect(hud.icons[code], Rect2(p - Vector2(21, 21 + rise), Vector2(42, 42)), false)
		if heat > 0:
			hud.draw_arc(p, 20, -1.57, -1.57 + TAU * heat, 36, HOT, 1.4, true)


func _catalog_height() -> float:
	return 124 if hud.handheld else (77 if hud.compact else 98)


func catalog_offset(train: bool) -> float:
	return (60 if train else 6) + (2 if hud.compact else 1) * _catalog_height() + 40


func catalog(train: bool) -> void:
	var n: int = hud.entries.size()
	var large := hud.compact
	var columns: int = n / 2 if hud.compact else n
	var height := _catalog_height()
	var w: float = hud.deck.size.x if hud.compact else minf(hud.deck.end.x - FieldHUD.MAP_GUTTER, columns * (146.0 if hud.handheld else 109.0) + 14)
	var h: float = (2 if hud.compact else 1) * height + 40
	var tray: Rect2 = Rect2(hud.deck.end.x - w, hud.deck.position.y - catalog_offset(train), w, h)
	hud.tray = tray
	var accent: Color = MINT if train else GOLD
	OrbitUI.plate(hud, tray, NIGHT, accent)
	var label: String = "PRODUCTION" if train else "CONSTRUCTION"
	var level: String = "Rank %d" % GameState.planets.rank if GameState.campaign else "Skirmish"
	var hint: String = "%s  /  %d of %d" % [level, ops.owned_count(), FieldOperations.LIMIT] if train else "%d CR  /  MW AFTER" % GameState.credits
	var hold := ops.training_hold() if train and FieldOperations.kharos() else ""
	if not hold.is_empty():
		hint = "Tap an order to refund" if hud.touch else "Click an order to refund"
	elif train and ops.orders.size() == FieldOperations.QUEUE_LIMIT:
		hint = "Full · Tap to refund" if hud.touch else "Queue full · Click an order to refund"
	hud._label(tray.position + Vector2(16, 23), label, accent, 20 if hud.handheld else 15, FieldHUD.FACE)
	var offset := 194 if hud.handheld else 152
	var span := w - offset - 47
	_text(tray.position + Vector2(offset + span * 0.5, 23), span, hint, PAPER, 17 if hud.handheld else 13, FieldHUD.MONO)
	hud.close.position = Vector2(tray.end.x - 42, tray.position.y + 2)
	hud.close.size = Vector2(38, 29)
	var step: float = (w - 14) / columns
	for i: int in hud.rows.size():
		var b: FieldHUD.FieldKey = hud.rows[i]
		b.visible = i < n
		if not b.visible:
			continue
		var code: String = hud.entries[i]
		var outpost: bool = code == "Outpost"
		var target: String = "SilicaRefinery" if outpost else code
		var spec: Dictionary = GameState.units_buildings.units[code] if train else GameState.units_buildings.buildings.get(target, {})
		var price: int = spec.cost_credits if train else ops.grid.cost(code)
		var reason: String = hold if hold else (ops.training_reason(code) if train else "")
		var desc: String = FieldHUD.DESCRIPTIONS[code] + "."
		var after := ops.grid.power_after(code) if not train else 0
		var eta := ceili(float(spec.build_seconds) / GameState.foundry_speed) if train else 0
		if train:
			desc += " %d HP · %d s at current power" % [spec.max_hp, eta]
		else:
			desc += " Leaves %+d MW on the grid." % after
			if not spec.is_empty():
				desc += " %d s" % spec.build_seconds
		if not reason.is_empty():
			desc += "\n" + reason
		elif not train and price > GameState.credits:
			desc += "\nNeed %d more CR to place." % (price - GameState.credits)
		var locked: bool = train and not UnitBase.unlocked(code)
		b.disabled = train and reason != ""
		b.text = "%s · %d CR · %s" % [FieldOperations.LABELS[code], price, desc]
		b.tooltip_text = ""
		b.position = (tray.position + Vector2(7 + (i % columns) * step, 32 + (i / columns) * height)).round()
		b.size = Vector2(floorf(step - 2), height - 2)
		_hint(b, "%s · %d CR" % [FieldOperations.LABELS[code].to_upper(), price], desc)
		var hot: bool = not hud.touch and b.is_hovered() and not b.disabled
		var box: Rect2 = b.get_rect()
		var p: Vector2 = box.get_center()
		_socket(box.grow(-1), DIM if b.disabled else accent, 1.0 if hot else 0.0, hot)
		var side: float = height - (39.0 if hud.handheld else 26.0) + (4 if hot and OrbitUI.motion else 0)
		var rect: Rect2 = Rect2(p - Vector2(side / 2, side / 2 + (16 if hud.handheld else 10)), Vector2.ONE * side)
		if locked:
			OrbitUI.glyph(hud, 6, rect.get_center(), 25, DIM)
		else:
			hud.draw_texture_rect(hud.icons[target], rect, false, Color.WHITE if not b.disabled else DIM)
			var badge := "%ds" % eta if train else "%+d" % after
			var metric := (HOT if after < 0 else MINT) if not train else ICE
			var width := minf(box.size.x - 6, 9 + badge.length() * (9 if hud.handheld else 8))
			var tag := Rect2(box.end.x - width - 2, box.position.y + 2, width, 19 if hud.handheld else 16)
			hud.draw_rect(tag, NIGHT)
			_text(tag.get_center() + Vector2(0, 4), width, badge, metric, 15 if hud.handheld else 13, FieldHUD.MONO)
		_text(p + Vector2(0, height / 2 - (29 if hud.handheld else 22)), box.size.x, SHORT[code].to_upper(), PAPER if not b.disabled else DIM, 20 if hud.handheld else (15 if large else 13))
		var cost: String = "LV %d" % spec.campaign_level if locked else "%d CR" % price
		if reason and not locked and not reason.begins_with("Need") and reason != "Queue full":
			cost = "Offline" if reason == "Foundry offline" else ("At limit" if reason == "Unit cap reached" else reason)
		_text(p + Vector2(0, height / 2 - 7), box.size.x, cost, HOT if price > GameState.credits and not locked else accent, 18 if hud.handheld else (14 if large else 12), FieldHUD.MONO)
