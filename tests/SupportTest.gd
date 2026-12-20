class_name SupportTest
extends Node

const WEST: String = NetworkSim.WEST
const EAST: String = NetworkSim.EAST

@onready var game: RelayField = $TacticalWorld
@onready var ops: FieldOperations = game.ops


func _start() -> bool:
	if not GameState.start_game("Kinetix Corp", 173, 192, 2, 1):
		return false
	ops.select_army()
	ops.battle.reveal(EAST)
	game.hud.toggle("diplomacy")
	game.hud._contact(WEST)
	game.hud._contact("form")
	ops.cancel()
	return Commanders.allied("", WEST) and game.hud._foes == 1


func _checkpoint() -> bool:
	return ops.valid(JSON.parse_string(JSON.stringify(ops.snapshot()))) and GameState.save_game().begins_with("Saved") and GameState.load_game().begins_with("Loaded")


func _ready() -> void:
	get_tree().quit(1)
	if FileAccess.file_exists(GameState.SAVE_PATH) or FileAccess.file_exists(GameState.SAVE_PATH + ".tmp"):
		push_error("Checkpoint exists. Use an empty test directory.")
		return
	AudioSynth.muted = true
	assert(_start())
	assert(ops.battle._incoming(EAST, 1, null, WEST))
	ops.allies.tick(1.0)
	assert(ops.allies.requests.has(WEST))
	game.hud.toggle("diplomacy")
	assert(game.hud.partner == WEST)
	game.hud._contact("decline")
	ops.allies.tick(1.0)
	assert(ops.allies.requests.is_empty() and game.rover.state == "IDLE")
	var crawler: UnitBase = ops.spawn("CrawlerHarvester", game._nearest(CombatUnitAI.HOME + Vector2(12, 4)))
	ops.squad.change([crawler], true)
	game.hud._contact("send")
	assert(crawler.state == "IDLE" and game.rover.state == "ATTACK_MOVE")

	assert(_start())
	assert(ops.battle._incoming(EAST, 1))
	ops.allies.tick(1.0)
	var guard: UnitBase = ops.allies._guard(WEST)
	assert(guard and guard.patrol < 0 and not guard.path.is_empty())
	assert(not ops.allies.reinforce(WEST) and _checkpoint())
	assert(ops.allies._guard(WEST))
	assert(PactChange.set_ally(ops, WEST, false))
	assert(not ops.allies._guard(WEST) and ops.valid(ops.snapshot()))

	assert(_start())
	assert(not ops.allies.strike(WEST, WEST))
	assert(ops.allies.strike(WEST, EAST) and game.rover.target == EAST)
	assert(ops.allies._joint(EAST) and _checkpoint() and ops.allies._joint(EAST))
	var escort: UnitBase
	for bot: UnitBase in ops.units:
		if bot.faction == WEST and bot.tactic == CombatUnitAI.RIVAL_RAID:
			escort = bot
	assert(escort)
	escort.pos = escort.objective.move_toward(CombatUnitAI.HOME, 29.0)
	assert(ops.allies.rallying(escort))
	game.rover.pos = escort.objective.move_toward(CombatUnitAI.HOME, 30.0)
	assert(not ops.allies.rallying(escort))
	assert(PactChange.set_ally(ops, EAST, true))
	assert(not ops.allies._joint(EAST) and ops.valid(ops.snapshot()))

	assert(_start())
	ops.attack_core(EAST)
	assert(ops.allies._joint(EAST))
	assert(DirAccess.remove_absolute(GameState.SAVE_PATH) == OK)
	print("SOS choices, allied defense, guard recall, squad rendezvous and checkpoint orders passed")
	get_tree().quit(0)
