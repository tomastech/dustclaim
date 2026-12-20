class_name SignalPilotTest
extends Node

const EAST: String = NetworkSim.EAST
const WEST: String = NetworkSim.WEST

@onready var game: RelayField = $TacticalWorld
@onready var ops: FieldOperations = game.ops
@onready var ai: FieldAdvisor = ops.advisor
@onready var desk: SignalDesk = ops.signals


func _start(mode: String) -> void:
	assert(GameState.start_game("Kinetix Corp", 173, 192, 2, 1, false))
	ai.set_autoplay(true)
	ai.standing.set_espionage(mode)


func _advance(seconds: float) -> void:
	for step: int in ceili(seconds * 4.0):
		desk.tick(0.25)


func _authority() -> void:
	_start("off")
	_advance(10)
	assert(desk.action.is_empty() and not desk.used)
	ai.set_autoplay(false)
	ai.standing.set_espionage("intel")
	_advance(10)
	assert(desk.action.is_empty() and not desk.used)
	ai.set_autoplay(true)
	ai.standing.set_avoid(WEST, true)
	PactChange.set_truce(ops, "", EAST, true)
	_advance(6)
	assert(desk.action.is_empty() and not desk.used)
	game.signals_view()
	PactChange.set_truce(ops, "", EAST, false)
	_advance(6)
	assert(desk.action.is_empty() and not desk.used)
	game.field_view()
	_advance(1.5)
	assert(desk.pilot.automatic and desk.action == "listen" and desk.target == EAST)
	game.parser.submit("abort")
	_advance(10)
	assert(not desk.pilot.automatic and desk.action.is_empty() and not desk.used)
	game.parser.submit("tune %d" % desk.answer())
	game.parser.submit("listen")
	ai.set_paused(true)
	_advance(5)
	assert(desk.used and EAST in desk.pilot.intel)


func _review() -> void:
	_start("ask")
	ai.standing.set_avoid(EAST, true)
	_advance(16)
	assert(desk.pilot.suggestion.ip == WEST and desk.pilot.suggestion.verb == "listen")
	assert(desk.action.is_empty() and not desk.used)
	var state: Dictionary = desk.snapshot()
	assert(desk.valid(state))
	state.pilot.suggestion.ip = EAST
	assert(not desk.valid(state))
	game.parser.submit("skip")
	_advance(10)
	assert(desk.pilot.suggestion.is_empty() and desk.action.is_empty() and not desk.used)
	_advance(desk.remaining + 10)
	assert(desk.pilot.suggestion.ip == WEST)
	game.signals_view()
	game.parser.submit("authorize")
	assert(desk.action == "listen" and desk.target == WEST)
	game.field_view()
	_advance(5)
	assert(desk.used and WEST in desk.pilot.intel)
	state = desk.snapshot()
	state.pilot.intel[WEST].ttl = -1.0
	assert(not desk.valid(state))
	_start("support")
	_advance(9.5)
	assert(desk.pilot.automatic)
	ai.standing.set_espionage("ask")
	_advance(4.0)
	assert(not desk.used and not desk.pilot.suggestion.is_empty() and desk.action.is_empty())


func _planning() -> void:
	_start("intel")
	ops.battle._opening = 0.0
	ops.battle.reveal(EAST)
	ops.battle.reveal(WEST)
	ops.battle.rivals[EAST].wave = 20.0
	assert(ai.pilot._objective() == WEST)
	ai.standing.set_avoid(WEST, true)
	_advance(9.5)
	assert(desk.pilot.automatic and desk.target == EAST and desk.action == "listen")
	assert(GameState.save_game().begins_with("Saved"))
	ai.set_paused(true)
	_advance(5)
	assert(not desk.pilot.automatic and not desk.used and desk.pilot.intel.is_empty())
	assert(GameState.load_game().begins_with("Loaded"))
	assert(desk.pilot.automatic and desk.action == "listen")
	_advance(5)
	ai.standing.set_avoid(WEST, false)
	assert(desk.pilot.intel[EAST].ready == 1 and desk.pilot.intel[EAST].wave <= 20.0)
	var invalid: Dictionary = desk.pilot.snapshot()
	invalid.intel[EAST].ttl = -1.0
	assert(not desk.pilot.valid(invalid, desk.action, desk.target, desk.used))
	assert(GameState.save_game().begins_with("Saved") and GameState.load_game().begins_with("Loaded"))
	assert(ai.pilot._objective() == EAST and "intel" in ai.pilot.raid_why(EAST).to_lower())
	ai.standing.set_required("raid", true)
	for i: int in 4:
		ops.spawn("VanguardRover", CombatUnitAI.RALLY + Vector2(3, i * 4))
	ai.pilot._attack()
	assert(ai.plans.pending.raid.ip == EAST)
	ai.plans.tick(AegisPlans.WINDOW + 1.0)
	assert(ai.plans.pending.has("raid") and not ops.units.any(func(bot: UnitBase) -> bool: return bot.auto_raid))
	ai.plans.drop("raid")
	ai.standing.set_espionage("ask")
	_advance(181)
	assert(desk.pilot.intel.is_empty() and ai.pilot._objective() == WEST)


func _coordination() -> void:
	_start("support")
	ops.battle._opening = 0.0
	ops.battle.reveal(EAST)
	ai.standing.set_avoid(WEST, true)
	desk.pilot.record(EAST, 1, 200, 15, "")
	_advance(10)
	assert(not desk.used and desk.action.is_empty())
	_advance(AegisPlans.WINDOW - 9.0)
	assert(desk.action == "listen")
	_start("support")
	ops.battle._opening = 0.0
	ops.battle.reveal(EAST)
	var core: Vector2 = CombatUnitAI.BASES[EAST]
	var fighter: UnitBase = ops.spawn("VanguardRover", game._nearest(CombatUnitAI.RALLY))
	ops.battle.raid(EAST, [fighter], true)
	assert(fighter.auto_raid)
	_advance(10)
	assert(desk.action.is_empty() and not desk.used)
	fighter.pos = game._nearest(core.move_toward(CombatUnitAI.HOME, 22.0))
	ops.battle.raid(EAST, [fighter], true)
	_advance(1.5)
	assert(desk.pilot.automatic and desk.action == "jam" and desk.target == EAST)
	ops.select_unit(fighter)
	ops.move_selected(CombatUnitAI.RALLY)
	_advance(0.5)
	assert(not fighter.auto_raid and desk.action != "jam")
	_advance(5)
	assert(not desk.blocks(EAST, "orders"))
	_start("support")
	ops.battle._opening = 0.0
	ops.battle.reveal(EAST)
	fighter = ops.spawn("VanguardRover", game._nearest(core.move_toward(CombatUnitAI.HOME, 22.0)))
	ops.battle.raid(EAST, [fighter], true)
	_advance(6)
	assert(desk.used and desk.blocks(EAST, "orders"))


func _ready() -> void:
	get_tree().quit(1)
	if FileAccess.file_exists(GameState.SAVE_PATH) or FileAccess.file_exists(GameState.SAVE_PATH + ".tmp"):
		push_error("Checkpoint exists. Use an empty test directory.")
		return
	AudioSynth.muted = true
	_authority()
	_review()
	_planning()
	_coordination()
	print("AEGIS intercept authority, approval, intelligence, raid timing and checkpoint recovery passed")
	get_tree().quit(0)
