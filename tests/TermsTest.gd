class_name TermsTest
extends Node

const EAST: String = NetworkSim.EAST
const WEST: String = NetworkSim.WEST

@onready var game: RelayField = $TacticalWorld
@onready var ops: FieldOperations = game.ops


func _start() -> Diplomacy:
	assert(GameState.start_game("Kinetix Corp", 173, 192, 2, 1))
	return ops.diplomacy


func _deliver(count: int = 1) -> void:
	assert(ops.convoys.ships.size() == count)
	for step: int in 2200:
		ops.convoys.tick(0.1)
		if ops.convoys.ships.is_empty():
			return
	assert(false, "Freight failed to reach the receiving core")


func _ready() -> void:
	get_tree().quit(1)
	if FileAccess.file_exists(GameState.SAVE_PATH) or FileAccess.file_exists(GameState.SAVE_PATH + ".tmp"):
		push_error("Checkpoint exists. Use an empty test directory.")
		return
	AudioSynth.muted = true
	var talks: Diplomacy = _start()
	var initial: int = GameState.credits
	var balance: int = ops.battle.rivals[WEST].credits
	# A low bid brings a counter. A changed balance cannot partially settle either side.
	assert(not talks.negotiate(WEST, "buy", 100))
	assert(talks.offer == WEST and talks.kind == "sell" and talks.price == 200)
	assert(not talks.available(WEST, "buy", 200) and not talks.available(WEST, "sell", 100))
	assert(GameState.save_game().begins_with("Saved") and GameState.load_game().begins_with("Loaded"))
	talks = ops.diplomacy
	GameState.credits = 199
	assert(not talks.can_accept() and not talks.answer(WEST, true))
	assert(ops.battle.rivals[WEST].credits == balance and not talks.has_license("", WEST))
	GameState.credits = initial
	assert(talks.answer(WEST, true) and not talks.answer(WEST, true))
	assert(not talks.has_license("", WEST) and ops.battle.rivals[WEST].credits == balance)
	assert(not talks.negotiate(WEST, "buy", 200) and GameState.credits == initial - 200)
	_deliver()
	assert(talks.trust(WEST) == 57 and GameState.credits == initial - 200)
	assert(ops.battle.rivals[WEST].credits == balance + 200)
	assert(is_equal_approx(ops.expedition.mobility(game.rover), 1.05))
	assert(not talks.negotiate(WEST, "buy", 200))
	assert(talks.negotiate(WEST, "sell", 200))
	_deliver()
	assert(GameState.credits == initial and ops.battle.rivals[WEST].credits == balance)
	assert(talks.has_license(WEST, "") and talks.trust(WEST) == 64)
	assert(GameState.save_game().begins_with("Saved") and GameState.load_game().begins_with("Loaded"))
	talks = ops.diplomacy
	assert(talks.has_license(WEST, "") and talks.has_license("", WEST))
	assert(not talks.negotiate(WEST, "swap"))
	assert(talks.negotiate(EAST, "buy", 300))
	_deliver()
	assert(is_equal_approx(ops.expedition.extraction(game.rover), 1.05))

	talks = _start()
	assert(talks.negotiate(WEST, "swap"))
	_deliver(2)
	assert(talks.has_license("", WEST) and talks.has_license(WEST, ""))
	assert(talks.negotiate(WEST, "truce"))
	assert(talks.propose(WEST) and talks.seconds(WEST) == 0 and not Commanders.truce(WEST, ""))
	talks = _start()
	assert(talks.negotiate(WEST, "truce"))
	assert(talks.breach(WEST) and not talks.breach(WEST))
	assert(talks.trust(WEST) == 15 and not talks.propose(WEST))
	assert(not talks.negotiate(WEST, "truce") and not Commanders.peaceful("", WEST))
	talks = _start()
	assert(talks.negotiate(WEST, "truce"))
	talks.tick(120.0)
	assert(talks.trust(WEST) == 62 and not Commanders.peaceful("", WEST))
	assert(talks.offer == WEST and talks.answer(WEST, true))
	talks = _start()
	assert(not talks.negotiate(EAST, "demand", 300))
	assert(talks.trust(EAST) == 42 and GameState.credits == initial)
	for i: int in 5:
		ops.spawn("VanguardRover", CombatUnitAI.HOME + Vector2(4, i))
	assert(talks.negotiate(WEST, "demand", 200))
	assert(talks.seconds(WEST) == 90 and GameState.credits == initial + 200)
	assert(ops.battle.rivals[WEST].credits == balance - 200)
	talks.tick(90.0)
	assert(not Commanders.truce("", WEST) and talks.trust(WEST) == 56)

	talks = _start()
	ops.battle.rivals[EAST].units = 6
	talks._review_deals()
	assert(talks.offer == EAST and talks.kind == "demand" and GameState.credits == initial)
	assert(talks.answer(EAST, false) and GameState.credits == initial)
	talks = _start()
	talks._invite(EAST, "demand", 200)
	assert(talks.negotiate(EAST, "demand", 100))
	assert(GameState.credits == initial - 100 and talks.seconds(EAST) == 90)
	talks = _start()
	talks._invite(WEST, "buy", 100)
	assert(talks.negotiate(WEST, "sell", 200) and GameState.credits == initial)
	_deliver()
	assert(GameState.credits == initial + 200)
	assert(talks.has_license(WEST, "") and talks.offer == "")
	assert(talks._settle(WEST, EAST, "truce", 0))
	talks.aggression("", WEST, 3)
	talks.aggression("", EAST, 3)
	talks._ties[WEST][EAST].trust = 15
	talks.tick(45.0)
	talks._review_deals()
	assert(not Commanders.truce(WEST, EAST) and talks.trust(EAST, WEST) == 15)
	assert(ops.valid(ops.snapshot()))

	talks = _start()
	for site: Dictionary in ops.industry.sites:
		site.remaining = 0.0
	var crawler: UnitBase = ops.spawn("CrawlerHarvester", CombatUnitAI.HOME)
	crawler.cargo = 31.5
	GameState.raw_silica = 9
	assert(talks.stock("") == 40 and talks.negotiate(WEST, "export", 120))
	assert(GameState.raw_silica == 0 and crawler.cargo == 0.5 and GameState.credits == initial)
	_deliver()
	assert(GameState.raw_silica == 0 and crawler.cargo == 0.5 and GameState.credits == initial + 120)
	assert(ops.battle.rivals[WEST].credits == balance and talks.trust(WEST) == 55)
	assert(not talks.negotiate(WEST, "export", 120))
	crawler = ops.spawn("CrawlerHarvester", CombatUnitAI.BASES[EAST], EAST)
	crawler.cargo = 48.0
	assert(not talks.available(EAST, "import", 120))
	GameState.structures.SilicaRefinery = 1
	assert(talks.negotiate(EAST, "import", 120))
	assert(GameState.raw_silica == 0 and crawler.cargo == 8.0)
	_deliver()
	assert(GameState.credits == initial and GameState.raw_silica == 40 and crawler.cargo == 8.0)
	assert(not talks.negotiate(EAST, "import", 120))

	talks = _start()
	assert(talks.negotiate(WEST, "intel"))
	var check: Dictionary = talks.snapshot()
	check.deals.values()[0].left = 121
	assert(not Diplomacy.valid(check))
	check = talks.snapshot()
	check.licenses[EAST] = 8
	assert(not Diplomacy.valid(check))
	check = talks.snapshot()
	check.price = -1
	assert(not Diplomacy.valid(check))
	assert(DirAccess.remove_absolute(GameState.SAVE_PATH) == OK)
	print("Trade, counters, demands, pact outcomes, trust, settlement and save checks passed")
	get_tree().quit(0)
