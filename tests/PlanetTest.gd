class_name PlanetTest
extends Node

@onready var game: RelayField = $TacticalWorld
@onready var ops: FieldOperations = game.ops


func _ready() -> void:
	get_tree().quit(1)
	for path: String in [GameState.SAVE_PATH, PlanetRun.PROFILE]:
		if FileAccess.file_exists(path) or FileAccess.file_exists(path + ".tmp"):
			push_error("Use an empty test directory.")
			return
	AudioSynth.muted = true
	game.open_setup()
	game.setup.seed_value = 173
	game.setup.start.pressed.emit()
	var run: PlanetRun = GameState.planets
	assert(run.number == 1 and run.protected and run.limit == 8100 and ops.events.active)
	assert(Commanders.peaceful("", NetworkSim.EAST) and not Commanders.allied("", NetworkSim.EAST))
	assert(Commanders.peaceful(NetworkSim.EAST, NetworkSim.WEST))
	assert(not Commanders.peaceful("", NetworkSim.SUNDIAL))
	assert(not ops.battle._incoming(NetworkSim.EAST, 1))
	assert(not ops.battle._incoming("peer", 1) and ops.battle.send_raid().begins_with("Settlement"))
	assert(PactChange.set_ally(ops, NetworkSim.WEST, true))
	ops.extract_ore(1, 200)
	run.pooling = 50
	run.deliver("", 100)
	assert(run.shares == [75, 0, 25])
	run.deliver(NetworkSim.WEST, 100)
	assert(run.shares == [100, 0, 100])
	var bad: Dictionary = run.snapshot()
	bad.shares[1] = 45
	assert(not run.valid(bad, 2))
	ops.advisor.set_autoplay(true)
	assert(GameState.save_game().begins_with("Saved"))
	var timer: int = 0
	while run.result.is_empty() and timer < 2400:
		for i: int in 40:
			game.parser._process(0.25)
			game._process(0.25)
		timer += 10
		assert(not ops.battle.won and ops.battle.retaliate.is_empty())
		for bot: UnitBase in ops.units:
			assert(bot.state not in ["ATTACK", "RAID"])
		if timer % 300 == 0:
			print(timer, " / ", run.remaining, " remaining, ", run.delivered, " deliveries, ", ops.events.completed, " quests")
	print(timer, " / ", run.result, " / ", run.award, " XP / ", run.delivered, " loads / ", run.shares, " shares")
	assert(run.result == "Seams depleted" and run.grace == 0 and run.remaining == 0.0)
	assert(game.terminal.stage == 3 and run.delivered.min() > 100 and ops.events.completed >= 1 and ops.expedition.owners.count("") >= 2)
	assert(run.completed == 1 and run.xp == run.award and run.award > 0 and run.saved)
	var fresh: PlanetRun = PlanetRun.new()
	fresh.read_profile()
	assert(fresh.completed == 1 and fresh.level == run.level and fresh.xp == run.xp)
	game.next_planet()
	assert(run.number == 2 and GameState.world_seed != 173 and ops.advisor.autoplay)
	assert(GameState.credits == 2000 + fresh.grant and run.limit != 8100 and run.shares.max() == 0)
	assert(GameState.load_game().begins_with("Loaded"))
	assert(run.number == 1 and run.remaining == 7900 and run.shares == [100, 0, 100])
	run.finish(ops, "Seams depleted")
	assert(run.award == 0 and run.xp == fresh.xp)
	game.next_planet()
	run.open_conflict = true
	assert(not Commanders.peaceful("", NetworkSim.EAST) and Commanders.allied("", NetworkSim.WEST))
	assert(GameState.save_game().begins_with("Saved") and GameState.load_game().begins_with("Loaded"))
	assert(run.open_conflict and run.number == 2)
	print("Peaceful depletion, allies, shares, career, replay and new planets passed")
	get_tree().quit(0)
