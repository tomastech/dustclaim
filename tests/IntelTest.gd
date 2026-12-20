class_name IntelTest
extends Node

const WEST: String = NetworkSim.WEST

@onready var game: RelayField = $TacticalWorld
@onready var ops: FieldOperations = game.ops


func _ready() -> void:
	get_tree().quit(1)
	AudioSynth.muted = true
	assert(GameState.start_game("Kinetix Corp", 173, 192, 2, 1))
	var west: Vector2 = CombatUnitAI.BASES[WEST]
	var finds: Expedition = ops.expedition
	var first: int = finds._nearest_free(west, WEST)
	# Caches 6–8 are the three leads seeded near the second bot.
	var reported: int = 6 if first != 6 else 7
	game.rover.pos = finds.points[reported]
	var scout: UnitBase = ops.spawn("VanguardRover", Vector2.ZERO, WEST)
	ops.vision.refresh()
	assert(not ops.spotted(scout) and not ops.vision.sees(west))
	assert(finds._nearest_free(west, WEST) == first)
	assert(ops.diplomacy.negotiate(WEST, "intel"))
	assert(ops.spotted(scout) and not SquadOrders.available(scout))
	assert(ops.vision.sees(west) and not Commanders.allied("", WEST))
	assert(not ops.vision.sees(CombatUnitAI.BASES[NetworkSim.EAST]))
	assert(finds._nearest_free(west, WEST) == reported)
	assert(ops.diplomacy.breach(WEST))
	assert(not ops.spotted(scout) and ops.vision.explored(scout.pos))
	assert(not ops.vision.sees(west) and finds._nearest_free(west, WEST) == first)
	assert(GameState.start_game("Kinetix Corp", 173, 192, 2, 1))
	assert(ops.diplomacy.negotiate(WEST, "intel"))
	ops.diplomacy.tick(37.0)
	var saved: Dictionary = JSON.parse_string(JSON.stringify(ops.snapshot()))
	assert(ops.valid(saved))
	ops.reset(saved)
	assert(ops.vision.sees(west) and ops.diplomacy.seconds(WEST) == 83)
	ops.diplomacy.tick(83.0)
	assert(not ops.vision.sees(west) and ops.vision.explored(west))
	assert(GameState.start_game("Kinetix Corp", 173, 192, 2, 1))
	assert(ops.diplomacy._settle(NetworkSim.EAST, WEST, "intel", 0))
	scout = ops.spawn("VanguardRover", finds.points[reported], NetworkSim.EAST)
	ops.vision.refresh()
	assert(not ops.spotted(scout) and finds._nearest_free(west, WEST) == reported)
	print("Bilateral scouting, cache priority, sensor isolation, revocation and expiry passed")
	get_tree().quit(0)
