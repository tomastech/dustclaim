class_name RivalSignalsTest
extends Node

const EAST: String = NetworkSim.EAST
const WEST: String = NetworkSim.WEST

@onready var game: RelayField = $TacticalWorld
@onready var ops: FieldOperations = game.ops
@onready var war: CombatUnitAI = ops.battle


func _start() -> void:
	game.parser.submit("new 1 173 classic confirm")
	ops.advisor.set_paused(true)


func _raid() -> void:
	_start()
	war.tick(12.0)
	assert(war.rivals[EAST].intel.target == "" and war.rivals[WEST].active == "")
	war._opening = 0.0
	war.rivals[EAST].wave = 20.0
	war._decision(EAST, {"action": "hack_and_scrub", "target_ip": WEST})
	assert(war.rivals[WEST].active.is_empty())
	war.tick(5.0)
	var tape: Dictionary = war.rivals[EAST].intel
	assert(tape.target == WEST and tape.credits == war.rivals[WEST].credits and tape.guards > 0)
	assert(war.rival_signals.headline().is_empty() and not ops.signals.used)
	var advantage: float = war.rival_signals.advantage(EAST, WEST)
	war.rivals[WEST].credits -= 100
	assert(advantage > 0 and war.rival_signals.advantage(EAST, WEST) == advantage)
	assert(PactChange.set_ally(ops, EAST, true))
	assert(war._incoming(EAST, 1, null, WEST))
	var rover: UnitBase = ops.units.filter(func(bot: UnitBase) -> bool: return bot.tactic == CombatUnitAI.RIVAL_RAID)[0]
	war.combat(rover)
	assert(not tape.spent)
	rover.pos = CombatUnitAI.BASES[WEST] + Vector2.UP * 22.0
	war.combat(rover)
	assert(tape.spent and war.rivals[WEST].active == "turret_disable")
	assert("Guns offline" in war.rival_signals.headline())
	rover.pos = CombatUnitAI.BASES[WEST] + Vector2.UP * 14.0
	var hp: float = rover.hp
	war._defenses(0.1)
	assert(rover.hp == hp)
	var state: Dictionary = JSON.parse_string(JSON.stringify(ops.snapshot()))
	assert(ops.valid(state))
	ops.reset(state)
	assert(war.rivals[EAST].intel.spent and war.rivals[WEST].effect_source == EAST)
	state.battle.rivals[EAST].intel.target = EAST
	assert(not ops.valid(state))
	state.battle.rivals[EAST].erase("intel")
	assert(ops.valid(state))
	PactChange.set_truce(ops, EAST, WEST, true)
	assert(war.rivals[WEST].active.is_empty() and war.rival_signals.advantage(EAST, WEST) == 0)
	war.tick(95.0)
	assert(war.rivals[EAST].intel.target == "" and war.rivals[WEST].active.is_empty())


func _industry() -> void:
	_start()
	war._opening = 0.0
	var plant: Dictionary = ops.industry._site(WEST, "SilicaRefinery")
	var waiting: float = plant.remaining
	war.tick(5.0)
	assert(war.rivals[WEST].active == "industry")
	ops.industry.tick(1.0)
	assert(plant.remaining == waiting)
	war.tick(RivalSignals.OUTAGE)
	ops.industry.tick(1.0)
	assert(plant.remaining < waiting)
	assert(war.rivals[WEST].intel.ward > 0.0)
	assert(war.rivals[EAST].intel.target == WEST and war.rivals[WEST].intel.target == EAST)
	war._decision(EAST, {"action": "hack_and_scrub", "target_ip": WEST})
	assert(war.rivals[WEST].active.is_empty())
	war.rivals[WEST].bomb = "radar_blind"
	war._trigger(WEST)
	war.rivals[EAST].intel.wait = 0.0
	war.rivals[WEST].intel.ward = 0.0
	war.tick(1.0)
	assert(war.rivals[WEST].active == "radar_blind" and war.rivals[WEST].effect_source == "")
	assert(ops.valid(ops.snapshot()))


func _selection() -> void:
	assert(GameState.start_game("Kinetix Corp", 173, 192, 3, 1, true, Commanders.Mode.TEAMS, [1, 2, 1, 2]))
	var flint: String = Commanders.IPS[2]
	var base: Vector2 = CombatUnitAI.BASES[WEST]
	var original: Dictionary = CombatUnitAI.BASES.duplicate()
	CombatUnitAI.BASES[EAST] = base + Vector2.UP * 60.0
	CombatUnitAI.BASES[flint] = base + Vector2.RIGHT * 90.0
	war._opening = 0.0
	assert(war._objective(WEST) == EAST)
	war._decision(WEST, {"action": "hack_and_scrub", "target_ip": flint})
	war.rival_signals.tick(WEST, 10.0)
	war.rivals[WEST].priority = ""
	assert(war._objective(WEST) == flint)
	war.rivals[WEST].intel.wait = 0.0
	assert(war._objective(WEST) == EAST)
	CombatUnitAI.BASES = original


func _ready() -> void:
	get_tree().quit(1)
	AudioSynth.muted = true
	_raid()
	_industry()
	_selection()
	print("Rival intelligence, raid timing, outages, visibility, ceasefires and checkpoint compatibility passed")
	get_tree().quit(0)
