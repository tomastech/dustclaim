class_name SignalsTest
extends Node

const EAST: String = NetworkSim.EAST
const WEST: String = NetworkSim.WEST

@onready var game: RelayField = $TacticalWorld
@onready var ops: FieldOperations = game.ops
var desk: SignalDesk:
	get: return ops.signals


func _tune(correct: bool = true) -> void:
	var channel: int = desk.answer()
	assert(channel in [1, 2, 3])
	var tape: String = desk.tape()
	assert(tape.length() == 6)
	var expected: String = tape.reverse()
	if desk.scenario() == "grid":
		expected = String.num_int64(63 - tape.bin_to_int(), 2).pad_zeros(6)
	elif desk.scenario() == "industry":
		expected = tape.right(5) + tape.left(1)
	assert(desk.band(channel) == expected)
	assert(desk.band(channel % 3 + 1) != expected and desk.band((channel + 1) % 3 + 1) != expected)
	game.parser.submit("tune %d" % (channel if correct else channel % 3 + 1))


func _advance(seconds: float) -> void:
	for step: int in ceili(seconds * 4.0):
		desk.tick(0.25)


func _orders() -> void:
	assert(GameState.start_game("Kinetix Corp", 173, 192, 2, 1))
	ops.advisor.set_paused(true)
	game.parser.submit("ops")
	assert(desk.target == EAST and desk.scenario() == "orders")
	_tune()
	game.parser.submit("jam")
	assert(desk.action.is_empty() and not desk.used)
	ops.battle._opening = 0.0
	_tune()
	game.parser.submit("jam")
	assert(desk.action == "jam")
	var remaining: float = desk.remaining
	ops.paused = true
	game._process(0.25)
	assert(desk.remaining == remaining)
	ops.paused = false
	for step: int in 8:
		game._process(0.25)
	assert(desk.action == "jam" and desk.remaining < remaining)
	assert(GameState.save_game().begins_with("Saved"))
	game.parser.submit("abort")
	assert(desk.action.is_empty() and desk.effect.is_empty())
	assert(GameState.load_game().begins_with("Loaded"))
	assert(desk.action == "jam")
	_advance(2.5)
	assert(desk.used and desk.blocks(EAST, "orders") and not desk.blocks(WEST, "orders"))
	var wave: float = ops.battle.rivals[EAST].wave
	ops.battle._mobilize(EAST, 1.0)
	assert(ops.battle.rivals[EAST].wave == wave)
	game.parser.submit("listen")
	assert(desk.action.is_empty())
	_advance(25.0)
	assert(not desk.blocks(EAST, "orders") and desk.used)
	ops.battle._mobilize(EAST, 1.0)
	assert(ops.battle.rivals[EAST].wave < wave)


func _intelligence() -> void:
	var window: int = desk.round_id
	_advance(desk.remaining + 0.25)
	assert(desk.round_id == window + 1 and not desk.used)
	game.parser.submit("target west")
	assert(desk.target == WEST)
	var core: Vector2 = CombatUnitAI.BASES[WEST]
	assert(not ops.vision.sees(core))
	assert(ops.convoys.dispatch(WEST, EAST, "tech", 200))
	var ship: FreightConvoy = ops.convoys.ships[0]
	ship.pos = CombatUnitAI.BASES[EAST].lerp(CombatUnitAI.HOME, 0.4)
	assert(not ops.vision.sees(ship.pos))
	_tune()
	game.parser.submit("listen")
	assert(desk.action == "listen")
	_advance(4.5)
	ops.vision.refresh()
	assert(desk.effect == "feed" and desk.effect_ip == WEST and not desk.report.is_empty())
	assert(ops.vision.sees(core) and not ops.vision.sees(CombatUnitAI.BASES[EAST]))
	assert(ops.vision.sees(ship.pos) and "Tracking tech" in desk.report)
	_advance(25.0)
	ops.vision.refresh()
	assert(not ops.vision.sees(core) and ops.vision.explored(core))
	assert(not ops.vision.sees(ship.pos))


func _field_effects() -> void:
	assert(GameState.start_game("Kinetix Corp", 173, 192, 2, 1))
	_tune()
	game.parser.submit("listen")
	_advance(4.5)
	assert(desk.cache in ops.expedition.known and ops.battle.revealed.is_empty())
	ops.expedition._claim(desk.cache, EAST)
	_advance(0.25)
	assert(desk.cache == -1)
	ops.battle._opening = 0.0
	_advance(desk.remaining + 0.25)
	_tune()
	game.parser.submit("jam")
	_advance(4.5)
	assert(desk.blocks(EAST, "grid"))
	var scout: UnitBase = ops.spawn("VanguardRover", CombatUnitAI.BASES[EAST] + Vector2.RIGHT * 6)
	var hp: float = scout.hp
	ops.battle._defenses(0.1)
	assert(scout.hp == hp)
	_advance(25.0)
	ops.battle._defenses(0.1)
	assert(scout.hp < hp)
	_advance(desk.remaining + 0.25)
	_tune()
	game.parser.submit("jam")
	_advance(4.5)
	assert(desk.blocks(EAST, "industry"))
	var plant: Dictionary = ops.industry._site(EAST, "SilicaRefinery")
	var waiting: float = plant.remaining
	ops.industry.tick(1.0)
	assert(plant.remaining == waiting)
	PactChange.set_truce(ops, "", EAST, true)
	assert(desk.effect.is_empty())
	ops.industry.tick(1.0)
	assert(plant.remaining < waiting)


func _solo() -> void:
	assert(GameState.start_game("Kinetix Corp", 173, 192, 0, 1))
	assert(desk.target.is_empty() and desk.risk("listen") == 0)
	_tune()
	game.parser.submit("jam")
	assert(desk.action.is_empty())
	game.parser.submit("listen")
	_advance(4.5)
	assert(desk.cache in ops.expedition.known and desk.valid(desk.snapshot()))


func _exposure() -> void:
	_advance(desk.remaining + 0.25)
	game.parser.submit("target east")
	PactChange.set_truce(ops, "", EAST, true)
	_tune()
	game.parser.submit("jam")
	assert(desk.action.is_empty() and not desk.used)
	PactChange.set_truce(ops, "", EAST, false)
	assert(PactChange.set_ally(ops, EAST, true))
	var trust: int = ops.diplomacy.trust(EAST)
	_tune()
	game.parser.submit("jam")
	assert(desk.action.is_empty() and not desk.used)
	_tune(false)
	game.parser.submit("listen")
	assert(desk.action == "listen")
	_advance(4.5)
	assert(desk.used and desk.effect.is_empty() and ops.diplomacy.trust(EAST) < trust)
	var state: Dictionary = JSON.parse_string(JSON.stringify(ops.snapshot()))
	assert(ops.valid(state))
	state.signals.remaining = -1.0
	assert(not ops.valid(state))
	state.erase("signals")
	assert(ops.valid(state))


func _ready() -> void:
	get_tree().quit(1)
	if FileAccess.file_exists(GameState.SAVE_PATH) or FileAccess.file_exists(GameState.SAVE_PATH + ".tmp"):
		push_error("Checkpoint exists. Use an empty test directory.")
		return
	AudioSynth.muted = true
	_orders()
	_intelligence()
	_exposure()
	_field_effects()
	_solo()
	print("Signal windows, field sabotage, intercepted sight, allied exposure and checkpoint recovery passed")
	get_tree().quit(0)
