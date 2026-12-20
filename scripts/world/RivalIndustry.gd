class_name RivalIndustry
extends Node3D

const PLAN: Array[String] = ["SilicaRefinery", "GeothermalTap", "BotFoundry", "PulseTurret"]
const ARMORED_PLAN: Array[String] = ["SilicaRefinery", "BotFoundry", "GeothermalTap", "PulseTurret"]
const FORTIFIED_PLAN: Array[String] = ["SilicaRefinery", "GeothermalTap", "PulseTurret", "BotFoundry"]
const LEGACY_PADS: Dictionary = {
	"192.0.2.81": [Vector2(27, -44), Vector2(42, -54), Vector2(55, -40), Vector2(46, -23)],
	"192.0.2.96": [Vector2(-50, 29), Vector2(-52, 44), Vector2(-36, 52), Vector2(-21, 41)]
}
const LOAD_SIZE: float = 48.0
const FIRST_BUILD: float = 14.0

var ops: FieldOperations
var sites: Array[Dictionary] = []
var _accounts: Dictionary = {}
var _siting: RivalSiting = RivalSiting.new()
var _revision: int = 0


func configure(sim: FieldOperations) -> void:
	ops = sim
	_siting.configure(sim)


func reset(data: Dictionary, progress: MatchSetup.Landing = null) -> void:
	await _siting.refresh(progress)
	for site: Dictionary in sites:
		site.model.queue_free()
	sites.clear()
	_accounts.clear()
	for ip: String in CombatUnitAI.BASES:
		if progress:
			await progress.checkpoint(0.80 + 0.05 * _accounts.size() / CombatUnitAI.BASES.size())
		var account: Dictionary = {"wait": FIRST_BUILD, "worker": -1.0, "second": -1.0, "owed": 0,
			"avoid": [], "excluded": -1, "stranded": 0.0, "idle": false}
		_accounts[ip] = account
		if data.is_empty():
			var start: Vector2 = _siting.main(ip, "SilicaRefinery", Vector2.INF)
			if start.is_finite():
				_build(ip, "SilicaRefinery", FIRST_BUILD, start)
		else:
			account.merge(data.accounts[ip].duplicate(true), true)
	for row: Dictionary in data.get("sites", []):
		var site: Dictionary = _build(row.ip, row.code, row.remaining, _position(row), row.get("mine", -1), row)
		if row.has("crew"):
			var roster: Array[UnitBase] = _roster(row.ip)
			if int(row.crew) < roster.size():
				site.crew = roster[int(row.crew)]
	ops._refresh()


func _position(row: Dictionary) -> Vector2:
	if not row.has("x"):
		return LEGACY_PADS[row.ip][PLAN.find(row.code)]
	return Vector2(row.x, row.z)


func _build(ip: String, code: String, remaining: float, point: Vector2, mine: int = -1, row: Dictionary = {}) -> Dictionary:
	var maximum: float = GameState.units_buildings.buildings[code].max_hp
	var model: RelayModels = RelayModels.new()
	model.team = Commanders.model(ip)
	model.model_name = code
	model.position = ops.game.ground(point)
	model.visible = row.get("seen", false)
	add_child(model)
	var site: Dictionary = {"ip": ip, "code": code, "pos": point, "model": model, "maximum": maximum,
		"outpost": mine >= 0, "mine": mine, "captured": row.get("captured", false),
		"hp": float(row.get("hp", maximum)), "remaining": remaining, "seen": model.visible, "fire": float(row.get("fire", 0))}
	if site.captured:
		if code == "SilicaRefinery":
			site.second = float(row.get("second", 0.0))
			site.stranded = float(row.get("stranded", 0.0))
		else:
			site.anchor = Vector2(row.anchor[0], row.anchor[1])
	model.integrity(site.hp / maximum)
	sites.append(site)
	_revision += 1
	_progress(site)
	return site


func _progress(site: Dictionary) -> void:
	var seconds: float = GameState.units_buildings.buildings[site.code].build_seconds
	site.model.construct(site.remaining, seconds)
	site.model.activity(site.remaining == 0.0)


func _site(ip: String, code: String, remote: bool = false) -> Dictionary:
	for site: Dictionary in sites:
		if site.ip == ip and site.code == code and site.outpost == remote and not site.captured:
			return site
	return {}


func has(ip: String, code: String) -> bool:
	return _site(ip, code).get("remaining", -1.0) == 0.0


func outpost(ip: String) -> Dictionary:
	var plant: Dictionary = _site(ip, "SilicaRefinery", true)
	if plant.get("remaining", -1.0) == 0.0:
		return plant
	for site: Dictionary in sites:
		if site.captured and site.ip == ip and site.code == "SilicaRefinery":
			return site
	return {}


func outpost_at(point: Vector2) -> Dictionary:
	for site: Dictionary in sites:
		if site.pos == point and site.outpost and site.code == "SilicaRefinery" and site.remaining <= 0.0:
			return site
	return {}


func _sentry(site: Dictionary) -> Dictionary:
	if not site.captured:
		return _site(site.ip, "PulseTurret", true)
	for turret: Dictionary in sites:
		if turret.captured and turret.ip == site.ip and turret.code == "PulseTurret" and turret.anchor == site.pos:
			return turret
	return {}


func guard_site(site: Dictionary) -> Dictionary:
	if site.is_empty() or not is_same(site, outpost_at(site.get("pos", Vector2.INF))):
		return {}
	var guard: Dictionary = _sentry(site)
	return guard if guard.get("remaining", -1.0) == 0.0 else {}


func guarding_site(site: Dictionary) -> bool:
	return not guard_site(site).is_empty()


func guarding_outpost(ip: String) -> bool:
	return guarding_site(outpost(ip))


func release_outpost(site: Dictionary) -> bool:
	if site.is_empty() or not is_same(site, outpost_at(site.get("pos", Vector2.INF))) or guarding_site(site):
		return false
	_retire(site.ip, site.mine, site)
	ops._refresh()
	return true


func _nearest_mine(point: Vector2, skip: int = -1) -> int:
	var best: float = INF
	var mine: int = -1
	for i: int in range(ops.patches.size()):
		if i == skip or ops.patches[i] < 0.01:
			continue
		var distance: float = point.distance_squared_to(ops.vein(i))
		if distance < best:
			best = distance
			mine = i
	return mine


static func covered(point: Vector2, sensors: Array[Vector3]) -> bool:
	for sensor: Vector3 in sensors:
		if point.distance_squared_to(Vector2(sensor.x, sensor.y)) <= sensor.z * sensor.z:
			return true
	return false


func sensors(ip: String) -> Array[Vector3]:
	var core: Vector2 = CombatUnitAI.BASES[ip]
	var live: Array[Vector3] = [Vector3(core.x, core.y, FieldVision.RADII.CommandCore)]
	for site: Dictionary in sites:
		if site.ip == ip and site.remaining <= 0.0 and site.hp > 0.0:
			live.append(Vector3(site.pos.x, site.pos.y, 18.0 if site.code == "PulseTurret" else 13.0))
	for unit: UnitBase in ops.units:
		if unit.faction == ip and unit.hp > 0.0 and not unit.carrier and (unit.hostile() or not FieldOperations.kharos()):
			live.append(Vector3(unit.pos.x, unit.pos.y, ops.vision.sensor_range(unit)))
	return live


func survey(ip: String) -> Dictionary:
	var core: Vector2 = CombatUnitAI.BASES[ip]
	var live: Array[Vector3] = sensors(ip)
	var chart: Array[Vector3] = live.duplicate()
	chart.append(Vector3(core.x, core.y, 28.0))
	var danger: Array[Vector3] = []
	for unit: UnitBase in ops.units:
		if unit.hp <= 0 or unit.carrier or unit.code == "CrawlerHarvester" or unit.faction == ip or Commanders.peaceful(ip, unit.faction):
			continue
		if covered(unit.pos, live):
			danger.append(Vector3(unit.pos.x, unit.pos.y, float(unit.config.get("range_m", 10)) + 1.0))
	var reach: float = GameState.units_buildings.buildings.PulseTurret.range_m
	if not Commanders.peaceful(ip, ""):
		for building: BuildingBase in ops.grid.buildings:
			if building.code == "PulseTurret" and building.remaining <= 0.0 and covered(building.world_pos, live):
				danger.append(Vector3(building.world_pos.x, building.world_pos.y, reach))
	for site: Dictionary in sites:
		if site.ip != ip and site.code == "PulseTurret" and site.remaining <= 0.0 and not Commanders.peaceful(ip, site.ip) and covered(site.pos, live):
			danger.append(Vector3(site.pos.x, site.pos.y, reach))
	var center: Vector2 = ops.hazard.center
	if ops.hazard.warning > 0.0 and covered(center, live):
		danger.append(Vector3(center.x, center.y, SeismicLeviathan.RANGE + 1.0))
	return {"live": live, "chart": chart, "danger": danger, "dry": _accounts[ip].get_or_add("dry", [])}


func can_take(point: Vector2) -> bool:
	if not _siting.valid_capture(point, "SilicaRefinery"):
		return false
	for site: Dictionary in sites:
		if site.pos == point and site.outpost and site.code == "SilicaRefinery" and site.remaining <= 0.0:
			continue
		if _overlap(point, site.pos, true):
			return false
	for tile: Vector2i in ops.grid._tiles("SilicaRefinery", ops.grid.cell_at(point)):
		var occupied: BuildingBase = ops.grid.at(tile)
		if occupied and (not occupied.outpost or occupied.world_pos != point or occupied.remaining > 0.0):
			return false
	return true


func take_outpost(ip: String, point: Vector2, hp: float) -> void:
	if ip not in _accounts or not is_finite(hp) or hp <= 0.0 or not can_take(point):
		return
	if not outpost_at(point).is_empty() or ops.grid.at(ops.grid.cell_at(point)) != null:
		return
	var mine: int = maxi(0, _nearest_mine(point))
	var health: float = minf(hp, GameState.units_buildings.buildings.SilicaRefinery.max_hp)
	var plant: Dictionary = _build(ip, "SilicaRefinery", 0.0, point, mine,
		{"captured": true, "hp": health, "seen": ops.vision.sees(point)})
	ops._refresh()
	_operate(ip, true, 0.0, plant)


func _overlap(point: Vector2, other: Vector2, captured: bool) -> bool:
	if not captured:
		return point.distance_to(other) < RivalSiting.GAP
	var gap: Vector2 = (point - other).abs()
	return maxf(gap.x, gap.y) < 6.0


func reserve(ip: String) -> int:
	if not _accounts.has(ip):
		return 0
	var costs: Dictionary = GameState.units_buildings.buildings
	if KharosTerrain.randomized:
		if _site(ip, "GeothermalTap").is_empty():
			return int(costs.GeothermalTap.cost_credits)
		if _site(ip, "PulseTurret").is_empty():
			if Commanders.strategy(ip) == "Pioneer" and _site(ip, "SilicaRefinery", true).is_empty():
				return int(costs.SilicaRefinery.cost_credits)
			return int(costs.PulseTurret.cost_credits)
	if not has(ip, "PulseTurret"):
		return 0
	if not _accounts[ip].idle and _site(ip, "SilicaRefinery", true).is_empty():
		return int(costs.SilicaRefinery.cost_credits)
	if not _accounts[ip].idle and _site(ip, "PulseTurret", true).is_empty():
		return int(costs.PulseTurret.cost_credits)
	for plant: Dictionary in sites:
		if plant.ip == ip and plant.captured and plant.code == "SilicaRefinery" and _sentry(plant).is_empty():
			return int(costs.PulseTurret.cost_credits)
	return 0


func depot(ip: String) -> Vector2:
	if not CombatUnitAI.BASES.has(ip):
		return Vector2.INF
	var base: Vector2 = CombatUnitAI.BASES[ip]
	if not has(ip, "BotFoundry"):
		return _dock(base, base + Vector2(-1, -1 if base.x > 0 else 0), 11.5)
	var plant: Vector2 = _site(ip, "BotFoundry").pos
	return _dock(plant, _siting.front(ip, plant), 5.8)


func _dock(center: Vector2, toward: Vector2, distance: float) -> Vector2:
	var offset: Vector2 = center.direction_to(toward) * distance
	for i: int in range(8):
		var point: Vector2 = ops.game._nearest(center + offset.rotated(i * PI / 4.0))
		if not ops.units.any(func(bot: UnitBase) -> bool: return not bot.air and bot.hp > 0 and bot.pos.distance_to(point) < 4.0):
			return point
	return ops.game._nearest(center + offset)


func damage(site: Dictionary, amount: float, attacker: String = "") -> void:
	if not is_finite(amount) or amount <= 0.0:
		return
	for active: Dictionary in sites:
		if not is_same(active, site) or Commanders.peaceful(attacker, site.ip):
			continue
		site.hp = maxf(0.0, site.hp - amount)
		if site.hp <= 0.0:
			ops.demolish(site.pos, site.model)
		else:
			site.model.integrity(site.hp / site.maximum)
			ops.record_hit(site.pos, site.model.contact_height(), minf(1.0, amount / 160.0), false)
		ops.diplomacy.aggression(attacker, site.ip, 3 if site.hp <= 0.0 else 2)
		if site.hp == 0.0:
			var account: Dictionary = _accounts[site.ip]
			account.wait = maxf(account.wait, 6.0)
			account.avoid = [site.pos.x, site.pos.y]
			if site.captured and site.code == "SilicaRefinery":
				_retire(site.ip, site.mine, site)
				ops._refresh()
				return
			site.model.queue_free()
			sites.erase(site)
			_revision += 1
			ops._refresh()
		return


func _pay(ip: String, cost: int, essential: bool) -> bool:
	var rival: Dictionary = ops.battle.rivals[ip]
	if cost <= 0 or (not essential and (rival.credits < cost or _accounts[ip].owed > 0)):
		return false
	var paid: int = mini(cost, int(rival.credits))
	rival.credits -= paid
	_accounts[ip].owed += cost - paid
	return true


func _expand(ip: String, delta: float) -> void:
	var account: Dictionary = _accounts[ip]
	account.wait = maxf(0.0, account.wait - delta)
	for site: Dictionary in sites:
		if site.ip != ip or site.remaining <= 0.0:
			continue
		site.remaining = maxf(0.0, site.remaining - delta)
		_progress(site)
		if site.remaining > 0.0:
			return
		if site.code == "SilicaRefinery":
			var bot: UnitBase = _worker(ip, site.outpost, site)
			if not bot:
				account["second" if site.outpost else "worker"] = 0.0
			elif site.outpost:
				bot.stop()
				bot.outpost_mine = site.mine
				bot.mine = -1
		break
	if account.wait > 0.0:
		return
	var avoid: Vector2 = Vector2.INF if account.avoid.is_empty() else Vector2(account.avoid[0], account.avoid[1])
	var strategy: String = Commanders.strategy(ip) if KharosTerrain.randomized else ""
	var plan: Array[String] = PLAN
	if strategy in ["Raider", "Siege"]:
		plan = ARMORED_PLAN
	elif strategy == "Warden":
		plan = FORTIFIED_PLAN
	for code: String in plan:
		if has(ip, code):
			continue
		var prospect: bool = strategy == "Prospector" and code == "BotFoundry"
		var pioneer: bool = strategy == "Pioneer" and code == "PulseTurret"
		if (prospect or pioneer) and not account.idle and _site(ip, "SilicaRefinery", true).is_empty():
			_forward(ip, avoid)
			return
		var spec: Dictionary = GameState.units_buildings.buildings[code]
		if code != "SilicaRefinery" and ops.battle.rivals[ip].credits < spec.cost_credits:
			return
		var point: Vector2 = _siting.main(ip, code, avoid)
		if not point.is_finite():
			account.wait = 1.0
			return
		if _pay(ip, int(spec.cost_credits), code == "SilicaRefinery"):
			_build(ip, code, float(spec.build_seconds), point)
		return
	_forward(ip, avoid)


func _forward(ip: String, avoid: Vector2) -> void:
	var account: Dictionary = _accounts[ip]
	var plant: Dictionary = _site(ip, "SilicaRefinery", true)
	var sentry: Dictionary = _site(ip, "PulseTurret", true)
	if not plant.is_empty() and not sentry.is_empty():
		_reinforce(ip, avoid)
		return
	var code: String = "SilicaRefinery" if plant.is_empty() else "PulseTurret"
	var spec: Dictionary = GameState.units_buildings.buildings[code]
	if account.owed > 0 or ops.battle.rivals[ip].credits < spec.cost_credits:
		return
	var point: Vector2 = Vector2.INF
	var mine: int = -1
	if plant.is_empty():
		var choice: Dictionary = _siting.expansion(ip, avoid, account.excluded, sentry)
		if choice.is_empty():
			account.wait = 5.0
			account.idle = true
			account.excluded = -1
			if not sentry.is_empty():
				_retire(ip, sentry.mine)
			else:
				_reinforce(ip, avoid)
			return
		point = choice.pos
		mine = choice.mine
	else:
		mine = plant.mine
		if _contested(ip, plant.pos):
			return
		point = _siting.guard(ip, plant.pos, mine, avoid)
		if not point.is_finite():
			account.avoid = []
			account.wait = 2.0
			return
	if _pay(ip, int(spec.cost_credits), false):
		account.idle = false
		account.excluded = -1
		_build(ip, code, float(spec.build_seconds), point, mine)


func _contested(ip: String, point: Vector2) -> bool:
	for bot: UnitBase in ops.units:
		if bot.state not in ["CAPTURE", "ATTACK"] or bot.pos.distance_to(point) > ForwardBases.CONTEST:
			continue
		if Commanders.peaceful(ip, ops.battle._team(bot)):
			continue
		if (bot.state == "CAPTURE" and SquadOrders.fighter(bot)) or ops.battle.claim_point(bot) == point:
			return true
	return false


func _reinforce(ip: String, avoid: Vector2) -> void:
	var spec: Dictionary = GameState.units_buildings.buildings.PulseTurret
	if _accounts[ip].owed > 0 or ops.battle.rivals[ip].credits < spec.cost_credits:
		return
	for plant: Dictionary in sites:
		if not plant.captured or plant.code != "SilicaRefinery" or plant.ip != ip or not _sentry(plant).is_empty():
			continue
		if _contested(ip, plant.pos):
			continue
		var point: Vector2 = _siting.guard(ip, plant.pos, plant.mine, avoid, true)
		if not point.is_finite():
			_accounts[ip].wait = 3.0
			continue
		if _pay(ip, int(spec.cost_credits), false):
			_build(ip, "PulseTurret", float(spec.build_seconds), point, plant.mine,
				{"captured": true, "anchor": [plant.pos.x, plant.pos.y]})
		return


func _retire(ip: String, mine: int, plant: Dictionary = {}) -> void:
	var account: Dictionary = _accounts[ip]
	if plant.is_empty():
		plant = _site(ip, "SilicaRefinery", true)
	var captured: bool = plant.get("captured", false)
	var worker: UnitBase = _assigned(plant)
	var guard: Dictionary = _sentry(plant) if captured else _site(ip, "PulseTurret", true)
	for site: Dictionary in sites.duplicate():
		if is_same(site, plant) or is_same(site, guard):
			site.hp = 0.0
			site.model.hide()
			site.model.queue_free()
			sites.erase(site)
			_revision += 1
	if not captured:
		account.excluded = mine
		account.wait = 3.0
		account.stranded = 0.0
	if worker:
		worker.mine = -1
		worker.travel(depot(ip), "RETURN")


func _roster(ip: String) -> Array[UnitBase]:
	var roster: Array[UnitBase] = []
	for bot: UnitBase in ops.units:
		if bot.faction == ip and bot.code == "CrawlerHarvester" and bot.hp > 0.0 and bot.outpost_mine >= 0:
			roster.append(bot)
	return roster


func _assigned(plant: Dictionary) -> UnitBase:
	if not is_instance_valid(plant.get("crew")):
		return null
	var bot: UnitBase = plant.crew
	if bot.hp <= 0.0 or bot not in ops.units or bot.faction != plant.ip:
		return null
	return bot


func _worker(ip: String, remote: bool = false, plant: Dictionary = {}) -> UnitBase:
	if remote:
		if plant.is_empty():
			plant = outpost(ip)
		var assigned: UnitBase = _assigned(plant)
		if assigned:
			return assigned
	for bot: UnitBase in ops.units:
		if bot.faction != ip or bot.code != "CrawlerHarvester" or bot.hp <= 0.0 or (bot.outpost_mine >= 0) != remote:
			continue
		if remote:
			var claimed: bool = false
			for other: Dictionary in sites:
				if other.get("crew") == bot:
					claimed = true
					break
			if claimed:
				continue
			if not plant.is_empty():
				plant.crew = bot
				if plant.captured:
					plant.second = -1.0
		return bot
	return null


func _replace(ip: String, plant: Dictionary, delta: float) -> UnitBase:
	var account: Dictionary = plant if plant.captured else _accounts[ip]
	var key: String = "second" if plant.outpost else "worker"
	if account[key] < 0.0:
		var spec: Dictionary = GameState.units_buildings.units.CrawlerHarvester
		if _pay(ip, int(spec.cost_credits), true):
			account[key] = float(spec.build_seconds)
		return null
	account[key] = maxf(0.0, account[key] - delta)
	if account[key] > 0.0 or ops.units.size() >= 128:
		return null
	account[key] = -1.0
	var toward: Vector2 = ops.vein(plant.mine) if plant.outpost else CombatUnitAI.HOME
	if KharosTerrain.randomized and not plant.outpost:
		var near: int = _nearest_mine(plant.pos)
		if near >= 0:
			toward = ops.vein(near)
	var bot: UnitBase = ops.spawn("CrawlerHarvester", _dock(plant.pos, toward, 5.8), ip)
	bot.outpost_mine = plant.mine
	if plant.outpost:
		plant.crew = bot
	return bot


func _halted(ip: String) -> bool:
	return ops.battle.rivals[ip].active == "industry" or ops.signals.blocks(ip, "industry")


func tick(delta: float) -> void:
	_siting.refresh()
	var before: int = _revision
	for ip: String in CombatUnitAI.BASES:
		if _halted(ip):
			continue
		_expand(ip, delta)
		_operate(ip, false, delta)
		_operate(ip, true, delta)
	for plant: Dictionary in sites:
		if plant.captured and plant.code == "SilicaRefinery" and not _halted(plant.ip):
			_operate(plant.ip, true, delta, plant)
	if _revision != before:
		ops._refresh()


func _operate(ip: String, remote: bool, delta: float, plant: Dictionary = {}) -> void:
	if plant.is_empty():
		plant = _site(ip, "SilicaRefinery", remote)
	if remote and plant.is_empty():
		return
	var bot: UnitBase = _worker(ip, remote, plant)
	if plant.is_empty() or plant.remaining > 0.0:
		if bot and bot.state not in ["IDLE", "RETURN"]:
			bot.stop()
		return
	var hauling: Dictionary = plant if plant.captured else _accounts[ip]
	if remote and (hauling.stranded >= 12.0 or ((not bot or bot.cargo == 0.0) and ops.patches[plant.mine] < 0.01)):
		if not plant.captured:
			_retire(ip, plant.mine, plant)
			return
		var alternate: int = _nearest_mine(plant.pos, plant.mine)
		hauling.stranded = 0.0
		if alternate < 0:
			if bot and bot.state != "IDLE":
				bot.stop()
			return
		plant.mine = alternate
		var turret: Dictionary = _sentry(plant)
		if not turret.is_empty():
			turret.mine = alternate
	if not bot:
		bot = _replace(ip, plant, delta)
	if not bot or not bot.hostile() or bot.carrier != null:
		return
	if remote and bot.outpost_mine != plant.mine:
		bot.stop()
		bot.outpost_mine = plant.mine
		bot.mine = -1
	if bot.state == "EVACUATE" and ops.hazard.warning > 0.0:
		return
	if ops.hazard.danger(bot):
		_evacuate(bot, plant.pos)
	elif bot.path.is_empty():
		_haul(bot, plant.pos, delta, hauling)


func _evacuate(bot: UnitBase, plant: Vector2) -> void:
	var refuge: Vector2 = plant
	var best: float = INF
	for i: int in range(8):
		var point: Vector2 = ops.game._nearest(plant + Vector2.from_angle(i * PI / 4.0) * 5.8)
		if point.distance_to(ops.hazard.center) <= SeismicLeviathan.RANGE + 1.0:
			continue
		var distance: float = point.distance_squared_to(bot.pos)
		if distance < best:
			best = distance
			refuge = point
	bot.travel(refuge, "EVACUATE")


func intake_path(start: Vector2, plant: Vector2) -> PackedVector2Array:
	if start.distance_to(plant) <= 6.6:
		return []
	var offset: Vector2 = plant.direction_to(start) * 5.8
	for i: int in 8:
		var point: Vector2 = plant + offset.rotated(i * PI / 4.0)
		var path: PackedVector2Array = ops.game.find_route(start, point, true)
		if not path.is_empty() and path[-1].distance_to(plant) <= 6.6:
			return path
	return []


func _return_load(bot: UnitBase, plant: Vector2, delta: float, hauling: Dictionary) -> void:
	if bot.state == "DOCK_BLOCKED":
		bot.timer -= delta
		if bot.timer > 0.0:
			return
	var offset: Vector2 = plant.direction_to(bot.pos) * 5.8
	for i: int in range(8):
		var point: Vector2 = plant + offset.rotated(i * PI / 4.0)
		if bot.travel(point, "RETURN_TO_REFINERY") and not bot.path.is_empty() and bot.path[-1].distance_to(plant) <= 6.6:
			if bot.outpost_mine >= 0:
				hauling.stranded = 0.0
			return
	bot.stop()
	bot.state = "DOCK_BLOCKED"
	bot.timer = 2.0
	if bot.outpost_mine >= 0:
		hauling.stranded += 2.0


func _haul(bot: UnitBase, plant: Vector2, delta: float, hauling: Dictionary) -> void:
	var capacity: float = GameState.planets.load_goal(bot.faction, minf(LOAD_SIZE, bot.config.cargo_capacity))
	var near: bool = bot.mine >= 0 and bot.mine < ops.patches.size() and bot.pos.distance_to(ops.vein(bot.mine)) <= 6.5
	if near and bot.cargo < capacity and ops.patches[bot.mine] > 0.0 and bot.state not in ["RETURN_TO_REFINERY", "UNLOADING"]:
		bot.state = "HARVESTING"
		var rate: float = float(bot.config.silica_per_second) * ops.expedition.extraction(bot)
		bot.cargo += ops.extract_ore(bot.mine, minf(capacity - bot.cargo, delta * rate))
		ops.hazard.vibrate(bot, delta * 2.0)
		return
	if bot.cargo > 0.0:
		if bot.pos.distance_to(plant) > 6.6:
			_return_load(bot, plant, delta, hauling)
		elif bot.state != "UNLOADING":
			bot.state = "UNLOADING"
			bot.timer = HarvesterAI.UNLOAD_TIME
		else:
			var due: float = bot.timer
			bot.timer -= delta
			if bot.timer <= HarvesterAI.TIME_EPSILON:
				_deliver(bot.faction, bot.cargo, due)
				bot.cargo = 0.0
				bot.mine = -1
				bot.stop()
		return
	bot.timer -= delta
	if bot.timer <= 0.0:
		bot.timer = 2.0
		if bot.outpost_mine < 0:
			if FieldOperations.kharos():
				var plan: Dictionary = ops.advisor._harvest_plan(bot.pos, plant, -1, bot)
				if not plan.is_empty():
					bot.mine = plan.mine
					bot.path = plan.path
					bot.state = "SEEK_SILICA"
				return
			var nearby: int = _nearest_mine(plant)
			if nearby >= 0 and not ops.seek(bot, nearby):
				ops.seek(bot)
		else:
			hauling.stranded = 0.0 if ops.seek(bot, bot.outpost_mine) else hauling.stranded + 2.0


func _deliver(ip: String, amount: float, within_step: float = -1.0) -> void:
	GameState.planets.deliver(ip, roundi(amount), within_step)
	sell_ore(ip, amount)


func sell_ore(ip: String, amount: float) -> void:
	var rival: Dictionary = ops.battle.rivals[ip]
	var account: Dictionary = _accounts[ip]
	var earnings: int = roundi(amount * GameState.planets.ore_value)
	var withheld: int = mini(account.owed, earnings)
	account.owed -= withheld
	rival.credits += mini(maxi(0, 4000 - int(rival.credits)), earnings - withheld)


func offline(z: int) -> void:
	for site: Dictionary in sites:
		if site.code != "SilicaRefinery" or site.remaining > 0.0:
			continue
		var bot: UnitBase = _worker(site.ip, site.outpost, site)
		if not bot or not bot.hostile() or bot.carrier != null or bot.mine < 0 or bot.mine >= ops.patches.size():
			continue
		if site.outpost and bot.mine != site.mine:
			continue
		var capacity: float = clampi(z, 0, 8) * minf(LOAD_SIZE, bot.config.cargo_capacity)
		var carried: float = minf(bot.cargo, capacity)
		var mined: float = ops.extract_ore(bot.mine, capacity - carried)
		bot.cargo -= carried
		_deliver(site.ip, carried + mined)


func snapshot() -> Dictionary:
	var rows: Array[Dictionary] = []
	for site: Dictionary in sites:
		var row: Dictionary = {"ip": site.ip, "code": site.code, "hp": site.hp, "remaining": site.remaining,
			"x": site.pos.x, "z": site.pos.y, "outpost": site.outpost, "mine": site.mine,
			"seen": site.seen, "fire": site.fire}
		var worker: UnitBase = _assigned(site)
		if worker:
			row.crew = _roster(site.ip).find(worker)
		if site.captured:
			row.captured = true
			if site.code == "SilicaRefinery":
				row.second = site.second
				row.stranded = site.stranded
			else:
				row.anchor = [site.anchor.x, site.anchor.y]
		rows.append(row)
	return {"accounts": _accounts.duplicate(true), "sites": rows}


func valid(data: Dictionary) -> bool:
	if data.is_empty():
		return true
	if not data.get("accounts") is Dictionary or data.accounts.size() != CombatUnitAI.BASES.size():
		return false
	for ip: String in CombatUnitAI.BASES:
		var account: Variant = data.accounts.get(ip)
		if not account is Dictionary or not ops._number(account.get("wait"), 0.0, FIRST_BUILD):
			return false
		for timer: Variant in [account.get("worker"), account.get("second", -1.0)]:
			if not ops._number(timer, -1.0, GameState.units_buildings.units.CrawlerHarvester.build_seconds) or (timer < 0 and timer != -1):
				return false
		if not account.get("idle", false) is bool or not ops._number(account.get("stranded", 0), 0.0, 12.0):
			return false
		var excluded: Variant = account.get("excluded", -1)
		if not ops._number(excluded, -1, KharosTerrain.VEINS.size() - 1) or excluded != int(excluded):
			return false
		var dry: Variant = account.get("dry", [])
		if not dry is Array or dry.size() > KharosTerrain.VEINS.size():
			return false
		for mine: Variant in dry:
			if not ops._number(mine, 0, KharosTerrain.VEINS.size() - 1) or mine != int(mine):
				return false
		var avoid: Variant = account.get("avoid", [])
		if not avoid is Array or avoid.size() not in [0, 2]:
			return false
		for value: Variant in avoid:
			if not ops._number(value, -KharosTerrain.BUILD_LIMIT, KharosTerrain.BUILD_LIMIT):
				return false
		if not ops._number(account.get("owed"), 0.0, 2147483647.0) or account.owed != int(account.owed):
			return false
	if not data.get("sites") is Array or data.sites.size() * 9 > GridBuilder.BOUNDS.get_area():
		return false
	var siting: RivalSiting = _siting.for_save(data.sites)
	var keys: Array[String] = []
	var building: Array[String] = []
	var points: Dictionary = {}
	var remote: Dictionary = {}
	var plants: Dictionary = {}
	var guards: Dictionary = {}
	var crews: Dictionary = {}
	for row: Variant in data.sites:
		if not row is Dictionary or not CombatUnitAI.BASES.has(row.get("ip")) or row.get("code") not in PLAN:
			return false
		if not row.get("captured", false) is bool:
			return false
		var captured: bool = row.get("captured", false)
		if row.has("x"):
			var fields: int = 10 + int(row.has("crew")) + int(row.has("captured"))
			if captured:
				fields += 2 if row.code == "SilicaRefinery" else 1
			if row.size() != fields or not ops._number(row.x, -KharosTerrain.BUILD_LIMIT, KharosTerrain.BUILD_LIMIT) or not ops._number(row.get("z"), -KharosTerrain.BUILD_LIMIT, KharosTerrain.BUILD_LIMIT):
				return false
			if not row.get("outpost") is bool or not ops._number(row.get("mine"), -1, KharosTerrain.VEINS.size() - 1):
				return false
			if row.mine != int(row.mine) or row.outpost != (row.mine >= 0):
				return false
		elif KharosTerrain.randomized or row.size() != 6:
			return false
		var mine: int = row.get("mine", -1)
		var point: Vector2 = _position(row)
		var spec: Dictionary = GameState.units_buildings.buildings[row.code]
		if not ops._number(row.get("hp"), 0.0, spec.max_hp) or row.hp <= 0:
			return false
		if not ops._number(row.get("remaining"), 0.0, spec.build_seconds):
			return false
		if row.has("crew"):
			if mine < 0 or row.code != "SilicaRefinery" or not ops._number(row.crew, 0, 127) or row.crew != int(row.crew):
				return false
			var member: String = "%s/%d" % [row.ip, row.crew]
			if crews.has(member):
				return false
			crews[member] = true
		if captured:
			if row.code not in ["SilicaRefinery", "PulseTurret"] or mine < 0 or not siting.valid_capture(point, row.code):
				return false
			if row.code == "SilicaRefinery":
				if row.remaining > 0.0 or not ops._number(row.get("stranded"), 0.0, 12.0):
					return false
				if not ops._number(row.get("second"), -1.0, GameState.units_buildings.units.CrawlerHarvester.build_seconds):
					return false
				if row.second < 0.0 and row.second != -1.0:
					return false
				plants[point] = row
			else:
				if not row.get("anchor") is Array or row.anchor.size() != 2:
					return false
				if not ops._number(row.anchor[0], -KharosTerrain.BUILD_LIMIT, KharosTerrain.BUILD_LIMIT) or not ops._number(row.anchor[1], -KharosTerrain.BUILD_LIMIT, KharosTerrain.BUILD_LIMIT):
					return false
				var anchor: Vector2 = Vector2(row.anchor[0], row.anchor[1])
				if guards.has(anchor) or anchor.distance_to(point) > RivalSiting.RANGE:
					return false
				guards[anchor] = row
		elif not siting.valid(point, row.ip, row.code, mine):
			return false
		for existing: Vector2 in points:
			if _overlap(point, existing, captured or points[existing]):
				return false
		points[point] = captured
		if mine >= 0 and not captured:
			if row.code not in ["SilicaRefinery", "PulseTurret"]:
				return false
			if row.ip in remote and (remote[row.ip].mine != mine or remote[row.ip].pos.distance_to(point) > RivalSiting.RANGE):
				return false
			remote[row.ip] = {"mine": mine, "pos": point}
		var key: String = row.ip + row.code + (str(point) if captured else ("front" if mine >= 0 else ""))
		if key in keys or not row.get("seen") is bool or not ops._number(row.get("fire"), 0.0, 30.0):
			return false
		keys.append(key)
		if row.remaining > 0:
			if row.ip in building:
				return false
			building.append(row.ip)
	for anchor: Vector2 in guards:
		if not plants.has(anchor) or guards[anchor].ip != plants[anchor].ip or guards[anchor].mine != plants[anchor].mine:
			return false
	return true
