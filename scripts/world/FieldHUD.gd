class_name FieldHUD
extends Control

const MONO: Font = preload("res://assets/textures/JetBrainsMono.ttf")
const FACE: Font = preload("res://assets/textures/ChakraPetch-Bold.ttf")
const LOGO: Texture2D = preload("res://assets/textures/signal.svg")
const KHAROS: Texture2D = preload("res://assets/textures/kharos.png")
const RING: Texture2D = preload("res://assets/textures/selection.svg")
const MARKS: Texture2D = preload("res://assets/textures/field_marks.svg")
const COMMAND_MARKS: Texture2D = preload("res://assets/textures/command_marks.svg")
const EMBERS: Texture2D = preload("res://assets/textures/embers.png")
const INK: Color = Color("17110e")
const GLASS: Color = Color("10151def")
const MUTED: Color = Color("cebba0")
const MINT: Color = Color("87e4c9")
const SKY: Color = Color("e8c28c")
const ORANGE: Color = Color("ffab55")
const CREAM: Color = Color("fff2d9")

class DamageReport:
	var point: Vector2
	var height: float
	var label: String
	var code: String
	var cargo: int
	var commander: bool
	var health: int
	var transfer: String = ""
	var left: float
	var victim: Node3D

	func refresh() -> void:
		if not is_instance_valid(victim):
			return
		var fraction: float
		if victim is UnitBase:
			var bot: UnitBase = victim
			if not bot.faction.is_empty() or bot.hostile():
				if FieldOperations.kharos():
					victim = null
				return
			if FieldOperations.kharos():
				point = bot.carrier.pos if bot.carrier else bot.pos
				height = bot.contact_height()
				cargo = roundi(bot.cargo)
			fraction = bot.hp / bot.maximum
		elif victim is BuildingBase:
			var site: BuildingBase = victim
			if FieldOperations.kharos():
				height = site.model.contact_height()
			fraction = site.hp / site.max_hp
		else:
			return
		if fraction <= 0.0:
			# The reserve rover reuses the destroyed rover's node.
			victim = null
			health = 0
		else:
			health = 100 if fraction >= 1.0 else clampi(roundi(fraction * 100), 1, 99)


class FieldKey extends BaseButton:
	var icon: Texture2D
	var ink: Color = CREAM
	var primary: bool
	var symbol: int = -1
	var alignment: Vector2 = Vector2.INF
	var px: int = 16:
		set(value):
			px = value
			alignment = Vector2.INF
	var text: String:
		set(value):
			if value == text:
				return
			text = value
			alignment = Vector2.INF
			if "accessibility_name" in self:
				set("accessibility_name", value)

	func _get_tooltip(_at_position: Vector2) -> String:
		return "" if get_parent() is FieldHUD and get_parent().touch else tooltip_text


@onready var game: RelayField = get_node("../..")
var plans: PlanOverlay
var standing: StandingPanel
var presets: PresetPanel
var world: PlanetAtlas
var _settled: bool = false
var new_game: FieldKey
var diplomacy: FieldKey
var partner: String = ""
var talks_page: String = ""
const TRADE: Array[String] = ["buy", "sell", "import", "export"]
var _cargo_tags: Dictionary = {}
var terminal: FieldKey
var signals_key: FieldKey
var bar: CommandBar
var legend: Rect2
var chart_key: Rect2
var survey_log: Rect2
var expanded: bool = false
const GOLD: Color = Color("ffd288")
var _atlas: int = FieldVision.WIDTH
var _atlas_epoch: int = -1
var compact: bool
var touch: bool
var handheld: bool
var narrow_phone: bool
var raised_map: bool
const MAP_GUTTER: float = 187.0
var strip_height: float
var survey: ImageTexture
var _chart: Image
var _charted: Dictionary = {}
var lower: FieldKey
var raise_channel: FieldKey
var lock: FieldKey
var receiver: Vector2


var _sides: Array[String] = [""]
var _foes: int = 0
const AIDES: Array[String] = ["harvest", "defense", "scout", "repair"]
const JOBS: Array[String] = ["HAUL ROUTES", "DEFENSE", "EXPLORATION", "REPAIRS"]
const LEVELS: Array[String] = ["OFF", "LOW", "NORMAL", "HIGH"]
const PRIORITY_HINTS: Dictionary = {
	"defense": ["Direct the defense yourself.", "Send a smaller response force.", "Balance patrols and home defense.", "Hold more fighters for defense."],
	"trade": ["Handle negotiations yourself.", "Full auto / Answer incoming offers only.", "Full auto / Seek trusted partners.", "Full auto / Seek deals more often."],
	"aggression": ["Launch attacks yourself.", "Full auto / Send small, infrequent raids.", "Full auto / Balance raids and reserves.", "Full auto / Send larger raids more often."]
}
var assistant_key: FieldKey
var expand_key: FieldKey
var priority_key: FieldKey
var autoplay_key: FieldKey
var levels: Array[FieldKey] = []
var pause_ai: FieldKey
var resume_match: FieldKey
var defer_build: FieldKey
var skip_build: FieldKey
var control_card: Rect2
var aiming: bool:
	get:
		return game.ops.menu.is_empty() and not expanded and game.tape.is_empty() and (game.ops.build != "" or game.ops.squad.armed != "" or (game.moved and not game.panning and game.drag_button != MOUSE_BUTTON_NONE))
var priorities: Array[FieldKey] = []
var aides: Array[FieldKey] = []
var upgrade_key: FieldKey
var insight: String = ""
var guidance: Dictionary = {}
var guides: Array[Dictionary] = []
var guide_until: int = 0
var build_markers: PackedVector2Array = []
var next_check: int = 0
var last_sector: Vector2i = Vector2i(-100, -100)
const RED: Color = Color("ff715f")
const ITEMS: Array[String] = ["Foundation","SilicaRefinery","GeothermalTap","BotFoundry","RadarArray","PulseTurret","ConcreteSlab"]
const BOTS: Array[String] = ["CrawlerHarvester","VanguardRover","SpectreSaboteur","SkyCraneDrone","KestrelScout","BastionTank"]
const DESCRIPTIONS: Dictionary = {
	"KestrelScout":"Fast scout with 34 m sight and a light gun.", "BastionTank":"960 HP armor and a 17 m siege cannon.",
	"Outpost":"Build a remote refinery with paving and a crawler on visible basalt within 21 m of ore.",
	"ConcreteSlab":"Cover one tile", "Foundation":"Prevent structural decay",
	"SilicaRefinery":"Deploy a free crawler", "GeothermalTap":"Supply the grid", "BotFoundry":"Produce robots",
	"RadarArray":"Reveal incoming raids", "PulseTurret":"Defend the perimeter",
	"CrawlerHarvester":"Harvest silica", "VanguardRover":"Kinetic raider", "SpectreSaboteur":"Scramble enemy robots", "SkyCraneDrone":"Rescue and repair"
}
var tabs: Array[FieldKey] = []
var rows: Array[FieldKey] = []
var icons: Dictionary = {}
var portraits: Array[BaseButton] = []
var zoom_keys: Array[FieldKey] = []
var army: BaseButton = BaseButton.new()
var fold: BaseButton = BaseButton.new()
var breach_key: BaseButton = BaseButton.new()
var damage_key: BaseButton = BaseButton.new()
var _pressed_report: DamageReport
var _pressed_risk := Vector2.INF
var next_alert: BaseButton = BaseButton.new()
var _alert_slot := 0
var _wheel_side := 48.0
var wheel_scale := 1.0
var _site_view := Vector2.INF
var _site_zoom := 0.0
var _site_yaw := 0.0
var _site_ghost: Node3D
var _map_lift := 0.0
var stars_key: FieldKey = FieldKey.new()
var cargo_key: FieldKey = FieldKey.new()
var uplink_key: FieldKey = FieldKey.new()
var _cargo_focus: UnitBase
var reports: Array[DamageReport] = []
var _vault: DamageReport
var _vault_time: float = 0.0
var folded: bool = false
var _add_class: bool = false
var _order_prompt: String = ""
var buttons: Array[FieldKey] = []
var details: Dictionary = {}
var captions: Dictionary = {MONO: {}, FACE: {}}
var tags: Array[Rect2] = []
var _mono_width: Dictionary = {}
var _titles: Dictionary = {}
var _sites: Dictionary = {}
var _contacts: Array[UnitBase] = []
var _pixels: PackedVector2Array = []
var _hover_site: Dictionary = {}
var _hover_enemy: UnitBase
var _inspected: UnitBase
var _focused: Array[UnitBase] = []
var _crowded: bool = false
var _hud_count: int = 0
var _hover_friend: bool
var _hover_ground: Vector2
var _can_attack: bool
var _frame: Rect2
var _map_center: Vector2
var _map_scale: float
var _bounds: PackedVector2Array = []
var _camera_pose: Transform3D
var _camera_span: float
var _bar_back: PackedVector2Array = []
var _bar_bounds: Array[Rect2] = []
var _bar_fill: PackedVector2Array = []
var _bar_colors: PackedColorArray = []
var _bar_extra: PackedVector2Array = []
var _flare: GradientTexture2D = GradientTexture2D.new()
var entries: Array = []
var close: FieldKey
var tray: Rect2
var deck: Rect2
var page: int = 0


func _ready() -> void:
	_flare.gradient = Gradient.new()
	_flare.gradient.offsets = PackedFloat32Array([0.0, 0.3, 1.0])
	_flare.gradient.colors = PackedColorArray([Color.WHITE, Color(Color.WHITE, 0.4), Color(Color.WHITE, 0.0)])
	_flare.fill = GradientTexture2D.FILL_RADIAL
	_flare.fill_from = Vector2(0.5, 0.5)
	_flare.fill_to = Vector2(0.5, 0.0)
	plans = PlanOverlay.new(self)
	standing = StandingPanel.new(self)
	presets = PresetPanel.new(self)
	for px: int in [11, 13, 14, 16, 18]:
		_mono_width[px] = MONO.get_string_size("0", HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	for code: String in FieldOperations.LABELS:
		_titles[code] = FieldOperations.LABELS[code].to_upper()
	pause_ai = _button("PAUSE AI  0", func() -> void: game.ops.pause_assistance())
	resume_match = _button("RESUME MATCH  P", func() -> void: game.ops.paused = false, true)
	resume_match.tooltip_text = "Field time is paused. Resume to advance movement, construction and AEGIS."
	resume_match.px = 14
	pause_ai.tooltip_text = "Suspend AEGIS orders. The match and construction already paid for continue."
	for i: int in OpeningPlan.ORDER.size():
		priorities.append(_button("", _promote.bind(i)))
	defer_build = _button("LATER", _revise.bind(true))
	defer_build.tooltip_text = "Move the first planned building to the end of the queue."
	skip_build = _button("SKIP", _revise.bind(false))
	skip_build.tooltip_text = "AEGIS will skip this building type for the match. You can still build it manually."
	for button: FieldKey in [pause_ai, defer_build, skip_build]:
		button.px = 14
	assistant_key = _button("AEGIS   I", toggle.bind("advisor"))
	assistant_key.tooltip_text = "Field guidance and automation   /   I"
	for key: String in AIDES:
		aides.append(_button("", _toggle_aide.bind(key)))
	expand_key = _button("", func() -> void: game.ops.advisor.toggle_expand())
	expand_key.tooltip_text = "Keep building, training and expanding after the opening queue. Pause AI suspends these orders."
	priority_key = _button("", func() -> void: page = 1 - page)
	priority_key.ink = SKY
	priority_key.px = 14
	autoplay_key = _button("", _toggle_autoplay)
	autoplay_key.ink = MINT
	autoplay_key.px = 15
	for key: String in FieldAdvisor.DEFAULTS:
		for level: int in LEVELS.size():
			var choice: FieldKey = _button(LEVELS[level], _set_priority.bind(key, level))
			choice.px = 13
			if key != "expansion":
				choice.tooltip_text = PRIORITY_HINTS[key][level]
			if "accessibility_name" in choice:
				choice.set("accessibility_name", key.capitalize() + " " + LEVELS[level].to_lower())
			levels.append(choice)
	upgrade_key = _button("", _upgrade)
	upgrade_key.px = 14
	new_game = _button("NEW GAME", game.open_setup)
	diplomacy = _button("DIPLOMACY  1", toggle.bind("diplomacy"))
	diplomacy.tooltip_text = "Manage convoys, trade routes, treaties and allies  /  1"
	new_game.tooltip_text = "Choose a map, syndicate, rivals and difficulty."
	terminal = _button(">_  TERMINAL   T", game.terminal_view)
	signals_key = _button("OPS  6", game.signals_view)
	signals_key.tooltip_text = "Signal Desk  [6]   /   Intel, sabotage and cyber defense"
	lower = _button("-", game.tune.bind(-1))
	raise_channel = _button("+", game.tune.bind(1))
	lock = _button("LOCK", game.action, true)
	bar = CommandBar.new(self)
	for key: BaseButton in [army, fold, breach_key, damage_key, next_alert, cargo_key, uplink_key, stars_key]:
		key.focus_mode = Control.FOCUS_NONE
		key.mouse_default_cursor_shape = CURSOR_POINTING_HAND
		key.hide()
		add_child(key)
	army.size = Vector2(44, 44)
	army.tooltip_text = "Select all available combat robots across the map"
	army.pressed.connect(func() -> void: game.ops.select_army())
	fold.pressed.connect(func() -> void: folded = not folded)
	uplink_key.pressed.connect(locate_uplink)
	uplink_key.tooltip_text = "Center on the uplink outpost. Selection and orders stay active."
	stars_key.pressed.connect(func() -> void: world.open())
	stars_key.tooltip_text = "Chart Heart, Wing and Tail. Send scouts or request a reading from another crew."
	cargo_key.pressed.connect(locate_cargo)
	cargo_key.tooltip_text = "Center on your largest load. Gold marks ore still aboard. Selection and orders stay active."
	damage_key.button_down.connect(_hold_report)
	damage_key.pressed.connect(_open_report)
	next_alert.pressed.connect(_cycle_alert)
	damage_key.tooltip_text = "Locate damage [,]   /   Press again for the next site. Orders stay active."
	breach_key.pressed.connect(locate_breach)
	breach_key.tooltip_text = "Center the camera on the tremor [.]   /   P to pause time"
	_catalog()
	for code: String in BOTS:
		var portrait: BaseButton = BaseButton.new()
		portrait.size = Vector2(44, 44)
		portrait.tooltip_text = "Select all available %ss   /   Shift adds to selection" % FieldOperations.LABELS[code]
		if "accessibility_name" in portrait:
			portrait.set("accessibility_name", portrait.tooltip_text)
		portrait.focus_mode = Control.FOCUS_NONE
		portrait.mouse_default_cursor_shape = CURSOR_POINTING_HAND
		portrait.gui_input.connect(_portrait_input)
		portrait.pressed.connect(_pick_class.bind(code))
		add_child(portrait)
		portraits.append(portrait)
	for label: String in ["WORLD", "HOME", "1×", "II", "MIX"]:
		var i: int = tabs.size()
		var key: FieldKey = _button(label, _command.bind(i + 2))
		key.symbol = 11 + i
		key.tooltip_text = ["World chart   [7]", "Focus headquarters   [H]", "Cycle speed   1× / 2× / 4×", "Pause or resume   [P]", "Sound mixer"][i]
		tabs.append(key)
	assistant_key.symbol = 19
	new_game.symbol = 20
	diplomacy.symbol = 21
	terminal.symbol = 22
	terminal.tooltip_text = "Open terminal   [T]"
	signals_key.symbol = 23
	close = _button("×", _close)
	for i: int in range(Commanders.IPS.size() + 3):
		var row: FieldKey = _button("", _choose.bind(i))
		row.px = 15
		rows.append(row)
	for i: int in 2:
		var lens: FieldKey = _button("", game._zoom.bind(i == 1))
		lens.tooltip_text = "Zoom in" if i == 0 else "Zoom out"
		if "accessibility_name" in lens:
			lens.set("accessibility_name", lens.tooltip_text)
		lens.hide()
		zoom_keys.append(lens)
	world = PlanetAtlas.new(self)
	add_child(world)
	resized.connect(_layout)
	_layout()


func _catalog() -> void:
	var atlas: SubViewport = SubViewport.new()
	atlas.name = "Catalog"
	atlas.size = Vector2i(480, 288)
	atlas.own_world_3d = true
	atlas.transparent_bg = true
	atlas.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(atlas)
	var camera: Camera3D = Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 33
	camera.rotation_degrees = Vector3(-38, 28, 0)
	camera.position = camera.basis.z * 60
	atlas.add_child(camera)
	var sun: DirectionalLight3D = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-42, -12, 0)
	sun.light_energy = 1.65
	atlas.add_child(sun)
	var codes: Array = ITEMS + BOTS + ["CommandCore"]
	for i: int in range(codes.size()):
		var code: String = codes[i]
		var model: RelayModels = RelayModels.new()
		model.model_name = "ConcreteSlab" if code == "Foundation" else code
		var cell: Vector2 = Vector2(i % 5, i / 5)
		model.position = camera.basis * Vector3((cell.x - 2) * 11, (1 - cell.y) * 11, 0)
		if code in GridBuilder.PAVING:
			model.scale = Vector3(3.2, 4, 3.2) if code == "Foundation" else Vector3(1.7, 4, 1.7)
		else:
			model.position.y -= 1.5
			model.scale *= 1.45 if code in BOTS else (0.62 if code == "CommandCore" else 1.0)
		atlas.add_child(model)
		model.process_mode = Node.PROCESS_MODE_DISABLED
		var region: AtlasTexture = AtlasTexture.new()
		region.atlas = atlas.get_texture()
		region.region = Rect2(cell * 96, Vector2(96, 96))
		icons[code] = region


func report_damage(point: Vector2, height: float, code: String, victim: Node3D) -> void:
	if game.ops.rebuilding:
		return
	# Keep victim coordinates only. The attacker may be outside the player's vision.
	var report: DamageReport
	for active: DamageReport in reports:
		var related := active.victim == victim if FieldOperations.kharos() else active.point.distance_squared_to(point) <= 14.0 * 14.0
		if active.transfer.is_empty() and related:
			report = active
			break
	if not report:
		var pixel: Vector2 = game.screen(point, height)
		if Rect2(Vector2.ZERO, size).has_point(pixel) and not covers(pixel) and not game.minimap.has_point(pixel):
			return
		if reports.size() >= 8:
			return
		report = DamageReport.new()
		reports.append(report)
		AudioSynth.play("sentry")
	report.point = point
	report.code = code
	report.commander = victim == game.rover
	report.label = FieldOperations.LABELS.get(code, code)
	report.victim = victim
	report.refresh()
	report.left = 8.0
	if FieldOperations.kharos() and _alert_slot == 0:
		reports.sort_custom(_most_urgent)


func _most_urgent(a: DamageReport, b: DamageReport) -> bool:
	var first := a.health if a.health > 0 else 101
	var second := b.health if b.health > 0 else 101
	return first < second


func report_core(credits: int, silica: int) -> void:
	if game.ops.rebuilding:
		return
	if _vault == null:
		_vault = DamageReport.new()
	_vault.point = CombatUnitAI.HOME
	_vault.label = "CORE RAIDED" if credits or silica else "CORE HELD"
	_vault.transfer = CombatUnitAI.core_loss(credits, silica)
	_vault.left = 8.0
	_vault_time = 2.4
	var pixel: Vector2 = game.screen(_vault.point, 2.4)
	if _vault in reports or (Rect2(Vector2.ZERO, size).has_point(pixel) and not covers(pixel) and not game.minimap.has_point(pixel)):
		return
	if reports.size() < 8:
		reports.push_front(_vault)
		AudioSynth.play("sentry")


func _vault_signal() -> void:
	var point: Vector2 = game.screen(_vault.point, 2.4)
	if not _frame.has_point(point) or covers(point) or game.minimap.has_point(point):
		return
	var held: bool = _vault.label == "CORE HELD"
	var tone: Color = MINT if held else ORANGE
	var age: float = 2.4 - _vault_time
	var lift: float = clampf(2.6 * size.y / game.camera.size, 44, 80)
	var center: Vector2 = point + Vector2(0, lift)
	var width: float = 48 + 8.5 * _vault.transfer.length()
	var box: Rect2 = Rect2(center - Vector2(width * 0.5, 16), Vector2(width, 32))
	if not _frame.encloses(box) or not label_free(box):
		center = point - Vector2(0, lift)
		box.position.y = center.y - 16
	var direction: Vector2 = point.direction_to(center)
	draw_line(point + direction * 8, center - direction * 16, Color(INK, 0.8), 3)
	for i: int in 3:
		var t: float = (i + 0.5) / 3.0
		if OrbitUI.motion and not held:
			t = fposmod(t + age * 0.95, 1.0)
		var pin: Vector2 = point.lerp(center, 0.12 + t * 0.58)
		draw_circle(pin, 3.4, INK)
		draw_circle(pin, 2.1, tone)
	draw_circle(point, 7, INK)
	draw_circle(point, 6, tone, false, 1.8, true)
	if not _frame.encloses(box) or not label_free(box):
		return
	tags.append(box.grow(3))
	OrbitUI.plate(self, box, Color("141217f8"), tone)
	OrbitUI.glyph(self, 11 if held else 7, box.position + Vector2(17, 16), 21, tone)
	_label(box.position + Vector2(34, 21), _vault.transfer.to_upper(), tone, 14)


func age_reports(delta: float) -> void:
	_vault_time = maxf(0, _vault_time - delta)
	for i: int in range(reports.size() - 1, -1, -1):
		reports[i].left -= delta
		if reports[i].left <= 0.0:
			reports.remove_at(i)
			_alert_slot = 0
		else:
			reports[i].refresh()


func _capture_risk() -> Vector2:
	var ops: FieldOperations = game.ops
	var risk: Vector2 = Vector2.INF
	var highest: float = -1.0
	for point: Vector2 in ops.forward.holds:
		var hold: Dictionary = ops.forward.holds[point]
		if hold.contested or hold.progress <= highest or not ops.forward._plant(point):
			continue
		var pixel: Vector2 = game.screen(point, 4)
		if _frame.has_point(pixel) and not game.minimap.has_point(pixel) and not bar.queue_rect.has_point(pixel):
			continue
		highest = hold.progress
		risk = point
	return risk


func _alert_count() -> int:
	return reports.size() + int(breach_visible()) + int(_capture_risk().is_finite())


func _cycle_alert() -> void:
	_alert_slot = (_alert_slot + 1) % maxi(1, _alert_count())
	queue_redraw()


func alert_height() -> float:
	return maxf(94 if handheld else 75, _wheel_side)


func _alert_layout(origin: Vector2, span: float, total: int) -> void:
	if _alert_slot >= total:
		_alert_slot = 0
	if total == 0:
		return
	breach_key.visible = breach_leads()
	damage_key.visible = not breach_key.visible
	next_alert.visible = total > 1
	var lead := breach_key if breach_key.visible else damage_key
	var side := maxf(62, _wheel_side)
	if handheld:
		span = 500
	lead.position = origin
	lead.size = Vector2(span - (side + 4 if next_alert.visible else 0.0), alert_height())
	if next_alert.visible:
		next_alert.position = Vector2(lead.get_rect().end.x + 4, origin.y)
		next_alert.size = Vector2(side, lead.size.y)
		if "accessibility_name" in next_alert:
			next_alert.set("accessibility_name", "Next threat. %d of %d." % [_alert_slot + 1, total])
	if game.marker.intersects(Rect2(origin, Vector2(span, lead.size.y))):
		game.marker = Rect2()


func _draw_alert_count(others: int) -> void:
	var box := next_alert.get_rect()
	var center := box.get_center()
	OrbitUI.plate(self, box, Color("21191a"), CREAM if next_alert.is_hovered() else GOLD)
	bar._text(center - Vector2(0, 3), box.size.x, "+%d" % others, CREAM, 26 if handheld else 21)
	bar._text(center + Vector2(0, 23 if handheld else 18), box.size.x, "NEXT ›", GOLD, 20 if handheld else 15)


func breach_leads() -> bool:
	return breach_visible() and (not FieldOperations.kharos() or _alert_slot == 0 or _alert_slot >= _alert_count())


func leading_risk() -> Vector2:
	if FieldOperations.kharos() and _alert_slot > int(breach_visible()) and not reports.is_empty():
		return Vector2.INF
	return _capture_risk()


func damage_index() -> int:
	return clampi(_alert_slot - int(breach_visible()) - int(_capture_risk().is_finite()), 0, maxi(0, reports.size() - 1))


func _hold_report() -> void:
	_pressed_risk = leading_risk()
	_pressed_report = reports[damage_index()] if FieldOperations.kharos() and not _pressed_risk.is_finite() and not reports.is_empty() else null


func _open_report() -> void:
	var held := _pressed_report
	var risk := _pressed_risk
	_pressed_report = null
	_pressed_risk = Vector2.INF
	if risk.is_finite() and risk != leading_risk():
		return
	if held and (leading_risk().is_finite() or reports.is_empty() or reports[damage_index()] != held):
		return
	locate_damage()


func locate_damage() -> void:
	var risk: Vector2 = leading_risk()
	if risk.is_finite():
		_alert_slot = 0
		_locate(risk)
		return
	if reports.is_empty():
		return
	var report: DamageReport = reports.pop_at(damage_index())
	_alert_slot = 0
	report.refresh()
	_locate(report.point)
	queue_redraw()


func site_saved() -> bool:
	return is_instance_valid(_site_ghost) and _site_ghost == game.ops.ghost and _site_view.is_finite()


func _save_site() -> void:
	if FieldOperations.kharos() and game.ops.build and not site_saved():
		_site_ghost = game.ops.ghost
		_site_view = game.focus
		_site_zoom = game.zoom
		_site_yaw = game.yaw


func return_to_site() -> void:
	if site_saved():
		game.zoom = _site_zoom
		game.yaw = _site_yaw
		_locate(_site_view)
		_site_view = Vector2.INF


func _locate(point: Vector2) -> void:
	_save_site()
	if expanded:
		toggle_chart()
	game._cancel_drag()
	game.follow = false
	game.edge_pan = Vector2.ZERO
	game.focus = point
	game._camera(0.0)


func _damage_card(risk: Vector2, report: DamageReport) -> void:
	if risk.is_finite():
		var taken: float = game.ops.forward.holds[risk].progress
		var left: float = (1.0 - taken) * ForwardBases.HOLD
		_incident(risk, "LOSING POST", "Send defenders  ·  %.1fs" % left, RED, 1.0 - taken, reports.size())
		return
	report.refresh()
	var tone: Color = RED if report.health <= 35 else ORANGE
	var state: String = "UNDER FIRE" if report.left > 6.0 else "RECENT HIT"
	if report.health == 0:
		state = "DESTROYED"
	elif report.health == 100:
		state = "REPAIRED"
		tone = MINT
	var status: String = report.label.to_upper() + ("  %d%%" % report.health if report.health else "")
	if report.transfer:
		state = report.label
		status = report.transfer.to_upper()
		tone = MINT if state == "CORE HELD" else ORANGE
	var hint := ""
	if FieldOperations.kharos() and not report.transfer:
		hint = game.ops.recovery_hint(report)
		if report.health == 0 and report.cargo > 0:
			status = "CRAWLER · %d ORE LOST" % report.cargo
	_incident(report.point, state, status, tone, report.left / 8.0, reports.size() - 1, hint, report.height)


func _incident(point: Vector2, state: String, status: String, tone: Color, fraction: float, others: int, hint := "", height := 0.0) -> void:
	var box: Rect2 = damage_key.get_rect()
	var p: Vector2 = box.position
	var hot: bool = damage_key.is_hovered()
	if others > 0 and not next_alert.visible:
		state += "   +%d" % others
	OrbitUI.plate(self, box, Color("201417fb"), CREAM if hot else tone)
	var wide := handheld and FieldOperations.kharos()
	var center: Vector2 = p + Vector2(32, box.size.y * 0.5 if wide else 33)
	var bearing: Vector2 = (size * 0.5).direction_to(game.screen(point, height))
	draw_arc(center, 18, 0, TAU, 40, Color(tone, 0.36), 2, true)
	draw_arc(center, 18, bearing.angle() - 0.55, bearing.angle() + 0.55, 16, tone, 3, true)
	_emblem(1, center, 25, CREAM)
	var narrow := next_alert.visible
	var x := 59 if narrow else 63
	var top := (27 if hint else 35) if wide else (21 if hint else 26)
	_label(p + Vector2(x, top), state, tone, 23 if wide else (16 if narrow else 17), FACE)
	_label(p + Vector2(x, top + (28 if wide else (20 if hint else 23))), status, CREAM, 19 if wide else (13 if hint else 12))
	if hint:
		var span := box.size.x - x - 5
		var px := 21 if wide else 14
		while px > 11 and FACE.get_string_size(hint.to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > span:
			px -= 1
		draw_string(FACE, p + Vector2(x, 81 if wide else 61), hint.to_upper(), HORIZONTAL_ALIGNMENT_LEFT, span, px, GOLD)
	var shortcut := "LOCATE" if (touch or wide) and FieldOperations.kharos() else "LOCATE [,]"
	var width := 86 if wide else (59 if shortcut == "LOCATE" else 87)
	var locate := Rect2(box.end.x - width - 5, p.y + top - (23 if wide else 16), width, 29 if wide else 20)
	draw_colored_polygon(OrbitUI.contour(locate, 5), CREAM if hot else tone)
	bar._text(locate.get_center() + Vector2(0, 6 if wide else 4), width - 4, shortcut, INK, 18 if wide else 12)
	draw_rect(Rect2(p.x + 14, box.end.y - 5, (box.size.x - 28) * fraction, 2), tone)
	if "accessibility_name" in damage_key:
		damage_key.set("accessibility_name", "Locate %s, %s" % [status, state] + (". " + hint if hint else ""))


func breach_visible() -> bool:
	var hazard: SeismicLeviathan = game.ops.hazard
	return hazard.warning > 0 and game.ops.vision.sees(hazard.center)


func locate_breach() -> void:
	if not breach_visible():
		return
	_save_site()
	if expanded:
		toggle_chart()
	game.follow = false
	game.edge_pan = Vector2.ZERO
	game.focus = game.ops.hazard.center
	game.zoom = clampf(game.zoom, 26.0, 40.0)


func _breach_status(ops: FieldOperations) -> String:
	var exposed: int = 0
	var cargo: float = 0.0
	var held: int = 0
	var manual: int = 0
	var leaving: int = 0
	for bot: UnitBase in ops.units:
		if not bot.faction.is_empty() or bot.hp <= 0 or not ops.hazard.danger(bot):
			continue
		exposed += 1
		cargo += bot.cargo
		if not bot.path.is_empty() and (bot.path[-1].distance_to(ops.hazard.center) > SeismicLeviathan.RANGE or ops.grid.basalt(ops.grid.cell_at(bot.path[-1]))):
			leaving += 1
		elif bot.holding and bot.path.is_empty():
			held += 1
		elif not ops.advisor.can_shelter(bot):
			manual += 1
	if exposed == 0:
		return "CREW CLEAR   /   STAY OUT"
	var status: String = "%d LEAVING" % leaving if leaving == exposed else "AEGIS RESPONDING"
	if held > 0:
		status = "%d ON HOLD" % held
	elif manual > 0:
		status = "%d NEED ORDERS" % manual if manual > 1 else "1 NEEDS ORDERS"
	return "%d ORE   /   %s" % [roundi(cargo), status]


func _breach_card(ops: FieldOperations) -> void:
	var box: Rect2 = breach_key.get_rect()
	var p: Vector2 = box.position
	var left: float = ops.hazard.warning
	var tone: Color = RED if left < 4.0 else ORANGE
	OrbitUI.plate(self, box, Color("1f1516fa"), CREAM if breach_key.is_hovered() else tone)
	var wide := handheld and FieldOperations.kharos()
	var dial: Vector2 = p + Vector2(32, box.size.y * 0.5 if wide else 37)
	draw_arc(dial, 19, 0, TAU, 48, Color(tone, 0.22), 3, true)
	draw_arc(dial, 19, -PI * 0.5, TAU * left / SeismicLeviathan.WARNING - PI * 0.5, 48, tone, 3, true)
	_mark(9, dial, 23, CREAM)
	var state := "BREACH  %.1f s" % (ceilf(left * 10.0) / 10.0)
	var status := _breach_status(ops)
	var shortcut := "LOCATE" if (touch or wide) and FieldOperations.kharos() else "LOCATE [.]"
	_label(p + Vector2(64, 38 if wide else 30), state, tone, 23 if wide else (16 if next_alert.visible else 18), FACE)
	_label(p + Vector2(box.size.x - (86 if wide else (59 if shortcut == "LOCATE" else 87)), 36 if wide else 28), shortcut, CREAM if breach_key.is_hovered() else GOLD, 19 if wide else 12)
	_label(p + Vector2(64, 70 if wide else 54), status, CREAM, 19 if wide else 12)
	if "accessibility_name" in breach_key:
		breach_key.set("accessibility_name", "Locate %s. %s." % [state, status])


func home() -> void:
	game.ops.cancel()
	game.follow = false
	game.focus = UnitBase.clamp_target(CombatUnitAI.HOME + Vector2(-6, 1))
	game.zoom = 39


func toggle(menu: String) -> void:
	if menu == "diplomacy":
		if game.ops.battle.rivals.is_empty():
			game._message("Solo survey. No other commanders.")
			return
		var calls: Dictionary = game.ops.allies.requests
		partner = calls.keys()[0] if not calls.is_empty() else game.ops.diplomacy.offer
		talks_page = ""
	if expanded:
		toggle_chart()
	var was: String = game.ops.menu
	if menu == "advisor":
		guidance = {}
		insight = ""
	game.ops.cancel()
	game.tape = ""
	page = 0
	if was != menu:
		game.ops.menu = menu
		AudioSynth.play("select")


func _close() -> void:
	game.ops.cancel()


func _command(index: int) -> void:
	var ops: FieldOperations = game.ops
	match index:
		2:
			if GameState.campaign:
				world.open()
			else:
				toggle("raid")
		3: home()
		4: ops.speed = 1.0 if ops.speed >= 4 else ops.speed * 2.0
		5: ops.paused = not ops.paused
		6: toggle("audio")


func arm(command: String) -> void:
	var ops: FieldOperations = game.ops
	if command == "CAPTURE" and _foes == 0:
		game._message("No enemy outposts in this expedition.")
		return
	if command == "PATROL" and ops.squad.armed == "PATROL":
		ops.squad.start_patrol(game)
		return
	if command == "RALLY":
		if not is_instance_valid(ops.structure) or ops.structure.code != "BotFoundry":
			game._message("Select a bot foundry first.")
			return
		ops.cancel()
		ops.squad.armed = "RALLY"
		game._message("Tap a rally point or tap the foundry to clear." if touch else "Pick a rally point, or click the foundry to clear.")
		_order_prompt = game.notice
		return
	if not game.selected:
		game._message("Select units on the field first.")
		return
	if command in ["ATTACK", "SCOUT", "PATROL", "CAPTURE"] and ops.squad.fighters().is_empty():
		game._message("Select a fighter to %s." % command.to_lower())
		return
	var current: String = ops.squad.armed
	ops.cancel()
	if command != current:
		ops.squad.armed = command
		match command:
			"PATROL": game._message("Tap 2–8 points, then tap Start." if touch else "Mark 2–8 points, then J or Enter to patrol.")
			"CAPTURE": game._message("Pick an outpost refinery. Clear its turret first.")
			"SCOUT": game._message("Scout a point. Return on contact or arrival.")
			"ATTACK": game._message("Tap a target or ground. Drag to face on attack-move." if touch else "Pick a target or ground to attack-move.")
			_: game._message("Tap to move. Drag from the destination to set facing." if touch else "Choose ground. Right-drag to set facing.")
		_order_prompt = game.notice


func cycle_formation() -> void:
	var squad: SquadOrders = game.ops.squad
	squad.formation = (squad.formation + 1) % SquadOrders.FORMATIONS.size()
	game._message(SquadOrders.FORMATIONS[squad.formation] + (" / Drag to face after Move or Attack." if touch else " on next order. Right-drag to face."))
	AudioSynth.play("select")


func _reticle(point: Vector2, tint: Color, radius: float) -> void:
	draw_arc(point, radius, 0, TAU, 32, INK, 4)
	draw_arc(point, radius, 0, TAU, 32, tint, 2)
	for axis: Vector2 in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
		draw_line(point + axis * radius * 0.65, point + axis * radius * 1.3, CREAM, 2)


func _prepare_field() -> void:
	var ops: FieldOperations = game.ops
	if not _order_prompt.is_empty() and ops.squad.armed.is_empty():
		if game.notice == _order_prompt:
			game.notice_seconds = 0.0
		_order_prompt = ""
	var top: float = maxf(60, strip_height)
	_frame = Rect2(0, top, size.x, size.y - top)
	_contacts.clear()
	_pixels.clear()
	_sites.clear()
	_hover_site = {}
	_hover_enemy = null
	_inspected = null
	_focused.clear()
	_hover_friend = false
	_can_attack = false
	for bot: UnitBase in ops.squad.members:
		if SquadOrders.fighter(bot):
			_can_attack = true
		if is_instance_valid(bot.focus_target) and bot.focus_target.enemy() and ops.spotted(bot.focus_target) and bot.focus_target not in _focused:
			_focused.append(bot.focus_target)
	var pointer: Vector2 = get_viewport().get_mouse_position()
	var hover: bool = not game.moved and not covers(pointer) and not game.minimap.has_point(pointer) and ops.build == ""
	var aim: bool = hover and _can_attack and ops.squad.armed in ["", "ATTACK"]
	var radius: float = clampf(2.2 * size.y / game.camera.size, 20, 74)
	var nearest: float = radius * radius
	var hover_range: float = nearest
	var visible_count: int = 0
	for bot: UnitBase in ops.units:
		if not ops.spotted(bot):
			continue
		_contacts.append(bot)
		var pixel: Vector2 = ops.bot_pixel(bot)
		_pixels.append(pixel)
		if bot.carrier != null or not _frame.has_point(pixel):
			continue
		visible_count += 1
		if not hover:
			continue
		var distance: float = pixel.distance_squared_to(pointer)
		if distance < hover_range:
			hover_range = distance
			_inspected = bot
		if not aim:
			continue
		if bot.enemy():
			if distance < nearest:
				nearest = distance
				_hover_enemy = bot
		elif distance < radius * radius:
			_hover_friend = true
	_crowded = visible_count >= 8
	for site: Dictionary in ops.industry.sites:
		if site.seen and ops.vision.sees(site.pos):
			_sites[site.pos] = site
	if hover and (not _sites.is_empty() or (aim and not ops.battle.revealed.is_empty())):
		_hover_ground = game.project(pointer)
		if not _sites.is_empty():
			_hover_site = ops.site_at(_hover_ground, pointer)
			if not _hover_site.is_empty() and Commanders.peaceful("", _hover_site.ip):
				_hover_site = {}


func _target_preview(pointer: Vector2) -> bool:
	var ops: FieldOperations = game.ops
	var ship: FreightConvoy = freight_at(pointer)
	if ship:
		var allowed: bool = ops.convoys.can_escort(ship)
		_reticle(game.screen(ship.pos, 1.3), MINT if allowed else (RED if ops.convoys.can_raid(ship) else MUTED), 28)
		return true
	if not _can_attack:
		return false
	if ops.squad.armed == "" and (game.marker.has_point(pointer) or _hover_friend):
		return false
	if _hover_enemy != null:
		var pixel: Vector2 = ops.bot_pixel(_hover_enemy)
		if _hover_enemy.air:
			if _hover_enemy not in _focused:
				_air_marker(_hover_enemy, _unit_color(_hover_enemy))
		else:
			_reticle(pixel, _unit_color(_hover_enemy), 23)
		if ops.squad.armed == "ATTACK":
			var offset: float = maxf(31, _bar_lift(_hover_enemy) + 10)
			_field_tag(pixel - Vector2(0, offset), "FOCUS FIRE", RED, 13)
		return true
	if not _hover_site.is_empty() and _sites.has(_hover_site.pos):
		_reticle(game.screen(_hover_site.pos, _hover_site.model.contact_height()), _side(_hover_site.ip), 29)
		return true
	for ip: String in ops.battle.revealed:
		if ip not in CombatUnitAI.BASES or Commanders.peaceful("", ip):
			continue
		var base: Vector2 = CombatUnitAI.BASES[ip]
		var base_pixel: Vector2 = game.screen(base, 3.8)
		if _hover_ground.distance_to(base) < 6.5 or base_pixel.distance_to(pointer) < 38:
			_reticle(base_pixel, _side(ip) if ops.vision.sees(base) else MUTED, 33)
			return true
	return false


func _line_visible(a: Vector2, b: Vector2) -> bool:
	return _frame.intersects(Rect2(a, b - a).abs().grow(8))


func _dashes(lines: PackedVector2Array, colors: PackedColorArray, a: Vector2, b: Vector2, tint: Color) -> void:
	var length: float = a.distance_to(b)
	var step: Vector2 = a.direction_to(b)
	var shift: int = (Time.get_ticks_msec() / 25) % 14 if OrbitUI.motion and not game.ops.paused else 0
	for d: int in range(shift - 14 if shift > 7 else shift, ceili(length), 14):
		lines.append(a + step * maxf(0, d))
		lines.append(a + step * minf(d + 7, length))
		colors.append(tint)


func _air_half(bot: UnitBase) -> Vector2:
	# Follow the projected rotor span as the pilot or the camera turns.
	var wing: Vector3 = bot.global_basis.x
	var view: Basis = game.camera.global_basis
	return size.y / game.camera.size * Vector2(maxf(2.35, 1.82 + 1.94 * absf(wing.dot(view.x))), 2.3 + 1.15 * absf(wing.dot(view.y)))


func _air_marker(bot: UnitBase, tint: Color) -> void:
	var center: Vector2 = game.ops.bot_pixel(bot)
	var pin: Vector2 = game.screen(bot.pos)
	var half: Vector2 = _air_half(bot)
	var bounds: Rect2 = Rect2(center - half, half * 2.0).expand(pin)
	if not _frame.intersects(bounds):
		return
	var arm: float = clampf(size.y / game.camera.size * 0.52, 6, 14)
	var corners: PackedVector2Array = []
	for side: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		var tip: Vector2 = center + side * half
		var x: Vector2 = Vector2(side.x * arm, 0)
		var y: Vector2 = Vector2(0, side.y * arm)
		corners.append_array(PackedVector2Array([tip - x, tip - x * 0.32, tip - x * 0.32, tip - y * 0.32, tip - y * 0.32, tip - y]))
	draw_multiline(corners, INK, 4, true)
	draw_multiline(corners, tint, 2, true)
	var down: Vector2 = Vector2.DOWN * 4
	var right: Vector2 = Vector2.RIGHT * 6
	var diamond: PackedVector2Array = [pin - down, pin + right, pin + down, pin - right, pin - down]
	var stem: Vector2 = center.lerp(pin, 0.51)
	draw_dashed_line(stem, pin - down, Color(INK, 0.65), 2.75, 4)
	draw_dashed_line(stem, pin - down, Color(tint, 0.92), 1.25, 4)
	draw_polyline(diamond, INK, 3.5, true)
	draw_polyline(diamond, tint, 1.5, true)


func _draw_orders() -> void:
	var lines: PackedVector2Array = []
	var colors: PackedColorArray = []
	var ops: FieldOperations = game.ops
	var squad: SquadOrders = ops.squad
	var marked: Array[UnitBase] = []
	for member: UnitBase in squad.members:
		if not ops.spotted(member) or member.hostile():
			continue
		var hostile_order: bool = member.state in ["FOCUS", "RAID", "ATTACK_MOVE", "SIEGE", "INTERCEPT"]
		var tint: Color = ORANGE if hostile_order else (SKY if member.state in ["SCOUT", "RETURN"] else MINT)
		if member.air:
			_air_marker(member, MINT)
		elif not _crowded or squad.members.size() == 1:
			_ring(member.pos, 2.7, MINT)
		if is_instance_valid(member.focus_target) and not ops.spotted(member.focus_target):
			continue
		if member.state == "SIEGE" and (member.siege.is_empty() or not ops.vision.sees(member.siege.pos)):
			continue
		if not member.path.is_empty():
			var prev: Vector2 = game.screen(member.pos)
			if member.air:
				prev = prev.move_toward(game.screen(member.path[0]), 6)
			for point: Vector2 in member.path:
				if not ops.vision.explored(point):
					break
				var next: Vector2 = game.screen(point)
				if _line_visible(prev, next):
					_dashes(lines, colors, prev, next, Color(tint, 0.85))
				prev = next
			if ops.vision.explored(member.path[-1]):
				_ring(member.path[-1], 0.85, tint)
		if member.state == "SIEGE" and not member.siege.is_empty() and not Commanders.peaceful("", member.siege.ip):
			var a: Vector2 = game.screen(member.pos, 1.6)
			var b: Vector2 = game.screen(member.siege.pos, member.siege.model.contact_height() if is_instance_valid(member.siege.get("model")) else 2.4)
			if _line_visible(a, b):
				_dashes(lines, colors, a, b, Color(RED, 0.7))
		if is_instance_valid(member.focus_target) and member.focus_target.enemy() and ops.spotted(member.focus_target):
			var target: UnitBase = member.focus_target
			if _crowded and target in marked:
				continue
			var a: Vector2 = game.screen(member.pos, 1.6)
			var b: Vector2 = ops.bot_pixel(target)
			if target.air:
				b = b.move_toward(a, _air_half(target).y)
			if _line_visible(a, b):
				_dashes(lines, colors, a, b, Color(RED, 0.7))
			if target not in marked:
				marked.append(target)
				if target.air:
					_air_marker(target, _unit_color(target))
				elif _crowded:
					_reticle(b, _unit_color(target), clampf(size.y / game.camera.size * 1.65, 12, 27))
				else:
					_ring(target.pos, 2.9, _unit_color(target))
	if not lines.is_empty():
		draw_multiline_colors(lines, colors, 1.7)
	var pointer: Vector2 = get_viewport().get_mouse_position()
	var on_field: bool = (not touch or game.drag_button != MOUSE_BUTTON_NONE) and not covers(pointer) and not game.minimap.has_point(pointer)
	if on_field and squad.armed in ["CAPTURE", "PATROL", "RALLY"]:
		if squad.armed == "CAPTURE":
			var valid: bool = not _hover_site.is_empty() and _hover_site.outpost and _hover_site.code == "SilicaRefinery"
			_reticle(game.screen(_hover_site.pos, _hover_site.model.contact_height()) if valid else pointer, MINT if valid else RED, 23)
		else:
			_reticle(pointer, SKY, 15)
		return
	if on_field and not game.moved and squad.armed in ["", "ATTACK"] and _target_preview(pointer):
		return
	if game.moved and not game.panning and not game.orienting() and game.drag_button == MOUSE_BUTTON_LEFT and not game.minimap.has_point(game.drag_start):
		var box: Rect2 = game.box()
		var matches: Array[UnitBase] = ops.in_box(box)
		for candidate: UnitBase in matches:
			if candidate not in squad.members and ops.spotted(candidate):
				if candidate.air:
					_air_marker(candidate, CREAM)
				else:
					_ring(candidate.pos, 2.6, CREAM)
		draw_rect(box, Color(MINT, 0.12))
		draw_rect(box, MINT, false, 1.5)
		var tag: Vector2 = (box.position - Vector2(0, 27)).clamp(Vector2(8, 92), size - Vector2(125, 160))
		draw_rect(Rect2(tag, Vector2(117, 25)), INK)
		_label(tag + Vector2(9, 17), "%02d IN RANGE" % matches.size(), MINT, 14)
	elif game.orienting() or (squad.armed in ["MOVE", "ATTACK", "SCOUT"] and on_field):
		var origin: Vector2 = game.project(game.drag_start if game.orienting() else pointer)
		var direct: Vector2 = game.project(game.drag_end) - origin if game.orienting() else Vector2.ZERO
		var forward: Vector2 = squad.facing(origin, direct)
		var attack: bool = squad.armed == "ATTACK"
		var scouting: bool = squad.armed == "SCOUT"
		var force: Array[UnitBase] = squad.fighters() if attack or scouting else squad.members
		var tint: Color = RED if attack else (SKY if scouting else MINT)
		var preview: PackedVector2Array = squad.offsets(force.size(), forward)
		var surveyed: bool = true
		for i: int in range(preview.size()):
			preview[i] = UnitBase.clamp_target(preview[i] + origin)
			if not ops.vision.sees(preview[i]):
				surveyed = false
		if surveyed:
			preview = squad.destinations(game, origin, forward, force)
		var anchor: Vector2 = game.drag_start if game.orienting() else pointer
		var verb: String = "ATTACK MOVE" if attack else ("SCOUT" if scouting else "MOVE")
		_field_tag(anchor - Vector2(0, 29), "%s   /   %02d" % [verb, force.size()], tint, 13)
		if scouting:
			_reticle(anchor, SKY, 19)
		for point: Vector2 in preview:
			if point.is_finite():
				_ring(point, 1.7, tint)
				_chevron(point, forward, tint)
		if game.orienting():
			if touch:
				draw_line(game.drag_start, game.drag_end, INK, 5, true)
			draw_line(game.drag_start, game.drag_end, tint, 2)
			_chevron(game.project(game.drag_end), forward, tint)
	if squad.flash > 0:
		for point: Vector2 in squad.orders:
			if not ops.vision.sees(point):
				continue
			_ring(point, 0.7 + 2.7 * squad.flash, Color(RED if squad.attacking else MINT, squad.flash))


func _chevron(point: Vector2, forward: Vector2, tint: Color) -> void:
	var p: Vector2 = game.screen(point)
	if not _frame.grow(14).has_point(p):
		return
	var heading: Vector2 = p.direction_to(game.screen(point + forward))
	var tip: Vector2 = p + heading * 8
	var wings: PackedVector2Array = [tip - heading.rotated(-0.65) * 13, tip, tip - heading.rotated(0.65) * 13]
	if touch:
		draw_polyline(wings, INK, 6, true)
	draw_polyline(wings, tint, 3)


func _focus_selection() -> void:
	if is_instance_valid(game.ops.structure):
		game.focus = game.ops.structure.world_pos
		game.follow = false
	else:
		if not game.selected:
			game.ops.select_unit(game.rover)
		game.follow = true


func _primary() -> void:
	var ops: FieldOperations = game.ops
	if ops.squad.armed == "PATROL":
		ops.squad.start_patrol(game)
		return
	if is_instance_valid(ops.structure) and ops.structure.code == "SilicaRefinery":
		var best: UnitBase
		var distance: float = INF
		for bot: UnitBase in ops.units:
			if bot.code == "CrawlerHarvester" and bot.faction.is_empty() and SquadOrders.available(bot):
				var d: float = bot.pos.distance_squared_to(ops.structure.world_pos)
				if d < distance:
					distance = d
					best = bot
		if best:
			ops.select_unit(best)
			game.follow = true
		else:
			game._message("Train a crawler at the foundry.")
	elif is_instance_valid(ops.unit) and ops.unit != game.rover:
		var bot: UnitBase = ops.unit
		if not bot.visible or bot.hostile() or bot.carrier != null:
			return
		if bot.code == "CrawlerHarvester":
			bot.holding = false
			if bot.cargo > 0:
				if not ops.return_to_base(bot):
					game._message("Build a refinery first.")
			elif not ops.seek(bot):
				game._message("No reachable deposits.")
		elif bot.air:
			bot.holding = false
			bot.stop()
		else:
			toggle("raid")
	else:
		game.action()


func _choose(index: int) -> void:
	var ops: FieldOperations = game.ops
	if ops.menu == "advisor" and index < AIDES.size() and index < guides.size():
		var entry: Dictionary = guides[index]
		if entry.point.is_finite():
			insight = AIDES[index]
			guidance = entry
			guide_until = Time.get_ticks_msec() + 14000
			game.follow = false
			game.focus = entry.point
			if compact:
				ops.cancel()
		else:
			game._message(entry.text)
		return
	if index >= entries.size():
		return
	var item: Variant = entries[index]
	if item is String and item == "next":
		page += 1
		return
	match ops.menu:
		"diplomacy": _contact(item)
		"audio": AudioSynth.adjust(item)
		"build": ops.blueprint(item)
		"train": ops.train(item)
		"units":
			if is_instance_valid(item):
				if item is UnitBase:
					ops.select_group([item], Input.is_key_pressed(KEY_SHIFT), true)
				else:
					ops.select_building(item)
				_focus_selection()
		"raid":
			match item:
				"trace":
					if not game.parser.job.is_empty():
						game._message("Complete the current transfer first.")
						return
					ops.game.parser.submit("trace_log")
					game._message(NetworkSim.trace())
				"aegis": ops.battle.consult()
				"terminal": game.terminal_view()
				_:
					if item in CombatUnitAI.BASES and not Commanders.peaceful("", item):
						ops.battle.raid(item)


func _contact(action: String) -> void:
	var ops: FieldOperations = game.ops
	var allies: AlliedOps = ops.allies
	var talks: Diplomacy = ops.diplomacy
	var fleet: ConvoyFleet = ops.convoys
	match action:
		"back":
			if talks_page.is_empty():
				partner = ""
			talks_page = "trade" if talks_page in TRADE else ""
		"history", "joint", "trade", "buy", "sell", "import", "export", "demand", "counter", "confirm", "contract":
			talks_page = action
		"convoys", "routes":
			partner = ""
			talks_page = action
			page = 0
		"route", "supply":
			if not talks.negotiate(partner, action, 120):
				talks_page = ""
		"cancel_route":
			fleet.cancel_route(partner)
			talks_page = "trade"
		"track", "escort", "intercept":
			var ship: FreightConvoy = fleet.find_ship(fleet.selected)
			if not is_instance_valid(ship) or not ship.visible:
				talks_page = "convoys"
			elif action == "track":
				fleet.track(ship)
			elif (fleet.can_escort(ship) if action == "escort" else fleet.can_raid(ship)) and fleet.order(ship):
				ops.cancel()
		"breach":
			talks.breach(partner)
			talks_page = ""
		"truce", "intel", "swap":
			talks.negotiate(partner, action)
			talks_page = ""
		"form": talks.propose(partner)
		"break": talks.leave(partner)
		"accept", "reject": talks.answer(partner, action == "accept")
		"locate":
			game.follow = false
			game.focus = allies.requests.get(partner, CombatUnitAI.BASES[partner])
			ops.cancel()
		"reinforce":
			if allies.reinforce(partner):
				ops.cancel()
		"send", "decline":
			if allies.respond(partner, action == "send") and action == "send":
				ops.cancel()
		_:
			if action.begins_with("ship/"):
				inspect_freight(fleet.find_ship(int(action.get_slice("/", 1))))
			elif talks_page == "routes":
				partner = action
				talks_page = "contract"
			elif action.is_valid_int():
				if talks_page != "counter" or talks.offer == partner:
					talks.negotiate(partner, _price_kind(talks), int(action))
				talks_page = ""
			elif talks_page != "joint":
				partner = action
			elif allies.strike(partner, action):
				ops.cancel()


func inspect_freight(ship: FreightConvoy) -> void:
	if not is_instance_valid(ship) or not ship.visible:
		return
	if game.ops.menu != "diplomacy":
		toggle("diplomacy")
	partner = ""
	game.ops.convoys.selected = ship.serial
	talks_page = "shipment"


func _option(action: String, title: String, note: String, tint: Color = CREAM, enabled: bool = true, icon: String = "") -> void:
	var row: FieldKey = rows[entries.size()]
	entries.append(action)
	row.text = title if not icon.is_empty() else "   " + title
	row.icon = icons.get(icon)
	row.ink = tint
	row.primary = false
	row.disabled = not enabled
	row.tooltip_text = ""
	details[row] = note


func _price_kind(talks: Diplomacy) -> String:
	if talks_page != "counter":
		return talks_page
	# Incoming offers describe the bot's side of the trade.
	return Diplomacy.REVERSE[talks.kind]


func _cargo_status(talks: Diplomacy, kind: String) -> String:
	if talks.delay(partner) > 0 and talks.offer != partner:
		return "WAIT %ds" % talks.delay(partner)
	var buying: bool = kind == "import"
	if not talks.refinery("" if buying else partner):
		return "NEED REFINERY" if buying else "NO BUYER REFINERY"
	var stock: int = talks.stock(partner if buying else "")
	if stock < Diplomacy.CARGO:
		return ("THEIR" if buying else "YOUR") + " CARGO %d/%d" % [stock, Diplomacy.CARGO]
	return "NEED CREDITS" if buying else "BUYER SHORT ON CR"


func _price_menu(talks: Diplomacy) -> String:
	var kind: String = _price_kind(talks)
	var counter: bool = talks_page == "counter"
	var pay: bool = kind in ["buy", "import"] or (counter and kind == "demand")
	var amount_label: String = "YOU PAY" if pay else "YOU RECEIVE"
	for amount: int in Diplomacy.prices(kind):
		var current: bool = counter and amount == talks.price
		var enabled: bool = not current and talks.available(partner, kind, amount)
		var action: String = "COUNTEROFFER" if counter else ("MAKE DEMAND" if kind == "demand" else "SEND OFFER")
		if not enabled:
			action = "CURRENT OFFER" if current else "UNAVAILABLE"
		_option(str(amount), "%s  %d CR" % [amount_label, amount], action, GOLD if pay else MINT, enabled)
	if counter:
		return talks.pitch
	if kind == "demand":
		return "Their payment buys a %ds ceasefire." % Diplomacy.DURATIONS.demand
	if kind in ["import", "export"]:
		if not talks.available(partner, kind, 100):
			return _cargo_status(talks, kind)
		if pay:
			var value: int = Diplomacy.CARGO * GameState.planets.ore_value
			return "Convoy of %d silica. Refines to %d CR." % [Diplomacy.CARGO, value]
		return "Ship %d silica. Paid on delivery." % Diplomacy.CARGO
	if kind == "buy":
		return "Unlock on delivery / " + talks.license_name(partner)
	return "Ship a copy. Keep " + talks.license_name("")


func _trade_menu(talks: Diplomacy) -> String:
	var fleet: ConvoyFleet = game.ops.convoys
	var active: bool = not fleet.route(partner).is_empty()
	_option("contract", "TRADE ROUTE", "MANAGE  >" if active else "EVERY 90s  >", GOLD, true, "SilicaRefinery")
	_option("convoys", "CONVOYS", "TRACK  >", SKY, true, "VanguardRover")
	for kind: String in ["import", "export"]:
		var ready: bool = talks.available(partner, kind, 100)
		var note: String = "SET PRICE  >" if ready else _cargo_status(talks, kind)
		var buying: bool = kind == "import"
		_option(kind, ("BUY" if buying else "SELL") + " %d SILICA" % Diplomacy.CARGO, note, MINT if buying else GOLD, ready, "CrawlerHarvester")
	var owned: bool = talks.has_license("", partner)
	var sold: bool = talks.has_license(partner, "")
	var buy: bool = talks.available(partner, "buy", 100)
	var sell: bool = talks.available(partner, "sell", 100)
	var bidding: String = "SET PRICE  >" if buy else ("IN TRANSIT" if fleet.inbound("", partner) else "UNAVAILABLE")
	var asking: String = "SET PRICE  >" if sell else ("IN TRANSIT" if fleet.inbound(partner, "") else "UNAVAILABLE")
	_option("buy", "BUY LICENSE", "OWNED" if owned else bidding, MINT, buy, "BotFoundry")
	_option("sell", "SELL LICENSE", "THEY OWN IT" if sold else asking, GOLD, sell, "BotFoundry")
	_option("swap", "OFFER TECH SWAP", "NO CREDITS", SKY, talks.available(partner, "swap"))
	if talks.delay(partner) > 0:
		return "New offers reopen in %ds." % talks.delay(partner)
	return "YOURS  %s    THEIRS  %s" % [talks.license_name(""), talks.license_name(partner)]


func _incoming(talks: Diplomacy) -> void:
	var accept: String = {"alliance": "ACCEPT ALLIANCE", "truce": "ACCEPT CEASEFIRE", "intel": "SHARE LIVE INTEL",
		"route": "SUPPLY 40 / 90s", "supply": "BUY 40 / 90s",
		"import": "SELL %d SILICA" % Diplomacy.CARGO, "export": "BUY %d SILICA" % Diplomacy.CARGO,
		"buy": "SELL LICENSE", "sell": "BUY LICENSE", "swap": "SWAP TECHNOLOGY", "demand": "PAY TRIBUTE"}[talks.kind]
	if talks.price > 0:
		accept += "  /  %d CR" % talks.price
	var ready: bool = talks.can_accept()
	var status: String = "%ds LEFT" % talks.expires if ready else "UNAVAILABLE"
	if not ready and talks.kind in ["import", "export"]:
		status = _cargo_status(talks, Diplomacy.REVERSE[talks.kind])
	_option("accept", accept, status, MINT, ready)
	if talks.price > 0 and talks.kind not in ["route", "supply"] and (talks.kind != "demand" or talks.price > 100):
		_option("counter", "COUNTEROFFER", "SET PRICE  >", GOLD)
	_option("reject", "REJECT OFFER", "DECLINE", RED)


func _route_menu(talks: Diplomacy) -> String:
	var fleet: ConvoyFleet = game.ops.convoys
	var contract: Dictionary = fleet.route(partner)
	if not contract.is_empty():
		var direction: String = "SHIP" if contract.seller == "" else "BUY"
		_option("convoys", "CONVOYS", "TRACK  >", SKY)
		_option("cancel_route", "STOP ROUTE", "TRUST -6", RED)
		return "%s 40 / 120 CR / 90s    %s" % [direction, fleet.status(partner)]
	var ready: bool = talks.available(partner, "route", 120)
	var sending: bool = talks.available(partner, "supply", 120)
	_option("route", "BUY 40 SILICA", "120 CR / 90s", MINT, ready, "CrawlerHarvester")
	_option("supply", "SHIP 40 SILICA", "120 CR / 90s", GOLD, sending, "CrawlerHarvester")
	if talks.delay(partner) > 0:
		return "Talks reopen in %ds." % talks.delay(partner)
	return "Recurring runs. Buyer pays at dispatch."


func _routes() -> void:
	var fleet: ConvoyFleet = game.ops.convoys
	for ip: String in game.ops.battle.rivals:
		var contract: Dictionary = fleet.route(ip)
		var name_tag: String = Commanders.name_of(ip).to_upper()
		if contract.is_empty():
			_option(ip, name_tag, "PROPOSE  >", _side(ip))
		else:
			_option(ip, name_tag + ("  /  SHIP" if contract.seller == "" else "  /  BUY"), fleet.status(ip), _side(ip))
	_option("convoys", "<  BACK", "CONVOYS", MUTED)


func _shipping_menu() -> String:
	var fleet: ConvoyFleet = game.ops.convoys
	var visible_ships: Array[FreightConvoy] = []
	for ship: FreightConvoy in fleet.ships:
		if ship.visible:
			visible_ships.append(ship)
	_option("routes", "TRADE ROUTES", "%d ACTIVE  >" % fleet.partners(""), SKY, true, "SilicaRefinery")
	var per_page: int = rows.size() - 3
	if page * per_page >= visible_ships.size():
		page = 0
	for i: int in range(page * per_page, mini((page + 1) * per_page, visible_ships.size())):
		var ship: FreightConvoy = visible_ships[i]
		var label: String = "%s  >  %s" % [Commanders.name_of(ship.sender), Commanders.name_of(ship.receiver)]
		var goods: String = "SILICA" if ship.cargo == "silica" else "TECH"
		_option("ship/%d" % ship.serial, label.to_upper(), "%s   %d HP  >" % [goods, ceili(ship.hp)], _side(ship.sender))
	if visible_ships.size() > per_page:
		_option("next", "NEXT PAGE", "%d / %d" % [page + 1, ceili(float(visible_ships.size()) / per_page)], MINT)
	_option("back", "<  BACK", "COMMANDERS", MUTED)
	return "Choose a convoy to track, escort or raid." if not visible_ships.is_empty() else "No convoys in sight. Open a trade route."


func _shipment_menu(ship: FreightConvoy, count: int) -> String:
	var fleet: ConvoyFleet = game.ops.convoys
	var cargo: String = "40 SILICA" if ship.cargo == "silica" else game.ops.diplomacy.license_name(ship.sender).to_upper()
	var hint: String = "%s / %d CR / %d HP" % [cargo, ship.price, ceili(ship.hp)]
	if ship.sender == "" or ship.receiver == "":
		hint += " / Guards %d" % fleet.escorts(ship)
	_option("track", "LOCATE CONVOY", "SHOW ON MAP", SKY)
	var strength: String = "%d SELECTED" % count if count else "SELECT UNITS"
	if fleet.can_escort(ship):
		_option("escort", "ESCORT", strength, MINT, count > 0, "VanguardRover")
	elif fleet.can_raid(ship):
		_option("intercept", "INTERCEPT", strength if count == 0 else "RISK TRUST", RED, count > 0, "VanguardRover")
	else:
		_option("intercept", "INTERCEPT", "PROTECTED", MUTED, false)
	_option("convoys", "<  BACK", "CONVOYS", MUTED)
	return hint


func _diplomacy_menu() -> void:
	var ops: FieldOperations = game.ops
	var allies: AlliedOps = ops.allies
	var talks: Diplomacy = ops.diplomacy
	var title: String = "DIPLOMACY"
	var hint: String = "Choose a commander. Trust ranges 0–100."
	var tint: Color = SKY
	var count: int = ops.squad.fighters().size()
	var inset: float = 68
	var ties: PackedStringArray = []
	if talks_page == "shipment":
		var ship: FreightConvoy = ops.convoys.find_ship(ops.convoys.selected)
		if is_instance_valid(ship) and ship.visible:
			title = "%s   >   %s" % [Commanders.name_of(ship.sender).to_upper(), Commanders.name_of(ship.receiver).to_upper()]
			hint = _shipment_menu(ship, count)
			tint = _side(ship.sender)
		else:
			title = "CONVOY"
			hint = "Shipment finished or out of sight."
			_option("convoys", "<  BACK", "CONVOYS", MUTED)
	elif talks_page == "convoys":
		title = "CONVOYS"
		hint = _shipping_menu()
	elif talks_page == "routes":
		title = "TRADE ROUTES"
		hint = "Choose a partner. Each run ships 40 silica."
		_routes()
	elif talks_page == "history":
		title = "DIPLOMATIC LOG"
		hint = "Last five decisions, newest first."
		inset += 54 * talks.history.size()
		_option("back", "<  BACK", "COMMANDERS", MUTED)
	elif partner.is_empty():
		for ip: String in ops.battle.rivals:
			var relation: String = "SOS" if ip in allies.requests else _stance(ip)
			if talks.offer == ip:
				relation = "DEMAND" if talks.kind == "demand" else "OFFER"
			elif talks.sharing(ip):
				relation = "INTEL"
			_option(ip, "%d    %s   /   %s" % [Commanders.index(ip), Commanders.name_of(ip).to_upper(), Commanders.strategy(ip)], "TRUST %3d   %s >" % [talks.trust(ip), relation], _side(ip))
		_option("convoys", "CONVOYS", "TRADE ROUTES  >", GOLD)
		_option("history", "DIPLOMATIC LOG", "RECENT  >", SKY, not talks.history.is_empty())
	else:
		var name_tag: String = Commanders.name_of(partner).to_upper()
		var help: bool = partner in allies.requests
		var allied: bool = Commanders.allied("", partner)
		var incoming: bool = talks.offer == partner
		var remaining: int = talks.seconds(partner)
		var delay: int = talks.delay(partner)
		tint = _side(partner)
		title = name_tag + "    /    " + _stance(partner)
		if (talks_page == "joint" and not allied) or (talks_page == "confirm" and remaining == 0):
			talks_page = ""
		if (talks_page == "counter" and (not incoming or talks.price == 0 or talks.kind in ["route", "supply"])) or (incoming and (talks_page in Diplomacy.PRICED or talks_page in ["trade", "contract"])):
			talks_page = ""
		if talks_page != "joint":
			inset += 27
			for side: String in _sides:
				if side != partner and Commanders.allied(partner, side):
					ties.append(Commanders.name_of(side))
		if talks_page == "joint":
			title = "JOINT RAID   /   " + name_tag
			hint = "Choose a shared target for %d fighters." % count
			for ip: String in ops.battle.rivals:
				if Commanders.peaceful(partner, ip) or Commanders.peaceful("", ip):
					continue
				var seen: bool = ip in ops.battle.revealed
				var sealed: int = ceili(ops.battle.rivals[ip].cooldown)
				var detail: String = "SCOUT FIRST" if not seen else ("SEALED %ds" % sealed if sealed else "LAUNCH  >")
				_option(ip, Commanders.name_of(ip).to_upper(), detail, _side(ip), seen and sealed == 0 and count > 0)
			if entries.is_empty():
				hint = "No common enemies."
			elif count == 0:
				hint = "Select a squad first."
		elif talks_page == "confirm":
			hint = "Trust -35. Alliance talks stop for 180s."
			_option("breach", "BREAK CEASEFIRE", "CONFIRM", RED)
		elif talks_page == "trade":
			title = name_tag + "  /  TRADE"
			hint = _trade_menu(talks)
		elif talks_page == "contract":
			title = name_tag + "  /  ROUTE"
			hint = _route_menu(talks)
		elif talks_page in Diplomacy.PRICED or talks_page == "counter":
			title = name_tag + "  /  " + talks_page.to_upper()
			hint = _price_menu(talks)
		else:
			hint = allies.status(partner) if allied else talks.stance(partner)
			if help:
				hint = "SOS / " + name_tag + " needs reinforcements"
			elif remaining > 0:
				hint = "Hold the ceasefire to earn +12 trust."
			if incoming:
				hint = talks.pitch
				_incoming(talks)
			else:
				if not allied:
					var wait: int = talks.cooldown(partner)
					_option("form", "PROPOSE ALLIANCE", "%ds" % wait if wait else "OFFER", MINT, wait == 0, "CommandCore")
					if remaining == 0:
						_option("truce", "OFFER CEASEFIRE", "%ds" % Diplomacy.DURATIONS.truce, SKY, talks.available(partner, "truce"), "PulseTurret")
						_option("intel", "SHARE LIVE INTEL", "%ds + TRUCE" % Diplomacy.DURATIONS.intel, SKY, talks.available(partner, "intel"), "RadarArray")
				_option("trade", "TRADE", "VIEW  /  %ds" % delay if delay else "ROUTES + TECH  >", GOLD, true, "BotFoundry")
				if not allied and remaining == 0:
					_option("demand", "DEMAND CREDITS", "%ds TRUCE  >" % Diplomacy.DURATIONS.demand, ORANGE, talks.available(partner, "demand", 100), "SilicaRefinery")
			if allied:
				_option("send", "SEND SUPPORT", "%d SELECTED" % count if count else "SELECT UNITS", GOLD if help else CREAM, count > 0, "VanguardRover")
				_option("reinforce", "REQUEST GUARDS", "YOUR BASE", CREAM, true, "PulseTurret")
				_option("joint", "JOINT RAID", "TARGETS  >", CREAM, true, "SpectreSaboteur")
				_option("locate", "SHOW DISTRESS CALL" if help else "SHOW ALLIED BASE", "LOCATE", SKY)
				_option("break", "BREAK ALLIANCE", "END PACT", RED)
				if help:
					_option("decline", "DECLINE REQUEST", "PASS")
			else:
				if partner in ops.battle.revealed:
					_option("locate", "SHOW KNOWN BASE", "LOCATE", SKY)
				if remaining > 0:
					_option("confirm", "BREAK CEASEFIRE", "LOSE TRUST  >", RED)
		var back: String = "TRADE" if talks_page in TRADE else name_tag
		if talks_page == "contract":
			_option("routes", "<  BACK", "TRADE ROUTES", MUTED)
		else:
			_option("back", "<  BACK", "COMMANDERS" if talks_page.is_empty() else back, MUTED)
	var y: float = 97 if compact else 75
	var h: float = minf(54.0, (deck.position.y - y - inset - 18) / entries.size())
	tray = Rect2(size.x - 404, y, 388, inset + 10 + h * entries.size())
	_plate(tray)
	var start: Vector2 = tray.position
	close.position = start + Vector2(342, 10)
	close.size = Vector2(34, 30)
	_label(start + Vector2(16, 29), title, tint, 20, FACE)
	if not partner.is_empty() and talks_page != "joint":
		var trust: int = talks.trust(partner)
		var color: Color = MINT if trust >= 60 else (RED if trust < 36 else GOLD)
		_label(start + Vector2(231, 25), "TRUST  %3d" % trust, color, 13)
		draw_rect(Rect2(start + Vector2(231, 31), Vector2(96, 3)), Color("39454e"))
		draw_rect(Rect2(start + Vector2(231, 31), Vector2(0.96 * trust, 3)), color)
		var line: String = "ALLIES  " + (", ".join(ties) if not ties.is_empty() else "None")
		if talks.seconds(partner) > 0:
			if line.length() > 31:
				line = line.left(30) + "…"
			var agreement: String = "INTEL" if talks.sharing(partner) else "TRUCE"
			_label(start + Vector2(286, 78), "%s %3ds" % [agreement, talks.seconds(partner)], GOLD, 13)
		_label(start + Vector2(16, 78), line, SKY, 12)
	elif talks_page == "history":
		for i: int in talks.history.size():
			var at: Vector2 = start + Vector2(16, 67 + i * 54)
			draw_rect(Rect2(at, Vector2(356, 1)), Color("39454e"))
			_label(at + Vector2(0, 20), talks.history[i][0], CREAM, 15, FACE)
			_label(at + Vector2(0, 40), talks.history[i][1], MUTED, 13)
	if compact and talks_page.is_empty() and game.notice_seconds > 0.0 and not partner.is_empty() and partner != talks.offer:
		hint = game.notice.get_slice(" / ", 1) if " / " in game.notice else game.notice
	_label(start + Vector2(16, 53), hint.left(44), MUTED, 13)
	for i: int in rows.size():
		var row: FieldKey = rows[i]
		row.visible = i < entries.size()
		if row.visible:
			row.position = start + Vector2(15, inset + h * i)
			row.size = Vector2(362, h - 4)
			draw_rect(Rect2(row.position - Vector2(4, 0), Vector2(4, h - 4)), row.ink)



func _toggle_autoplay() -> void:
	var ai: FieldAdvisor = game.ops.advisor
	if not ai.autoplay:
		game.ops.paused = false
	ai.set_autoplay(not ai.autoplay)


func _button(title: String, action: Callable, primary: bool = false) -> FieldKey:
	var button: FieldKey = FieldKey.new()
	button.text = title
	button.mouse_default_cursor_shape = CURSOR_POINTING_HAND
	button.focus_mode = Control.FOCUS_NONE
	button.primary = primary
	buttons.append(button)
	button.pressed.connect(action)
	add_child(button)
	return button


func _mark(index: int, center_at: Vector2, width: float, tint: Color) -> void:
	var extent: Vector2 = Vector2.ONE * width
	draw_texture_rect_region(MARKS, Rect2(center_at - extent * 0.5, extent), Rect2(index * 72, 0, 72, 72), tint)


func _emblem(index: int, point: Vector2, width: float, tint: Color) -> void:
	var extent: Vector2 = Vector2.ONE * width
	draw_texture_rect_region(COMMAND_MARKS, Rect2((point - extent * 0.5).round(), extent), Rect2(index * 64, 0, 64, 64), tint)


func _instrument(button: FieldKey) -> void:
	var id: int = button.symbol
	var box: Rect2 = button.get_rect()
	var hot: bool = not touch and button.is_hovered()
	var active: bool = button.primary or (id == 15 and game.ops.menu == "audio")
	var tint: Color = GOLD if hot or active else CREAM
	var point: Vector2 = box.get_center()
	if active or hot:
		draw_rect(box, Color(GOLD, 0.12))
		draw_rect(Rect2(box.position, Vector2(box.size.x, 3)), ORANGE)
	if id == 12:
		if handheld:
			draw_texture_rect(LOGO, Rect2(point - Vector2(27, 27), Vector2(54, 54)), false)
			return
		draw_texture_rect(LOGO, Rect2(box.position + Vector2(4, 3), Vector2(34, 34)), false)
		if not compact:
			_label(box.position + Vector2(43, 27), "DUSTCLAIM", tint, 19, FACE)
		return
	if id in [13, 14, 15]:
		if id == 13:
			if game.wheel_focused and not game.ops.paused:
				bar._text(point - Vector2(0, 4), box.size.x, "%d×" % game.ops.speed, CREAM, 20 if handheld else 14)
				bar._text(point + Vector2(0, 19 if handheld else 13), box.size.x, "0.20×", MINT, 24 if handheld else 14)
			else:
				bar._text(point + Vector2(0, 9 if handheld else 5), box.size.x, "%d×" % game.ops.speed, MINT, 29 if handheld else (19 if compact else 15))
		else:
			var symbol: int = (16 if game.ops.paused else 14) if id == 14 else (17 if AudioSynth.muted else 15)
			var side: int = 54 if handheld else (35 if compact else 28)
			_emblem(24, point, side + (3 if hot else 0), Color.WHITE)
			_emblem(symbol, point, roundf(side * 0.64), CREAM if hot else GOLD)
		return
	var stacked: bool = compact or handheld
	var label: String = button.text
	match id:
		11: label = "WORLD" if GameState.campaign else "RAIDS"
		19: label = "AEGIS %d" % game.ops.advisor.tier
		20: label = "NEW" if stacked else "NEW GAME"
		21:
			if label.begins_with("DIPLOMACY"):
				label = "PACTS" if stacked else "DIPLOMACY"
		22: label = "SHELL"
		23:
			if label == "OPS 6":
				label = "OPS"
	var glyph: int = 18 if id == 11 and not GameState.campaign else id
	var color: Color = RED if active or label.begins_with("SOS") else GOLD
	if id == 19:
		color = ORANGE if game.ops.advisor.paused else MINT
	var diameter: float = 39 if handheld else (23 if compact else 26)
	var mark: Vector2 = point
	var span: float = box.size.x - 4
	if stacked:
		mark.y -= 12 if handheld else 8
		point.y += 24 if handheld else 12
	else:
		mark.x = box.position.x + 15
		point.x += 14
		span -= 28
	if FieldOperations.kharos():
		_emblem(glyph, mark, roundf(diameter * 0.84) + (2 if hot else 0), Color.WHITE if hot else color)
		bar._text(point + Vector2(0, 5), span, label, tint, 19 if handheld else (14 if compact else 13))
	else:
		_emblem(24, mark, diameter + (2 if hot else 0), Color.WHITE)
		_emblem(glyph, mark, roundf(diameter * 0.65), Color.WHITE if hot else color)
		bar._text(point + Vector2(0, 5), span, label, tint, 18 if handheld else (11 if compact else 13))


func _nav_layout() -> void:
	var links: Array[FieldKey] = [assistant_key, diplomacy, tabs[0], new_game, terminal, signals_key]
	var widths: Array[int] = [89, 113, 86, 100, 83, 82]
	var left: float = 82 if handheld else (49 if compact else 154)
	var step: float = clampf((size.x - 720) / 6, 90, 120) if handheld else (size.x - left - 6) / 6
	var height: float = strip_height if handheld else (46 if compact else 41)
	var y: float = 0 if handheld or compact else 5
	tabs[1].position = Vector2(3, y)
	tabs[1].size = Vector2(left - 4, height)
	for i: int in links.size():
		if not compact and i == 4:
			left = size.x - (step * 2 if handheld else 174)
		var extent: float = step if compact or handheld else widths[i]
		links[i].position = Vector2(left, y)
		links[i].size = Vector2(extent - 1, height)
		left += extent
	var cell: float = 86 if handheld else (52 if compact else 40)
	var edge: float = step * 2 if handheld else (3 if compact else 188)
	for i: int in 3:
		tabs[i + 2].position = Vector2(size.x - edge - cell * (3 - i), 46 if compact else (0 if handheld else 7))
		tabs[i + 2].size = Vector2(cell, height if handheld or compact else 35)


func _auto_switch(button: FieldKey) -> void:
	var box: Rect2 = button.get_rect()
	var on: bool = button.primary and not button.disabled
	var ink: Color = ORANGE if on else MUTED
	var at: Vector2 = box.get_center()
	if button.is_hovered() and not button.disabled:
		draw_rect(box, Color(ink, 0.13))
	var left: Vector2 = at - Vector2(49, 0)
	if button.disabled:
		OrbitUI.glyph(self, 6, left, 19, MUTED)
	else:
		var right: Vector2 = left + Vector2(21, 0)
		for p: Vector2 in [left, right]:
			draw_circle(p, 11, ink, true, -1.0, true)
		draw_line(left, right, ink, 22.0)
		draw_circle(right if on else left, 8, OrbitUI.NIGHT, true, -1, true)
	_label(at + Vector2(-6 if not button.disabled else -28, 5), button.text, ink, 14, FACE)


func _zoom_controls() -> void:
	var active: bool = touch and not expanded and not world.visible and game.ops.menu.is_empty() and game.tape.is_empty() and not game.dispatch.opened
	var side: float = 86 if handheld else 52
	var top: float = minf(size.y * 0.62, deck.position.y - 85) - side
	if FieldOperations.kharos():
		top = minf(top, wheel_rect().position.y - 2 * side - 6)
	for i: int in zoom_keys.size():
		var key: FieldKey = zoom_keys[i]
		key.visible = active
		if not active:
			continue
		key.size = Vector2.ONE * side
		key.position = Vector2(size.x - side - 8, top + i * side)
		var center: Vector2 = key.get_rect().get_center()
		var radius: float = side * 0.38
		var tint: Color = MINT if key.is_pressed() else GOLD
		draw_circle(center, radius, Color("10151def"))
		draw_circle(center, radius, tint, false, 1.6, true)
		var arm: Vector2 = Vector2.RIGHT * radius * 0.4
		draw_line(center - arm, center + arm, CREAM, radius * 0.11, true)
		if i == 0:
			arm = arm.orthogonal()
			draw_line(center - arm, center + arm, CREAM, radius * 0.11, true)


func _controls() -> void:
	_zoom_controls()
	var catalog: bool = game.ops.menu in ["build", "train"]
	for button: FieldKey in buttons:
		if not button.visible or button in zoom_keys or (catalog and button in rows):
			continue
		if button == expand_key or button in aides:
			_auto_switch(button)
		elif button.symbol >= 0:
			_instrument(button)
		else:
			OrbitUI.key(self, button, ORANGE if button.primary else GOLD, button.primary, button.primary)
	for key: FieldKey in priorities:
		if key.visible and key.icon:
			draw_texture_rect(key.icon, key.get_rect(), false)
	for row: FieldKey in rows:
		if not catalog and row.visible and row.icon:
			var side: float = minf(row.size.y, 52)
			draw_texture_rect(row.icon, Rect2(row.position + Vector2(26, row.size.y / 2) - Vector2.ONE * side / 2, Vector2.ONE * side), false)
	for button: FieldKey in buttons:
		if not button.visible or button.symbol >= 0 or button.text.is_empty() or button == expand_key or button in aides or (catalog and button in rows):
			continue
		var px: int = button.px
		var tint: Color = MINT if button.is_hovered() else button.ink
		if button.primary and not button.disabled:
			tint = INK
		var origin: Vector2 = button.get_rect().get_center()
		var row_label: bool = details.has(button)
		if button.alignment == Vector2.INF:
			var width: float = 0.0 if row_label else FACE.get_string_size(button.text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
			button.alignment = Vector2(-width, FACE.get_ascent(px) - FACE.get_descent(px)) * 0.5
		if row_label:
			origin.x = button.position.x + (59 if button.icon else 4)
		else:
			origin.x += button.alignment.x
		origin.y += button.alignment.y
		_label(origin, button.text, MUTED if button.disabled else tint, px, FACE)
	for row: FieldKey in rows:
		if not catalog and row.visible and details.has(row):
			var value: String = details[row]
			var x: float = row.position.x + row.size.x - 12 - value.length() * 7.9
			_label(Vector2(x, row.get_rect().get_center().y + 5), value, MUTED if row.disabled else (INK if row.is_pressed() else MINT), 13)


func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch or event is InputEventScreenDrag:
		touch = true
	elif touch and event is InputEventMouseMotion and event.device >= 0 and not event.relative.is_zero_approx():
		touch = false


func wheel_rect() -> Rect2:
	var extent := Vector2.ONE * _wheel_side
	return Rect2(Vector2(deck.end.x, deck.position.y - 6) - extent, extent)


func _layout() -> void:
	compact = size.x < 1160.0
	var display_width := float(get_window().size.x)
	if OS.has_feature("web"):
		var window: JavaScriptObject = JavaScriptBridge.get_interface("window")
		if game._canvas:
			display_width = game._canvas.clientWidth
		narrow_phone = compact and window.matchMedia("(pointer: coarse) and (max-width: 359px)").matches
		handheld = not compact and window.matchMedia("(pointer: coarse) and (max-height: 540px)").matches
	# The headless display driver reports a 64-pixel window around a full virtual field.
	if display_width < 128 and DisplayServer.get_name() == "headless":
		display_width = size.x
	wheel_scale = size.x / maxf(1, display_width)
	_wheel_side = maxf(48, ceilf(48 * wheel_scale))
	strip_height = 74 if handheld else (92 if compact else 50)
	_nav_layout()
	# Move the map above the deck if nine orders would share fewer than 750 units.
	raised_map = handheld and size.x < 1500
	if compact:
		deck = Rect2(9, size.y - 132, size.x - 18, 123)
	else:
		var left: float = 9 if raised_map else MAP_GUTTER
		var height: float = 110 if handheld else 82
		deck = Rect2(left, size.y - height - 10, size.x - left - 14, height)
	_chart_layout()
	receiver = Vector2(14, 176) if compact else Vector2(20, 165)
	lower.position = receiver + Vector2(14, 192)
	raise_channel.position = receiver + Vector2(148, 192)
	lock.position = receiver + Vector2(204, 192)
	lower.size = Vector2(44, 38)
	raise_channel.size = lower.size
	lock.size = Vector2(119, 38)
	for button: FieldKey in rows:
		button.hide()
	close.hide()


func _toggle_aide(key: String) -> void:
	game.ops.advisor.toggle(key)


func _set_priority(key: String, level: int) -> void:
	game.ops.advisor.set_priority(key, level)
	AudioSynth.play("select")


func _upgrade() -> void:
	game.ops.advisor.upgrade()


func _promote(index: int) -> void:
	var plan: OpeningPlan = game.ops.opening
	if index >= plan.queue.size():
		return
	for i: int in index:
		plan.rotate()
	if plan.queue.is_empty():
		return
	var label: String = FieldOperations.LABELS[plan.queue[0]]
	game._message("Next build / " + label)
	AudioSynth.play("select")


func _revise(defer: bool) -> void:
	if defer:
		game.ops.opening.rotate()
	else:
		game.ops.opening.skip()
	AudioSynth.play("select")


func _automation() -> void:
	var ops: FieldOperations = game.ops
	var ai: FieldAdvisor = ops.advisor
	var plan: OpeningPlan = ops.opening
	var show_card: bool = not folded and not aiming and ops.menu != "plans" and not (expanded and compact) and game.tape.is_empty() and ops.build == "" and (not compact or ops.menu.is_empty())
	var quiet := FieldOperations.kharos() and ops.menu != "advisor" and not ops.paused
	if FieldOperations.kharos() and (breach_key.visible or damage_key.visible or GameState.planets.result):
		show_card = false
	var queued: bool = show_card and not plan.queue.is_empty()
	if quiet or (FieldOperations.kharos() and ai.paused):
		queued = false
	pause_ai.visible = show_card
	defer_build.visible = queued
	skip_build.visible = queued
	control_card = Rect2()
	for i: int in priorities.size():
		priorities[i].visible = queued and i < plan.queue.size()
	if not show_card:
		return
	var p: Vector2 = receiver
	control_card = Rect2(p, Vector2(337, 123 if queued else 74))
	if quiet:
		control_card.size.y = 48
	elif not compact:
		control_card.size.y += 53
	_plate(control_card)
	if not compact and not quiet:
		var line: Vector2 = control_card.end - Vector2(324, 32)
		var peace: int = ceili(ops.battle.peace_left())
		var window: String = "EXPLORE   %02d:%02d" % [peace / 60, peace % 60] if peace > 0 else "OPEN CONFLICT"
		if GameState.planets.protected:
			window = "SETTLEMENT"
		elif GameState.planets.chart.get("path") == Frontier.Path.SIEGE:
			window = "SIEGE"
		if _foes == 0:
			window = "SOLO SURVEY" if _sides.size() == 1 else "ALLIED SURVEY"
		_label(line, GameState.syndicate.to_upper(), SKY, 13, FACE)
		_label(line + Vector2(197, 0), window, GOLD if peace > 0 else ORANGE, 13, FACE)
		var report: String = Expedition.PERKS[GameState.syndicate]
		if GameState.campaign:
			var forecast: String = ops.events.impact() if ops.events.pulse_phase() else ops.events.forecast()
			report = "%s   /   %d finds" % [forecast, ops.expedition.owners.count("")]
		_label(line + Vector2(0, 20), report, CREAM, 13)
	var color: Color = ORANGE if ai.paused else MINT
	draw_rect(Rect2(p + Vector2(13, 20), Vector2(8, 8)), color)
	var mode: String = "FULL AUTO" if ai.autoplay else "ASSISTED"
	if ops.paused:
		mode = "ON HOLD"
		color = ORANGE
	_label(p + Vector2(29, 30), "AI PAUSED" if ai.paused else mode, color, 16, FACE)
	pause_ai.position = p + Vector2(212, 9)
	pause_ai.size = Vector2(114, 30)
	pause_ai.text = ("RESUME AI" if ai.paused else "PAUSE AI") + ("" if touch else "  0")
	pause_ai.primary = ai.paused
	if quiet:
		return
	draw_rect(Rect2(p + Vector2(12, 46), Vector2(313, 1)), Color("39454e"))
	if not queued:
		var status: String = ai.command_status() if ai.autoplay else ai.expansion_status()
		if ai.paused and FieldOperations.kharos():
			status = "Manual orders only"
		if not ai.paused and not ai.plans.pending.is_empty():
			var orders: PackedStringArray = []
			for kind: String in ai.plans.pending:
				var order: Dictionary = ai.plans.pending[kind]
				orders.append("%s %s" % [PlanOverlay.TITLES[kind], "ASK" if ai.standing.requires(kind) else "%ds" % ceili(order.seconds)])
			status = " / ".join(orders)
		_label(p + Vector2(13, 66), status.left(39), CREAM if ai.expand or ai.autoplay else MUTED, 13 if status.length() > 36 else 14)
		return
	_label(p + Vector2(13, 66), plan.status().left(36), CREAM, 14)
	for i: int in plan.queue.size():
		var origin: Vector2 = p + Vector2(12 + 40 * i, 75)
		var button: FieldKey = priorities[i]
		button.position = origin
		button.size = Vector2(36, 36)
		button.icon = icons[plan.queue[i]]
		button.tooltip_text = "Build next / " + FieldOperations.LABELS[plan.queue[i]]
		if i == 0:
			draw_rect(Rect2(origin + Vector2(0, 36), Vector2(36, 2)), color)
	defer_build.position = p + Vector2(184, 77)
	defer_build.size = Vector2(72, 34)
	defer_build.disabled = plan.queue.size() < 2
	skip_build.position = p + Vector2(262, 77)
	skip_build.size = Vector2(64, 34)
	var next: Vector2i = plan.next_cell()
	if next != OpeningPlan.NONE and not ai.paused and ops.menu == "advisor":
		_ring(ops.grid.center(next), 4.1, SKY)


func _priority_rows(ai: FieldAdvisor, start: Vector2, height: float) -> void:
	var h: float = height / FieldAdvisor.DEFAULTS.size()
	var top: Vector2 = start
	var index: int = 0
	for key: String in FieldAdvisor.DEFAULTS:
		var selected: int = ai.priorities[key]
		var mid: float = (h - 22) * 0.5
		if key == "expansion":
			levels[index].tooltip_text = "Stop after the opening build queue."
			for level: int in range(1, LEVELS.size()):
				levels[index + level].tooltip_text = "Keep %d CR after placing an outpost." % ai.standing.floor_for(OpeningPlan.OUTPOST_BUFFER[level])
		draw_line(top, top + Vector2(357, 0), Color("39454e"), 1)
		_label(top + Vector2(0, mid + 5), key.to_upper(), CREAM, 15, FACE)
		_label(top + Vector2(0, h - 9), levels[index + selected].tooltip_text, MUTED if selected == 0 else MINT, 13)
		for level: int in LEVELS.size():
			var choice: FieldKey = levels[index]
			choice.size = Vector2(59, minf(43, h - 36))
			choice.position = top + Vector2(110 + level * 63, mid - choice.size.y * 0.5)
			choice.primary = level == selected
			index += 1
		top.y += h


func menu_bottom() -> float:
	return minf(deck.position.y, 520.0 if compact else 624.0)


func _advisor_menu() -> void:
	var ai: FieldAdvisor = game.ops.advisor
	var h: float = minf(82, (menu_bottom() - (223 if compact else 201)) / 5.0)
	var width: float = 388.0
	tray = Rect2(size.x - width - 16, 96 if compact else 75, width, 121 + 5 * h)
	_plate(tray)
	var start: Vector2 = tray.position + Vector2(15, 0)
	close.position = tray.position + Vector2(width - 45, 10)
	close.size = Vector2(34, 30)
	presets.open.position = start + Vector2(0, 9)
	presets.open.size = Vector2(82, 30)
	standing.open.position = start + Vector2(88, 9)
	standing.open.size = Vector2(104, 30)
	priority_key.position = start + Vector2(199, 9)
	priority_key.size = Vector2(121, 30)
	priority_key.text = "<   TASKS" if page == 1 else "PRIORITIES   >"
	var hint: String = ai.command_status()
	if compact and game.notice_seconds > 0.0:
		hint = game.notice.left(44)
	_label(start + Vector2(0, 52), hint, MUTED, 13)
	upgrade_key.position = start + Vector2(0, 70 + 5 * h)
	upgrade_key.size = Vector2(175, 39)
	upgrade_key.disabled = ai.tier == 3
	upgrade_key.primary = ai.tier < 3 and not ai.autoplay
	upgrade_key.text = "TIER 3 UNLOCKED" if ai.tier == 3 else "UPGRADE %d  /  %d CR" % [ai.tier + 1, ai.cost()]
	autoplay_key.position = upgrade_key.position + Vector2(183, 0)
	autoplay_key.size = upgrade_key.size
	autoplay_key.primary = ai.autoplay
	autoplay_key.text = "TAKE COMMAND" if ai.autoplay else ("RESUME + FULL AUTO" if game.ops.paused else "START FULL AUTO")
	autoplay_key.tooltip_text = "Recall automatic raids and return to assisted play. Press 0 to pause all automation." if ai.autoplay else "Let AEGIS play, negotiate and attack using your priorities. Press 0 to pause."
	guides.clear()
	if page == 1:
		for row: FieldKey in rows:
			row.hide()
		_priority_rows(ai, start + Vector2(0, 64), 5 * h)
		return
	draw_line(start + Vector2(0, 64), start + Vector2(357, 64), Color("39454e"), 1)
	_label(start + Vector2(4, 64 + h * 0.5 - 4), "BASE EXPANSION", CREAM, 16, FACE)
	_label(start + Vector2(0, 57 + h), ai.expansion_status().left(41), MINT if ai.expand else CREAM, 14)
	expand_key.position = start + Vector2(213, 70)
	expand_key.size = Vector2(145, h - 30)
	expand_key.primary = ai.expand
	expand_key.text = "AUTO ON" if ai.expand else "AUTO OFF"
	for i: int in rows.size():
		var row: FieldKey = rows[i]
		row.visible = i < AIDES.size()
		if not row.visible:
			continue
		details.erase(row)
		row.icon = null
		row.ink = CREAM
		var key: String = AIDES[i]
		var tip: Dictionary = ai.advice(key)
		guides.append(tip)
		var section: Vector2 = start + Vector2(0, 64 + h * (i + 1))
		draw_line(section, section + Vector2(357, 0), Color("39454e"), 1)
		row.position = section + Vector2(0, 6)
		row.size = Vector2(205, h - 30)
		var job: String = JOBS[i]
		if key == "defense" and ai.tier == 3:
			job = "COUNTERATTACK" if tip.text.begins_with("Counter /") else "COORDINATE"
		row.text = job + ("    >" if tip.point.is_finite() else "")
		row.disabled = not tip.point.is_finite()
		row.primary = insight == key
		row.tooltip_text = "Show this recommendation on the map."
		var toggle_key: FieldKey = aides[i]
		var level: int = FieldAdvisor.LEVEL[key]
		toggle_key.position = section + Vector2(213, 6)
		toggle_key.size = Vector2(145, h - 30)
		toggle_key.disabled = ai.tier < level
		toggle_key.primary = ai.enabled[key]
		toggle_key.text = "TIER %d" % level if toggle_key.disabled else ("AUTO ON" if ai.enabled[key] else "AUTO OFF")
		if key == "scout" and toggle_key.disabled and ai.scout_capacity() > 0:
			toggle_key.text = "SURVEY ×%d" % ai.scout_capacity()
		toggle_key.tooltip_text = ["Balance crawler routes and avoid threats.", "Split reserves between threats and reinforce outposts." if ai.tier == 3 else "Dispatch idle reserves to visible threats.", "Send an idle fighter to chart safe frontiers.", "Repair unstable or damaged buildings. Keep %d CR in reserve." % ai.standing.floor_for(FieldAdvisor.RESERVE)][i]
		_label(section + Vector2(0, h - 7), tip.text, MINT if ai.enabled[key] else CREAM, 14)


func _menu() -> void:
	var ops: FieldOperations = game.ops
	var menu: String = ops.menu
	if menu == "train" and not is_instance_valid(ops.structure) and ops.training_hold().is_empty():
		ops.cancel()
		menu = ""
	close.visible = menu != ""
	entries.clear()
	tray = Rect2()
	upgrade_key.visible = menu == "advisor"
	priority_key.visible = upgrade_key.visible
	autoplay_key.visible = upgrade_key.visible
	expand_key.visible = upgrade_key.visible and page == 0
	for choice: FieldKey in levels:
		choice.visible = upgrade_key.visible and page == 1
	for key: FieldKey in aides:
		key.visible = expand_key.visible
	plans.panel()
	standing.panel()
	presets.panel()
	if menu in ["plans", "standing", "presets", "switches"]:
		for row: FieldKey in rows:
			row.hide()
		return
	if upgrade_key.visible:
		_advisor_menu()
		return
	if menu == "diplomacy":
		_diplomacy_menu()
		return
	if menu.is_empty():
		for row: FieldKey in rows:
			row.hide()
		return
	var title: String = "CONSTRUCTION"
	var hint: String = "Start with a pad and a refinery."
	match menu:
		"audio":
			title = "SOUND MIX"
			hint = "Tap a level to cycle. M mutes all."
			entries.assign(["music", "effects", "master"])
		"build", "train":
			if menu == "build":
				entries.assign(ITEMS)
				entries.append("Outpost")
			else:
				for code: String in BOTS:
					if GameState.campaign or UnitBase.unlocked(code):
						entries.append(code)
			bar.catalog(menu == "train")
			return
		"units":
			title = "FIELD ROSTER"
			for bot: UnitBase in ops.units:
				if not bot.hostile() and ops.spotted(bot):
					entries.append(bot)
			entries.append_array(ops.grid.buildings)
			hint = "Choose a unit or building to focus."
			if page * 6 >= entries.size():
				page = 0
			if entries.size() > 7:
				entries = entries.slice(page * 6, page * 6 + 6)
				entries.append("next")
		"raid":
			title = "INTELLIGENCE" if _foes == 0 else "RAID CONTROL"
			for ip: String in ops.battle.revealed:
				if ip in CombatUnitAI.BASES and ip in ops.battle.rivals and not Commanders.peaceful("", ip):
					entries.append(ip)
			hint = "Scout, trace or triangulate cores." if entries.size() < _foes else "Send all available fighters."
			if _foes == 0:
				hint = "Survey / no enemy cores."
			elif not Commanders.truces.is_empty():
				var protected_count: int = 0
				for ip: String in ops.battle.rivals:
					if Commanders.truce("", ip):
						protected_count += 1
				if protected_count > 0:
					hint = "Ceasefire protects %d of %d rivals." % [protected_count, _foes]
			entries.append_array(["trace","aegis","terminal"])
	var h: float = minf(59.0, (deck.position.y - (188 if compact else 164)) / maxi(7, entries.size()))
	tray = Rect2(size.x - 352, 96 if compact else 75, 336, 83 + entries.size() * h)
	_plate(tray)
	close.position = tray.position + Vector2(287, 10)
	close.size = Vector2(36, 30)
	_label(tray.position + Vector2(15, 31), title, ORANGE, 19, FACE)
	_label(tray.position + Vector2(15, 57), hint, MUTED, 14)
	for i: int in range(rows.size()):
		var row: FieldKey = rows[i]
		row.visible = i < entries.size()
		if not row.visible:
			continue
		row.disabled = false
		row.primary = false
		row.ink = CREAM
		var item: Variant = entries[i]
		var code: String = item.code if item is Node else str(item)
		var title_text: String = ops.LABELS.get(code, code)
		var detail: String = ""
		row.tooltip_text = DESCRIPTIONS.get(code, "")
		match menu:
			"audio":
				title_text = "   " + code.to_upper()
				detail = AudioSynth.level(code)
			"units":
				if code == "next":
					title_text = "   NEXT PAGE    >"
				elif item is UnitBase:
					detail = "%d HP" % item.hp
				else:
					if item.outpost:
						title_text = "Forward outpost"
					detail = "%ds" % ceili(item.remaining) if item.remaining > 0 else "%d HP" % item.hp
			"raid":
				match code:
					"trace": title_text = "   TRACE ACCESS LOG"
					"aegis": title_text = "   CONSULT AEGIS"
					"terminal": title_text = "   OPEN TERMINAL"
					_:
						var r: Dictionary = ops.battle.rivals[code]
						row.ink = _side(code)
						title_text = "%s  /  %s" % [Commanders.name_of(code).to_upper(), code]
						row.tooltip_text = "Raid %s   /   %s" % [Commanders.name_of(code), Commanders.strategy(code)]
						detail = "INTEL"
						if ops.vision.sees(CombatUnitAI.BASES[code]):
							detail = "SEALED %ds" % ceili(r.cooldown) if r.cooldown > 0 else "GO"
						if r.bomb != "":
							detail = "ARMED"
						code = "RivalCore"
		row.text = title_text
		if row.icon != icons.get(code):
			row.icon = icons.get(code)
		row.position = tray.position + Vector2(10, 70 + i * h)
		row.size = Vector2(316, h - 4)
		details[row] = detail


func _receiver() -> void:
	var p: Vector2 = receiver
	draw_rect(Rect2(p, Vector2(337, 244)), GLASS)
	draw_texture_rect_region(KHAROS, Rect2(p, Vector2(337, 92)), Rect2(0, 60, 2172, 593))
	var first: bool = game.goal == 1
	_label(p + Vector2(14, 118), "TAPE A   /   BASE64" if first else "TAPE B   /   DRIFT", ORANGE, 16, FACE)
	if first:
		_label(p + Vector2(14, 144), "Return address  " + game.decoded, CREAM, 14)
	else:
		var freq: int = game.tape.get_slice("(", 1).to_int()
		var drift: int = game.tape.get_slice("(", 2).to_int()
		_label(p + Vector2(14, 144), "Carrier %d kHz   Drift %d kHz" % [freq, drift], CREAM, 14)
	var prompt: String = "Match the final address number." if first else "Subtract drift from carrier."
	_label(p + Vector2(14, 170), "No lock. Adjust the dial." if game.mismatch else prompt, Color("ff9280") if game.mismatch else MUTED, 14)
	_label(p + Vector2(79, 220), "%03d" % game.channel, MINT, 25)


func _label(pos: Vector2, value: String, tint: Color = CREAM, px: int = 16, font: Font = MONO) -> void:
	if not captions[font].has(px):
		captions[font][px] = []
	captions[font][px].append([pos.round(), value, tint])


func _plate(rect: Rect2) -> void:
	OrbitUI.plate(self, rect, GLASS, SKY)


func toggle_chart() -> void:
	expanded = not expanded
	if expanded:
		game.tape = ""
		game.ops.advisor.plans.leave()
		game.ops.menu = ""
	_chart_layout()


func reset_map(progress: MatchSetup.Landing = null) -> void:
	_vault = null
	_site_ghost = null
	_alert_slot = 0
	next_alert.hide()
	_vault_time = 0.0
	reports.clear()
	damage_key.hide()
	plans.reset()
	world.hide()
	_settled = false
	expanded = false
	_cargo_tags.clear()
	partner = ""
	talks_page = ""
	_sides.assign([""])
	for ip: String in Commanders.IPS:
		if ip in CombatUnitAI.BASES:
			_sides.append(ip)
	_foes = Commanders.enemy_count()
	page = 0
	guides.clear()
	guidance = {}
	insight = ""
	entries.clear()
	build_markers.clear()
	next_check = 0
	chart_key = Rect2()
	legend = Rect2()
	survey_log = Rect2()
	if _atlas_epoch != KharosTerrain.epoch:
		_atlas_epoch = KharosTerrain.epoch
		_atlas = FieldVision.WIDTH
		_charted = {}
		survey = await _survey(game.terrain, progress)
	_chart_layout()
	queue_redraw()


func fit_orders(rows: int) -> void:
	var height: float = 63 + 68 * rows
	if deck.size.y != height:
		deck = Rect2(9, size.y - height - 9, size.x - 18, height)
		_chart_layout()


func _chart_layout() -> void:
	if expanded:
		var roster: float = 25.0 + 18.0 * ((_sides.size() + 1) >> 1)
		var side: float = minf(size.x - 42, size.y - (425.0 + roster if compact else 310.0))
		game.minimap = Rect2((size.x - side) * (0.50 if compact else 0.62), 173 if compact else 151, side, side)
	elif raised_map:
		game.minimap = Rect2(22, deck.position.y - 138, 118, 118)
	else:
		game.minimap = Rect2(16, deck.position.y - 120, 98, 98) if compact else Rect2(22, size.y - 167, 146, 146)
	if not expanded:
		game.minimap.position.y -= _map_lift
	_map_center = game.minimap.get_center()
	_map_scale = game.minimap.size.x / _atlas
	_bounds.clear()


func _map(pos: Vector2) -> Vector2:
	return _map_center + pos * _map_scale


func _survey(terrain: KharosTerrain, progress: MatchSetup.Landing = null) -> ImageTexture:
	var cells: int = FieldVision.SIZE
	var chart: Image = Image.create(cells, cells, false, Image.FORMAT_RGB8)
	var deep: Color = Color("372c2a")
	var light: Color = Color("694d39")
	for z: int in cells:
		if progress and z % 4 == 0:
			await progress.checkpoint(0.88 + 0.11 * z / cells)
		for x: int in cells:
			var height: float = terrain.height_at(x * 2 - cells + 1, z * 2 - cells + 1)
			chart.set_pixel(x, z, deep.lerp(light, clampf((height + 0.6) * 0.44, 0.0, 1.0)))
	chart.resize(_atlas, _atlas, Image.INTERPOLATE_BILINEAR)
	for rock: Vector3 in terrain.obstacles():
		if rock in KharosTerrain.VEINS:
			continue
		var point: Vector2 = Vector2(rock.x + KharosTerrain.EXTENT, rock.z + KharosTerrain.EXTENT)
		for x: int in range(maxi(0, floori(point.x - rock.y)), mini(_atlas, ceili(point.x + rock.y))):
			for y: int in range(maxi(0, floori(point.y - rock.y)), mini(_atlas, ceili(point.y + rock.y))):
				if point.distance_to(Vector2(x, y)) <= rock.y:
					chart.set_pixel(x, y, Color("af7950"))
	_chart = chart
	return ImageTexture.create_from_image(chart)


func _survey_control(vision: FieldVision) -> void:
	if not vision.borders:
		if not _charted.is_empty():
			survey.update(_chart)
			_charted = {}
		return
	if is_same(_charted, vision._hubs):
		return
	_charted = vision._hubs
	var layer: Image = _chart.duplicate()
	for hub: Vector2 in _charted:
		var tint: Color = Commanders.COLORS[_charted[hub]]
		var span: int = 16 if hub == CombatUnitAI.HOME or hub in CombatUnitAI.BASES.values() else 12
		var cell: Vector2i = Vector2i(hub) + Vector2i.ONE * int(KharosTerrain.EXTENT)
		for y: int in range(maxi(0, cell.y - span), mini(_atlas, cell.y + span + 1)):
			for x: int in range(maxi(0, cell.x - span), mini(_atlas, cell.x + span + 1)):
				var distance: float = Vector2i(x, y).distance_to(cell)
				if distance <= span:
					layer.set_pixel(x, y, _chart.get_pixel(x, y).lerp(tint, 0.81 if distance > span - 1.0 else 0.22))
	survey.update(layer)


func _side(ip: String) -> Color:
	return Commanders.color(ip)


func _unit_color(bot: UnitBase) -> Color:
	if not bot.hostile():
		return MINT
	return RED if bot.faction.is_empty() else _side(bot.faction)


func _badge(ip: String, at: Vector2) -> void:
	var badge: Rect2 = Rect2(at - Vector2(9, 10), Vector2(18, 20))
	draw_rect(badge, INK)
	draw_rect(badge, _side(ip), false, 1.5)
	_label(at + Vector2(-4, 5), str(Commanders.index(ip)), _side(ip), 13)


func _stance(ip: String) -> String:
	if Commanders.truce("", ip):
		return "TRUCE"
	if ip != "" and GameState.planets.protected and not Commanders.allied("", ip):
		return "NEUTRAL"
	var label: String = "YOU" if ip.is_empty() else ("ALLY" if Commanders.allied("", ip) else "FOE")
	return "T%d %s" % [Commanders.team(ip), label] if GameState.mode == Commanders.Mode.TEAMS else label


func freight_at(pixel: Vector2) -> FreightConvoy:
	var chart: bool = game.minimap.has_point(pixel)
	if not chart and (expanded or covers(pixel)):
		return null
	var pick: FreightConvoy
	var nearest: float = (10.0 if expanded else 6.0) if chart else clampf(1.9 * size.y / game.camera.size, 16, 68)
	for ship: FreightConvoy in game.ops.convoys.ships:
		if not ship.visible:
			continue
		if not chart and _cargo_tags.has(ship.serial) and _cargo_tags[ship.serial].has_point(pixel):
			return ship
		var anchor: Vector2 = _map(ship.pos) if chart else game.screen(ship.pos, 1.3)
		var distance: float = pixel.distance_to(anchor)
		if distance < nearest:
			nearest = distance
			pick = ship
	return pick


func _cargo_path(ship: FreightConvoy, chart: bool, tint: Color) -> void:
	if ship.sender != "" and ship.receiver != "":
		return
	var start: Vector2 = ship.pos
	for goal: Vector2 in ship.path:
		var known: bool = game.ops.vision.explored(goal)
		var end: Vector2 = goal if known else start.move_toward(goal, 14)
		var a: Vector2 = _map(start) if chart else game.screen(start, 0.3)
		var b: Vector2 = _map(end) if chart else game.screen(end, 0.3)
		if chart or _line_visible(a, b):
			draw_dashed_line(a, b, Color(tint, 0.85), 1.5 if chart else 2, 4 if chart else 9)
		if not known:
			return
		start = goal
	if not ship.path.is_empty():
		if chart:
			_mark(9, _map(start), 12, tint)
		else:
			_ring(start, 2.5, tint)


func _draw_freight(chart: bool) -> void:
	var fleet: ConvoyFleet = game.ops.convoys
	if not chart:
		_cargo_tags.clear()
	for ship: FreightConvoy in fleet.ships:
		if not ship.visible:
			continue
		var p: Vector2 = _map(ship.pos) if chart else game.screen(ship.pos, 3.1)
		var selected: bool = ship.serial == fleet.selected
		var tint: Color = GOLD if ship.cargo == "silica" else MINT
		if chart or selected:
			_cargo_path(ship, chart, tint)
		if not chart and (not _frame.has_point(p) or covers(p) or game.minimap.has_point(p)):
			continue
		var side: float = (11 if expanded else 7) if chart else 12
		var box: Rect2 = Rect2(p - Vector2.ONE * side * 0.5, Vector2.ONE * side)
		draw_rect(box.grow(2), INK)
		draw_rect(box, tint)
		draw_line(p - Vector2.UP * side * 0.5, p + Vector2.UP * side * 0.5, INK, 2)
		if chart:
			if selected:
				_mark(9, p, 20, tint)
			continue
		if selected:
			_ring(ship.pos, 3.7, tint)
		var goods: String = "40 SILICA" if ship.cargo == "silica" else "TECH"
		var anchor: Vector2 = p - Vector2(0, 12)
		_bar(anchor, 28, ship.hp / 200.0, _side(ship.sender))
		var before: int = tags.size()
		_field_tag(anchor, "CONVOY  /  " + goods, tint, 13)
		if tags.size() > before:
			_cargo_tags[ship.serial] = tags[-1].expand(p + Vector2(0, 8))
		else:
			_cargo_tags[ship.serial] = box.grow(5)


func _orders_overlay(ops: FieldOperations, small: bool) -> void:
	for ip: String in ops.allies.requests:
		var danger: Vector2 = ops.allies.requests[ip]
		var signal_at: Vector2 = _map(danger) if small else game.screen(danger, 1)
		var pulse := sin(Time.get_ticks_msec() * 0.006) * 2.0 if OrbitUI.motion else 0.0
		draw_arc(signal_at, (8 if small else 24) + pulse, 0, TAU, 24, ORANGE, 2)
		if not small and _frame.has_point(signal_at):
			_label(signal_at + Vector2(-32, -34), "SOS  /  " + Commanders.name_of(ip).to_upper(), GOLD, 15, FACE)
	if small:
		var leader := ops.unit
		if SquadOrders.available(leader) and not leader.path.is_empty() and leader.state in ["MOVE", "ATTACK_MOVE", "SEEK_SILICA", "RETURN_TO_REFINERY"]:
			var course := PackedVector2Array([_map(leader.pos)])
			for point: Vector2 in leader.path:
				course.append(_map(point))
			var tint := ORANGE if leader.state == "ATTACK_MOVE" else MINT
			draw_polyline(course, INK, 3.5, true)
			draw_polyline(course, tint, 1.5, true)
			_mark(7, course[-1], 10, INK)
			_mark(7, course[-1], 7, tint)
		for bot: UnitBase in ops.units:
			if bot.state == "GUARD" and bot.faction in CombatUnitAI.BASES and Commanders.allied("", bot.faction):
				draw_dashed_line(_map(bot.pos), _map(bot.objective), Color(_side(bot.faction), 0.8), 1.5, 5)
	if not small and (game.rover.state == "LINK" or (ops.opening.link_delay > 0.0 and not ops.advisor.paused)):
		var origin: Vector2 = game.screen(game.rover.pos, 0.8)
		var target: Vector2 = game.screen(game.LOCATIONS[1], 0.5)
		draw_dashed_line(origin, target, Color(SKY, 0.84), 2.0, 9)
	var patrol: PackedVector2Array = []
	if ops.squad.armed == "PATROL":
		patrol = ops.squad.draft
	elif is_instance_valid(ops.unit) and ops.unit.state == "CIRCUIT":
		patrol = ops.unit.circuit
	var first: Vector2
	var prev: Vector2
	for i: int in patrol.size():
		var p: Vector2 = _map(patrol[i]) if small else game.screen(patrol[i], 0.3)
		if i == 0:
			first = p
		else:
			draw_line(prev, p, Color(SKY, 0.8), 1.5 if small else 2.5)
		prev = p
	if patrol.size() > 2:
		draw_line(prev, first, Color(SKY, 0.58), 1.5)
	if not small and ops.squad.armed == "PATROL" and not patrol.is_empty():
		var pointer: Vector2 = get_viewport().get_mouse_position()
		if not covers(pointer) and not game.minimap.has_point(pointer):
			draw_dashed_line(prev, pointer, SKY, 1.5, 8)
	for i: int in patrol.size():
		if small:
			_mark(8, _map(patrol[i]), 6, SKY)
		else:
			var p: Vector2 = game.screen(patrol[i], 0.3)
			if not _frame.has_point(p) or p.y > deck.position.y - 14 or covers(p) or game.minimap.has_point(p):
				continue
			draw_rect(Rect2(p - Vector2(10, 11), Vector2(21, 22)), INK)
			draw_rect(Rect2(p - Vector2(10, 11), Vector2(21, 22)), SKY, false, 1.5)
			_label(p + Vector2(-4, 5), str(i + 1), SKY, 14)
	var plant: BuildingBase = ops.structure
	if is_instance_valid(plant) and plant.rally.is_finite():
		var target: Vector2 = _map(plant.rally) if small else game.screen(plant.rally, 0.2)
		if small:
			draw_line(_map(plant.world_pos), target, ORANGE, 1.5)
			_mark(7, target, 10, ORANGE)
		else:
			draw_dashed_line(game.screen(plant.world_pos, 2), target, ORANGE, 2, 8)
			draw_line(target, target + Vector2(0, -42), CREAM, 2.5)
			draw_rect(Rect2(target + Vector2(0, -42), Vector2(65, 22)), ORANGE)
			if not covers(target + Vector2(31, -30)):
				_label(target + Vector2(10, -26), "RALLY", INK, 14)
	if not guidance.is_empty() and (Time.get_ticks_msec() > guide_until or not ops.build.is_empty() or ops.menu not in ["", "advisor"]):
		guidance = {}
	if guidance.is_empty():
		insight = ""
		return
	var route: PackedVector2Array = guidance.route
	var goal: Vector2 = guidance.point
	for i: int in range(1, route.size()):
		if small:
			draw_line(_map(route[i - 1]), _map(route[i]), MINT, 1.5)
		else:
			var a: Vector2 = game.screen(route[i - 1], 0.4)
			var b: Vector2 = game.screen(route[i], 0.4)
			draw_line(a, b, Color(INK, 0.7), 5)
			draw_line(a, b, MINT, 2)
	if small:
		_mark(9, _map(goal), 15, MINT)
	else:
		var point: Vector2 = game.screen(goal, 0.6)
		_reticle(point, MINT, 24)
		_field_tag(point - Vector2(0, 29), "AEGIS / COUNTERATTACK" if guidance.text.begins_with("Counter /") else "AEGIS / " + insight.to_upper(), MINT, 13)


func _chart_grid(area: Rect2, ops: FieldOperations) -> void:
	var step: float = area.size.x / 8.0
	for i: int in 8:
		var offset: float = i * step
		draw_rect(Rect2(area.position + Vector2(offset, 0), Vector2(1, area.size.y)), Color("38556c66"))
		draw_rect(Rect2(area.position + Vector2(0, offset), Vector2(area.size.x, 1)), Color("38556c66"))
		_label(area.position + Vector2(offset + step / 2 - 4, 15), "ABCDEFGH"[i], MUTED, 11)
		_label(area.position + Vector2(6, offset + step / 2 + 4), str(i + 1), MUTED, 11)
	var finds: Expedition = ops.expedition
	if compact:
		var line_count: int = (_sides.size() + 1) >> 1
		survey_log = Rect2(12, area.end.y + 8, size.x - 24, 25 + 18 * line_count)
		_plate(survey_log)
		for i: int in _sides.size():
			var ip: String = _sides[i]
			var line: Vector2 = survey_log.position + Vector2(9 + (i % 2) * survey_log.size.x * 0.5, 16 + (i >> 1) * 18)
			_label(line, "%d %s" % [i, Commanders.name_of(ip).to_upper()], _side(ip), 11)
			_label(line + Vector2(59, 0), _stance(ip), CREAM, 11)
			_label(line + Vector2(119, 0), Commanders.strategy(ip), MUTED, 11)
		_label(survey_log.end - Vector2(survey_log.size.x - 9, 6), Expedition.PERKS[GameState.syndicate], SKY, 11)
		_label(survey_log.end - Vector2(122, 6), "TAP GOLD TO SEND", GOLD, 11)
		return
	var height: float = 106 + _sides.size() * 19
	survey_log = Rect2(receiver + Vector2(0, control_card.size.y + 10), Vector2(337, height))
	_plate(survey_log)
	var p: Vector2 = survey_log.position + Vector2(14, 23)
	_label(p, "EXPEDITION   /   %d m" % _atlas, SKY, 17, FACE)
	var seed_label: String = "SEED " + str(GameState.world_seed)
	_label(p + Vector2(308 - seed_label.length() * 7.3, 0), seed_label, MUTED, 12)
	_label(p + Vector2(0, 20), ["FREE FOR ALL", "TEAMS", "ALLIANCES"][GameState.mode], MUTED, 11)
	_label(p + Vector2(86, 20), "STATUS", MUTED, 11)
	_label(p + Vector2(166, 20), "STRATEGY", MUTED, 11)
	_label(p + Vector2(266, 20), "CACHES", MUTED, 11)
	for i: int in _sides.size():
		var ip: String = _sides[i]
		var line: Vector2 = p + Vector2(0, 39 + 19 * i)
		var tint: Color = _side(ip)
		_label(line, "%d %s" % [i, Commanders.name_of(ip).to_upper()], tint, 13)
		_label(line + Vector2(86, 0), _stance(ip), CREAM, 13)
		_label(line + Vector2(166, 0), Commanders.strategy(ip), tint, 13)
		_label(line + Vector2(289, 0), "%02d" % finds.owners.count(ip), CREAM, 13)
	p.y += 30 + 19 * _sides.size()
	draw_rect(Rect2(p, Vector2(308, 1)), Color("35434e"))
	var earned: Array = finds.scores[""]
	_label(p + Vector2(0, 20), "DRIVES +%d%%     SIGHT +%d m" % [mini(3, earned[1]) * 4, mini(3, earned[2]) * 2], GOLD, 14)
	_label(p + Vector2(0, 40), "Send a fighter to gold.", CREAM, 13)


func _chart_header(area: Rect2) -> Rect2:
	return Rect2(area.position - Vector2(6, 76), Vector2(area.size.x + 12, 27))


func _chart_case(area: Rect2, pointer: Vector2) -> void:
	chart_key = _chart_header(area)
	legend = Rect2(chart_key.position + Vector2(0, chart_key.size.y), Vector2(chart_key.size.x, 24))
	var a: Vector2 = chart_key.position - Vector2(2, 1)
	var b: Vector2 = area.end + Vector2(8, 6)
	var shell: PackedVector2Array = PackedVector2Array([a + Vector2(13, 0), Vector2(b.x - 12, a.y),
		Vector2(b.x, a.y + 12), b - Vector2(0, 7), b - Vector2(7, 0),
		Vector2(a.x + 7, b.y), Vector2(a.x, b.y - 7), a + Vector2(0, 13)])
	draw_polygon(shell, PackedColorArray([Color("59432d"), Color("211e1d"), Color("453221"), Color("141516"),
		Color("55402a"), Color("211910"), Color("49341f"), Color("6b4d2d")]))
	shell.append(shell[0])
	draw_polyline(shell, Color("100f10"), 5.0, true)
	draw_polyline(shell, Color("ac834f"), 1.4, true)
	draw_line(shell[0], shell[1], Color("ffe0a1"), 1.5, true)
	draw_rect(Rect2(chart_key.position + Vector2(2, 23), Vector2(chart_key.size.x - 4, 51)), Color("100f11"))
	draw_rect(legend.grow(-1), Color("332a20") if legend.has_point(pointer) else Color("1f1b18"))
	draw_rect(area.grow(3), Color("080b0f"))
	draw_rect(area.grow(1.5), Color("8c653e"), false, 1.0, true)
	var sides: PackedVector2Array = []
	for sign_x: float in [-1.0, 1.0]:
		var rail: Vector2 = area.get_center() + Vector2(sign_x * (area.size.x * 0.5 + 2.5), 0)
		for i: int in range(-7, 8):
			var start: Vector2 = rail + Vector2(0.0, i * area.size.y / 16.0)
			sides.append(start)
			sides.append(start + Vector2(sign_x * (4 if i % 4 == 0 else 2), 0))
	draw_multiline(sides, Color(SKY, 0.78), 1.0)


func _chart_compass(p: Vector2, radius: float) -> void:
	draw_circle(p, radius + 1.8, Color("0d0e11"), true, -1.0, true)
	draw_arc(p, radius, 0, TAU, 48, Color("957142"), 2.5, true)
	draw_arc(p, radius + 0.5, PI, TAU - 0.5, 24, GOLD, 1.2, true)
	draw_arc(p, radius - 2.2, 0, TAU, 48, Color(SKY, 0.46), 1.0, true)
	var needle: Vector2 = Vector2.UP.rotated(-game.yaw) * (radius - 2.0)
	var side: Vector2 = needle.orthogonal() * 0.34
	draw_colored_polygon(PackedVector2Array([p + needle, p + side, p - needle, p - side]), Color("896741"))
	draw_colored_polygon(PackedVector2Array([p + needle, p + side, p - side]), GOLD)
	draw_colored_polygon(PackedVector2Array([p + needle, p, p - side]), CREAM)
	draw_circle(p, 1.9, INK, true, -1.0, true)
	draw_circle(p, 0.85, GOLD)


func _chart_scope(area: Rect2, live: bool) -> void:
	var center_at: Vector2 = area.get_center()
	var radius: float = area.size.x * 0.47
	var lines: PackedVector2Array = []
	for i: int in range(1, 4):
		var offset := i * area.size.x / 4
		draw_line(area.position + Vector2(offset, 0), area.position + Vector2(offset, area.size.y), Color(SKY, 0.11))
		draw_line(area.position + Vector2(0, offset), area.position + Vector2(area.size.x, offset), Color(SKY, 0.11))
	for i: int in 32:
		var direction: Vector2 = Vector2.from_angle(i * TAU / 32.0)
		lines.append(center_at + direction * radius)
		lines.append(center_at + direction * (radius - (6 if i % 4 == 0 else 2.5)))
	for r: float in [0.5, 0.94]:
		draw_arc(center_at, radius * r, 0.0, TAU, 80, Color(SKY, 0.21), 1.0, true)
	draw_multiline(lines, Color(SKY, 0.56), 1.0, true)
	var north: Vector2 = center_at - Vector2(0, radius)
	draw_colored_polygon(PackedVector2Array([north - Vector2(0, 1), north + Vector2(-3, 5), north + Vector2(3, 5)]), GOLD)
	if live:
		var heading: float = game.ops.battle.clock * 0.85 if OrbitUI.motion else -PI * 0.25
		draw_line(center_at, center_at + Vector2.from_angle(heading) * radius, Color(MINT, 0.42), 1.0, true)
		draw_arc(center_at, radius * 0.94, heading - 0.7, heading, 18, Color(MINT, 0.7), 1.25, true)


func _locator(risk: Vector2, report: DamageReport) -> void:
	var ops: FieldOperations = game.ops
	var area: Rect2 = game.minimap
	var pointer: Vector2 = get_viewport().get_mouse_position()
	var live: bool = ops.battle.radar()
	_chart_case(area, pointer)
	_survey_control(ops.vision)
	draw_texture_rect(survey, area, false)
	draw_texture_rect(game.ops.vision.mask, area, false)
	if expanded:
		_chart_grid(area, ops)
	else:
		_chart_scope(area, live)
	if _bounds.is_empty() or _camera_pose != game.camera.transform or _camera_span != game.camera.size:
		_camera_pose = game.camera.transform
		_camera_span = game.camera.size
		_bounds.clear()
		for corner: Vector2 in [Vector2.ZERO, Vector2(size.x, 0), size, Vector2(0, size.y)]:
			_bounds.append(_map(game.project(corner)).clamp(area.position, area.end))
		_bounds.append(_bounds[0])
	draw_polyline(_bounds, INK, 3.5)
	draw_polyline(_bounds, CREAM, 1.5)
	if ops.events.site.is_finite():
		var site_pin: Vector2 = _map(ops.events.site)
		draw_circle(site_pin, 8.0, INK)
		_mark(7, site_pin, 14, GOLD)
		draw_circle(site_pin, 9.0, CREAM, false, 1.0)
	var finds: Expedition = ops.expedition
	for id: int in finds.known:
		var aim: Vector2 = _map(finds.points[id])
		if id == finds.drop:
			draw_circle(aim, 11 if expanded else 8, INK)
			draw_circle(aim, 11 if expanded else 8, MINT, false, 1.5, true)
		_mark(9, aim, 17 if expanded else 12, GOLD)
		_mark(7, aim, 8 if expanded else 5, GOLD)
	_orders_overlay(ops, true)
	for bot: UnitBase in _contacts:
		if bot.state == "SCOUT" and not bot.hostile():
			draw_dashed_line(_map(bot.pos), _map(bot.scout_goal), Color(SKY, 0.84), 1.25, 4)
	for i: int in game.sites:
		if i != game.goal and not ops.vision.explored(game.LOCATIONS[i]):
			continue
		var p: Vector2 = _map(game.LOCATIONS[i])
		draw_rect(Rect2(p - Vector2(3,3), Vector2(6,6)), ORANGE if i == game.goal else MUTED)
	for b: BuildingBase in ops.grid.buildings:
		if b.outpost:
			_mark(7, _map(b.world_pos), 15, MINT)
			_mark(7, _map(b.world_pos), 7, INK)
		else:
			draw_rect(Rect2(_map(b.world_pos) - Vector2(3,3), Vector2(6,6)), MINT)
	for site: Dictionary in ops.industry.sites:
		if site.seen and not site.outpost:
			var known: bool = _sites.has(site.pos)
			var block: Rect2 = Rect2(_map(site.pos) - Vector2(3, 3), Vector2(6, 6))
			draw_rect(block, _side(site.ip) if known else Color(_side(site.ip), 0.6))
			if not known or site.remaining > 0.0:
				draw_rect(block.grow(-1.25), INK)
	for i: int in range(ops.patches.size()):
		var deposit: Vector2 = ops.vein(i)
		if not ops.known_ore(i):
			continue
		var mineral: Color = KharosTerrain.MINERALS[GameState.planets.terrain_id]
		var ink: Color = mineral.darkened(0.42)
		if ops.vision.sees(deposit):
			ink = mineral
		_mark(7, _map(deposit), 9.0, ink)
	for point: Vector2 in ops.forward.intel:
		var known: bool = _sites.has(point)
		var pixel: Vector2 = _map(point)
		var side: Color = _side(ops.forward.intel[point])
		_mark(7, pixel, 14, side if known else Color(side, 0.63))
		_mark(7, pixel, 8, CREAM if known and _sites[point].remaining <= 0.0 else INK)
	for point: Vector2 in ops.forward.holds:
		if ops.vision.sees(point):
			var hold: Dictionary = ops.forward.holds[point]
			draw_arc(_map(point), 9, 0, TAU, 18, ORANGE, 2.0, true)
			draw_arc(_map(point), 9, -PI * 0.5, TAU * hold.progress - PI * 0.5, 24, _side(hold.ip), 2.0, true)
	for bot: UnitBase in _contacts:
		var pixel: Vector2 = _map(bot.pos)
		var ink: Color = _unit_color(bot)
		if bot.state == "SCOUT" and not bot.hostile():
			_mark(9, _map(bot.scout_goal), 12, SKY)
		if bot in ops.squad.members:
			_mark(9, pixel, 11, SKY if bot.state in ["SCOUT", "RETURN"] else CREAM)
		_mark(7 if bot.hostile() and not bot.enemy() else 8, pixel, 7.5 if bot == game.rover else 5.5, ink)
	if expanded:
		_badge("", _map(CombatUnitAI.HOME))
	for ip: String in ops.battle.revealed:
		if ip not in CombatUnitAI.BASES:
			continue
		var base: Vector2 = CombatUnitAI.BASES[ip]
		if expanded:
			_badge(ip, _map(base))
		elif ops.vision.sees(base):
			_mark(8, _map(base), 11, _side(ip))
		else:
			_mark(9, _map(base), 12, Color(_side(ip), 0.72))
		if Commanders.allied("", ip):
			_mark(9, _map(base), 29 if expanded else 17, MINT)
	_draw_freight(true)
	plans.draw_orders(true)
	if damage_key.visible:
		var pin := _map(report.point if report else risk)
		_mark(1, pin, 24, INK)
		_mark(1, pin, 20, RED if not report or report.health <= 35 else ORANGE)
	if breach_visible():
		var radius: float = maxf(6, SeismicLeviathan.RANGE * _map_scale)
		draw_arc(_map(ops.hazard.center), radius, 0, TAU, 24, RED, 2, true)
	if area.has_point(pointer) and ops.squad.armed != "":
		var tint: Color = SKY if ops.squad.armed == "SCOUT" else (RED if ops.squad.armed == "ATTACK" else MINT)
		_reticle(pointer, tint, 7)
	var narrow: bool = area.size.x < 160.0
	var scanned: int = ops.vision.coverage()
	var coverage: String = "%d%%" % scanned
	var signal_color: Color = MINT if live else MUTED
	var signal_at: Vector2 = area.position + Vector2(8, -11)
	for r: int in [5, 8]:
		draw_arc(signal_at, r, PI * 1.24, PI * 1.76, 14, signal_color, 1.2, true)
	draw_circle(signal_at, 2, signal_color, true, -1.0, true)
	var heading: String = ("RADAR" if live else "SURVEY") if compact or raised_map else ("RADAR ON" if live else "RADAR OFF")
	_label(area.position + Vector2(20, -9), heading, signal_color, 12, FACE)
	if compact and expanded:
		_label(area.position + Vector2(72, -9), "%d m / SEED %d" % [_atlas, GameState.world_seed], CREAM, 11)
	elif not narrow:
		_label(area.position + Vector2(area.size.x - 81, -9), "SURVEY", MUTED, 11)
	_label(area.position + Vector2(area.size.x - coverage.length() * 7.3, -9), coverage, GOLD, 12)
	var track: Rect2 = Rect2(area.position - Vector2(0, 6), Vector2(area.size.x, 2))
	draw_rect(track, Color("564530"))
	track.size.x = area.size.x * scanned * 0.01
	draw_rect(track, GOLD)
	if ops.vision.borders:
		var space: float = minf(90 if compact else 160, legend.size.x - 25)
		var step: float = minf(52, space / _sides.size())
		for i: int in _sides.size():
			var ip: String = _sides[i]
			var color: Color = _side(ip)
			var place: Vector2 = legend.position + Vector2(5 + step * i, 16)
			var text: String = Commanders.name_of(ip).to_upper() if step >= 51 else str(i)
			if step >= 19:
				_mark(7, place + Vector2(4, -4), 9, color)
				place.x += 10
			_label(place, text, color, 11)
			if not ip.is_empty() and Commanders.allied("", ip):
				draw_rect(Rect2(place + Vector2(0, 2), Vector2(7, 2)), MINT)
	else:
		_label(legend.position + Vector2(7, 16), "ZONES OFF" if compact else "TERRITORY OFF", MUTED, 12)
	draw_circle(legend.end - Vector2(12, 12), 7.5, Color("5e4831"), true, -1.0, true)
	_label(legend.end - Vector2(15, 8), "Y", CREAM, 11)
	var cap: Rect2 = chart_key.grow(-2.0)
	OrbitUI.plate(self, cap, Color("59422b") if chart_key.has_point(pointer) else Color("1d1b19"), SKY)
	_chart_compass(chart_key.position + Vector2(12 if narrow else 16, 13), 11 if narrow else 16)
	var count: int = finds.owners.count("")
	if not narrow:
		_label(chart_key.position + Vector2(38, 18), "CLOSE" if expanded else "CHART", CREAM, 13, FACE)
	elif chart_key.size.x >= 150:
		_label(chart_key.position + Vector2(28, 18), "MAP", CREAM, 12, FACE)
	var tab_at: Vector2 = chart_key.position + Vector2(87 if not narrow else (59 if chart_key.size.x >= 150 else 28), 6)
	draw_rect(Rect2(tab_at, Vector2(26, 15)), Color("6c5236"))
	bar._text(tab_at + Vector2(13, 12), 26, ("−" if expanded else "+") if touch else "TAB", CREAM, 16 if touch else 11)
	var cache_at: Vector2 = chart_key.end - Vector2(48 if narrow else 57, 14)
	_mark(9, cache_at, 12 if narrow else 16, GOLD)
	_mark(7, cache_at, 6, GOLD)
	_label(cache_at + Vector2(8 if narrow else 11, 5), "%02d/%02d" % [count, Expedition.COUNT], GOLD, 11 if narrow else 12)
	if expanded and chart_key.size.x >= 285:
		_label(cache_at - Vector2(92, -4), "FIRST FINDS", MUTED, 11)
	if expanded:
		var line: Vector2 = legend.position + Vector2(112 if compact else 175, 16)
		if legend.size.x > (235 if compact else 307):
			_label(line, "GOLD   /   CACHE", GOLD, 12)
		if not compact and legend.size.x > 416:
			_label(line + Vector2(133, 0), "TAP TO CLAIM", CREAM, 12)


func _ring(point: Vector2, radius: float, color: Color) -> void:
	var extent: Vector2 = Vector2(1.0, absf(game.camera.basis.z.y)) * radius * size.y / game.camera.size
	var ring: Rect2 = Rect2(game.screen(point, 0.1) - extent, extent * 2.0)
	if _frame.intersects(ring):
		draw_texture_rect(RING, ring, false, color)


func _bar(point: Vector2, half: float, ratio: float, color: Color, extra: float = -1.0, loss: float = 0.0) -> void:
	var left: Vector2 = (point + Vector2(-half, 3)).round()
	var right: Vector2 = left + Vector2(half * 2.0, 0)
	_bar_back.append(left + Vector2.LEFT)
	_bar_back.append(right + Vector2.RIGHT)
	_bar_bounds.append(Rect2(left - Vector2(1, 3), Vector2(half * 2 + 2, 11 if extra >= 0.0 else 6)))
	var fill: Vector2 = left.lerp(right, clampf(ratio, 0.0, 1.0))
	_bar_fill.append(left)
	_bar_fill.append(fill)
	_bar_colors.append(color)
	if loss > 0.0:
		_bar_fill.append(fill)
		_bar_fill.append(left.lerp(right, minf(1.0, ratio + loss)))
		_bar_colors.append(CREAM)
	if extra >= 0.0:
		left.y += 5
		right.y += 5
		_bar_back.append(left + Vector2.LEFT)
		_bar_back.append(right + Vector2.RIGHT)
		_bar_extra.append(left)
		_bar_extra.append(left.lerp(right, minf(extra, 1.0)))
	tags.append(Rect2(point.x - half - 2, point.y - 1, half * 2 + 4, 13 if extra >= 0.0 else 8))


func _draw_bars() -> void:
	if _bar_back.is_empty():
		return
	draw_multiline(_bar_back, INK, 5 if _crowded else 6)
	draw_multiline_colors(_bar_fill, _bar_colors, 3 if _crowded else 4)
	if not _bar_extra.is_empty():
		draw_multiline(_bar_extra, ORANGE, 4)
	_bar_back.clear()
	_bar_bounds.clear()
	_bar_fill.clear()
	_bar_colors.clear()
	_bar_extra.clear()


func label_free(area: Rect2, hud_only: bool = false) -> bool:
	var count: int = _hud_count if hud_only else tags.size()
	for i: int in count:
		if area.intersects(tags[i]):
			return false
	return true


func _bar_lift(bot: UnitBase) -> float:
	if bot.air:
		return _air_half(bot).y + 13.0
	var scale_m: float = size.y / game.camera.size
	if _crowded:
		return scale_m * game.camera.basis.y.y * 1.7
	return scale_m * (1.90 if bot.code == "BastionTank" else 1.50) + (13.0 if bot.cargo > 0 else 8.0)


func _reserve_field(ops: FieldOperations) -> void:
	tags.clear()
	if FieldOperations.kharos() and ops.menu == "":
		tags.append(wheel_rect())
		tags.append(_chart_header(game.minimap).grow(5))
	if next_alert.visible:
		tags.append(next_alert.get_rect())
	if not aiming and ops.menu != "plans":
		var origin: Vector2 = Vector2(14, 94) if compact else Vector2(20, 80)
		tags.append(Rect2(origin, Vector2(337, 36 if folded else 75)).grow(4))
	if breach_key.visible:
		tags.append(breach_key.get_rect().grow(4))
	if damage_key.visible:
		tags.append(damage_key.get_rect().grow(4))
	if uplink_key.visible:
		tags.append(uplink_key.get_rect().grow(4))
	for box: Rect2 in [control_card, deck, tray, legend, game.minimap.grow(20), game.marker, bar.queue_rect]:
		if box.has_area():
			tags.append(box.grow(5))
	for key: FieldKey in zoom_keys:
		if key.visible:
			tags.append(key.get_rect())
	if ops.paused:
		tags.append(resume_match.get_rect().grow(5))
	for panel: Control in [presets.indicator, presets.warning, game.dispatch]:
		if panel.visible and panel.get_rect().has_area() and panel.size.x < size.x:
			tags.append(panel.get_rect().grow(4))
	_hud_count = tags.size()
	var scale_m: float = size.y / game.camera.size
	# At strategic zoom a muzzle can be closer than the width of its own health bar.
	var bearings: Array[Rect2] = []
	var strategic: bool = scale_m < 10.0
	if strategic:
		for hit: Dictionary in ops.battle.reactions:
			if not hit.has("attacker") or not ops.vision.sees(hit.point) or not ops.vision.sees(hit.attacker):
				continue
			var at: Vector2 = game.camera.unproject_position(hit.origin)
			if not _frame.has_point(at):
				continue
			var axis: Vector2 = at.direction_to(game.camera.unproject_position(hit.muzzle))
			var tip: Vector2 = at + axis * maxf(scale_m * 1.55, 11)
			var bounds: Rect2 = Rect2(tip - Vector2.ONE * 10, Vector2.ONE * 20)
			tags.append(bounds)
			bearings.append(bounds)
	var half: float = clampf(scale_m * 1.02, 8, 20) if _crowded else 25.0
	var arcs: PackedVector2Array = []
	var notches: PackedVector2Array = []
	var bars: Array[Rect2] = []
	for i: int in _contacts.size():
		var bot: UnitBase = _contacts[i]
		var pixel: Vector2 = _pixels[i]
		if bot.carrier or not _frame.has_point(pixel):
			continue
		var hull: Vector2 = _air_half(bot) if bot.air else Vector2(1.47, 1.13) * scale_m
		var point: Vector2 = pixel - Vector2(0, _bar_lift(bot))
		tags.append(Rect2(pixel - hull, hull * 2.0))
		var selected: bool = bot in ops.squad.members
		var detailed: bool = bot == _inspected or bot in _focused
		var hurt: bool = bot.hp < bot.maximum or bot.impact_loss > 0.0
		var need: bool = hurt or bot.cargo > 0.0 or detailed or (not _crowded and (bot.hostile() or (selected and ops.squad.members.size() > 1)))
		var show_bar: bool = need
		var width: float = half
		if _crowded and detailed:
			width = maxf(half, 16.0)
		var box: Rect2 = Rect2(point.x - width - 2, point.y - 1, width * 2 + 4, 13 if bot.cargo > 0.0 else 8)
		for bearing: Rect2 in bearings:
			if box.intersects(bearing):
				box.position.y = bearing.position.y - box.size.y - 1
				point.y = box.position.y + 1
		if not label_free(box, true):
			continue
		if (_crowded or strategic) and need:
			for previous: Rect2 in bars:
				if not box.intersects(previous):
					continue
				if detailed or bot.impact_loss > 0.0:
					point.y -= 8
					box.position.y -= 8
					show_bar = label_free(box, true)
					for other: Rect2 in bars:
						if box.intersects(other):
							show_bar = false
							break
				else:
					show_bar = false
				break
		if show_bar:
			var cargo: float = bot.cargo_ratio() if bot.cargo > 0.0 else -1.0
			_bar(point, width, bot.hp / bot.maximum, _unit_color(bot), cargo, bot.impact_loss)
			bars.append(box)
		if bot.enemy():
			var tip: Vector2 = point + Vector2(0, 0 if show_bar else 6)
			notches.append_array(PackedVector2Array([tip - Vector2(4, 4), tip, tip, tip + Vector2(4, -4)]))
		elif _crowded and selected and not bot.air and ops.squad.members.size() > 1:
			var center_at: Vector2 = pixel + Vector2.DOWN * scale_m * 1.28
			var arc: Vector2 = Vector2(half, minf(half * 0.38, 6.0))
			for sign_x: float in [-1.0, 1.0]:
				var knee: Vector2 = center_at + Vector2(arc.x * sign_x * 0.7, -1.0)
				arcs.append_array(PackedVector2Array([center_at + Vector2(arc.x * sign_x, -arc.y), knee, knee, center_at + Vector2(arc.x * sign_x * 0.21, 0)]))
	if not arcs.is_empty():
		draw_multiline(arcs, INK, 4)
		draw_multiline(arcs, MINT, 2)
	if not notches.is_empty():
		draw_multiline(notches, INK, 5)
		draw_multiline(notches, CREAM, 2)


func _jobs() -> void:
	var relations: Dictionary = {}
	for i: int in _contacts.size():
		var bot: UnitBase = _contacts[i]
		if not bot.hostile() or bot.carrier or not _frame.has_point(_pixels[i]):
			continue
		var job: String = _hostile_job(bot)
		var detail: bool = bot == _inspected or bot in _focused
		if _crowded and not detail and job not in ["ESCORT", "INTERCEPT", "REINFORCING", "SIEGE"]:
			job = ""
		var neutral: bool = not bot.enemy()
		if neutral:
			if _crowded and not detail and relations.has(bot.faction) and job.is_empty():
				continue
			var status: String = _stance(bot.faction)
			job = status if job.is_empty() else status + " / " + job
		if job.is_empty():
			if not detail:
				continue
			job = _titles[bot.code]
		var count: int = tags.size()
		var anchor: Vector2 = _pixels[i] - Vector2(0, _bar_lift(bot) + 6)
		var tint: Color = _unit_color(bot)
		if detail:
			job += "  /  %d HP" % ceili(bot.hp)
		_field_tag(anchor, job, tint)
		if tags.size() == count and detail and game.ops.menu.is_empty() and not covers(_pixels[i]):
			# One short leader can reach the edge of a crowded formation.
			var dx: int = -1 if anchor.x > size.x * 0.5 else 1
			for offset: Vector2 in [Vector2(0, -40), Vector2(dx * 100, -34), Vector2(-dx * 100, -34), Vector2(0, -90), Vector2(dx * 162, -56), Vector2(-dx * 162, -56)]:
				_field_tag(anchor + offset, job, tint)
				if tags.size() > count:
					var tag: Rect2 = tags[-1]
					var end: Vector2 = Vector2(clampf(anchor.x, tag.position.x, tag.end.x), tag.end.y)
					draw_line(end, anchor, Color(INK, 0.85), 2)
					draw_line(end, anchor, tint, 1)
					break
		if neutral and tags.size() > count:
			relations[bot.faction] = true


func _field_tag(anchor: Vector2, text: String, tint: Color, px: int = 11) -> void:
	if anchor.y > deck.position.y or not _frame.has_point(anchor) or game.ops.menu != "" or not game.tape.is_empty():
		return
	var width: float = ceilf(_mono_width[px] * text.length()) + 16
	var tag: Rect2 = Rect2(anchor.x - width * 0.5, anchor.y - px - 11, width, px + 8)
	var end: float = deck.position.y - (60 if game.notice_seconds > 0 else 6)
	if tag.end.x > deck.end.x - 310 and tag.end.y > deck.position.y - 54:
		return
	if tag.position.x < 6 or tag.end.x > size.x - 6 or tag.position.y < (94 if compact else 64) or tag.end.y > end:
		return
	if not label_free(tag):
		return
	tags.append(tag.grow(3))
	draw_rect(tag, GLASS)
	draw_rect(Rect2(tag.position, Vector2(2, tag.size.y)), tint)
	_label(tag.position + Vector2(9, px + 3), text, tint, px)


func _capture_label(ops: FieldOperations, point: Vector2, player: bool) -> bool:
	if not ops.vision.sees(point) or not _frame.has_point(game.screen(point, 4.0)):
		return false
	var post: BuildingBase = ops.forward._plant(point)
	var site: Dictionary = _sites.get(point, {})
	if not post and site.is_empty():
		return false
	var hold: Dictionary = ops.forward.holds.get(point, {})
	var contested: bool = ops.forward.contested if player else hold.contested
	var progress: float = ops.forward.progress if player else hold.progress
	var captor: Color = MINT if player else _side(hold.ip)
	var owner: Color = MINT if post else _side(site.ip)
	var health: float = post.hp / post.max_hp if post else site.hp / site.maximum
	var title: String = "CAPTURING   %d%%" % roundi(progress * 100)
	if not player:
		title = Commanders.name_of(hold.ip).to_upper() + " " + title
	if contested:
		title = "CONTESTED"
	var px: int = 14 if player else 13
	var height: float = post.model.label_height() if post else site.model.label_height()
	var roof: Vector2 = game.screen(point, height)
	# Keep the longer occupation meter next to its caption, with the owner's HP below.
	var top: float = (94 if compact else 64) + px + 14
	var half: float = maxf(54, ceilf(_mono_width[px] * title.length()) * 0.5 + 11)
	var center_x: float = clampf(roof.x, half + 6, size.x - half - 6)
	var preferred: float = maxf(top, roof.y - 10)
	# If the roof is pinned to the top strip behind a unit, use the near edge of the pad.
	var below: float = game.screen(point).y + 4.5 * absf(game.camera.basis.z.y) * size.y / game.camera.size + px + 15
	var count: int = tags.size()
	var radar: Rect2 = game.minimap.grow(25)
	for y: float in [preferred, preferred - 12, preferred - 24, preferred - 40, preferred - 62,
			below, below + 14, preferred + 12, preferred + 24, preferred + 36, preferred - 92, below + 30, below + 46]:
		var place: Vector2 = Vector2(center_x, y)
		# A long captor name may just clip the minimap on a narrow screen.
		if compact and y - 3 > radar.position.y and center_x - half < radar.end.x:
			place.x = minf(center_x + 54, radar.end.x + half + 2)
		if place.y < top or not label_free(Rect2(place - Vector2(54, 1), Vector2(108, 20))):
			continue
		_field_tag(place, title, ORANGE if contested else captor, px)
		if tags.size() == count:
			continue
		_bar(place, 51, progress, captor)
		_bar(place + Vector2(0, 10), 32, health, owner)
		return true
	return false


func _rival_status(ops: FieldOperations, marked: Dictionary) -> void:
	for ip: String in ops.battle.revealed:
		if ip not in CombatUnitAI.BASES or ip not in ops.battle.rivals:
			continue
		var point: Vector2 = CombatUnitAI.BASES[ip]
		var side: String = Commanders.name_of(ip).to_upper() + "  " + _stance(ip)
		if not ops.vision.sees(point):
			_field_tag(game.screen(point, 0.5), "INTEL / " + side, _side(ip), 13)
			continue
		var rival: Dictionary = ops.battle.rivals[ip]
		var line: String = side + " / " + ip
		if rival.effect > 0:
			line = "%s / %s %ds" % [side, rival.active.to_upper(), ceili(rival.effect)]
		elif rival.cooldown > 0:
			line = "%s / SEALED %ds" % [side, ceili(rival.cooldown)]
		_field_tag(game.screen(point, 8.0), line, _side(ip), 14)
	for point: Vector2 in _sites:
		if marked.has(point):
			continue
		var p: Vector2 = game.screen(point, _sites[point].model.label_height())
		if not _frame.has_point(p) or p.x < 33 or p.x > size.x - 33 or covers(p) or game.minimap.has_point(p):
			continue
		var site: Dictionary = _sites[point]
		var building: bool = site.remaining > 0.0
		var progress: float = -1.0
		if building:
			var total: float = GameState.units_buildings.buildings[site.code].build_seconds
			progress = clampf(1.0 - site.remaining / total, 0.0, 1.0)
		_bar(p, 32, site.hp / site.maximum, _side(site.ip), progress)
		var hovered: bool = is_same(_hover_site, site)
		if site.outpost or building or hovered or game.zoom <= 45.0:
			var title: String = _titles[site.code]
			if site.outpost:
				title = "OUTPOST / TURRET" if site.code == "PulseTurret" else "OUTPOST / REFINERY"
			if building:
				title = ("OUTPOST" if site.outpost else "BUILD") + "  %ds" % ceili(site.remaining)
			elif hovered:
				title += "  %d HP" % ceili(site.hp)
			if site.outpost or Commanders.peaceful("", site.ip):
				title = _stance(site.ip) + " / " + title
			_field_tag(p, title, _side(site.ip))


func _hostile_job(bot: UnitBase) -> String:
	if bot.state in ["ESCORT", "INTERCEPT"]:
		return bot.state
	if bot.state == "GUARD" and Commanders.allied("", bot.faction):
		return "REINFORCING"
	if not bot.tactic.is_empty():
		return bot.tactic.to_upper()
	if bot.engaging or bot.state == "ATTACK":
		return "ATTACK"
	if bot.patrol >= 0:
		return "PATROL"
	match bot.state:
		"SEEK_SILICA": return "SEEK"
		"RETURN_TO_REFINERY": return "HAUL"
		"HARVESTING", "UNLOADING": return bot.state
		_: return ""


func _fault(ops: FieldOperations) -> void:
	var hazard: SeismicLeviathan = ops.hazard
	var origin: Vector2 = hazard.center
	var scale_m: float = size.y / game.camera.size
	if not _frame.grow(10.0 * scale_m).has_point(game.screen(origin)):
		return
	var edge: PackedVector2Array = []
	var ground: PackedVector2Array = []
	var safe: PackedVector2Array = []
	var cracks: PackedVector2Array = []
	var progress: float = 1.0 - hazard.warning / SeismicLeviathan.WARNING
	var span: float = 1.0 if not OrbitUI.motion else smoothstep(0.05, 0.95, progress)
	for i: int in 65:
		var ray: Vector2 = Vector2.from_angle(i * TAU / 64.0)
		var point: Vector2 = origin + ray * SeismicLeviathan.RANGE
		var basalt: bool = ops.grid.basalt(ops.grid.cell_at(point))
		edge.append(game.screen(point, 0.12))
		if i > 0 and ops.vision.sees(point):
			var line: PackedVector2Array = safe if basalt else ground
			line.append(edge[i - 1])
			line.append(edge[i])
		if i % 4 != 1 or span < 0.02 or scale_m < 8:
			continue
		var offset: float = 1.6 + fposmod(i * 1.74, 2.4)
		var prev: Vector2 = origin + ray * offset
		for j: int in 4:
			var side: float = sin(i * 12.7 + j * 3.7) * 0.42
			var step: Vector2 = origin + ray * (offset + (j + 1) * 0.93 * span) + ray.orthogonal() * side * span
			if not ops.vision.sees(step) or ops.grid.basalt(ops.grid.cell_at(step)):
				break
			cracks.append(game.screen(prev, 0.18))
			cracks.append(game.screen(step, 0.18))
			prev = step
	if not cracks.is_empty():
		draw_multiline(cracks, Color(INK, 0.80), clampf(scale_m * 0.10, 1.4, 4.0), true)
		draw_multiline(cracks, Color(ORANGE, 0.95 if progress > 0.67 else 0.64), 1.0, true)
	if not ground.is_empty():
		draw_multiline(ground, Color(INK, 0.93), 5, true)
		draw_multiline(ground, RED, 2.6, true)
		if hazard.warning < 2.0:
			draw_multiline(ground, CREAM, 1, true)
	if not safe.is_empty():
		draw_multiline(safe, Color(INK, 0.82), 4, true)
		draw_multiline(safe, MINT, 1.6, true)


func _structure_health(ops: FieldOperations, marked: Dictionary) -> void:
	var damaged: Array[BuildingBase] = []
	for plant: BuildingBase in ops.grid.buildings:
		if plant.remaining > 0.0 or plant.hp >= plant.max_hp or plant.hp <= 0.0 or marked.has(plant.world_pos):
			continue
		if plant == ops.structure:
			damaged.push_front(plant)
		else:
			damaged.append(plant)
	if damaged.is_empty():
		return
	if damaged.size() > 1 and not touch:
		var pointer: Vector2 = get_local_mouse_position()
		if not covers(pointer) and not game.minimap.has_point(pointer):
			var hovered: BuildingBase = ops.grid.at(ops.grid.cell_at(game.project(pointer)))
			if hovered in damaged and hovered != ops.structure:
				damaged.erase(hovered)
				damaged.insert(1 if damaged.front() == ops.structure else 0, hovered)
	# Reserve meters before captions so one long name cannot hide the next damaged site.
	var labels: Dictionary = {}
	for plant: BuildingBase in damaged:
		var roof: Vector2 = game.screen(plant.world_pos, plant.model.label_height())
		var base: Vector2 = game.screen(plant.world_pos)
		if not _frame.has_point(base) and not _frame.has_point(roof):
			continue
		var ratio: float = plant.hp / plant.max_hp
		var tint: Color = RED if plant.unstable or ratio < 0.4 else (ORANGE if ratio < 0.7 else MINT)
		var below: float = base.y + ops.grid.footprint(plant.code) * absf(game.camera.basis.z.y) * size.y / game.camera.size + 5.0
		for y: float in [roof.y - 9, roof.y - 19, roof.y + 1, roof.y - 29, below, below + 10, below + 20, roof.y - 39]:
			var p: Vector2 = Vector2(roof.x, y).round()
			for half: int in [23, 16]:
				var box: Rect2 = Rect2(p - Vector2(half + 2, 1), Vector2(half * 2 + 4, 8))
				if not _frame.encloses(box) or not label_free(box) or covers(p):
					continue
				_bar(p, half, ratio, tint)
				labels[plant] = p
				break
			if labels.has(plant):
				break
	var px: int = 18 if handheld else (16 if compact else 14)
	for plant: BuildingBase in labels:
		var p: Vector2 = labels[plant]
		var title: String = ("OUTPOST  " if plant.outpost else "") + "%d%%" % plant.hp_percent()
		var count: int = tags.size()
		for shift: int in [0, -7, 7]:
			_field_tag(p + Vector2(shift, 0), title, CREAM, px)
			if tags.size() > count:
				_bar_bounds.append(tags[-1])
				break


func _intakes(ops: FieldOperations) -> void:
	for index: int in range(ops.receipts.size() - 1, -1, -1):
		var slip: Dictionary = ops.receipts[index]
		var anchor: Vector2 = game.screen(slip.point, 6.0)
		if not _frame.has_point(anchor):
			continue
		var title: String = "INTAKE" if slip.loads == 1 else "%d LOADS" % slip.loads
		var text: String = "%s +%d   SHARE +%d" % [title, slip.raw, slip.share]
		var px: int = 18 if compact else 14
		var inset: float = ceilf(_mono_width[px] * text.length() * 0.5) + 15
		anchor.x = clampf(anchor.x, inset, size.x - inset)
		var count: int = tags.size()
		for rise: int in [0, 29, 58, 87, 116, 145]:
			_field_tag(anchor - Vector2(0, rise), text, MINT, px)
			if tags.size() > count:
				break
	for bot: UnitBase in ops.docks:
		if not bot.path.is_empty() or not HarvesterAI.assigned(ops, bot) or bot.cargo <= 0.0:
			continue
		var anchor: Vector2 = ops.bot_pixel(bot) - Vector2(0, _bar_lift(bot) + 10)
		if bot.state == "UNLOADING":
			var plant: BuildingBase = ops.docks[bot]
			var socket: Vector2 = game.camera.unproject_position(plant.model.discharge_socket())
			var side: float = 1.0 if anchor.x > socket.x else -1.0
			_field_tag(anchor + Vector2(57 * side, 0), "TRANSFER", MINT, 13)
			if label_free(Rect2(socket - Vector2.ONE * 9, Vector2.ONE * 18)):
				var phase: float = 1.0 - bot.timer / HarvesterAI.UNLOAD_TIME
				draw_circle(socket, 7, INK)
				draw_circle(socket, 3.5, MINT)
				draw_arc(socket, 7, -PI * 0.5, TAU * phase - PI * 0.5, 24, GOLD, 2, true)
		else:
			_field_tag(anchor, "IN QUEUE", GOLD, 13)


func _overlays() -> void:
	var ops: FieldOperations = game.ops
	_reserve_field(ops)
	if breach_visible():
		_fault(ops)
	if ops.build == "":
		_draw_orders()
	if is_instance_valid(ops.structure):
		_ring(ops.structure.world_pos, 1.35 * ops.grid.footprint(ops.structure.code), MINT)
	var marked: Dictionary = {}
	if not ops.forward.target.is_empty() and _capture_label(ops, ops.forward.target.pos, true):
		marked[ops.forward.target.pos] = true
	for point: Vector2 in ops.forward.holds:
		if ops.forward.target.get("pos") != point and _capture_label(ops, point, false):
			marked[point] = true
	_rival_status(ops, marked)
	_structure_health(ops, marked)
	if FieldOperations.kharos():
		_intakes(ops)
	_draw_freight(false)
	if not aiming:
		plans.draw_orders(false)
	if ops.events.site.is_finite():
		var beacon: Vector2 = game.screen(ops.events.site, 4.7)
		if _frame.grow(-20).has_point(beacon) and not covers(beacon) and not game.minimap.has_point(beacon):
			draw_circle(beacon, 18, Color(INK, 0.78))
			draw_arc(beacon, 18, 0, TAU, 40, Color(GOLD, 0.82), 1.2, true)
			_mark(7, beacon, 33, GOLD)
			_mark(7, beacon, 22, INK)
			_mark(7, beacon, 12, CREAM)
			if not aiming:
				var recover: bool = ops.events.completed == 1 and not GameState.planets.has_tech(GameState.planets.terrain_id)
				var label: String = "TECH  /  " + PlanetRun.TECH_NAMES[GameState.planets.terrain_id] if recover else ops.events.title()
				var anchor: Vector2 = beacon - Vector2(0, 21)
				for member: UnitBase in ops.squad.members:
					var d: Vector2 = (ops.bot_pixel(member) - anchor + Vector2(0, 14)).abs()
					if d.x < 54 + label.length() * 4 and d.y < 43:
						anchor.x += 88 + label.length() * 4 if beacon.x < size.x * 0.5 else -88 - label.length() * 4
						break
				_field_tag(anchor, label.to_upper(), MINT if recover else GOLD, 13)
	var finds: Expedition = ops.expedition
	for id: int in finds.known:
		var point: Vector2 = finds.points[id]
		var pixel: Vector2 = game.screen(point, 2.8)
		if not _frame.has_point(pixel) or covers(pixel) or game.minimap.has_point(pixel):
			continue
		var revealed: bool = ops.vision.sees(point)
		var title: String = Expedition.KINDS[finds.kinds[id]].to_upper() if revealed else "CACHE SIGNAL"
		if id in finds.stars:
			title = Expedition.STAR_NAMES[finds.stars.find(id)].to_upper() + " STAR"
			draw_circle(pixel, 13, INK)
			draw_arc(pixel, 13, 0, TAU, 28, GOLD, 1.6, true)
		if id == finds.drop:
			title = finds.sender() + "  /  " + Expedition.BOOSTS[finds.kit].to_upper()
			draw_circle(pixel, 13, INK)
			draw_circle(pixel, 13, MINT, false, 1.8, true)
		_mark(9, pixel, 19, GOLD)
		_mark(7, pixel, 9, GOLD)
		if not aiming:
			_field_tag(pixel - Vector2(0, 15 if id == finds.drop or id in finds.stars else 10), title, MINT if id == finds.drop else GOLD, 13)
	_orders_overlay(ops, false)
	for plant: BuildingBase in ops.grid.buildings:
		if marked.has(plant.world_pos) or (plant.remaining <= 0.0 and (not plant.outpost or plant.hp < plant.max_hp)):
			continue
		var pos: Vector2 = game.screen(plant.world_pos, plant.model.label_height())
		if not _frame.has_point(pos) or covers(pos) or game.minimap.has_point(pos):
			continue
		if plant.remaining > 0.0:
			var title: String = "OUTPOST" if plant.outpost else _titles[plant.code]
			var count: int = tags.size()
			_field_tag(pos, title + "   " + plant.build_text(), GOLD)
			if count < tags.size():
				var plate: Rect2 = tags[-1].grow(-3)
				var edge: Vector2 = Vector2(plate.position.x, plate.end.y)
				draw_line(edge, edge + Vector2.RIGHT * plate.size.x * plant.build_progress(), GOLD, 2)
		else:
			_field_tag(pos, "OUTPOST", MINT)
		if plant.hp < plant.max_hp and label_free(Rect2(pos - Vector2(34, 1), Vector2(68, 8))):
			_bar(pos, 32, plant.hp / plant.max_hp, MINT)
	_jobs()
	if OrbitUI.motion and ops.renderer.bedding.multimesh.visible_instance_count > 0:
		_bedding_dust(ops)
	for i: int in range(_contacts.size()):
		var member: UnitBase = _contacts[i]
		if member.carrier != null:
			continue
		if member.digging():
			var crystal: Vector2 = game.screen(ops.vein(member.mine), game.terrain.extraction_height(member.mine))
			var source: Vector2 = _pixels[i]
			if not _line_visible(source, crystal):
				continue
			var beam: Color = _unit_color(member)
			draw_line(source, crystal, Color(beam, 0.26), 6.0)
			draw_line(source, crystal, beam, 2.0)
			var glow: float = 4.0 + 1.4 * sin(member.cargo * 3.4) if OrbitUI.motion else 4.0
			_puff(crystal, glow * 4.0, KharosTerrain.MINERALS[KharosTerrain.biome])
			draw_circle(crystal, glow, CREAM)
	for wind: Dictionary in ops.battle.windups:
		if not is_instance_valid(wind.rig) or wind.rig.is_queued_for_deletion() or not is_instance_valid(wind.target) or not ops.spotted(wind.target):
			continue
		if not wind.rig.is_visible_in_tree() or not ops.vision.sees(wind.a) or not ops.vision.sees(wind.target.pos):
			continue
		var tip := game.camera.unproject_position(wind.rig.muzzle(true))
		var heavy: bool = wind.rig.model_name == "BastionTank"
		var charge: float = wind.progress if OrbitUI.motion else 0.75
		var radius := clampf(size.y / game.camera.size * (0.32 if heavy else 0.19), 1.6, 8.0)
		draw_circle(tip, radius + 1.0, Color(INK, 0.76))
		draw_arc(tip, radius, -PI * 0.5, TAU * charge - PI * 0.5, 14, wind.color, 1.7, true)
		draw_circle(tip, radius * 0.56 * charge, CREAM)
	if not ops.battle.reactions.is_empty():
		_reactions(ops)
	elif not ops.battle.shots.is_empty():
		_gunfire(ops)
	_draw_bars()
	if _vault_time > 0.0:
		_vault_signal()
	if ops.build != "":
		_placement(ops)


func _puff(at: Vector2, radius: float, color: Color) -> void:
	var extent: Vector2 = Vector2.ONE * radius
	draw_texture_rect(_flare, Rect2(at - extent, extent * 2.0), false, color)


func _bedding_dust(ops: FieldOperations) -> void:
	var batch: UnitRenderer.Batch = ops.renderer.bedding
	var color: Color = KharosTerrain.CREST[KharosTerrain.biome].lightened(0.35)
	for i: int in batch.multimesh.visible_instance_count:
		var pose: Transform3D = batch.poses[i]
		var point: Vector2 = game.camera.unproject_position(pose.origin)
		var strength: float = pose.basis.y.length() * 1.65
		var extent: Vector2 = Vector2(1.7, 0.95) * (size.y / game.camera.size) * (0.5 + strength)
		draw_texture_rect(_flare, Rect2(point - extent, extent * 2.0), false, Color(color, strength))


# Return the urgency of damage to our own crew. This uses victim state
# only, so losing sight of the shooter can never give away its bearing.
func _danger(hit: Dictionary, ops: FieldOperations) -> int:
	if hit.destroyed:
		return 2 if hit.own_loss else 0
	if hit.has("victim"):
		if not is_instance_valid(hit.victim):
			return 0
		var unit := hit.victim as UnitBase
		if not unit or not unit.faction.is_empty() or unit.hostile() or unit.hp <= 0.0:
			return 0
		return 2 if unit.hp <= unit.maximum * 0.3 else 1
	var plant := ops.grid.at(ops.grid.cell_at(hit.point))
	if plant and plant.world_pos == hit.point and plant.hp > 0.0:
		return 2 if plant.hp <= plant.max_hp * 0.3 else 1
	return 0


func _receipt(lines: PackedVector2Array, colors: PackedColorArray, at: Vector2, incoming: int, reach: float, fade: float) -> void:
	var span := clampf(1.82 * reach, 12.0, 59.0)
	var tone := Color("ff8466" if incoming else "81ffdd", minf(1.0, fade * 2.3))
	# Outgoing ticks converge at the target. Incoming bites enclose the lower
	# corners of the silhouette, leaving the health row and gun clear.
	for side: int in [-1, 1]:
		var start := at + Vector2(span * side, span * 0.76)
		var bounds := Rect2(start - Vector2(10, 9), Vector2(20, 20))
		if _bar_bounds.any(func(box: Rect2) -> bool: return box.intersects(bounds)):
			continue
		if incoming:
			lines.append(start - Vector2(0, 5))
			lines.append(start + Vector2(0, 5))
			lines.append(start + Vector2(0, 5))
			lines.append(start + Vector2(-side * 8, 5))
			colors.append(tone)
			if incoming > 1:
				lines.append(start + Vector2(side * 5, -2))
				lines.append(start + Vector2(side * 5, 6))
				colors.append(tone)
		else:
			lines.append(start - Vector2(side * 3, 3))
			lines.append(start + Vector2(side * 7, 7))
			lines.append(start + Vector2(side * 7, 1))
			lines.append(start + Vector2(side * 10, 4))
			colors.append(tone)
		colors.append(tone)


func _victim_edge(lines: PackedVector2Array, colors: PackedColorArray, at: Vector2, grade: int, fade: float) -> void:
	var area := _frame.grow(-13)
	if deck.size.x > size.x * 0.45:
		area.end.y = minf(area.end.y, deck.position.y - 14)
	var center := area.get_center()
	var direction := (at - center) / area.size
	if direction.is_zero_approx():
		direction = Vector2.RIGHT
	var edge := center + area.size * direction / (2.0 * direction.abs()[direction.abs().max_axis_index()])
	var side := Vector2.DOWN if absf(direction.x) >= absf(direction.y) else Vector2.RIGHT
	var inside := side.orthogonal()
	if inside.dot(edge - center) > 0.0:
		inside *= -1.0
	for i: int in 15:
		var point := edge + side * (i / 2 if i % 2 == 0 else -(i + 1) / 2) * 24.0
		var bounds := Rect2(point - Vector2(10, 10), Vector2(20, 20)).expand(point + side * 23).expand(point - side * 23)
		if not _frame.encloses(bounds) or not label_free(bounds) or covers(point):
			continue
		for wing: int in [-1, 1]:
			lines.append(point + side * wing * 23)
			lines.append(point + side * wing * 6)
			lines.append(point + side * wing * 6)
			lines.append(point + inside * 7)
			colors.append(Color("ff7456", fade))
			colors.append(Color("ffe7bb" if grade > 1 else "ff7456", fade))
		return


func _reactions(ops: FieldOperations) -> void:
	var reach: float = clampf(size.y / game.camera.size, 6.0, 48.0)
	var overview: float = smoothstep(25.0, 54.0, game.camera.size)
	var sparks: PackedVector2Array = []
	var colors: PackedColorArray = []
	var cues: PackedVector2Array = []
	var ink: PackedColorArray = []
	var seen: Dictionary = {}
	var bursts: int = 0
	var basin := FieldOperations.kharos()
	var risk := -1.0
	var danger_at: Vector2
	var grade := 0
	var alert_alpha := 0.0
	for index: int in range(ops.battle.reactions.size() - 1, -1, -1):
		var event: Dictionary = ops.battle.reactions[index]
		var live: bool = ops.vision.sees(event.point)
		if not live and not event.own_loss:
			continue
		var at: Vector2 = game.camera.unproject_position(event.origin)
		var incoming := _danger(event, ops) if basin else 0
		if incoming and event.age < CombatUnitAI.HIT_TIME:
			var weight: float = incoming + event.intensity - event.age
			if weight > risk:
				risk = weight
				danger_at = at
				grade = incoming
				alert_alpha = 1.0 - smoothstep(0.20, CombatUnitAI.HIT_TIME, event.age)
		if not _frame.grow(reach * 5).has_point(at):
			continue
		# A volley hitting one chassis needs a single readable cue. A kill takes precedence.
		if seen.has(event.origin):
			continue
		seen[event.origin] = true
		var age: float = event.age
		var lost: bool = event.destroyed
		var radius: float = reach * (0.72 + 0.55 * event.intensity)
		var fade: float = maxf(0.0, 1.0 - age / (CombatUnitAI.BLAST_TIME if lost else CombatUnitAI.HIT_TIME))
		if not live:
			# Project only the recorded pose. No world light, attacker, or fresh terrain samples.
			var echo: float = 1.0 - smoothstep(0.22, 0.68, age)
			if echo > 0.0:
				_fracture(cues, ink, at, age, echo, reach, overview)
				_puff(at, radius * 1.5, Color(ORANGE, echo * 0.8))
			if event.height >= 5.0 and OrbitUI.motion:
				var fall: float = minf(1.0, age / CombatUnitAI.AIR_FALL)
				var ember: Vector3 = event.origin - Vector3.UP * (event.height * fall * fall)
				var landing: float = maxf(0.0, age - CombatUnitAI.AIR_FALL)
				_puff(game.camera.unproject_position(ember), radius * (0.36 + landing * 3.0), Color(ORANGE, 1.0 - smoothstep(0.0, 0.34, landing)))
			continue
		if lost:
			_fracture(cues, ink, at, age, fade, reach, overview)
		elif event.has("attacker") and ops.vision.sees(event.attacker):
			var bearing: Vector2 = at.direction_to(game.camera.unproject_position(event.muzzle))
			_hit_bearing(cues, ink, at, bearing, fade, reach, overview, game.screen(event.attacker, 1.3))
		if basin and not lost and (incoming or event.get("confirmed", false)):
			_receipt(cues, ink, at, incoming, reach, fade)
		if not OrbitUI.motion:
			_puff(at, radius * (1.5 if lost else 0.8), Color(ORANGE if lost else CREAM, 0.75 * fade))
			continue
		if lost:
			var distant: bool = overview > 0.7 or bursts >= 8
			_blast(event, at, radius, fade, overview, distant)
			if age < 0.56:
				_ejecta(event, sparks, colors, distant)
				bursts += 1
			continue
		if basin:
			# The physical shower belongs to the rig. Keep just a small hot
			# point here so guns and the danger brackets remain legible.
			_puff(at, radius * (0.54 + event.intensity * 0.44) * fade, Color("ff9942", 0.72 * fade))
			continue
		_puff(at, radius * fade, Color("ff7336", 0.72 * fade))
		# Hot fragments radiate from the impact independently of the weapon trail.
		var light: float = maxf(0.0, 1.0 - age / CombatUnitAI.HIT_TIME)
		if light <= 0.0:
			continue
		var count: int = 3 if overview > 0.7 else 5
		for i: int in count:
			var axis: Vector2 = Vector2.from_angle(event.angle + i * 2.4)
			var stretch: float = radius * 1.92 * (0.75 + i % 4 * 0.14)
			var tip: Vector2 = at + axis * stretch * (1.0 - light * light * 0.87)
			tip.y += radius * age * age * 3.0
			sparks.append(tip)
			sparks.append(tip - axis * light * stretch * 0.28)
			colors.append(Color(ORANGE if i % 2 else CREAM, light))
	if grade:
		_victim_edge(cues, ink, danger_at, grade, alert_alpha)
	if not sparks.is_empty():
		draw_multiline_colors(sparks, colors, clampf(reach * 0.065, 1.0, 2.6), true)
	if not ops.battle.shots.is_empty():
		_gunfire(ops)
	if not cues.is_empty():
		var shadow: PackedColorArray = []
		for color: Color in ink:
			shadow.append(Color(INK, minf(1.0, color.a * 1.14)))
		draw_multiline_colors(cues, shadow, 5.0, true)
		draw_multiline_colors(cues, ink, 2.25, true)


func _hit_bearing(lines: PackedVector2Array, colors: PackedColorArray, at: Vector2, bearing: Vector2, fade: float, reach: float, overview: float, shooter: Vector2) -> void:
	if bearing.is_zero_approx():
		return
	var preferred: float = clampf(reach * 1.55, 11.0, 42.0)
	var wing: float = lerpf(7.0, 5.0, overview)
	var flank: Vector2 = bearing.orthogonal()
	var half: Vector2 = Vector2(1.47, 1.13) * size.y / game.camera.size
	var source: Rect2 = Rect2(shooter - half, 2.0 * half)
	var apex: Vector2 = at + bearing * preferred
	for attempt: int in 2:
		var tip: Vector2 = flank * 2.75
		var spread: Vector2 = flank * (wing + 2.75)
		var bounds: Rect2 = Rect2(-tip, Vector2.ZERO).expand(tip).expand(bearing * wing + spread).expand(bearing * wing - spread).grow(2.5)
		var found: bool = false
		for i: int in 15:
			var distance: float = preferred + (i / 2 if i % 2 == 0 else -(i + 1) / 2) * 3.0
			if distance < 3.0 or distance >= at.distance_to(shooter):
				continue
			var candidate: Vector2 = at + bearing * distance
			var box: Rect2 = Rect2(candidate + bounds.position, bounds.size)
			if source.intersects(box):
				continue
			found = true
			for bar_box: Rect2 in _bar_bounds:
				if box.intersects(bar_box):
					found = false
					break
			if found:
				apex = candidate
				break
		if found:
			break
		wing = 4.0
	var tint: Color = Color("ffdf94", minf(1.0, fade * 2.2))
	for side: int in [-1, 1]:
		lines.append(apex + flank * side * 2.75)
		lines.append(apex + flank * side * (wing + 2.75) + bearing * wing)
		colors.append(tint)


func _fracture(lines: PackedVector2Array, colors: PackedColorArray, at: Vector2, age: float, fade: float, reach: float, overview: float) -> void:
	var spread: float = smoothstep(0.0, 0.36, age) if OrbitUI.motion else 0.4
	var radius: float = clampf(reach * 1.4, 14.0, 33.0) * (0.9 + spread * 0.34)
	var alpha: float = minf(1.0, fade * 2.2) * lerpf(0.88, 1.0, overview)
	for i: int in 4:
		var spoke: Vector2 = Vector2.from_angle(PI * (0.25 + 0.5 * i))
		lines.append(at + spoke * radius * (0.1 + 0.16 * spread))
		lines.append(at + spoke * radius * 0.68)
		colors.append(Color(CREAM, alpha))
		lines.append(at + spoke * radius * 0.89)
		lines.append(at + spoke * radius * 1.15)
		colors.append(Color("ff853a", alpha))


func _spark(origin: Vector3, travel: Vector2, height: float, phase: float) -> Vector3:
	var arc: float = phase * (height * (1.0 - phase) - 0.45)
	return origin + Vector3(travel.x, 0, travel.y) * (phase * (2.0 - phase)) + Vector3.UP * arc


func _ejecta(event: Dictionary, sparks: PackedVector2Array, colors: PackedColorArray, distant: bool) -> void:
	var weight: float = 0.72 + 0.55 * event.intensity
	for i: int in (5 if distant else 12):
		var phase: float = 0.08 + event.age / (0.37 + (i * 3 % 8) * 0.033)
		if phase >= 1.0:
			continue
		var travel: Vector2 = Vector2.from_angle(event.angle + i * 2.4) * weight * (2.45 + (i % 5) * 0.51)
		var lift: float = weight * (2.8 + (i % 6) * 0.95)
		var head: Vector3 = _spark(event.origin, travel, lift, phase)
		if not game.ops.vision.sees(Vector2(head.x, head.z)):
			continue
		var tail: Vector3 = _spark(event.origin, travel, lift, maxf(0.0, phase - (0.10 + 0.022 * (i % 4))))
		sparks.append(game.camera.unproject_position(head))
		sparks.append(game.camera.unproject_position(tail))
		colors.append(Color(ORANGE if i % 2 else CREAM, 1.0 - smoothstep(0.20, 1.0, phase)))


func _blast(event: Dictionary, at: Vector2, radius: float, fade: float, overview: float, distant: bool) -> void:
	var age: float = event.age
	var air: bool = event.height >= 5.0
	var impact: float = age - CombatUnitAI.AIR_FALL if air else age
	if impact >= 0.0 and impact < 0.44:
		var pressure: float = 1.0 - impact / 0.44
		_ring(event.point, 0.85 + (1.0 - pressure * pressure) * lerpf(3.8, 2.0, overview), Color(ORANGE, pressure * 0.88))
		if air:
			_puff(game.screen(event.point, 0.18), radius * 1.7, Color(ORANGE, pressure))
	# Grit settles close to the impact. Smoke rises and travels with the planetary wind.
	var wind: Vector2 = game.terrain.wind
	if impact >= 0.0 and impact < 0.68 and not FieldOperations.kharos():
		var settling: float = impact / 0.68
		for i: int in 6:
			var ray: Vector2 = Vector2.from_angle(event.angle + i * TAU / 6.0)
			var grit: Vector2 = event.point + ray * (0.6 + 3.4 * sqrt(settling)) + wind * impact * 0.38
			if game.ops.vision.sees(grit):
				var lift: float = 1.8 * settling * (1.0 - settling)
				_puff(game.screen(grit, lift), radius * (0.9 + settling), Color("e6ad7d", 0.65 * (1.0 - settling)))
	for j: int in 4:
		var offset: Vector2 = Vector2.from_angle(event.angle + j * 2.4) * (0.65 + age * 1.2)
		var plume: Vector2 = event.point + offset + wind * age * (1.25 + 0.28 * j)
		if not game.ops.vision.sees(plume):
			continue
		var smoke: Vector3 = game.ground(plume)
		smoke.y = maxf(smoke.y + 0.1, event.origin.y + age * (1.3 + j * 0.58))
		_puff(game.camera.unproject_position(smoke), radius * (1.1 + age * 1.35), Color("1d1922", minf(0.98, 1.7 * fade) * (1.0 - 0.52 * overview)))
	var heat: float = 1.0 - smoothstep(0.04, 0.49, age)
	if heat <= 0.0:
		return
	_puff(at, radius * (2.2 + heat), Color("ff641d", heat))
	var seed_index: int = int(event.angle * 4.0)
	for j: int in (2 if distant else 4):
		var phase: float = (age - 0.017 * j) / (0.39 + 0.044 * j)
		if phase < 0.0 or phase >= 1.0:
			continue
		var ray: Vector2 = Vector2.from_angle(event.angle + j * 2.4)
		var drift: Vector2 = ray * (0.17 + 1.62 * phase) * (0.63 + 0.17 * j) + wind * age * age * 1.9
		if not game.ops.vision.sees(event.point + drift):
			continue
		var lift: float = phase * (0.97 + 0.39 * j) - 0.15 * j
		var center: Vector2 = game.camera.unproject_position(event.origin + Vector3(drift.x, lift, drift.y))
		var extent: Vector2 = Vector2.ONE * radius * (0.51 + 0.87 * sin(PI * pow(phase, 0.64))) * (1.0 - 0.12 * j)
		var hot: float = 1.0 - smoothstep(0.16, 0.98, phase)
		var tint: Color = Color("ff6022").lerp(Color.WHITE, hot)
		tint.a = hot * (1.0 - 0.40 * overview) * (1.0 if j == 0 else smoothstep(0.0, 0.09, phase))
		var tile: int = (seed_index + j) % 4
		var uv: Rect2 = Rect2(128 * (tile % 2), 128 * (tile / 2), 128, 128)
		draw_texture_rect_region(EMBERS, Rect2(center - extent, extent * 2.0), uv, tint)


func _pressure(shot: Dictionary, light: float, reach: float) -> void:
	var foot: Vector2 = Vector2(shot.muzzle.x, shot.muzzle.z)
	var heading: Vector2 = foot.direction_to(shot.b)
	if heading.is_zero_approx():
		return
	var age: float = 1.0 - light
	var dust: Color = KharosTerrain.CREST[KharosTerrain.biome].lightened(0.28)
	for i: int in [-2, -1, 1, 2]:
		var aim: Vector2 = heading.rotated(i * 0.74)
		var point: Vector2 = foot + aim * (0.32 + 2.9 * sqrt(age)) + game.terrain.wind * age * 0.23
		if game.ops.vision.sees(point):
			var pixel: Vector2 = game.screen(point, 0.12 + light * age * 0.8)
			_puff(pixel, reach * (0.64 + 0.78 * age), Color(dust, light * (0.6 - 0.1 * absf(i))))


func _gunfire(ops: FieldOperations) -> void:
	var overview: float = smoothstep(30.0, 68.0, game.camera.size)
	var reach: float = clampf(size.y / game.camera.size, 10.0, 42.0)
	var beams: Array[PackedVector2Array] = [PackedVector2Array(), PackedVector2Array(), PackedVector2Array()]
	var tints: Array[PackedColorArray] = [PackedColorArray(), PackedColorArray(), PackedColorArray()]
	var halos: Array[PackedColorArray] = [PackedColorArray(), PackedColorArray(), PackedColorArray()]
	var flashes: Array[PackedFloat32Array] = [PackedFloat32Array(), PackedFloat32Array(), PackedFloat32Array()]
	for shot: Dictionary in ops.battle.shots:
		if not ops.vision.sees(shot.a) or not ops.vision.sees(shot.b):
			continue
		var a: Vector2 = game.camera.unproject_position(shot.muzzle)
		var b: Vector2 = game.camera.unproject_position(shot.contact)
		if not _line_visible(a, b):
			continue
		var light: float = shot.life / shot.duration
		var gun: int = 0 if shot.report == "snap" else (2 if shot.report == "siege" else 1)
		if gun < 2 and overview > 0.0 and ops.battle.shots.size() >= 5 and not shot.convert and shot.get("discharge", 0) > 0:
			light = maxf(0.0, light - (1.0 - light) * overview * (1.6 if gun == 0 else 0.85))
			if light == 0.0:
				continue
		if gun == 2 and OrbitUI.motion:
			_pressure(shot, light, reach)
		if shot.convert:
			var radius: float = clampf(size.y / game.camera.size * 1.7, 9.0, 65.0)
			var turn: float = (1.0 - light) * PI if OrbitUI.motion else 0.0
			for angle: float in [turn, turn + PI]:
				draw_arc(b, radius, angle, angle + PI * 0.82, 16, Color(shot.color, light), 3, true)
		beams[gun].append(a)
		beams[gun].append(b)
		tints[gun].append(Color(shot.color, minf(1, light * 2.5)))
		halos[gun].append(Color(shot.color, lerpf(0.34, 0.18, overview) * light))
		flashes[gun].append(light)
	for gun: int in 3:
		if beams[gun].is_empty():
			continue
		var weight: float = [0.56, 1.0, 1.64][gun]
		draw_multiline_colors(beams[gun], halos[gun], weight * lerpf(9.0, 5.0, overview))
		draw_multiline_colors(beams[gun], tints[gun], maxf(1.2, weight * lerpf(2.5, 1.65, overview)), true)
		for i: int in flashes[gun].size():
			var a: Vector2 = beams[gun][i * 2]
			var b: Vector2 = beams[gun][i * 2 + 1]
			var light: float = flashes[gun][i]
			var flash: float = light * light
			var axis: Vector2 = a.direction_to(b)
			var core: float = clampf(reach * 0.16, 2.0, 6.0) * sqrt(weight)
			_puff(a, reach * light * weight, tints[gun][i])
			_puff(b, reach * light * 0.7 * sqrt(weight), tints[gun][i])
			draw_circle(a, core * flash, CREAM)
			draw_circle(b, core * light, CREAM)
			if gun == 2 and flash > 0.02 and not axis.is_zero_approx():
				var spread: float = reach * 0.75 * (flash if OrbitUI.motion else 0.65)
				draw_set_transform(a)
				for side: int in [-1, 1]:
					var tip: Vector2 = axis.rotated(side * 1.12) * spread
					draw_colored_polygon(PackedVector2Array([Vector2.ZERO, tip, axis * spread * 0.61]), Color(ORANGE, light * 0.83))
					draw_line(Vector2.ZERO, tip, Color(CREAM, light), 2.2, true)
				draw_set_transform(Vector2.ZERO)
			if not OrbitUI.motion:
				continue
			if gun == 1:
				for side: int in [-1, 1]:
					draw_line(a, a + axis.rotated(0.75 * side) * reach * flash * 0.44, CREAM, 1.8, true)
			draw_line(a, a + axis * flash * reach * 0.65 * weight, CREAM, 1.6 * weight, true)
			var front: Vector2 = b.lerp(a, flash)
			draw_line(front, front + (b - front).limit_length(11 * weight), CREAM, 1.7 * weight, true)


func _turret_arc(point: Vector2, reach: float, preview: bool, blocked: bool = false) -> void:
	var center_at: Vector2 = game.screen(point, 0.18)
	var radius: float = reach * size.y / game.camera.size
	if not _frame.grow(radius + 16.0).has_point(center_at):
		return
	var lines: PackedVector2Array = []
	var steps: int = 192 if radius > 220.0 else 96
	var spoke: int = steps >> 3
	var previous: Vector2 = game.screen(point + Vector2.RIGHT * reach, 0.18)
	for i: int in range(1, steps + 1):
		var offset: Vector2 = Vector2.from_angle(TAU * i / steps)
		var at: Vector2 = game.screen(point + offset * reach, 0.18)
		if ((preview and not blocked) or i % 4 != 0) and _line_visible(previous, at):
			lines.append(previous)
			lines.append(at)
		if preview and i % spoke == 0:
			lines.append(at)
			lines.append(at + at.direction_to(center_at) * clampf(radius * 0.045, 3.0, 7.0))
		previous = at
	if not lines.is_empty():
		var tint: Color = RED if blocked else (MINT if preview else SKY)
		draw_multiline(lines, Color(INK, 0.48), 2.5, true)
		draw_multiline(lines, Color(tint, 0.96 if preview else 0.75), 1.2, true)


func _site_readout(ops: FieldOperations, title: String, subtitle: String, tint: Color) -> void:
	var left := game.minimap.end.x + 14 if compact or raised_map else deck.position.x
	var available := wheel_rect().position.x - left - 6
	var width := minf(available, 476)
	var height := 104 if handheld else 83
	var box := Rect2(left + (available - width) * 0.5, deck.position.y - height - 6, width, height)
	var origin := box.get_center()
	var price := ops.grid.cost(ops.build)
	var projected := ops.grid.power_after(ops.build)
	var cost := "%d CR   /   %+d → %+d MW" % [price, GameState.power_mw, projected]
	OrbitUI.plate(self, box, Color("10151dfa"), tint)
	bar._text(origin - Vector2(0, 20 if handheld else 17), width - 18, title, tint, 22 if handheld else 17)
	bar._text(origin + Vector2(0, 7), width - 18, subtitle, CREAM, 19 if handheld else 15)
	bar._text(origin + Vector2(0, 37 if handheld else 30), width - 18, cost, ORANGE if projected < 0 or price > GameState.credits else MINT, 19 if handheld else 14, MONO)


func _site_marks(ops: FieldOperations, denial: String, footprint: PackedVector2Array) -> void:
	var p := ops.grid.center(ops.cursor)
	if not _frame.has_point(game.screen(p)):
		_site_readout(ops, "Site outside view", "Return to inspect before placing", GOLD)
		return
	var span := ops.grid.footprint(ops.build)
	var bare := ops.grid.needs_pad(ops.build, ops.cursor)
	var tint := RED if denial else (ORANGE if bare else MINT)
	draw_polyline(footprint, INK, 5, true)
	draw_polyline(footprint, tint, 2.5, true)
	if denial:
		for pair: Vector2i in [Vector2i(0, 2), Vector2i(1, 3)]:
			draw_line(footprint[pair.x], footprint[pair.y], INK, 4)
			draw_line(footprint[pair.x], footprint[pair.y], RED, 2)
		var short := {
			"Another structure occupies this site.": "Another structure is here",
			"Build within two tiles of a powered building.": "Stay within 2 tiles of power",
			"Keep the site at least 6 m inside the sector.": "Stay 6 m inside the sector",
			"Choose open basalt near a deposit, clear of rocks and relays.": "Find open basalt near ore",
			"Recover the cache before building here.": "Recover the cache first"
		}
		var explanation: String = short.get(denial, denial)
		if denial.begins_with("Need ") and denial.ends_with("credits."):
			explanation = "Need %d more CR" % (ops.grid.cost(ops.build) - GameState.credits)
		_site_readout(ops, "Blocked", explanation, RED)
		return
	var rise := ops.grid.site_relief(ops.cursor, span)
	var title := "Bare · −40% HP + decay" if bare else ("Pad included" if ops.build == "Outpost" else ("Paving" if ops.build in GridBuilder.PAVING else "Paved"))
	var line := "%d×%d  ·  %.2f m rise" % [span, span, rise]
	if span > 1:
		var heading := ops.approach(p)
		if heading == Vector2.ZERO:
			line += "  ·  Tight lane"
			tint = ORANGE
		elif not heading.is_finite():
			line += "  ·  Check lane"
		else:
			var start := p + heading * 8
			var end := p + heading * 5
			var edge := heading.orthogonal() * 1.1
			for signum: int in [-1, 1]:
				var a := game.screen(start + signum * edge, 0.15)
				var b := game.screen(end + signum * edge, 0.15)
				draw_line(a, b, INK, 4)
				draw_line(a, b, MINT, 2)
			_chevron(end, -heading, MINT)
			line += "  ·  Open lane"
	if ops.grid.power_after(ops.build) < 0:
		title = "Bare · −40% HP · Low MW" if bare else title + "  ·  Low power"
		tint = ORANGE
	_site_readout(ops, title, line, tint)


func _placement(ops: FieldOperations) -> void:
	var grid: GridBuilder = ops.grid
	var lines: PackedVector2Array = []
	var c: Vector2i = grid.cell_at(game.focus)
	var refresh: bool = ops.build == "Outpost" and (Time.get_ticks_msec() > next_check or (last_sector - c).length_squared() > 25)
	if refresh:
		next_check = Time.get_ticks_msec() + 450
		last_sector = c
		build_markers.clear()
	for x: int in range(c.x - 17, c.x + 18):
		for z: int in range(c.y - 17, c.y + 18):
			var cell: Vector2i = Vector2i(x, z)
			if not grid.basalt(cell) or grid.at(cell) != null:
				continue
			var pos: Vector2 = grid.center(cell)
			if not ops.vision.explored(pos):
				continue
			if refresh and ops.vision.sees(pos) and ops.forward.reason(cell).is_empty():
				build_markers.append(pos)
			var corner: Vector2 = game.screen(pos - Vector2.ONE, 0.12)
			lines.append_array(PackedVector2Array([corner, game.screen(pos + Vector2(1,-1), 0.12), corner, game.screen(pos + Vector2(-1,1), 0.12)]))
	if lines.size() > 0:
		draw_multiline(lines, Color(CREAM, 0.38), 1)
	var denial: String = ops.reason(ops.cursor) if ops.ghost.visible else ""
	if ops.build == "PulseTurret":
		var reach: float = GameState.units_buildings.buildings.PulseTurret.range_m
		for tower: BuildingBase in grid.buildings:
			if tower.code == "PulseTurret":
				_turret_arc(tower.world_pos, reach, false, not ops.turret_ready(tower))
		if ops.ghost.visible:
			_turret_arc(grid.center(ops.cursor), reach, true, not denial.is_empty())
	if ops.build == "Outpost":
		for point: Vector2 in build_markers:
			if ops.ghost.visible and point.distance_to(grid.center(ops.cursor)) < 4.0:
				continue
			_mark(7, game.screen(point, 0.26), 12, MINT)
	elif ops.build != "ConcreteSlab":
		var site: Vector2 = ops.opening.suggest(ops.build, game.focus)
		if site.is_finite() and (not ops.ghost.visible or grid.cell_at(site) != ops.cursor and not FieldOperations.kharos()) and ops.reason(grid.cell_at(site)).is_empty():
			var edge: PackedVector2Array = []
			for d: Vector2 in [Vector2(-1,-1), Vector2(1,-1), Vector2.ONE, Vector2(-1,1), Vector2(-1,-1)]:
				edge.append(game.screen(site + d * grid.footprint(ops.build), 0.25))
			draw_colored_polygon(edge, Color(MINT, 0.14))
			draw_polyline(edge, Color(MINT, 0.92), 2, true)
			var marker_at: Vector2 = game.screen(site, 0.35)
			_mark(7, marker_at, 18, MINT)
			_field_tag(marker_at - Vector2(0, 10), "SUGGESTED" if FieldOperations.kharos() else "AEGIS SITE", MINT)
	if not ops.ghost.visible:
		if FieldOperations.kharos() and touch:
			_site_readout(ops, "Tap a site", "Review before choosing Place", GOLD)
		return
	var unpaved := grid.needs_pad(ops.build, ops.cursor)
	var tint: Color = RED if denial != "" else (ORANGE if unpaved else MINT)
	var footprint: PackedVector2Array = []
	for corner: Vector2 in [Vector2(-1,-1), Vector2(1,-1), Vector2(1,1), Vector2(-1,1), Vector2(-1,-1)]:
		footprint.append(game.screen(grid.center(ops.cursor) + corner * grid.footprint(ops.build), 0.22))
	if FieldOperations.kharos():
		_site_marks(ops, denial, footprint)
		return
	draw_polyline(footprint, Color(INK, 0.56), 3.5, true)
	draw_polyline(footprint, tint, 1.8, true)
	var line: String = "Outpost / Pad + crawler" if ops.build == "Outpost" else "Place here"
	if unpaved:
		line = "Bare basalt / −40% HP + decay"
	if denial != "":
		line = denial
	var length: float = line.length() * 8.5 + 29
	var origin: Vector2 = game.screen(grid.center(ops.cursor), 0.22) - Vector2(length / 2.0, 0.0)
	for corner: Vector2 in footprint:
		origin.y = maxf(origin.y, corner.y + 12.0)
	origin = origin.clamp(Vector2(12, 159), Vector2(size.x - length - 12, deck.position.y - 50))
	OrbitUI.plate(self, Rect2(origin, Vector2(length, 32)), GLASS, tint)
	_label(origin + Vector2(14, 21), line, tint, 14)


func _portrait_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_add_class = event.shift_pressed


func _pick_class(code: String) -> void:
	var group: Array[UnitBase] = []
	for bot: UnitBase in game.ops.units:
		if bot.code == code and bot.faction.is_empty() and SquadOrders.available(bot):
			group.append(bot)
	if not group.is_empty():
		game.ops.select_group(group, _add_class)
	_add_class = false


func _medallion(code: String, p: Vector2, r: float, ratio: float, active: bool) -> void:
	var edge: Color = GOLD if active else Color("968164")
	var start: float = PI * 0.77
	var finish: float = PI * 2.23
	draw_circle(p + Vector2(0, 2), r + 2, Color("0d0e13"), true, -1, true)
	draw_circle(p, r, Color("242126"), true, -1, true)
	draw_arc(p, r, start, finish, 52, edge, 2, true)
	draw_arc(p, r - 3, start, finish, 52, Color(edge, 0.4), 1.0, true)
	draw_arc(p, r - 6, 3.6, 5.2, 24, Color(edge, 0.1), 5, true)
	var extent: Vector2 = Vector2.ONE * r * 1.07
	draw_texture_rect(icons.get(code, LOGO), Rect2(p - extent, extent * 2), false)
	if ratio >= 0:
		var tint: Color = RED if ratio < 0.3 else (GOLD if ratio < 0.65 else MINT)
		var bar: Rect2 = Rect2(p + Vector2(-0.82, 0.72) * r, Vector2(r * 1.64, 3.0))
		draw_rect(bar.grow(2), OrbitUI.NIGHT)
		draw_rect(Rect2(bar.position, bar.size * Vector2(clampf(ratio, 0.0, 1.0), 1)), tint)


func _fleet() -> void:
	var show_fleet: bool = not expanded and not aiming and game.ops.menu == "" and game.tape.is_empty() and not world.visible
	if compact and (game.notice_seconds > 0.0 or bar.queue_rect.has_area()):
		show_fleet = false
	var slot: int = 0
	var stride: int = 44 if compact else 47
	var edge := deck.end.x
	var columns := 7
	if FieldOperations.kharos():
		edge = wheel_rect().position.x - 6
		if compact:
			columns = maxi(1, floori((edge - game.minimap.end.x - 14) / stride))
	for i: int in BOTS.size():
		var key: BaseButton = portraits[i]
		if not show_fleet:
			key.hide()
			continue
		var code: String = BOTS[i]
		var count: int = 0
		var hp: float = 0.0
		var total: float = 0.0
		var active: bool = false
		for bot: UnitBase in game.ops.units:
			if bot.code == code and bot.faction.is_empty() and SquadOrders.available(bot):
				active = active or game.ops.squad.members.has(bot)
				count += 1
				hp += bot.hp
				total += bot.maximum
		if count == 0:
			key.hide()
			continue
		var p: Vector2 = Vector2(edge - 26 - stride * (slot % columns), deck.position.y - 26 - floorf(slot / float(columns)) * 49)
		slot += 1
		key.position = p - Vector2(22, 24)
		key.show()
		var hot: bool = key.is_hovered() or key.has_focus()
		if hot:
			p.y -= 4
		if active or hot:
			draw_arc(p, 23, 2.5, 6.93, 42, MINT if hot else GOLD, 2, true)
		_medallion(code, p, 20, hp / total, active or hot)
		var badge: Vector2 = p + Vector2(14, 6)
		draw_circle(badge, 9.0, OrbitUI.NIGHT)
		draw_string(MONO, badge + Vector2(-11, 4), str(count), HORIZONTAL_ALIGNMENT_CENTER, 22, 11, CREAM)

	army.visible = slot > 0
	if army.visible:
		var p: Vector2 = Vector2(edge - 26 - stride * (slot % columns), deck.position.y - 26 - floorf(slot / float(columns)) * 49)
		army.position = p - Vector2(22, 22)
		if army.is_hovered():
			p.y -= 3
		_emblem(24, p, 41, Color.WHITE)
		_emblem(4, p - Vector2(0, 5), 18, MINT if army.is_hovered() else GOLD)
		bar._text(p + Vector2(0, 11), 29, "ALL", CREAM, 10)


func _notice() -> void:
	var message: String = game.notice.left(71)
	var slide: float = 13.0 * pow(clampf((game.notice_seconds - 3.28) / 0.22, 0.0, 1.0), 2.0) if OrbitUI.motion else 0.0
	if compact and game.ops.menu == "":
		var origin: Vector2 = Vector2(game.minimap.end.x + 14, (bar.queue_rect.position.y if bar.queue_rect.has_area() else deck.position.y) - 60)
		var span: float = size.x - origin.x - 12
		if FieldOperations.kharos():
			span = wheel_rect().position.x - origin.x - 6
		origin.y += slide
		OrbitUI.plate(self, Rect2(origin, Vector2(span, 50)), GLASS, MINT)
		draw_multiline_string(MONO, origin + Vector2(12, 19), message, HORIZONTAL_ALIGNMENT_LEFT, span - 24, 13, 2, MINT)
		return
	if compact:
		return
	if game.ops.menu == "diplomacy" and game.notice.length() > 60 and " / " in game.notice:
		var lines: PackedStringArray = game.notice.split(" / ", true, 1)
		var span: float = mini(60, maxi(lines[0].length(), lines[1].length())) * 8.5 + 32
		var origin: Vector2 = Vector2(maxf(221, (tray.position.x + 205 - span) * 0.5), deck.position.y - 74)
		draw_rect(Rect2(origin, Vector2(span, 54)), GLASS)
		_label(origin + Vector2(16, 21), lines[0].left(60), CREAM, 14)
		_label(origin + Vector2(16, 41), lines[1].left(60), MINT, 14)
		return
	if not tray.size.is_zero_approx():
		message = message.left(60)
	var width: float = message.length() * 8.5 + 32
	var point: Vector2 = Vector2((size.x - width) / 2, deck.position.y - 56)
	if tray.intersects(Rect2(point, Vector2(width, 36))):
		point.x = maxf(221, tray.position.x - width - 18)
	if game.ops.menu == "" and point.x + width > deck.end.x - 312:
		point.x = maxf(221, deck.end.x - 316 - width)
	if bar.queue_rect.has_area() and point.x < bar.queue_rect.end.x or game.ops.menu in ["train", "build"]:
		point.y = (tray.position.y if tray.has_area() else bar.queue_rect.position.y) - 48.0
	point.y += slide
	OrbitUI.plate(self, Rect2(point, Vector2(width, 36)), GLASS, MINT)
	_label(point + Vector2(16, 23), message, MINT, 14)


func locate_cargo() -> void:
	if not cargo_key.visible or not is_instance_valid(_cargo_focus) or _cargo_focus.hp <= 0 or _cargo_focus.cargo <= 0:
		return
	_locate(_cargo_focus.carrier.pos if _cargo_focus.carrier else _cargo_focus.pos)


func _race_board(p: Vector2, run: PlanetRun) -> void:
	var rival: int = run.leading_rival()
	var cargo: int = 0
	for bot: UnitBase in game.ops.units:
		if bot.faction.is_empty() and bot.code == "CrawlerHarvester" and bot.hp > 0 and roundi(bot.cargo) > cargo:
			cargo = roundi(bot.cargo)
			_cargo_focus = bot
	var quota: int = run.chart.quota
	var final_load: bool = run.delivered[0] + cargo >= quota
	for i: int in 2:
		var id: int = 0 if i == 0 else rival
		var y: float = p.y + 42 + 19 * i
		if id < 0:
			_label(Vector2(p.x + 14, y + 5), "SOLO DELIVERY", CREAM, 13)
			continue
		var tint: Color = Commanders.COLORS[id]
		_label(Vector2(p.x + 14, y + 5), Commanders.NAMES[id].to_upper(), tint, 13, FACE)
		draw_string(MONO, Vector2(p.x + 70, y + 5), str(run.delivered[id]), HORIZONTAL_ALIGNMENT_RIGHT, 37, 14, CREAM)
		var bar_start: Vector2 = Vector2(p.x + 116, y - 3)
		var width: float = 112.0 / quota
		draw_rect(Rect2(bar_start, Vector2(112, 6)), Color("414048"))
		if i == 0 and cargo:
			draw_rect(Rect2(bar_start, Vector2(mini(quota, run.delivered[0] + cargo) * width, 6)), GOLD)
		draw_rect(Rect2(bar_start, Vector2(run.delivered[id] * width, 6)), tint)
	if not cargo:
		_label(p + Vector2(246, 48), "NEED", GOLD, 12, FACE)
		_label(p + Vector2(246, 66), "%d ORE" % (quota - run.delivered[0]), CREAM, 13)
		return
	_locate_key(cargo_key, p, MINT if final_load else GOLD, "FINAL" if final_load else "LOCATE", "%d ORE" % cargo, "Locate crawler with %d ore" % cargo)


func _locate_key(key: FieldKey, p: Vector2, accent: Color, title: String, subtitle: String, description: String) -> void:
	key.position = p + Vector2(236, 31)
	key.size = Vector2(96, 42)
	var hot: bool = not touch and key.is_hovered()
	draw_colored_polygon(OrbitUI.contour(key.get_rect(), 7), Color(accent, 0.24 if hot else 0.12))
	_emblem(2, p + Vector2(251, 51), 21, accent)
	_label(p + Vector2(266, 47), title, accent, 12, FACE)
	_label(p + Vector2(266, 64), subtitle, CREAM, 12)
	if "accessibility_name" in key:
		key.set("accessibility_name", description)


func _uplink() -> BuildingBase:
	var ops: FieldOperations = game.ops
	if ops.battle.challenge_ip:
		var b: BuildingBase = ops.forward._plant(ops.battle.challenge_post)
		if b:
			return b
	return Frontier.uplink_site(ops)


func locate_uplink() -> void:
	var site: BuildingBase = _uplink()
	if uplink_key.visible and site:
		_locate(site.world_pos)


func _hold_board(p: Vector2, run: PlanetRun) -> void:
	var ops: FieldOperations = game.ops
	var siege: bool = run.chart.path == Frontier.Path.SIEGE
	var status: String = Frontier.hold_status(ops, siege)
	var live: bool = Frontier.power_ready(ops, siege)
	var tint: Color = MINT if live else ORANGE
	var meter: Vector2 = p + Vector2(14, 33)
	draw_line(meter, meter + Vector2(206, 0), Color(tint, 0.18), 3)
	draw_line(meter, meter + Vector2(206.0 * run.uplink / run.hold_target(), 0), tint, 3)
	var flow: String = "CHARGING" if live else ("DECAY −½/s" if run.uplink > 0 else "OFFLINE")
	_label(p + Vector2(14, 50), "%d/%ds" % [int(run.uplink), run.hold_target()], CREAM, 15)
	_label(p + Vector2(113, 50), flow, tint, 13, FACE)
	var site: BuildingBase = _uplink()
	var warn: String = ops.battle.challenge_status() if siege else ""
	if site:
		var hold: Dictionary = ops.forward.holds.get(site.world_pos, {})
		if hold and ops.vision.sees(site.world_pos):
			warn = "Uplink contested" if hold.contested else "Capture in %ds" % ceili((1.0 - hold.progress) * ForwardBases.HOLD)
		uplink_key.visible = true
		_locate_key(uplink_key, p, ORANGE if warn else GOLD, "LOCATE", "UPLINK", "Locate uplink outpost. " + warn + " " + status)
	if warn:
		if live:
			status = warn
		elif ops.battle.challenge_left > 0.0:
			status += " · launch %ds" % ceili(ops.battle.challenge_left)
		tint = ORANGE
	_label(p + Vector2(14, 68), status, tint, 13 if status.length() > 24 else 15)


func _star_board(p: Vector2) -> void:
	var ops: FieldOperations = game.ops
	var finds: Expedition = ops.expedition
	var radar: String = "Radar on" if ops.battle.radar() else "Radar off"
	var linked: bool = finds.constellation()
	var count: int = mini(5, finds.owners.count(""))
	var goal: String = "%d/5 caches or %d/3 stars" % [count, finds.star_count()]
	if finds.star_count() == 3 and not linked and count < 5:
		goal = "%d/5 caches · need own star" % count
	_label(p + Vector2(14, 47), "%s · Tasks %d/2" % [radar, mini(2, ops.events.completed)], CREAM, 14)
	_label(p + Vector2(14, 66), goal, MINT if linked or count == 5 else GOLD, 14)
	stars_key.show()
	_locate_key(stars_key, p, GOLD, "CHART", "STARS", "Open the star chart. " + goal)


func status_frontier(p: Vector2, run: PlanetRun, clock: String) -> void:
	var last_haul: bool = run.racing and run.remaining <= 0.0
	var title: String = "LAST HAUL" if last_haul else run.chart.mode.to_upper()
	var phase: String = game.ops.events.pulse_phase()
	if phase and run.result.is_empty():
		if run.racing:
			title += "  %d" % run.chart.quota
		_label(p + Vector2(169, 25), "RIFT " + phase, CREAM, 12)
	else:
		title += "  ·  %d ORE" % run.chart.quota if run.racing else "   /   7"
	var dry: bool = not run.result and run.remaining <= 0.0
	if dry:
		clock = Frontier.clock(run.effective_left)
		if not last_haul and not phase:
			title = run.chart.mode.to_upper() + "   /   DRY"
	_label(p + Vector2(35, 25), title, GOLD, 14 if phase and run.racing else 16, FACE)
	_label(p + Vector2(272, 25), clock, RED if dry or run.clock_left < 90 else MINT, 15)


func _draw() -> void:
	if not game.is_node_ready():
		return
	var catalog := FieldOperations.kharos() and game.ops.menu in ["build", "train"]
	var lift := bar.catalog_offset(game.ops.menu == "train") if catalog and compact else 0.0
	if _map_lift != lift:
		_map_lift = lift
		_chart_layout()
	if not _settled and GameState.planets.result != "":
		_settled = true
		if not (world.visible and world.radio):
			world.open()
	if world.visible:
		world.queue_redraw()
	_prepare_field()
	var defense: SignalDefense = game.ops.defense
	signals_key.primary = defense.warning > 0 or defense.outage > 0
	signals_key.text = "OPS 6"
	if signals_key.primary:
		signals_key.text = ("! " if defense.warning > 0 else "X ") + "%ds" % ceili(defense.warning + defense.outage)
	elif not game.ops.signals.pilot.suggestion.is_empty():
		signals_key.text = "ASK 6"
		signals_key.primary = true
	elif game.ops.signals.pilot.automatic:
		signals_key.text = "TX %ds" % ceili(game.ops.signals.countdown)
	elif game.ops.signals.effect_left > 0:
		signals_key.text = "RX %ds" % ceili(game.ops.signals.effect_left)
	var current: String = NetworkSim.current_ip
	var local: bool = current == NetworkSim.home_ip
	var goal: int = game.goal
	var remote_goal: bool = current == game.ips[goal]
	var name_tag: String = game.TITLES[goal].to_upper()
	var parser: CommandParser = game.parser
	game.marker = Rect2()
	if not expanded and not aiming and game.ops.menu == "" and local and goal > 0 and parser.job.is_empty() and not (FieldOperations.kharos() and GameState.planets.result) and not (GameState.practice and game.lesson.guiding):
		var tag: Vector2 = game.screen(game.LOCATIONS[goal], 8.0) - Vector2(0, 27)
		var half: float = 25.0 + name_tag.length() * 4.5
		var bottom: float = deck.position.y - 92
		tag = tag.clamp(Vector2(half + 12, 94), Vector2(size.x - half - 12, bottom))
		if compact:
			var clear_y: float = 190 if folded else receiver.y + (96 if game.ops.opening.queue.is_empty() else 145)
			tag.y = maxf(tag.y, clear_y)
			tag.x = maxf(tag.x, game.minimap.end.x + half + 12)
			if touch and FieldOperations.kharos():
				tag.x = minf(tag.x, size.x - half - 68)
		else:
			if tag.x < 370 + half and tag.y < maxf(190, control_card.end.y + 24):
				tag.x = 370 + half
			if tag.x < game.minimap.end.x + half + 12:
				# Clear the 26 px pointer as well as the clickable plate.
				var ceiling := _chart_header(game.minimap).position.y - 32 if FieldOperations.kharos() else game.minimap.position.y - 69
				tag.y = minf(tag.y, ceiling)
		game.marker = Rect2(tag - Vector2(half, 16), Vector2(2 * half, 31))
	var show_threats: bool = game.tape.is_empty() and game.ops.menu != "plans" and (not compact or (game.ops.menu in ["", "build", "train"] and not expanded and not game.dispatch.opened))
	breach_key.visible = show_threats and breach_visible()
	var risk: Vector2 = _capture_risk() if show_threats else Vector2.INF
	damage_key.visible = show_threats and (risk.is_finite() or not reports.is_empty())
	var origin: Vector2 = Vector2(14, 94) if compact else Vector2(20, 80)
	var span: float = minf(337, size.x - (108 if game.dispatch.visible or game.ops.paused else 28))
	receiver.y = 176 if compact else 165
	next_alert.hide()
	var total := 0
	if FieldOperations.kharos() and (breach_key.visible or damage_key.visible):
		total = _alert_count()
		_alert_layout(origin, span, total)
	elif breach_key.visible:
		breach_key.position = origin
		breach_key.size = Vector2(span, 75)
		if game.marker.intersects(breach_key.get_rect()):
			game.marker = Rect2()
	if damage_key.visible and not FieldOperations.kharos():
		if breach_key.visible:
			origin.y = receiver.y
			receiver.y += 74
		damage_key.position = origin
		damage_key.size = Vector2(span, 67)
		if game.marker.intersects(damage_key.get_rect()):
			game.marker = Rect2()
	var report: DamageReport
	if damage_key.visible:
		risk = leading_risk()
		if not risk.is_finite():
			report = reports[damage_index()]
	uplink_key.hide()
	var war: CombatUnitAI = game.ops.battle
	var alert_uplink: bool = show_threats and war.challenge_left > 0 and not GameState.planets.result and (breach_key.visible or damage_key.visible or folded or aiming or compact and game.ops.menu != "")
	if alert_uplink:
		uplink_key.position = receiver if breach_key.visible or damage_key.visible else Vector2(receiver.x, (94 if compact else 80) + (41 if folded and not aiming else 0))
		uplink_key.size = Vector2(span, 44)
		uplink_key.show()
		receiver.y = uplink_key.position.y + 51
		if game.marker.intersects(uplink_key.get_rect()):
			game.marker = Rect2()
	if not expanded:
		var selected: BuildingBase = game.ops.structure
		if is_instance_valid(selected) and selected.code == "PulseTurret" and game.ops.build == "" and not aiming:
			_turret_arc(selected.world_pos, GameState.units_buildings.buildings.PulseTurret.range_m, true, not game.ops.turret_ready(selected))
		_overlays()
	if game.marker.has_area():
		var tag: Vector2 = game.marker.position + Vector2(game.marker.size.x * 0.5, 16)
		OrbitUI.plate(self, game.marker, GLASS, ORANGE)
		draw_colored_polygon(PackedVector2Array([tag + Vector2(-7, 18),tag + Vector2(7, 18),tag + Vector2(0,26)]), ORANGE)
		_label(game.marker.position + Vector2(12,21), "+ " + name_tag, ORANGE, 15)
	draw_rect(Rect2(0, 0, size.x, strip_height), Color("0d1119fa"))
	draw_line(Vector2(0, strip_height), Vector2(size.x, strip_height), Color(SKY, 0.46))
	var hazard: SeismicLeviathan = game.ops.hazard
	assistant_key.primary = game.ops.menu == "advisor"
	tabs[0].tooltip_text = "World chart   [7]" if GameState.campaign else "Raid controls   [R]"
	tabs[2].text = "%d×" % game.ops.speed
	tabs[3].text = "Resume" if game.ops.paused else "Pause"
	tabs[4].text = "Sound mixer"
	tabs[0].text = "World" if GameState.campaign else "Raids"
	var pending: int = game.ops.allies.requests.size()
	diplomacy.visible = _sides.size() > 1
	diplomacy.text = "SOS   %d  /  1" % pending if pending else ("DIPLOMACY" if compact else "DIPLOMACY  1")
	if pending == 0 and game.ops.diplomacy.offer != "":
		var kind: String = game.ops.diplomacy.kind
		var tag: String = "PACT" if kind == "alliance" else ("TRADE" if kind in TRADE or kind in ["swap", "route", "supply"] else kind.to_upper())
		diplomacy.text = "%s  %ds" % [tag, game.ops.diplomacy.expires]
	diplomacy.primary = pending > 0 or game.ops.menu == "diplomacy" or game.ops.diplomacy.offer != ""
	var sx: float = 9 if compact else new_game.get_rect().end.x + 17
	var pitch: float = minf(110.0, (tabs[2].position.x - sx) / 4.0)
	var sy: float = 69 if compact else (37 if handheld else 25)
	var stats: Array[String] = [str(GameState.credits), "%+d" % GameState.power_mw, str(GameState.raw_silica), "%d%%" % hazard.heat]
	var headings := ["CREDITS","MW","RAW","SEISMIC"]
	if FieldOperations.kharos() and not GameState.planets.delivered.is_empty():
		headings[2] = "HAULED"
		stats[2] = str(GameState.planets.delivered[0])
		if hazard.heat < 60 and not breach_visible():
			headings[3] = "SHARE"
			stats[3] = str(GameState.planets.shares[0])
	if breach_visible():
		stats[3] = "%.1f s" % (ceilf(hazard.warning * 10.0) / 10.0)
	var meters := Rect2(sx - 8, 46 if compact else 3, pitch * 4 + 5, 45 if compact else strip_height - 6)
	draw_colored_polygon(OrbitUI.contour(meters, 9), Color("1b232d"))
	draw_line(meters.position + Vector2(10, 0), Vector2(meters.end.x, meters.position.y), Color(SKY, 0.55))
	draw_line(meters.end - Vector2(10, 0), Vector2(meters.position.x, meters.end.y), Color(SKY, 0.55))
	for i: int in 4:
		var danger := i == 1 and GameState.power_mw < 0 or i == 3 and (breach_visible() or hazard.heat > 80)
		var color: Color = RED if danger else [GOLD, MINT, Color("9cdafa"), SKY][i]
		var middle := sx + pitch * 0.5 - 5
		if i > 0:
			draw_line(Vector2(sx - 5, meters.position.y + 6), Vector2(sx - 5, meters.end.y - 6), Color(SKY, 0.28))
		if danger:
			draw_rect(Rect2(sx - 4, meters.position.y + 1, pitch - 2, meters.size.y - 2), Color(RED, 0.17))
		var symbol := pitch >= 82 and not handheld
		if symbol:
			OrbitUI.glyph(self, [5, 12, 0, 3 if headings[3] == "SHARE" else 1][i], Vector2(sx + 7, sy), 18, color)
			middle += 9
		var width := pitch - (24 if symbol else 5)
		bar._text(Vector2(middle, sy - 5), width, headings[i], color, 16 if handheld else 12)
		bar._text(Vector2(middle, sy + (21 if handheld else 15)), width, stats[i], color if danger else CREAM, 23 if handheld else 18, MONO)
		sx += pitch
	var p: Vector2 = Vector2(14, 94) if compact else Vector2(20, 80)
	var task: String = "Link to " + game.TITLES[goal]
	var action: String = "LINK   F"
	if not parser.job.is_empty():
		task = "Opening relay link" if parser.job == "crack" else parser.job.capitalize() + " in progress"
		action = "%d%%" % int(100 * parser.elapsed / parser.duration)
	elif not game.tape.is_empty():
		task = "Tune the return signal"
		action = "LOCK   F"
	elif not local:
		if remote_goal:
			task = "Read the relay recording" if goal != 4 else "Recover the blueprint"
			action = "READ TAPE   F" if goal != 4 else "DOWNLOAD   F"
		else:
			task = "Vault secured. Clear your log." if goal == 0 else "Clear your tracks and leave"
			action = "SCRUB + EXIT   F"
	elif goal == 0:
		if GameState.campaign:
			task = "%s  /  %d ore left" % [game.ops.events.title(), ceili(GameState.planets.remaining)]
		elif _foes == 0 or game.ops.battle.won:
			task = "Vault and rival claims secured" if _foes > 0 else "Precursor Vault secured"
		else:
			var captured: int = 0
			for ip: String in game.ops.battle.rivals:
				if not Commanders.allied("", ip) and game.ops.battle.rivals[ip].looted:
					captured += 1
			task = "Raid rival claims   /   %d of %d" % [captured, _foes]
		action = "STATUS   F"
	elif game.rover.state == "LINK":
		task = "Vanguard to Sundial" + (" / paused" if game.ops.advisor.paused else " / N redeploy")
	elif game.ops.opening.link_delay > 0.0 and not game.ops.advisor.paused:
		task = "Vanguard to Sundial in %ds" % ceili(game.ops.opening.link_delay)
		if game.ops.paused:
			task = "Sundial on hold / Tap Resume" if touch else "Sundial on hold / P to resume"
	elif game.destination == goal:
		task = "Approaching " + game.TITLES[goal]
		action = "EN ROUTE"
	bar.draw(action)
	_fleet()
	_cargo_focus = null
	stars_key.hide()
	fold.visible = not breach_key.visible and not damage_key.visible and not aiming and game.ops.menu != "plans" and (not compact or (game.ops.menu == "" and not expanded)) and game.tape.is_empty()
	if GameState.practice and game.lesson.guiding and not game.lesson.available(self):
		fold.hide()
	if fold.visible:
		fold.position = p
		fold.size = Vector2(337, 36)
		fold.tooltip_text = "Show mission and AEGIS orders" if folded else "Collapse mission and AEGIS orders"
	if fold.visible or not game.tape.is_empty() and not compact:
		var mission := Rect2(p, Vector2(337, 36 if folded else 75))
		OrbitUI.plate(self, mission, GLASS, GOLD)
		draw_colored_polygon(OrbitUI.contour(Rect2(p + Vector2(2, 2), Vector2(333, 31)), 12), Color(GOLD, 0.075))
		if fold.visible:
			var arrow: Vector2 = p + Vector2(19, 18)
			var dy: float = -3 if folded else 3
			draw_polyline(PackedVector2Array([arrow + Vector2(-5, dy), arrow - Vector2(0, dy), arrow + Vector2(5, dy)]), MINT if fold.is_hovered() else GOLD, 2, true)
		if GameState.practice and game.lesson.draw(self):
			task = ""
		elif GameState.campaign:
			var run: PlanetRun = GameState.planets
			var header: String = run.title.to_upper()
			if run.frontier:
				var readout: String = Frontier.clock(run.clock_left) if run.result.is_empty() else ("WON" if run.secured else "LOST")
				status_frontier(p, run, readout)
				task = run.progress(game.ops)
			else:
				_label(p + Vector2(35, 25), header, GOLD, 18, FACE)
				var phase: String = game.ops.events.pulse_phase()
				var status: String = game.ops.events.forecast() if compact else "LV %02d   /   %d%% ORE" % [run.level, ceili(run.remaining * 100 / run.limit)]
				if phase:
					status = "RIFT " + phase
				_label(p + Vector2(323 - status.length() * 7.9, 25), status, CREAM if phase else MUTED, 13)
			if game.ops.expedition.stars and not run.result and not folded:
				_star_board(p)
				task = ""
			elif run.racing and not folded:
				_race_board(p, run)
				task = ""
			elif run.holding_grid and not run.result and not folded:
				_hold_board(p, run)
				task = ""
			else:
				draw_rect(Rect2(p + Vector2(14, 35), Vector2(309 * run.remaining / run.limit, 1.5)), GOLD)
			if run.result != "":
				task = "%s  /  +%d XP   [7]" % [run.result, run.award]
			elif run.remaining <= 0.0 and not run.racing and not run.holding_grid and not game.ops.expedition.stars:
				task = "Last cargo due in %ds   [7]" % ceili(run.grace)
		else:
			_label(p + Vector2(35, 25), "KHAROS SECURED" if game.ops.battle.won else "GHOST TRAIL", ORANGE, 18, FACE)
			_label(p + Vector2(258, 26), "VICTORY" if game.ops.battle.won else "0%d / 03" % mini(3, game.terminal.stage + 1), GOLD if game.ops.battle.won else MUTED, 15)
		if not folded and task:
			_label(p + Vector2(15, 56), task, CREAM, 15)
	cargo_key.visible = _cargo_focus != null
	if breach_key.visible:
		_breach_card(game.ops)
	if damage_key.visible:
		_damage_card(risk, report)
	if next_alert.visible:
		_draw_alert_count(total - 1)
	if alert_uplink:
		var message: String = war.challenge_status()
		OrbitUI.plate(self, uplink_key.get_rect(), Color("201417fb"), ORANGE)
		_emblem(2, uplink_key.position + Vector2(22, 22), 21, GOLD)
		_label(uplink_key.position + Vector2(42, 27), message, CREAM, 14)
		_label(uplink_key.position + Vector2(span - 74, 27), "LOCATE", GOLD, 15, FACE)
		if "accessibility_name" in uplink_key:
			uplink_key.set("accessibility_name", "Locate uplink. " + message)
	_automation()
	legend = Rect2()
	survey_log = Rect2()
	chart_key = Rect2()
	if (not compact or game.ops.menu.is_empty() or catalog) and (not compact or game.tape.is_empty()):
		_locator(risk, report)
	lower.visible = not game.tape.is_empty()
	raise_channel.visible = lower.visible
	lock.visible = lower.visible
	if lower.visible:
		_receiver()
	_menu()
	if not expanded and game.notice_seconds > 0.0 and game.tape.is_empty() and game.ops.build == "" and game.ops.menu not in ["plans", "train", "build"] and not (FieldOperations.kharos() and (damage_key.visible or breach_key.visible)):
		_notice()
	resume_match.visible = game.ops.paused and not expanded and not (compact and game.ops.menu != "")
	if resume_match.visible:
		var middle: Vector2 = Vector2(size.x - 94, 97) if compact else Vector2(size.x * 0.5 - 85, 76)
		resume_match.size = Vector2(82 if compact else 170, 35)
		resume_match.text = "RESUME" if compact else ("RESUME MATCH" if touch else "RESUME MATCH  P")
		if game.marker.intersects(Rect2(middle, resume_match.size)):
			middle.y += 41
		resume_match.position = middle
	_controls()
	for font: Font in captions:
		for px: int in captions[font]:
			for label: Array in captions[font][px]:
				draw_string(font, label[0], label[1], HORIZONTAL_ALIGNMENT_LEFT, -1.0, px, label[2])
			captions[font][px].clear()
	bar.tooltip()


func covers(pixel: Vector2) -> bool:
	if next_alert.visible and next_alert.get_rect().has_point(pixel):
		return true
	for key: FieldKey in zoom_keys:
		if key.visible and key.get_rect().has_point(pixel):
			return true
	if damage_key.visible and damage_key.get_rect().has_point(pixel):
		return true
	if breach_key.visible and breach_key.get_rect().has_point(pixel):
		return true
	if stars_key.visible and stars_key.get_rect().has_point(pixel):
		return true
	if uplink_key.visible and uplink_key.get_rect().has_point(pixel):
		return true
	if army.visible and army.get_rect().has_point(pixel) or fold.visible and fold.get_rect().has_point(pixel):
		return true
	for key: BaseButton in portraits:
		if key.visible and key.get_rect().has_point(pixel):
			return true
	if resume_match.visible and resume_match.get_rect().has_point(pixel):
		return true
	if presets.indicator.visible and presets.indicator.get_rect().has_point(pixel):
		return true
	if presets.warning.visible and presets.warning.get_rect().grow_side(SIDE_BOTTOM, 25).has_point(pixel):
		return true
	var overlay: Rect2 = Rect2(receiver - Vector2(0, 85), Vector2(337, 85 if game.tape.is_empty() else 329))
	if aiming or game.tape.is_empty() and (folded or not fold.visible):
		overlay = Rect2()
	if expanded and game.minimap.has_point(pixel):
		return false
	return survey_log.has_point(pixel) or chart_key.has_point(pixel) or control_card.has_point(pixel) or legend.has_point(pixel) or pixel.y < _frame.position.y or bar.queue_rect.has_point(pixel) or overlay.has_point(pixel) or deck.has_point(pixel) or tray.has_point(pixel)
