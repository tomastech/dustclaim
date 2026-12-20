class_name TacticsTest
extends Node

const SOUTH: Vector2i = Vector2i(27, 37)
const WEST: Vector2i = Vector2i(22, 32)
const CORNER: Vector2i = Vector2i(22, 36)

@onready var game: RelayField = $Main
@onready var ops: FieldOperations = game.ops
@onready var war: CombatUnitAI = ops.battle


func _start() -> void:
	game.parser.submit("new 1 173 classic confirm")
	ops.advisor.set_paused(true)
	var battle: Dictionary = war.snapshot().duplicate(true)
	battle.opening = 0.0
	war.reset(battle)
	GameState.credits = 5000
	for i: int in ops.units.size():
		ops.units[i].pos = game._nearest(Vector2(30 + 4 * i, 44))
		ops.units[i].align()
	GameState.rover = game.rover.pos


func _build(code: String, pad: Vector2i) -> bool:
	if not ops.grid.place("Foundation", pad) or not ops.grid.place(code, pad):
		return false
	ops.grid.tick(25.0)
	return ops.grid.at(pad).powered


func _step(frames: int) -> void:
	for i: int in frames:
		game._process(0.05)


func _raid_sight(reverse: bool) -> void:
	assert(GameState.start_game("Kinetix Corp", 173, 192, 2, 1, true, Commanders.Mode.FREE, [], [], true, 0))
	ops.advisor.set_paused(true)
	ops.opening.reset({}, false)
	GameState.planets.open_conflict = true
	var pad: Vector2i = GridBuilder.HQ + Vector2i(-4, 4)
	assert(_build("SilicaRefinery", pad))
	var plant: BuildingBase = ops.grid.at(pad)
	var sides: Array[String] = [NetworkSim.EAST, NetworkSim.WEST]
	if reverse:
		sides.reverse()
	var attackers: Dictionary = {}
	for ip: String in sides:
		var origin: Vector2 = game._nearest(war.BASES[ip] + Vector2(6, 5))
		var bot: UnitBase = ops.spawn("VanguardRover", origin, ip)
		attackers[ip] = bot
		var plan: RaidPlan = RaidPlan.new(ops, ip)
		plan.order(bot, 0)
		assert(not plan.strength and plan._targets.is_empty() and bot.objective == war.HOME)
	var west: UnitBase = attackers[NetworkSim.WEST]
	var east: UnitBase = attackers[NetworkSim.EAST]
	var path: PackedVector2Array = west.path.duplicate()
	var scout: UnitBase = ops.spawn("VanguardRover", plant.world_pos + Vector2(5, 0), NetworkSim.EAST)
	var direct: UnitBase = ops.spawn("BastionTank", game._nearest(war.HOME + Vector2(-6, 63)), NetworkSim.EAST)
	assert(direct.travel(game._nearest(war.HOME + Vector2(-6, 36)), "ATTACK"))
	var destination: Vector2 = direct.path[-1]
	scout.flipped = 3.0
	war._survey()
	assert(east.objective == war.HOME and west.path == path)
	scout.flipped = 0.0
	war._survey()
	assert(plant in RaidPlan.new(ops, NetworkSim.EAST)._targets)
	assert(east.objective == plant.world_pos and west.objective == war.HOME and west.path == path)
	assert(direct.tactic.is_empty() and direct.path[-1] == destination)
	ops.destroy(direct, "")
	assert(RaidPlan.new(ops, NetworkSim.WEST)._targets.is_empty())
	if reverse:
		# A spotter can leave before the next 1.5 s survey.
		war._raid_contacts.clear()
	scout.pos = war.BASES[NetworkSim.EAST]
	war._survey()
	assert(east.objective == war.HOME)
	var index: int = ops.units.find(east)
	var state: Dictionary = JSON.parse_string(JSON.stringify(ops.snapshot()))
	assert(ops.valid(state))
	ops.reset(state)
	war._survey()
	assert(ops.units[index].objective == war.HOME)


func _ready() -> void:
	get_tree().quit(1)
	AudioSynth.muted = true
	var east: String = NetworkSim.EAST
	var west: String = NetworkSim.WEST
	_start()
	war.tick(0.05)
	war._incoming(west, 1)
	var bot: UnitBase = ops.units.back()
	assert(bot.tactic == "Raid core" and war.rivals[west].units == 0)
	var direct: Vector2 = bot.path[-1]
	game.rover.pos = Vector2(-20, 10)
	game.rover.align()
	_step(31)
	assert(bot.tactic == "Flank core" and bot.path[-1].distance_to(direct) > 10.0)

	_start()
	war._incoming(west, 1)
	bot = ops.units.back()
	assert(bot.tactic == "Raid core" and _build("PulseTurret", SOUTH))
	assert(bot.tactic == "Silence turret" and bot.objective == ops.grid.center(SOUTH))
	var snapshot: Dictionary = JSON.parse_string(JSON.stringify(ops.snapshot()))
	assert(ops.valid(snapshot))
	ops.reset(snapshot)
	bot = ops.units.back()
	assert(bot.tactic == "Silence turret" and not bot.path.is_empty())
	snapshot.units[-1].tactic = "unknown"
	assert(not ops.valid(snapshot))
	_step(1100)
	assert(ops.grid.at(SOUTH) == null and bot.hp < bot.maximum and bot.state == "PATROL")

	_start()
	assert(_build("PulseTurret", SOUTH))
	war._incoming(east, 1)
	bot = ops.units.back()
	assert(bot.tactic == "Flank core")
	var funds: int = GameState.credits
	_step(1000)
	assert(bot.state == "PATROL" and bot.hp == bot.maximum and GameState.credits < funds)
	assert(ops.grid.at(SOUTH).hp == ops.grid.at(SOUTH).max_hp)

	_start()
	assert(_build("PulseTurret", WEST) and _build("BotFoundry", CORNER) and _build("GeothermalTap", SOUTH))
	war._incoming(west, 1)
	bot = ops.units.back()
	assert(bot.tactic == "Cut power" and GameState.power_mw >= 0)
	_step(1060)
	assert(ops.grid.at(SOUTH) == null and GameState.power_mw < 0 and bot.tactic == "Disrupt production")
	assert(ops.grid.at(CORNER).hp < ops.grid.at(CORNER).max_hp)

	_start()
	assert(_build("PulseTurret", WEST) and _build("PulseTurret", SOUTH))
	var force: Dictionary = war.rivals[west]
	force.units = 3
	force.wave = 0.0
	var budget: int = force.credits
	war._mobilize(west, 0.05)
	assert(force.units == 0 and force.credits == budget and ops.units.size() == 6)
	for slot: int in range(3, 6):
		assert(ops.units[slot].state == "ATTACK")
	war._incoming(west, 3)
	assert(ops.units.size() == 6)

	_start()
	PactChange.set_truce(ops, east, west, true)
	_step(61 * 20)
	force = war.rivals[east]
	budget = force.credits
	assert(budget >= war.RAID_COST and budget < war.RAID_COST + ops.industry.reserve(east))
	war._train(east)
	assert(force.train == 0.0 and force.credits == budget)
	_step(59 * 20)
	var site: Dictionary = ops.industry.outpost(east)
	assert(not site.is_empty() and not war._guards(east).is_empty())
	var guard: UnitBase = war._guards(east)[0]
	guard.stop()
	guard.patrol = 2
	war.patrol(guard)
	assert(guard.state == "PATROL" and guard.path[-1].distance_to(site.pos) < 9.0)
	_raid_sight(false)
	_raid_sight(true)
	print("Adaptive flanks, saved assaults, siege, funded waves, patrols and faction-specific Kharos raid sight passed")
	get_tree().quit(0)
