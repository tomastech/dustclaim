class_name RivalSiting
extends RefCounted

const GAP: float = 9.0
const FRONT: float = 24.0
const RADIUS: float = 19.0
const RANGE: float = 15.0

var ops: FieldOperations
var _main: Dictionary = {}
var _remote: Dictionary = {}
var _access: Dictionary = {}
var _frontier: Dictionary = {}
var _epoch: int = -1


func configure(sim: FieldOperations) -> void:
	ops = sim
	refresh()


func for_save(rows: Array) -> RivalSiting:
	if _epoch == KharosTerrain.epoch or not KharosTerrain.randomized or not FieldOperations.kharos():
		refresh()
		return self
	# Validate only saved pads before commit. The live planner indexes every pad during paced landing.
	var pads: Dictionary = {}
	var limit: float = KharosTerrain.BUILD_LIMIT
	for row: Variant in rows:
		if row is Dictionary and ops._number(row.get("x"), -limit, limit) and ops._number(row.get("z"), -limit, limit):
			pads[Vector2(row.x, row.z)] = true
	if pads.is_empty():
		return self # Empty or malformed rows never reach a pad lookup.
	var check := RivalSiting.new()
	check.ops = ops
	check.refresh(null, pads)
	return check


func refresh(progress: MatchSetup.Landing = null, pads: Dictionary = {}) -> void:
	if _epoch == KharosTerrain.epoch:
		return
	_epoch = KharosTerrain.epoch
	_main.clear()
	_remote.clear()
	_access.clear()
	_frontier.clear()
	if CombatUnitAI.BASES.is_empty():
		return
	for ip: String in CombatUnitAI.BASES:
		_main[ip] = []
	for i: int in range(KharosTerrain.VEINS.size()):
		_remote[i] = []
	var approaches: PackedVector2Array = []
	for i: int in range(8):
		approaches.append(Vector2.from_angle(i * PI / 4.0) * 6.0)
	var candidates: Array = KharosTerrain.site_candidates()
	for index: int in candidates.size():
		if progress and index % 32 == 0:
			await progress.checkpoint(0.69 + 0.11 * index / candidates.size())
		var point: Vector2 = candidates[index]
		if (not pads.is_empty() and not pads.has(point)) or not _usable(point):
			continue
		var exits: int = 0
		for offset: Vector2 in approaches:
			if _open(point + offset, 2.0):
				exits += 1
		if exits < 3:
			continue
		_access[point] = exits
		var forward: bool = true
		for ip: String in CombatUnitAI.BASES:
			var core: Vector2 = CombatUnitAI.BASES[ip]
			var distance: float = point.distance_to(core)
			if distance < FRONT:
				forward = false
			if distance <= RADIUS and core.direction_to(point).dot(core.direction_to(CombatUnitAI.HOME)) < 0.96:
				_main[ip].append(point)
		if forward and point.distance_to(CombatUnitAI.HOME) >= 31.0:
			_frontier[point] = true
			for i: int in KharosTerrain.ore_candidates(point):
				var d: float = point.distance_to(ops.vein(i))
				if d >= 10.5 and d <= ForwardBases.ORE_RANGE:
					_remote[i].append(point)


func _open(point: Vector2, width: float) -> bool:
	if maxf(absf(point.x), absf(point.y)) > KharosTerrain.LIMIT:
		return false
	for core: Vector2 in KharosTerrain.RIVAL_SITES:
		if point.distance_to(core) < (12.6 if width >= 4 else 6.5):
			return false
	for relay: Vector2 in KharosTerrain.SITES:
		if point.distance_to(relay) < width + 5.0:
			return false
	return ops.game.terrain.clear_ground(point, width)


func _usable(point: Vector2) -> bool:
	var cell: Vector2i = ops.grid.cell_at(point)
	if point.distance_to(CombatUnitAI.HOME) < 23.0 or not ops.grid.basalt(cell):
		return false
	for tile: Vector2i in ops.grid._tiles("SilicaRefinery", cell):
		if not ops.grid.basalt(tile):
			return false
	return _open(point, 4.0)


func valid(point: Vector2, ip: String, code: String, mine: int) -> bool:
	if mine < 0:
		if point in _main[ip]:
			return true
		if KharosTerrain.randomized:
			return false
		if point == RivalIndustry.LEGACY_PADS[ip][RivalIndustry.PLAN.find(code)]:
			return true
		var legacy: Vector2 = KharosTerrain.LEGACY_CORES[ip]
		var distance: float = point.distance_to(legacy)
		return distance >= 12.6 and distance <= RADIUS and point in _access and legacy.direction_to(point).dot(legacy.direction_to(CombatUnitAI.HOME)) < 0.96
	return point in _remote[mine] if code == "SilicaRefinery" else point in _frontier and point.distance_to(ops.vein(mine)) <= 28.0


func valid_capture(point: Vector2, code: String) -> bool:
	refresh()
	if not point.is_finite() or maxf(absf(point.x), absf(point.y)) > KharosTerrain.BUILD_LIMIT:
		return false
	if code == "PulseTurret":
		return _access.has(point)
	var cell: Vector2i = ops.grid.cell_at(point)
	if code != "SilicaRefinery" or ops.grid.center(cell) != point or not ops.grid._outpost_location(cell):
		return false
	for tile: Vector2i in ops.grid._tiles(code, cell):
		if not ops.grid.basalt(tile):
			return false
	return _open(point, 4.0)


func _quality(ip: String, code: String, point: Vector2, avoid: Vector2, tight: bool = false) -> float:
	if point.distance_to(avoid) < 6.0 or ops.expedition.reserved(point) or ops.events.reserved(point):
		return -INF
	var center: Vector2i = ops.grid.cell_at(point)
	for x: int in range(-1, 2):
		for z: int in range(-1, 2):
			if ops.grid.slabs.has(center + Vector2i(x, z)):
				return -INF
	var score: float = float(_access[point]) * 0.65
	for site: Dictionary in ops.industry.sites:
		if ops.industry._overlap(point, site.pos, tight and site.captured):
			return -INF
		if site.ip != ip:
			continue
		var gap: float = point.distance_to(site.pos)
		if code == "PulseTurret":
			var reach: float = GameState.units_buildings.buildings.PulseTurret.range_m
			if site.code == "PulseTurret":
				score -= maxf(0.0, reach * 2.0 - gap)
			elif gap <= reach:
				score += 4.0
		elif code != "SilicaRefinery" and not site.outpost and gap < GAP + 3.0:
			score += 2.0
	for b: BuildingBase in ops.grid.buildings:
		var distance: float = point.distance_to(b.world_pos)
		if distance < GAP:
			return -INF
		score -= maxf(0.0, 23.0 - distance)
	for bot: UnitBase in ops.units:
		if bot.air or bot.hp <= 0.0:
			continue
		var distance: float = point.distance_to(bot.pos)
		if distance < 5.0:
			return -INF
		if distance < 21.0 and not Commanders.allied(bot.faction, ip):
			score -= maxf(0.0, 21.0 - distance)
	var noise: int = hash([GameState.world_seed, ip, code, point])
	return score + float(noise % 1000) * 0.009


func front(ip: String, point: Vector2) -> Vector2:
	if not KharosTerrain.randomized:
		return CombatUnitAI.HOME
	var strategy: String = Commanders.strategy(ip)
	var focus: Vector2 = Vector2.ZERO
	var closest: float = INF
	if not Commanders.peaceful(ip, ""):
		focus = CombatUnitAI.HOME
		closest = point.distance_squared_to(focus)
	for target: String in CombatUnitAI.BASES:
		if Commanders.peaceful(ip, target):
			continue
		var core: Vector2 = CombatUnitAI.BASES[target]
		var d: float = point.distance_squared_to(core)
		if d < closest:
			focus = core
			closest = d
	if strategy in ["Hunter", "Raider", "Siege", "Prospector"]:
		for site: Dictionary in ops.industry.sites:
			if Commanders.peaceful(ip, site.ip) or site.remaining > 0.0:
				continue
			if strategy != "Siege" and site.code != "SilicaRefinery":
				continue
			var d: float = point.distance_squared_to(site.pos)
			if d < closest:
				focus = site.pos
				closest = d
	return focus


func main(ip: String, code: String, avoid: Vector2) -> Vector2:
	var core: Vector2 = CombatUnitAI.BASES[ip]
	var heading: Vector2 = core.direction_to(front(ip, core))
	var strategy: String = Commanders.strategy(ip) if KharosTerrain.randomized else ""
	var best: Vector2 = Vector2.INF
	var top: float = -INF
	for point: Vector2 in _main[ip]:
		var score: float = _quality(ip, code, point, avoid)
		if not is_finite(score):
			continue
		var exposure: float = core.direction_to(point).dot(heading)
		score -= absf(point.distance_to(core) - 14.5)
		match code:
			"SilicaRefinery":
				var yield_score: float = -100.0
				for i: int in range(ops.patches.size()):
					if ops.patches[i] < 0.01:
						continue
					var d: float = point.distance_to(ops.vein(i))
					var offer: float = ops.patches[i] / 55.0 - absf(d - 13.0) * 1.65
					if offer <= yield_score:
						continue
					if d < 10.5:
						offer -= 15.0
					if not _open(point + point.direction_to(ops.vein(i)) * 5.8, 1.8):
						offer -= 15.0
					yield_score = maxf(yield_score, offer)
				score += yield_score
			"GeothermalTap":
				score -= exposure * 10.0
			"BotFoundry":
				if strategy in ["Raider", "Hunter", "Siege"]:
					score += exposure * (15.0 if strategy == "Siege" else 8.0)
				elif strategy == "Flanker":
					score += 16.0 * core.direction_to(point).cross(heading)
				else:
					score += (1.0 - absf(exposure)) * 8.0
			"PulseTurret":
				if point.distance_to(core) <= GameState.units_buildings.buildings.PulseTurret.range_m:
					score += 12.0
				score += exposure * (22.0 if strategy == "Warden" else 12.0)
		if score > top:
			best = point
			top = score
	return best


func guard(ip: String, plant: Vector2, mine: int, avoid: Vector2, captured: bool = false) -> Vector2:
	var top: float = -INF
	var choice: Vector2 = Vector2.INF
	var dock: Vector2 = plant + plant.direction_to(ops.vein(mine)) * 5.8
	var heading: Vector2 = plant.direction_to(front(ip, plant))
	var candidates: Dictionary = _access if captured else _frontier
	for index: int in range(225):
		var point: Vector2 = plant + Vector2(index % 15 - 7, floori(index / 15.0) - 7) * 2.0
		if not candidates.has(point):
			continue
		var gap: float = point.distance_to(plant)
		if gap < (6.0 if captured else GAP) or gap > RANGE or point.distance_to(dock) < 5.0:
			continue
		if not captured and point.distance_to(ops.vein(mine)) > 28.0:
			continue
		var score: float = _quality(ip, "PulseTurret", point, avoid, captured)
		score += 6.0 * heading.dot(plant.direction_to(point))
		score -= absf(gap - 11.0) + point.distance_to(ops.vein(mine)) * 0.4
		if score > top:
			choice = point
			top = score
	return choice


func expansion(ip: String, avoid: Vector2, excluded: int, sentry: Dictionary) -> Dictionary:
	var picked: Dictionary = {}
	var top: float = -INF
	var core: Vector2 = CombatUnitAI.BASES[ip]
	var home: Dictionary = ops.industry._site(ip, "SilicaRefinery")
	var strategy: String = Commanders.strategy(ip) if KharosTerrain.randomized else ""
	var reach: float = {"Warden": 55.0, "Flanker": 98.0, "Pioneer": 119.0, "Hunter": 101.0, "Siege": 115.0}.get(strategy, 86.0)
	var heading: Vector2 = core.direction_to(front(ip, core))
	var yield_weight: float = 13.0 if strategy == "Prospector" else 22.0
	var claims: Dictionary = {}
	for other: Dictionary in ops.industry.sites:
		if other.ip != ip and other.mine >= 0:
			var penalty: float = 55.0
			if KharosTerrain.randomized:
				penalty = INF if Commanders.allied(ip, other.ip) else (4.0 if strategy == "Prospector" else 37.0)
			claims[other.mine] = float(claims.get(other.mine, 0.0)) + penalty
	for i: int in range(ops.patches.size()):
		if _remote[i].is_empty() or ops.patches[i] < 0.01 or i == excluded or (not sentry.is_empty() and i != sentry.mine):
			continue
		var bearing: Vector2 = core.direction_to(ops.vein(i))
		var forward: float = bearing.dot(heading)
		if strategy == "Flanker":
			forward = bearing.cross(heading) * 1.15 + forward * 0.35
		var value: float = ops.patches[i] / yield_weight - absf(core.distance_to(ops.vein(i)) - reach) * 0.34 + forward * 16.0
		value -= maxf(0.0, 85.0 - ops.vein(i).distance_to(CombatUnitAI.HOME)) * 0.6
		if not home.is_empty() and home.pos.distance_to(ops.vein(i)) < 22.0:
			value -= 45.0
		value -= float(claims.get(i, 0.0))
		if value + 15.0 <= top:
			continue
		for point: Vector2 in _remote[i]:
			if not sentry.is_empty() and point.distance_to(sentry.pos) > RANGE:
				continue
			var score: float = value - absf(point.distance_to(ops.vein(i)) - 13.0) * 2.0 - absf(point.distance_to(core) - reach) * 0.12
			if score + 15.0 <= top:
				continue
			score += _quality(ip, "SilicaRefinery", point, avoid)
			if score <= top:
				continue
			var direction: Vector2 = point.direction_to(ops.vein(i))
			var dock: Vector2 = point + direction * 5.8
			var face: Vector2 = ops.vein(i) - direction * (KharosTerrain.VEINS[i].y + 2.2)
			if not _open(dock, 1.8) or not ops.game._clear(dock, face):
				continue
			if sentry.is_empty() and not guard(ip, point, i, avoid).is_finite():
				continue
			top = score
			picked = {"pos": point, "mine": i}
	return picked
