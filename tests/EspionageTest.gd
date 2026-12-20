class_name EspionageTest
extends Node

const WEST: String = NetworkSim.WEST
const EAST: String = NetworkSim.EAST

@onready var game: RelayField = $TacticalWorld
@onready var ops: FieldOperations = game.ops


func _ready() -> void:
	get_tree().quit(1)
	AudioSynth.muted = true
	assert(GameState.start_game("Kinetix Corp", 173, 192, 2, 1, true, Commanders.Mode.ALLIANCES, [], [4, 4, 3]))
	var talks: Diplomacy = ops.diplomacy
	assert(talks.exposed_spy(WEST) == "Alliance broken / Trust 38")
	assert(not Commanders.allied("", WEST) and Commanders.allied(EAST, WEST))
	assert(game.hud._foes == 2 and talks.history[0][1].contains("Spy"))
	assert(talks.cooldown(WEST) == 180 and talks.delay(WEST) == 120)
	assert(ops.valid(ops.snapshot()))

	assert(GameState.start_game("Kinetix Corp", 173, 192, 2, 1, true, Commanders.Mode.ALLIANCES, [], [4, 4, 3]))
	talks = ops.diplomacy
	talks.aid("", WEST)
	assert(talks.exposed_spy(WEST) == "Pact holds, trade suspended / Trust 50")
	assert(Commanders.allied("", WEST) and talks.delay(WEST) == 120)
	assert(talks.exposed_spy(WEST) == "Alliance broken / Trust 22")
	assert(not Commanders.allied("", WEST) and ops.valid(ops.snapshot()))

	assert(GameState.start_game("Kinetix Corp", 173, 192, 2, 1, true, Commanders.Mode.TEAMS, [1, 2, 1]))
	talks = ops.diplomacy
	ops.convoys.open_route("", WEST)
	assert(not ops.convoys.route(WEST).is_empty())
	assert(talks.exposed_spy(WEST) == "Pact holds, trade suspended / Trust 38")
	assert(ops.convoys.route(WEST).is_empty() and not talks.available(WEST, "route", 120))
	assert(GameState.mode == Commanders.Mode.TEAMS and Commanders.allied("", WEST))
	var saved: Dictionary = JSON.parse_string(JSON.stringify(ops.snapshot()))
	assert(ops.valid(saved))
	ops.reset(saved)
	assert(ops.diplomacy.trust(WEST) == 38 and ops.diplomacy.delay(WEST) == 120)

	assert(GameState.start_game("Kinetix Corp", 173, 192, 2, 1))
	talks = ops.diplomacy
	assert(talks.negotiate(WEST, "intel") and talks.sharing(WEST))
	assert(ops.advisor.plans.propose("trade", EAST, "", Vector2i.ZERO, "Export"))
	talks._invite(EAST, "route", 120)
	assert(talks.exposed_spy(WEST) == "Ceasefire broken / Trust 15")
	assert(not Commanders.truce("", WEST) and not talks.sharing(WEST))
	assert(talks.offer == EAST and ops.advisor.plans.pending.has("trade"))
	assert(talks.exposed_spy(EAST) == "Trade suspended / Trust 34")
	assert(talks.offer.is_empty() and not ops.advisor.plans.pending.has("trade"))
	assert(ops.valid(ops.snapshot()))
	print("Espionage fallout, team loyalty, alliance breakups, suspended trade and ceasefire loss passed")
	get_tree().quit(0)
