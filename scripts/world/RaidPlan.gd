class_name RaidPlan
extends RefCounted

const ANGLES: Array[float] = [0.0, 0.44, -0.44, 0.94, -0.94, 1.76, -1.76, 2.44, -2.44]
const SPREAD: Array[float] = [0.0, 0.27, -0.27]

var strength: int = 0
var contacts: Array[int] = []
var faction: String
var _ops: FieldOperations
var _threats: PackedVector3Array = []
var _targets: Array[BuildingBase] = []
var _score: float
var _goal: Vector2
var _via: Vector2
var _strategy: String


static func defender(bot: UnitBase) -> bool:
	return bot.config.has("damage") and bot.friendly() and bot.hp > 0.0 and not bot.carrier and bot.pos.distance_squared_to(CombatUnitAI.HOME) <= 900.0


func _init(sim: FieldOperations, ip: String) -> void:
	_ops = sim
	faction = ip
	var local: bool = FieldOperations.kharos()
	var live: Array[Vector3] = []
	if local:
		live = sim.industry.sensors(ip)
	var powered: bool = GameState.power_mw >= 0
	for b: BuildingBase in sim.grid.buildings:
		if local and not RivalIndustry.covered(b.world_pos, live):
			continue
		if not b.powered or b.outpost or b.world_pos.distance_squared_to(CombatUnitAI.HOME) > 48.0 * 48.0:
			continue
		if b.code == "PulseTurret" and powered:
			_threats.append(Vector3(b.world_pos.x, b.world_pos.y, GameState.units_buildings.buildings.PulseTurret.range_m))
			strength += 2
		elif b.code not in ["GeothermalTap", "SilicaRefinery", "BotFoundry"]:
			continue
		_targets.append(b)
		if local:
			contacts.append(b.get_instance_id())
	var sectors: int = 0
	for bot: UnitBase in sim.units:
		if not defender(bot) or (local and not RivalIndustry.covered(bot.pos, live)):
			continue
		_threats.append(Vector3(bot.pos.x, bot.pos.y, bot.config.range_m))
		strength += 1
		if local:
			sectors |= 1 << (roundi((bot.pos - CombatUnitAI.HOME).angle() * 4.0 / PI) & 7)
	if sectors:
		contacts.append(-sectors)


func _risk(start: Vector2, bend: Vector2, finish: Vector2) -> float:
	var cost: float = 0.0
	for threat: Vector3 in _threats:
		var center: Vector2 = Vector2(threat.x, threat.y)
		var near: float = center.distance_to(Geometry2D.get_closest_point_to_segment(center, start, bend))
		if bend != finish:
			near = minf(near, center.distance_to(Geometry2D.get_closest_point_to_segment(center, bend, finish)))
		cost += maxf(0.0, threat.z + 1.5 - near) * 2.2
		if center.distance_squared_to(finish) <= threat.z * threat.z:
			cost += 22.0
	return cost


func _open(point: Vector2) -> bool:
	var cell: Vector2i = Vector2i(point)
	return _ops.game.navigation.is_in_boundsv(cell) and not _ops.game.navigation.is_point_solid(cell)


func _route(start: Vector2, goal: Vector2) -> PackedVector2Array:
	if _open(goal) and _ops.game._clear(start, goal):
		return PackedVector2Array([goal])
	return _ops.game.find_route(start, goal, false)


func _consider(bot: UnitBase, target: Vector2, mission: String, value: float, spread: float) -> void:
	var approach: Vector2 = target.direction_to(bot.pos).rotated(spread)
	var distance: float = bot.pos.distance_to(target)
	for angle: float in ANGLES:
		var radial: Vector2 = approach.rotated(angle)
		var goal: Vector2 = (target + radial * 10.5).round()
		if not _open(goal):
			continue
		var bend: Vector2 = goal
		if angle != 0.0 and distance > 20.0:
			bend = (target + radial * 24.0).round()
			if not _open(bend):
				continue
		var cost: float = bot.pos.distance_to(bend) + bend.distance_to(goal) - value
		if _strategy == "Flanker" and absf(angle) >= 0.9:
			cost -= 18.0
		if cost >= _score:
			continue
		cost += _risk(bot.pos, bend, goal)
		if cost < _score:
			_score = cost
			_goal = goal
			_via = bend
			bot.objective = target
			bot.tactic = "Flank core" if target == CombatUnitAI.HOME and angle != 0.0 else mission


func order(bot: UnitBase, slot: int) -> void:
	assert(bot.faction == faction)
	if Commanders.peaceful("", bot.faction):
		_ops.battle.patrol(bot)
		return
	_strategy = Commanders.strategy(bot.faction)
	var home: Vector2 = CombatUnitAI.HOME
	var previous: Vector2 = bot.objective if bot.tactic != "" else home
	var hits: float = bot.timer if bot.state == "ATTACK" else 0.0
	bot.stop()
	bot.patrol = -1
	bot.holding = false
	bot.state = "ATTACK"
	bot.objective = home
	bot.tactic = "Raid core"
	if bot.pos.distance_squared_to(home) < 11.5 * 11.5 and previous == home:
		bot.timer = hits
		return
	var spread: float = SPREAD[slot % SPREAD.size()]
	_score = INF
	_goal = (home + home.direction_to(bot.pos) * 9.0).round()
	_via = _goal
	_consider(bot, home, "Raid core", 0.0, spread)
	for b: BuildingBase in _targets:
		var value: float = 24.0 * (1.0 - b.hp / b.max_hp)
		if _strategy == "Siege":
			value += 30.0
		elif _strategy == "Prospector" and b.code == "SilicaRefinery":
			value += 20.0
		if b.world_pos == previous:
			value += 5.0
		match b.code:
			"PulseTurret":
				_consider(bot, b.world_pos, "Silence turret", value + 11.0, spread)
			"GeothermalTap":
				var blackout: bool = not FieldOperations.kharos() and GameState.power_mw >= 0 and GameState.power_mw < int(GameState.units_buildings.buildings.GeothermalTap.power_mw)
				_consider(bot, b.world_pos, "Cut power", value + (27.0 if blackout else 3.0), spread)
			"BotFoundry", "SilicaRefinery":
				_consider(bot, b.world_pos, "Disrupt production", value + (15.0 if b.code == "BotFoundry" else 6.0), spread)
	if bot.pos.distance_squared_to(bot.objective) < 11.5 * 11.5:
		return
	bot.path = _route(bot.pos, _via)
	if _via != _goal:
		var start: Vector2 = bot.pos if bot.path.is_empty() else bot.path[-1]
		bot.path.append_array(_route(start, _goal))
