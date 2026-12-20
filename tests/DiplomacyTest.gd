class_name DiplomacyTest
extends Node

const WEST: String = NetworkSim.WEST
const EAST: String = NetworkSim.EAST

@onready var game: RelayField = $TacticalWorld
@onready var ops: FieldOperations = game.ops


func _ready() -> void:
	get_tree().quit(1)
	if FileAccess.file_exists(GameState.SAVE_PATH) or FileAccess.file_exists(GameState.SAVE_PATH + ".tmp"):
		push_error("Checkpoint exists. Use an empty test directory.")
		return
	AudioSynth.muted = true
	assert(GameState.start_game("Kinetix Corp", 173, 192, 2, 1))
	var talks: Diplomacy = ops.diplomacy
	assert(not talks.propose(EAST) and not Commanders.allied("", EAST))
	assert(talks.cooldown(EAST) > 0 and not talks.history.is_empty())
	talks.tick(60.0)
	assert(talks.offer == WEST and not Commanders.allied("", WEST))
	game.hud.toggle("diplomacy")
	assert(game.hud.partner == WEST)
	ops.paused = true
	game._process(0.5)
	assert(talks.expires == 80)
	assert(GameState.save_game().begins_with("Saved"))
	game.hud._contact("reject")
	assert(talks.offer.is_empty() and talks.cooldown(WEST) > 0)
	assert(GameState.load_game().begins_with("Loaded"))
	talks = ops.diplomacy
	assert(talks.offer == WEST and talks.expires == 80 and talks.cooldown(EAST) == 30)
	assert(not talks.answer(EAST, true))
	assert(talks.answer(WEST, true) and Commanders.allied("", WEST))
	var before: int = talks.trust(WEST)
	ops.battle.reveal(EAST)
	ops.attack_core(EAST)
	assert(talks.trust(WEST) == before + 12 and talks.trust(EAST) == 28)
	talks.aid("", WEST)
	talks.aggression("", EAST, 2)
	assert(talks.trust(WEST) == before + 12 and talks.trust(EAST) == 28)
	talks.aggression("", EAST, 3)
	assert(talks.trust(EAST) == 17)
	assert(GameState.save_game().begins_with("Saved") and GameState.load_game().begins_with("Loaded"))
	talks = ops.diplomacy
	assert(talks.trust(EAST) == 17 and not talks.propose(EAST))
	var copy: Dictionary = ops.snapshot()
	copy.diplomacy.ties[WEST][""].trust = 101
	assert(not ops.valid(copy) and talks.trust(WEST) == before + 12)
	copy.erase("diplomacy")
	assert(ops.valid(copy))

	assert(GameState.start_game("Kinetix Corp", 173, 192, 2, 1))
	talks = ops.diplomacy
	talks.tick(60.0)
	talks.tick(80.0)
	assert(talks.offer.is_empty() and not talks.answer(WEST, true))
	assert(not Commanders.allied("", WEST) and talks.cooldown(WEST) > 0)

	# West is allied with both camps. Repeated attacks on its partner cost us the pact.
	assert(GameState.start_game("Kinetix Corp", 173, 192, 2, 1, true, Commanders.Mode.ALLIANCES, [], [4, 4, 3]))
	talks = ops.diplomacy
	talks.aggression("", EAST, 3)
	talks.tick(60.0)
	assert(Commanders.allied("", WEST))
	talks.aggression("", EAST, 3)
	talks.tick(120.0)
	assert(not Commanders.allied("", WEST) and Commanders.allied(WEST, EAST))
	assert(game.hud._foes == 2 and ops.valid(ops.snapshot()))

	# A shared aggressor creates a reason for a deal. A conflicting alliance can undo it.
	assert(GameState.start_game("Kinetix Corp", 173, 192, 3, 1))
	talks = ops.diplomacy
	var flint: String = Commanders.IPS[2]
	talks.aggression("", WEST, 2)
	talks.aggression("", flint, 2)
	talks.aggression("", EAST, 2)
	talks.tick(60.0)
	assert(Commanders.allied(WEST, flint) or Commanders.allied(WEST, EAST))
	assert(ops.valid(ops.snapshot()))
	assert(DirAccess.remove_absolute(GameState.SAVE_PATH) == OK)
	print("Trust, refusal, timed offers, bot pacts, joint aid, breakups and saved memory passed")
	get_tree().quit(0)
