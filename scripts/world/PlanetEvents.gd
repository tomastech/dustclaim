class_name PlanetEvents
extends Node3D

enum World { KHAROS, EMBER, NACRE, MERIDIAN, VESPER, GLASSWATER }
enum Task { REACH, LINK, ORE, CHART, PROBE, CACHE }

const WEATHER: Array = [
	["Sandstorm", "Ember rain", "Whiteout", "Fault swarm", "Rift pulse", "Brine tide"],
	["Ore bloom", "Magma vent", "Ice mirror", "Still rock", "Phase ore", "Salt crust"],
	["Tailwind", "Heat drafts", "Drift lanes", "Slope winds", "Rift skip", "Low water"]
]
const IMPACT: Array[String] = [
	"Travel -30% · Extraction -25%", "Off basalt -1 HP/s to half health",
	"Travel -45% · Extraction -30%", "Travel -15% · More tremors",
	"Travel -60% / +25% every 5s", "Travel -40% · Extraction +25%"
]
const TRAVEL: Array = [
	[0.7, 1.0, 0.55, 0.85, 0.4, 0.6],
	[1.0, 1.0, 1.15, 1.0, 1.0, 1.0],
	[1.25, 1.22, 1.45, 1.25, 1.5, 1.35]
]
const HARVEST: Array = [
	[0.75, 1.0, 0.7, 1.0, 1.0, 1.25],
	[1.5, 1.65, 1.3, 1.2, 1.65, 1.45],
	[1.0, 1.1, 0.9, 1.0, 1.0, 0.85]
]
const DURATION: Array[float] = [32.0, 25.0, 37.0, 28.0, 30.0, 36.0]
const PERIOD: Array[float] = [96.0, 79.0, 104.0, 76.0, 85.0, 92.0]
const QUESTS: Array = [
	[
		{title="Broken Compass", goal="Restore the survey mast", task=Task.REACH, model="RadarArray"},
		{title="Split Signal", goal="Scan both beacons", task=Task.LINK, model="Mesa"},
		{title="Lost Convoy", goal="Reach the lost hauler", task=Task.REACH, model="CrawlerHarvester"}
	], [
		{title="Kiln Rescue", goal="Find the kiln crew", task=Task.REACH, model="CrawlerHarvester"},
		{title="Ash Circuit", goal="Reopen both vents", task=Task.LINK, model="GeothermalTap"},
		{title="Forge Trial", goal="Prime forge, haul 120", task=Task.ORE, model="BotFoundry", amount=120}
	], [
		{title="Echo Shelf", goal="Sound both ice cores", task=Task.LINK, model="Mesa"},
		{title="Frost Lab", goal="Plant a weather probe", task=Task.PROBE, model="RadarArray", amount=24},
		{title="Cold Chain", goal="Thaw vault, haul 90", task=Task.ORE, model="ColdStorage", amount=90}
	], [
		{title="Noon Array", goal="Align dish, map +3%", task=Task.CHART, model="Sundial", amount=3},
		{title="Pendulum", goal="Record ground pulses", task=Task.PROBE, model="GeothermalTap", amount=20},
		{title="Twin Wells", goal="Restart both pumps", task=Task.LINK, model="SilicaRefinery"}
	], [
		{title="Ghost Beacon", goal="Record a rift signal", task=Task.PROBE, model="RadarArray", amount=18},
		{title="Split Choir", goal="Tune both dishes", task=Task.LINK, model="Sundial"},
		{title="Black Tape", goal="Decode a cache trace", task=Task.CACHE, model="PrecursorVault"}
	], [
		{title="Tidal Lock", goal="Open both sluices", task=Task.LINK, model="GeothermalTap"},
		{title="Pearl Dive", goal="Locate a sunken cache", task=Task.CACHE, model="ColdStorage"},
		{title="Reef Watch", goal="Light buoy, map +4%", task=Task.CHART, model="RadarArray", amount=4}
	]
]
const AWARDS: Array[int] = [240, 340, 460]
const RADIUS: float = 7.0
const PULSE_SECONDS: float = 5.0

var ops: FieldOperations
var active: bool = false
var completed: int = 0
var partner: String = ""
var site: Vector2 = Vector2.INF
var travel_factor: float = 1.0
var harvest_factor: float = 1.0
var _world: int = 0
var _climate: int = 0
var _target: float = 0.0
var _second: bool = false
var _checked_in: bool = false
var _weather: int = 0
var _remaining: float = 0.0
var _sites: PackedVector2Array = []
var _marker: Node3D = Node3D.new()
var _front: Front = Front.new()


static func hazard_for(id: int) -> String:
	return WEATHER[0][id]


static func impact_for(id: int) -> String:
	return IMPACT[id]


static func quest_for(id: int) -> String:
	return QUESTS[id][0].title


func _ready() -> void:
	add_child(_front)
	add_child(_marker)


func reset(data: Dictionary) -> void:
	_world = GameState.planets.terrain_id
	_climate = GameState.planets.chart.hazard if GameState.planets.frontier else _world
	_target = float(data.get("target", 0.0))
	completed = int(data.get("completed", 0))
	_second = data.get("second", false)
	partner = data.get("partner", "")
	_checked_in = data.get("checked", false)
	_weather = int(data.get("weather", 0))
	_remaining = float(data.get("remaining", 94 + GameState.world_seed % 20))
	_sites.clear()
	if active:
		var rng: RandomNumberGenerator = RandomNumberGenerator.new()
		rng.seed = int(GameState.world_seed) ^ 0xD05C
		var home: Vector2 = CombatUnitAI.HOME
		for distance: float in [52.0, 76.0, 90.0, 114.0]:
			var point: Vector2 = Vector2.INF
			var spread: float = 8.0
			while not _open(point):
				var reach: float = clampf(distance + rng.randf_range(-spread, spread), 36.0, 138.0)
				point = (home - home.normalized().rotated(rng.randf_range(-1.28, 1.28)) * reach).round()
				spread = minf(78.0, spread + 0.75)
			_sites.append(point)
	_show_site()
	_apply_weather()


func _open(point: Vector2) -> bool:
	if not point.is_finite() or not ops.expedition._clear(point):
		return false
	for previous: Vector2 in _sites:
		if previous.distance_to(point) < 30.0:
			return false
	return true


func _index() -> int:
	var index: int = completed + int(_second and _target == 0)
	for i: int in completed:
		index += int(QUESTS[_world][i].task == Task.LINK)
	return index


func _show_site() -> void:
	var index: int = _index()
	site = _sites[index] if index < _sites.size() else Vector2.INF
	if _second and _target > 0:
		site = ops.expedition.points[int(_target) - 1]
	_marker.visible = site.is_finite()
	if _marker.get_child_count() > 0:
		_marker.get_child(0).free()
	if _marker.visible:
		_marker.position = ops.game.ground(site)
		if _second and _target > 0:
			return
		var model: RelayModels = RelayModels.new()
		model.model_name = QUESTS[_world][completed].model
		model.scale = Vector3.ONE * (1.0 if model.model_name == "CrawlerHarvester" else 0.55)
		if model.model_name == "CrawlerHarvester":
			model.rotation_degrees = Vector3(5, 28, -17)
		_marker.add_child(model)


func reserved(point: Vector2) -> bool:
	if _second and _target > 0 and site.distance_squared_to(point) < RADIUS * RADIUS:
		return true
	for i: int in range(_index(), _sites.size()):
		if _sites[i].distance_squared_to(point) < RADIUS * RADIUS:
			return true
	return false


func pulse_phase() -> String:
	if _front.kind != 0 or _climate != World.VESPER:
		return ""
	var left: float = PULSE_SECONDS - fposmod(_front.elapsed, PULSE_SECONDS)
	return "%s %ds" % ["SLOW" if travel_factor < 1.0 else "FAST", ceili(left)]


func forecast() -> String:
	var phase: String = pulse_phase()
	if phase:
		return "Rift pulse · " + phase
	var clear: bool = _remaining > DURATION[_climate]
	var seconds: float = _remaining - DURATION[_climate] if clear else _remaining
	return "%s %s %ds" % [WEATHER[_weather][_climate], "in" if clear else "·", ceili(seconds)]


func impact() -> String:
	if pulse_phase():
		return "Travel %+d%% · Ends in %ds" % [roundi(100.0 * (travel_factor - 1.0)), ceili(_remaining)]
	if _weather == 0:
		return impact_for(_climate)
	var effects: PackedStringArray = []
	var travel: int = roundi(100.0 * (TRAVEL[_weather][_climate] - 1.0))
	var ore: int = roundi(100.0 * (HARVEST[_weather][_climate] - 1.0))
	if travel:
		effects.append("Travel %+d%%" % travel)
	if ore:
		effects.append("Extraction %+d%%" % ore)
	return " · ".join(effects)


func _apply_weather() -> void:
	var kind: int = _weather if active and _remaining <= DURATION[_climate] else -1
	_front.world = _climate
	_front.kind = kind
	_front.visible = kind >= 0
	_front.elapsed = DURATION[_climate] - _remaining
	_front.clock = maxf(0.0, _front.elapsed)
	travel_factor = TRAVEL[kind][_climate] if kind >= 0 else 1.0
	harvest_factor = HARVEST[kind][_climate] if kind >= 0 else 1.0
	if kind == 0 and _climate == World.VESPER:
		_pulse()
	_front.queue_redraw()


func _pulse() -> void:
	travel_factor = 0.4 if floori(_front.elapsed / PULSE_SECONDS) % 2 == 0 else 1.25


func _hazard(delta: float) -> void:
	match _climate:
		World.EMBER:
			for bot: UnitBase in ops.units:
				if bot.hp > bot.maximum * 0.5 and ops.hazard.exposed(bot):
					bot.hp = maxf(bot.maximum * 0.5, bot.hp - delta)
		World.MERIDIAN:
			for bot: UnitBase in ops.units:
				if bot.speed > 0.0:
					ops.hazard.vibrate(bot, delta)
		World.VESPER:
			_pulse()


func recording() -> bool:
	return _target > 0.0 and not _second


func title() -> String:
	if not site.is_finite():
		return "Survey complete"
	var quest: Dictionary = QUESTS[_world][completed]
	if quest.task in [Task.LINK, Task.CACHE]:
		return quest.title + (" 2/2" if _second else " 1/2")
	return quest.title


func brief() -> String:
	if not site.is_finite():
		return "All three expeditions complete."
	var quest: Dictionary = QUESTS[_world][completed]
	var reward: int = AWARDS[completed]
	if recording():
		return "%s · %d CR%s" % [_progress(), reward + (120 if partner else 0), " each" if partner else ""]
	if partner:
		var signal_text: String = "Waiting for " if _checked_in else "Survey with "
		return "%s%s · %d CR each" % [signal_text, Commanders.name_of(partner), reward + 120]
	var goal: String = quest.goal
	if quest.task == Task.CACHE and _second:
		goal = "Recover marked cache" if ops.expedition.owners[int(_target) - 1] == "-" else "Scan the empty crate"
	return "%s · %d CR solo / %d CR each" % [goal, reward, reward + 120]


func objective(_bot: UnitBase) -> Vector2:
	return site if not recording() and (partner.is_empty() or (_second and not _checked_in)) else Vector2.INF


func _invite() -> bool:
	var nearest: String = ""
	var best: float = INF
	for ip: String in ops.battle.rivals:
		if not Commanders.allied("", ip) or ops.allies._guard(ip) or ip in ops.allies.requests:
			continue
		if ops.battle._guard_count(ip) == 0 and ops.battle.rivals[ip].units == 0:
			continue
		var distance: float = site.distance_squared_to(CombatUnitAI.BASES[ip])
		if distance < best:
			best = distance
			nearest = ip
	if nearest.is_empty():
		return false
	var ally: UnitBase = ops.allies._volunteer(nearest, site)
	if not ally or not ops.allies._support(ally, site, 90.0):
		return false
	partner = nearest
	return true


func solo() -> void:
	if partner:
		var escort: UnitBase = ops.allies._guard(partner)
		if escort and escort.objective == site:
			ops.battle.patrol(escort)
	partner = ""
	_checked_in = false


func dispatch(joint: bool = false) -> bool:
	if not site.is_finite():
		return false
	if recording():
		ops.game._message(_progress())
		return false
	if ops.squad.fighters().is_empty():
		ops.game._message("Select a fighter for the expedition.")
		return false
	if joint and partner.is_empty() and not _invite():
		ops.game._message("No ally available. Form an alliance or travel solo.")
		return false
	if not joint:
		solo()
	ops.squad.armed = "SCOUT"
	ops.move_selected(site)
	if ops.squad.orders.is_empty():
		solo()
		ops.game._message("No route to the expedition site.")
		return false
	ops.alert(title() + (" / Joined by " + Commanders.name_of(partner) if partner else " / Scouts dispatched"))
	return true


func _progress() -> String:
	var task: Task = QUESTS[_world][completed].task
	match task:
		Task.ORE:
			return "Refine %d more ore" % (int(_target) - GameState.planets.delivered[0])
		Task.CHART:
			return "Map terrain %d / %d%%" % [ops.vision.coverage(), int(_target)]
		Task.PROBE:
			return "Probe %ds · 3× in weather" % ceili(_target)
	return ""


func _pending(delta: float) -> bool:
	var task: Task = QUESTS[_world][completed].task
	match task:
		Task.ORE:
			return GameState.planets.delivered[0] < _target
		Task.CHART:
			return ops.vision.coverage() < _target
		Task.PROBE:
			_target = maxf(0.0, _target - delta)
			return _target > 0.0000001
	return false


func survey(probe_seconds: float) -> void:
	if not active or not site.is_finite():
		return
	if recording():
		if not _pending(probe_seconds):
			_finish()
		return
	var escort: UnitBase
	if partner:
		escort = ops.allies._guard(partner)
		if not Commanders.allied("", partner) or not escort or escort.objective != site or escort.flipped > 0.0:
			solo()
			ops.alert("Ally recalled. Continue the expedition solo.")
	if not _checked_in:
		for bot: UnitBase in ops.units:
			if bot.pos.distance_to(site) <= RADIUS + 0.00003 and SquadOrders.fighter(bot):
				_checked_in = true
				break
	if not _checked_in or (partner and escort.pos.distance_to(site) > RADIUS + 0.00003):
		return
	var quest: Dictionary = QUESTS[_world][completed]
	if quest.task in [Task.LINK, Task.CACHE] and not _second:
		if quest.task == Task.CACHE:
			var cache: int = ops.expedition._nearest_free(site)
			if cache >= 0:
				ops.expedition.known.append(cache)
			else:
				cache = ops.expedition.known[0] if not ops.expedition.known.is_empty() else 0
			_target = cache + 1
		_second = true
		_checked_in = false
		_show_site()
		if partner and not ops.allies._support(escort, site, 90.0):
			solo()
		ops.alert("%s / %s" % [quest.title, "Follow the marked cache trace." if quest.task == Task.CACHE else "Send a scout to the second site."])
		return
	match quest.task:
		Task.ORE:
			_target = GameState.planets.delivered[0] + quest.amount
		Task.CHART:
			_target = mini(90, ops.vision.coverage() + quest.amount)
		Task.PROBE:
			_target = quest.amount
	if recording() and _pending(0.0):
		_checked_in = false
		if partner:
			ops.battle.patrol(escort)
		ops.alert(title() + " / " + _progress())
		return
	_finish()


func _finish() -> void:
	var reward: int = AWARDS[completed] + (120 if partner else 0)
	GameState.credits += reward
	if partner:
		ops.battle.rivals[partner].credits += reward
		ops.diplomacy.aid("", partner)
		ops.diplomacy.aid(partner, "")
	ops.alert("%s / +%d CR%s" % [QUESTS[_world][completed].title, reward, " each with " + Commanders.name_of(partner) if partner else ""])
	if completed == 1 and GameState.planets.discover_tech():
		var status: String = "Tech recovered" if GameState.planets.saved else "Tech unsaved"
		ops.alert("%s / %s / 7  Tech" % [status, PlanetRun.TECH_NAMES[_world]])
		AudioSynth.play("ready")
	else:
		AudioSynth.play("deposit")
	solo()
	completed += 1
	_target = 0.0
	_second = false
	_show_site()


func tick(delta: float) -> void:
	survey(advance_weather(delta))


func advance_weather(delta: float) -> float:
	if not active:
		return 0.0
	var exposure: float = minf(_remaining, delta) - maxf(0.0, _remaining - DURATION[_climate])
	_remaining -= delta
	if _remaining <= 0.0:
		_weather = (_weather + 1) % WEATHER.size()
		_remaining += PERIOD[_climate]
		ops.alert("Clear skies / " + forecast())
		_apply_weather()
	elif _remaining <= DURATION[_climate] and _front.kind < 0:
		_apply_weather()
		ops.alert(WEATHER[_weather][_climate] + " / " + impact())
	if _front.visible:
		if OrbitUI.motion and _front.elapsed > 0.0:
			_front.clock += delta / ops.game.presentation_divisor
		_front.elapsed = DURATION[_climate] - _remaining
		if _weather == 0:
			_hazard(minf(delta, _front.elapsed))
		_front.queue_redraw()
	return delta + 2.0 * maxf(0.0, exposure)


func snapshot() -> Dictionary:
	if not active:
		return {}
	return {"completed": completed, "second": _second, "partner": partner, "checked": _checked_in,
		"weather": _weather, "remaining": _remaining, "target": _target}


func valid(data: Dictionary) -> bool:
	if data.is_empty():
		return true
	if data.size() != 6 + int(data.has("target")) or not data.get("partner") is String or not data.get("second") is bool or not data.get("checked") is bool:
		return false
	var quests: Array = QUESTS[GameState.planets.terrain_id]
	if not ops._number(data.get("completed"), 0, quests.size()) or data.completed != int(data.completed):
		return false
	if not ops._number(data.get("weather"), 0, WEATHER.size() - 1) or data.weather != int(data.weather):
		return false
	if not ops._number(data.get("remaining"), 0, 113.0) or data.remaining <= 0.0:
		return false
	var done: int = int(data.completed)
	var task: Task = quests[done].task if done < quests.size() else Task.REACH
	if data.second and task not in [Task.LINK, Task.CACHE]:
		return false
	var target: Variant = data.get("target", 0)
	if not ops._number(target, 0.0, GameState.planets.limit + 500):
		return false
	if task == Task.CACHE:
		if target != int(target) or target > Expedition.COUNT or data.second != (target > 0):
			return false
	elif target > 0:
		if data.checked or task in [Task.REACH, Task.LINK] or (task != Task.PROBE and target != int(target)):
			return false
		if task == Task.PROBE and target > quests[done].amount:
			return false
		if task == Task.ORE and target > GameState.planets.delivered[0] + quests[done].amount:
			return false
		if task == Task.CHART and target > 90:
			return false
	if data.partner == "":
		return not data.checked
	return done < quests.size() and data.partner in CombatUnitAI.BASES and Commanders.allied("", data.partner)


class Front extends Node2D:
	const SKY: Array[Color] = [Color("bc6126"), Color("a72913"), Color("a5d6ef"), Color("c57837"), Color("8141cd"), Color("237c8d")]
	const GRAIN: Array[Color] = [Color("ffc36c"), Color("ff9c40"), Color("f6ffff"), Color("ffe098"), Color("efb2ff"), Color("9ff9ea")]
	var elapsed: float
	var clock: float
	var world: int
	var kind: int = -1
	var _bank: ImageTexture
	@onready var field: RelayField = (get_parent() as PlanetEvents).ops.game


	func _ready() -> void:
		# One feathered density stamp for every bank, independent of the map seed.
		var noise: FastNoiseLite = FastNoiseLite.new()
		noise.frequency = 0.045
		var image: Image = Image.create(192, 96, false, Image.FORMAT_RGBA8)
		for y: int in 96:
			for x: int in 192:
				var p: Vector2 = Vector2((x - 96) / 96.0, (y - 48) / 48.0)
				var density: float = noise.get_noise_2d(x * 0.78, y * 1.65)
				var edge: float = 1.0 - smoothstep(0.06, 0.98, p.length_squared())
				image.set_pixel(x, y, Color(1, 1, 1, edge * clampf(0.60 + density * 0.85, 0.0, 1.0)))
		image.generate_mipmaps()
		_bank = ImageTexture.create_from_image(image)
		texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS


	func _banks(view: Rect2, plane: Transform2D, color: Color) -> void:
		# A fixed lattice in wind coordinates keeps the same bank over the same ground on a pan.
		var cell: Vector2 = Vector2(47, 15)
		var bounds: Rect2 = (plane.affine_inverse() * view).grow_individual(56, 20, 56, 20)
		var first: Vector2i = Vector2i((bounds.position / cell).floor())
		var last: Vector2i = Vector2i((bounds.end / cell).ceil())
		draw_set_transform_matrix(plane)
		for y: int in range(first.y, last.y):
			for x: int in range(first.x, last.x):
				var phase: float = sin(x * 35.41 + y * 71.65)
				var center: Vector2 = Vector2(x, y) * cell + Vector2(16 * phase, 6 * sin(x * 2.23 + y * 2.71))
				var size: Vector2 = Vector2(56 - 16 * phase, 17 + 7 * phase)
				var rect: Rect2 = Rect2(center - size * 0.5, size)
				if phase < 0.0:
					rect.size.y = -rect.size.y
				draw_texture_rect(_bank, rect, false, color)
		draw_set_transform_matrix(Transform2D.IDENTITY)


	func _sand_front(view: Rect2, plane: Transform2D, lift: Vector2, travel: Vector2, strength: float, distance: float) -> void:
		var far: Color = Color("efbd82", (0.33 + distance * 0.06) * strength)
		var middle: Color = Color("ca7738", 0.065 * strength)
		var near: Color = Color("a74d24", 0.15 * strength)
		var edge: float = view.position.y + view.size.y * 0.41
		var left: Vector2 = Vector2(view.position.x, edge)
		var right: Vector2 = Vector2(view.end.x, edge)
		draw_polygon(PackedVector2Array([view.position, Vector2(view.end.x, view.position.y), right, left]),
				PackedColorArray([far, far, middle, middle]))
		draw_polygon(PackedVector2Array([left, right, view.end, Vector2(view.position.x, view.end.y)]),
				PackedColorArray([middle, middle, near, near]))
		var lower: Transform2D = plane.translated(lift * 0.55 + travel * 2.6)
		var upper: Transform2D = Transform2D(plane.x * 1.65, plane.y * 1.65, plane.origin + lift * 8.0 + travel * 4.7)
		_banks(view, lower, Color("f6ae57", (0.21 - 0.09 * distance) * strength))
		_banks(view, upper, Color("ffe1ad", (0.13 - 0.045 * distance) * strength))


	func _streaks(view: Rect2, plane: Transform2D, velocity: Vector2, height: Vector2, high: bool, ink: Color, strength: float, local: bool) -> void:
		var spacing: float = (5.0 if kind == 0 else 8.0) * (2.1 if high else 1.0)
		# Thin the field at strategic zoom. The near and high bands each submit one line batch.
		var span_m: float = field.camera.size
		var stride: int = 1
		var fade: float = 1.0
		if local:
			while span_m >= 72.0 * stride:
				stride *= 2
			fade = 1.0 - smoothstep(44.0, 72.0, span_m / stride)
		else:
			while spacing < span_m * (0.18 if high else 0.09):
				spacing *= 2.0
		plane.origin += height * (6.2 if high else 0.6)
		var bounds: Rect2 = plane.affine_inverse() * view.grow(40)
		var first: Vector2i = Vector2i((bounds.position / (spacing * stride)).floor())
		var last: Vector2i = Vector2i((bounds.end / (spacing * stride)).ceil())
		var gust: PackedVector2Array = []
		var sparse: PackedVector2Array = []
		var span: Vector2 = velocity.limit_length(1050.0) * (0.045 if high else 0.026)
		if kind == 0 and world in [World.MERIDIAN, World.NACRE]:
			span *= 0.48
		var frame: Rect2 = view.grow(42)
		for y: int in range(first.y, last.y):
			for x: int in range(first.x, last.x):
				var cell: Vector2 = Vector2(x, y) * stride
				var phase: float = cell.x * 37.17 + cell.y * 63.81 + (4.7 if high else 0.0)
				var jitter: Vector2 = Vector2(sin(phase) * 112.9, cos(phase * 2.8) * 31.7).posmod(1.0)
				var head: Vector2 = plane * ((cell + jitter) * spacing)
				if frame.has_point(head):
					var tail: Vector2 = head - span * (0.53 + jitter.y * 0.56)
					if fade < 1.0 and ((x | y) & 1) != 0:
						sparse.append(head)
						sparse.append(tail)
					else:
						gust.append(head)
						gust.append(tail)
		var tint: Color = Color(ink, strength * (0.43 if high else 0.29))
		if not gust.is_empty():
			draw_multiline(gust, tint, 2.0 if high else 1.25)
		if not sparse.is_empty():
			draw_multiline(sparse, Color(tint, tint.a * fade), 2.0 if high else 1.25)


	func _draw() -> void:
		if kind < 0:
			return
		var camera: Camera3D = field.camera
		var wind: Vector2 = field.terrain.wind
		var along: Vector3 = Vector3(wind.x, 0, wind.y).normalized()
		var base: Vector2 = camera.unproject_position(Vector3.ZERO)
		var up: Vector2 = camera.unproject_position(Vector3.UP) - base
		var plane: Transform2D = Transform2D(camera.unproject_position(along) - base,
				camera.unproject_position(along.cross(Vector3.UP)) - base, base)
		var view: Rect2 = get_viewport_rect()
		var dust: bool = kind == 0
		var rising: bool = kind == 1
		var ink: Color = GRAIN[world] if dust else (Color("76ffe6") if rising else Color("fff3dc"))
		var age: float = clock if OrbitUI.motion else 5.5
		var strength: float = clampf(minf(elapsed, DURATION[world] - elapsed) * 0.5, 0.0, 1.0) if OrbitUI.motion else 1.0
		if dust and world == World.VESPER:
			strength *= 0.78 + 0.22 * cos(age * TAU / 10.0)
		var velocity: Vector2 = plane.x * wind.length()
		var local: bool = dust and world == World.KHAROS and FieldOperations.kharos()
		if local:
			var distance: float = smoothstep(40.0, 128.0, camera.size)
			_sand_front(view, plane, up, velocity * age, strength, distance)
			strength *= 1.0 - 0.47 * distance
		else:
			draw_rect(view, Color(SKY[world] if dust else ink, (0.16 if dust else 0.055) * strength))
		if not local and dust and world in [World.KHAROS, World.NACRE]:
			_banks(view, plane.translated(velocity * age * 2.6), Color(ink, 0.29 * strength))
		elif dust and world in [World.MERIDIAN, World.VESPER]:
			for i: int in 6:
				var wave: float = fposmod(age * 0.2 + i / 6.0, 1.0)
				var center: Vector2 = Vector2(0.5 + 0.33 * sin(i * 5), 0.5 + 0.33 * cos(i * 7)) if world == World.MERIDIAN else Vector2(0.5, 0.5)
				draw_arc(center * view.size, 1.0 + wave * view.size.length() * 0.6, 0.0, TAU, 96, Color(ink, (1.0 - wave) * 0.23 * strength), 1.5)
		var drift: Vector2 = velocity * (1.1 if rising else 6.6)
		var lift: float = 3.6 if rising else 0.0
		if dust:
			match world:
				World.EMBER, World.GLASSWATER:
					drift = velocity * 2.2
					lift = -22.0 if world == World.GLASSWATER else -10.0
				World.VESPER:
					drift = velocity
					lift = 5.5
		for high: bool in [false, true]:
			var flow: Vector2 = drift * (1.8 if high else 1.0) + up * lift
			_streaks(view, plane.translated(flow * age), flow, up, high, ink, strength, local)
