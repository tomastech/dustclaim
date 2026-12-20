class_name Expedition
extends Node3D

static var COUNT: int:
	get:
		return 24 + maxi(0, GameState.bot_count - 2) * 3 + maxi(0, GameState.map_size - 240) / 48 * 6
enum Kit { DRIVE, OPTICS, CUTTER, PLATE }
const BOOSTS: Array[String] = ["+6% fleet speed", "+3 m sight", "+8% mining speed", "−5% hull damage"]
const STAR_NAMES: Array[String] = ["Heart", "Wing", "Tail"]
const RADIUS: float = 4.0
const BIN_WIDTH: float = 4.0
const PICKUP_SCAN: float = RADIUS + 2.0
const PAYOUT: int = 240
const KINDS: Array[String] = ["Credit case", "Drive core", "Survey key"]
const PERKS: Dictionary = {
	"Kinetix Corp": "Armor / 10% less damage",
	"Cipher-Vane Collective": "Drives / 10% faster",
	"Aether-Dynamics": "Mining / 10% faster"
}

var ops: FieldOperations
var points: PackedVector2Array = []
var owners: Array[String] = []
var known: Array[int] = []
var kinds: Array[int] = []
var teams: Dictionary = {}
var scores: Dictionary = {}
var stars: Array[int] = []
var drop: int = -1
var ending: int = -1
var kit: int = -1
var _models: Array[RelayModels] = []
var _delay: float = 0.0
var _dispatch: Dictionary = {}
var _bins: Dictionary = {}
var _entries: Dictionary = {}


func _allocate() -> void:
	for case_model: RelayModels in _models:
		case_model.hide()
	while _models.size() < COUNT:
		var beacon: RelayModels = RelayModels.new()
		beacon.model_name = "SurveyCache"
		beacon.hide()
		add_child(beacon)
		_models.append(beacon)


func _clear(point: Vector2) -> bool:
	if maxf(absf(point.x), absf(point.y)) > KharosTerrain.BUILD_LIMIT - 3.0:
		return false
	for home: Vector2 in RelayField.LOCATIONS:
		if point.distance_to(home) < (31.0 if home == CombatUnitAI.HOME else 11.0):
			return false
	for home: Vector2 in CombatUnitAI.BASES.values():
		if point.distance_to(home) < 31.0:
			return false
	for other: Vector2 in points:
		if point.distance_squared_to(other) < 24.0 * 24.0:
			return false
	return ops.game.terrain.clear_ground(point, 5.0)


func reserved(point: Vector2) -> bool:
	for i: int in points.size():
		if owners[i] == "-" and point.distance_squared_to(points[i]) < 36.0:
			return true
	return false


func recover(point: Vector2) -> bool:
	var bot: UnitBase
	for candidate: UnitBase in ops.squad.fighters():
		if not bot or candidate.pos.distance_to(point) < bot.pos.distance_to(point):
			bot = candidate
	if not bot:
		ops.game._message("Select a fighter to recover the cache.")
		return false
	if not bot.travel(point, "MOVE"):
		ops.game._message("No open path to the cache.")
		return false
	if bot == ops.game.rover:
		ops.game.destination = -1
		ops.opening.link_delay = 0.0
	bot.holding = false
	bot.target = ""
	ops.select_unit(bot)
	ops.squad.orders = PackedVector2Array([point])
	ops.squad.acknowledge(true)
	ops.game._message("Recover cache   /   X stop   N redeploy")
	return true


func reset(data: Dictionary) -> void:
	_allocate()
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = int(GameState.world_seed) ^ 0x5C1A
	_delay = 0.2
	_dispatch = {}
	teams = {"": GameState.syndicate}
	scores = {"": [0, 0, 0]}
	for ip: String in CombatUnitAI.BASES:
		_dispatch[ip] = 44.0 + 9.0 * (Commanders.index(ip) - 1)
		teams[ip] = NetworkSim.nodes[ip].owner
		scores[ip] = [0, 0, 0]
	_bins.clear()
	_entries.clear()
	points.clear()
	kinds.clear()
	owners.clear()
	known.clear()
	stars.clear()
	drop = -1
	ending = -1
	kit = -1
	# Each side has one of each prize near its core. The outer finds are open to every faction.
	var homes: Array[Vector2] = [CombatUnitAI.HOME]
	homes.append_array(CombatUnitAI.BASES.values())
	var span: float = KharosTerrain.EXTENT - 12.0
	for i: int in COUNT:
		var point: Vector2
		var attempt: int = 0
		while true:
			if i < homes.size() * 3 and attempt < 160:
				point = homes[i / 3] + Vector2.from_angle(rng.randf_range(-PI, PI)) * rng.randf_range(34, 55)
			else:
				point = Vector2(rng.randf_range(-span, span), rng.randf_range(-span, span))
			point = point.round()
			if _clear(point):
				break
			attempt += 1
		points.append(point)
		var low: Vector2i = Vector2i(((point - Vector2.ONE * PICKUP_SCAN) / BIN_WIDTH).floor())
		var high: Vector2i = Vector2i(((point + Vector2.ONE * PICKUP_SCAN) / BIN_WIDTH).floor())
		for x: int in range(low.x, high.x + 1):
			for z: int in range(low.y, high.y + 1):
				_bins[Vector2i(x, z)] = i
		kinds.append(i % 3)
		owners.append("-")
		_models[i].position = ops.game.ground(point)
		_models[i].hide()
		if i % 3 == 2:
			for n: int in range(i, i - 2, -1):
				var pick: int = rng.randi_range(i - 2, n)
				var kind: int = kinds[n]
				kinds[n] = kinds[pick]
				kinds[pick] = kind
	if data.is_empty():
		known.append(0)
	else:
		owners.assign(data.owners)
		stars.assign(data.get("stars", []))
		for index: Variant in data.known:
			known.append(int(index))
		_dispatch = data.dispatch.duplicate()
		if data.has("drop"):
			drop = int(data.drop[0])
			ending = int(data.drop[1])
			kit = FrontierDispatch.drop_kit(ending)
		for i: int in COUNT:
			if owners[i] != "-":
				scores[owners[i]][kinds[i]] += 1


func place_drop() -> void:
	var run: PlanetRun = GameState.planets
	if not run.frontier or run.voyage.is_empty():
		return
	var last: Dictionary = run.voyage.back()
	if last.sector + 1 != run.chart.sector or last.choices < 4:
		return
	var options: Array[Vector2] = []
	for i: int in range(1, COUNT):
		var point: Vector2 = points[i]
		var distance: float = point.distance_to(CombatUnitAI.HOME)
		var rival: float = INF
		for base: Vector2 in CombatUnitAI.BASES.values():
			rival = minf(rival, base.distance_to(point))
		var cost: float = absf(distance - 100.0)
		if is_finite(rival):
			cost += 0.45 * absf(distance - rival) + maxf(0.0, 60.0 - rival) * 3.0
		if point.distance_to(ops.events.site) < 34.0:
			cost += 90.0
		options.append(Vector2(cost, i))
	options.sort()
	for option: Vector2 in options:
		var i: int = int(option.y)
		var trip: PackedVector2Array = ops.game.find_route(ops.game.rover.pos, points[i], false)
		if trip.is_empty() or trip[-1].distance_to(points[i]) > RADIUS:
			continue
		drop = i
		ending = FrontierDispatch.ending(int(last.tape), (int(last.choices) & 3) - 1, (int(last.choices) >> 2) - 1)
		kit = FrontierDispatch.drop_kit(ending)
		known.append(i)
		return


func chart_stars() -> void:
	if GameState.planets.chart.get("path") != Frontier.Path.OBSERVATORY:
		return
	var home: Vector2 = CombatUnitAI.HOME
	for distance: float in [45.0, 98.0, 146.0]:
		var options: Array[Vector2] = []
		for i: int in points.size():
			if i == drop or i in stars:
				continue
			var point: Vector2 = points[i]
			var cost: float = absf(point.distance_to(home) - distance)
			for other: int in stars:
				cost += maxf(0.0, 78.0 - point.distance_to(points[other])) * 2.0
			if stars.size() == 2:
				var axis: Vector2 = points[stars[0]].direction_to(points[stars[1]])
				cost += maxf(0.0, 55.0 - absf(axis.cross(point - points[stars[0]]))) * 2.0
			if drop >= 0:
				cost += maxf(0.0, 62.0 - point.distance_to(points[drop])) * 3.0
			options.append(Vector2(cost, i))
		options.sort()
		for option: Vector2 in options:
			var id: int = int(option.y)
			var trip: PackedVector2Array = ops.game.find_route(ops.game.rover.pos, points[id], false)
			if not trip.is_empty() and trip[-1].distance_to(points[id]) <= RADIUS:
				stars.append(id)
				break
	if stars.size() != STAR_NAMES.size():
		stars.clear()
	for id: int in stars:
		if id not in known:
			known.append(id)


func reading(id: int) -> bool:
	var owner: String = owners[id]
	return owner != "-" and (Commanders.allied("", owner) or ops.diplomacy.sharing(owner))


func star_count(personal: bool = false) -> int:
	var total: int = 0
	for id: int in stars:
		if owners[id] == "" or (not personal and reading(id)):
			total += 1
	return total


func constellation() -> bool:
	return star_count() == STAR_NAMES.size() and star_count(true) > 0


func sender() -> String:
	return FrontierDispatch.TAPES[ending / 4][1].get_slice(" ", 0)


func _equipped(ip: String, kind: int) -> bool:
	return kit == kind and owners[drop] == ip


func valid(data: Dictionary) -> bool:
	if data.is_empty():
		return true
	if not data.get("owners") is Array or data.owners.size() != COUNT:
		return false
	for owner: Variant in data.owners:
		if owner not in ["-", ""] and owner not in CombatUnitAI.BASES:
			return false
	if not data.get("known") is Array or data.known.size() > COUNT or not data.get("dispatch") is Dictionary:
		return false
	for index: Variant in data.known:
		if not ops._number(index, 0, COUNT - 1) or index != int(index) or data.known.count(index) > 1 or data.owners[index] != "-":
			return false
	if data.has("drop"):
		if not GameState.planets.frontier or not data.drop is Array or data.drop.size() != 2:
			return false
		for slot: int in 2:
			if not ops._number(data.drop[slot], 0, (COUNT if slot == 0 else FrontierDispatch.DROP_NOTES.size()) - 1) or data.drop[slot] != int(data.drop[slot]):
				return false
		var index: int = int(data.drop[0])
		if index == 0 or (data.owners[index] == "-" and data.drop[0] not in data.known):
			return false
	if data.has("stars"):
		if GameState.planets.chart.get("path") != Frontier.Path.OBSERVATORY or not data.stars is Array or data.stars.size() != STAR_NAMES.size():
			return false
		for i: Variant in data.stars:
			if not ops._number(i, 0, COUNT - 1) or i != int(i) or data.stars.count(i) != 1:
				return false
			if data.owners[i] == "-" and i not in data.known or data.has("drop") and data.drop[0] == i:
				return false
	for ip: String in CombatUnitAI.BASES:
		if not ops._number(data.dispatch.get(ip), 0.0, 120.0):
			return false
	return true


func snapshot() -> Dictionary:
	var data: Dictionary = {"owners": owners.duplicate(), "known": known.duplicate(), "dispatch": _dispatch.duplicate()}
	if stars:
		data["stars"] = stars.duplicate()
	if drop >= 0:
		data["drop"] = [drop, ending]
	return data


func mobility(bot: UnitBase) -> float:
	if not teams.has(bot.faction):
		return ops.events.travel_factor
	var boost: float = 0.10 if teams[bot.faction] == "Cipher-Vane Collective" else 0.0
	if ops.diplomacy.licensed(bot.faction, Diplomacy.TECH["Cipher-Vane Collective"]):
		boost = 0.05
	var speed: float = (1.0 + boost + 0.04 * mini(3, scores[bot.faction][1])) * ops.events.travel_factor
	if _equipped(bot.faction, Kit.DRIVE):
		speed *= 1.06
	if bot.faction.is_empty() and bot.code in UnitBase.FIGHTERS and GameState.planets.active_tech(PlanetEvents.World.VESPER):
		return speed * 1.1
	return speed


func armor(bot: UnitBase) -> float:
	var damage: float = 0.9 if teams.get(bot.faction) == "Kinetix Corp" else 1.0
	if ops.diplomacy.licensed(bot.faction, Diplomacy.TECH["Kinetix Corp"]):
		damage = 0.95
	if _equipped(bot.faction, Kit.PLATE):
		damage *= 0.95
	return damage * 0.92 if bot.faction.is_empty() and GameState.planets.active_tech(PlanetEvents.World.NACRE) else damage


func extraction(bot: UnitBase) -> float:
	var rate: float = GameState.planets.drill_rate(bot.faction.is_empty()) * ops.events.harvest_factor
	if _equipped(bot.faction, Kit.CUTTER):
		rate *= 1.08
	if ops.diplomacy.licensed(bot.faction, Diplomacy.TECH["Aether-Dynamics"]):
		return 1.05 * rate
	return (1.1 if teams.get(bot.faction) == "Aether-Dynamics" else 1.0) * rate


func sensor(bot: UnitBase) -> float:
	var bonus: float = 2.0 * mini(3, scores[bot.faction][2]) if scores.has(bot.faction) else 0.0
	if _equipped(bot.faction, Kit.OPTICS):
		bonus += 3.0
	return bonus + 4.0 if bot.faction.is_empty() and GameState.planets.active_tech(PlanetEvents.World.KHAROS) else bonus


func nearest_known(origin: Vector2) -> Vector2:
	var target: Vector2 = Vector2.INF
	for index: int in known:
		if origin.distance_squared_to(points[index]) < origin.distance_squared_to(target):
			target = points[index]
	return target


func _nearest_free(origin: Vector2, ip: String = "") -> int:
	var opening: bool = not ip.is_empty() and ops.battle.peace_left() > 0.0
	var scouts: Array[UnitBase] = []
	if not ip.is_empty():
		for bot: UnitBase in ops.units:
			if bot.hp <= 0.0 or bot.carrier or bot.flipped > 0.0 or bot.faction == ip or bot.faction not in teams:
				continue
			if ops.diplomacy.sharing(ip, bot.faction):
				scouts.append(bot)
	var best: float = INF
	var choice: int = -1
	for i: int in COUNT:
		if owners[i] != "-" or (ip.is_empty() and i in known):
			continue
		var distance: float = origin.distance_squared_to(points[i])
		if opening and (distance > 105.0 * 105.0 or points[i].distance_to(CombatUnitAI.HOME) < 90.0):
			continue
		# A live report justifies up to twice the journey of an unconfirmed lead.
		for scout: UnitBase in scouts:
			if scout.pos.distance_to(points[i]) <= ops.vision.sensor_range(scout):
				distance *= 0.25
				break
		if i == drop:
			distance *= 0.25
		elif i in stars and not ip.is_empty():
			distance *= 0.55
		if distance < best:
			best = distance
			choice = i
	return choice


func _claim(i: int, owner: String) -> void:
	if owners[i] != "-":
		return
	owners[i] = owner
	_models[i].hide()
	var mapped: bool = i in known
	known.erase(i)
	var kind: int = kinds[i]
	scores[owner][kind] += 1
	var reward: String
	if kind == 0 or scores[owner][kind] > 3:
		if owner.is_empty():
			GameState.credits += PAYOUT
		else:
			ops.battle.rivals[owner].credits += PAYOUT
		reward = "+%d CR" % PAYOUT
	elif kind == 1:
		reward = "+4% fleet speed"
	else:
		reward = "+2 m sensor range"
		if owner.is_empty():
			var next: int = _nearest_free(points[i])
			if next >= 0:
				known.append(next)
				reward += " / New cache marked"
		else:
			_dispatch[owner] = minf(_dispatch[owner], 10.0)
	if owner.is_empty():
		if i == drop:
			reward += " / " + BOOSTS[kit]
		var name_tag: String = sender() + " drop" if i == drop else KINDS[kind]
		if i in stars:
			name_tag = STAR_NAMES[stars.find(i)] + " star"
		ops.alert(name_tag + " / " + reward)
		AudioSynth.play("deposit")
	elif i == drop:
		ops.alert("%s took the dead drop / %s" % [Commanders.name_of(owner), BOOSTS[kit]])
	elif i in stars:
		ops.alert("%s found %s / %s" % [Commanders.name_of(owner), STAR_NAMES[stars.find(i)], "Reading shared" if reading(i) else "Request live intel"])
	elif mapped or ops.vision.sees(points[i]):
		ops.alert(Commanders.name_of(owner) + " claimed the " + KINDS[kind].to_lower() + ".")


func _explore(ip: String, delta: float) -> void:
	_dispatch[ip] = maxf(0.0, _dispatch[ip] - delta)
	if _dispatch[ip] > 0.0:
		return
	_dispatch[ip] = 9.0
	var guards: Array[UnitBase] = ops.battle._guards(ip)
	if guards.size() < 2:
		return
	var origin: Vector2 = CombatUnitAI.BASES[ip]
	var choice: int = _nearest_free(origin, ip)
	if choice < 0:
		return
	var point: Vector2 = points[choice]
	for bot: UnitBase in guards:
		if not bot.engaging and bot.travel(point, "EXPLORE"):
			_dispatch[ip] = (65.0 if Commanders.strategy(ip) == "Pioneer" else 88.0) - sensor(bot) * 2.0
			return


func resolve_pickups() -> void:
	_entries.clear()
	for bot: UnitBase in ops.units:
		var origin: Vector2 = bot.pickup_origin if bot.pickup_origin.is_finite() else bot.pos
		bot.pickup_origin = Vector2.INF
		if bot.hp <= 0.0 or bot.carrier or bot.flipped > 0.0 or bot.code not in UnitBase.FIGHTERS or not teams.has(bot.faction):
			continue
		var cell: Vector2i = Vector2i((bot.pos / BIN_WIDTH).floor())
		var i: int = _bins.get(cell, -1)
		if i < 0 or owners[i] != "-":
			continue
		var at: float = origin.distance_squared_to(points[i]) - RADIUS * RADIUS
		if at > 0.0:
			if bot.pos == origin:
				continue
			at = Geometry2D.segment_intersects_circle(origin, bot.pos, points[i], RADIUS)
			if at < 0.0:
				if bot.pos.distance_to(points[i]) > RADIUS + 0.00003:
					continue
				at = 1.0
		if _entries.has(i):
			var other: Dictionary = _entries[i]
			if is_equal_approx(at, other.at):
				var tie: int = (i + int(GameState.world_seed)) % teams.size()
				if (teams.keys().find(bot.faction) + tie) % teams.size() >= (teams.keys().find(other.faction) + tie) % teams.size():
					continue
			elif at > other.at:
				continue
		_entries[i] = {"at": at, "faction": bot.faction}
	for i: int in _entries:
		_claim(i, _entries[i].faction)


func tick(delta: float) -> void:
	_delay -= delta
	if _delay > 0.0:
		return
	var elapsed: float = 0.2 - _delay
	_delay = 0.2
	for ip: String in CombatUnitAI.BASES:
		_explore(ip, elapsed)
	refresh_visibility()


func refresh_visibility() -> void:
	for i: int in COUNT:
		if owners[i] != "-":
			continue
		var point: Vector2 = points[i]
		var live: bool = ops.vision.sees(point)
		_models[i].visible = live
		if live and i not in known:
			known.append(i)
