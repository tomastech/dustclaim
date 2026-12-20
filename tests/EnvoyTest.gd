class_name EnvoyTest
extends Node

const WEST: String = NetworkSim.WEST
const EAST: String = NetworkSim.EAST

@onready var game: RelayField = $TacticalWorld
@onready var ops: FieldOperations = game.ops


func _start() -> Diplomacy:
	assert(GameState.start_game("Kinetix Corp", 173, 192, 2, 1))
	return ops.diplomacy


func _prepare_routes() -> void:
	ops.advisor.set_autoplay(true)
	GameState.structures.SilicaRefinery = 1
	for site: Dictionary in ops.industry.sites:
		site.remaining = 0.0
	GameState.raw_silica = 40
	ops.battle.reveal(EAST)
	ops.battle.reveal(WEST)


func _route_controls() -> void:
	var talks: Diplomacy = _start()
	_prepare_routes()
	var plans: AegisPlans = ops.advisor.plans
	talks._invite(WEST, "route", 120)
	assert(talks.auto_negotiate(2, 2) != "" and talks.offer == WEST)
	assert(plans.pending.trade.ip == WEST and ops.convoys.routes.is_empty())
	assert(talks.auto_negotiate(2, 2) == "" and GameState.raw_silica == 40)
	game.hud.toggle("diplomacy")
	assert(not talks.commit_route(WEST))
	ops.cancel()
	assert(plans.redirect("trade", EAST).is_empty())
	assert(talks.offer == "" and plans.pending.trade.ip == EAST)
	assert(ops.convoys.routes.is_empty() and GameState.raw_silica == 40)
	assert(plans.approve("trade") and ops.convoys.route(EAST).seller == "")
	assert(ops.convoys.route(WEST).is_empty() and GameState.raw_silica == 0)

	talks = _start()
	_prepare_routes()
	plans = ops.advisor.plans
	talks._invite(WEST, "route", 120)
	assert(talks.auto_negotiate(2, 2) != "")
	plans.cancel("trade")
	assert(talks.offer == "" and "trade" not in plans.pending and ops.advisor.autoplay)
	assert(ops.convoys.routes.is_empty() and GameState.raw_silica == 40)
	talks._invite(EAST, "route", 120)
	assert(talks.auto_negotiate(2, 2) != "" and plans.pending.trade.ip == EAST)
	talks.expires = 1
	talks.tick(1.0)
	assert(talks.offer == "" and "trade" not in plans.pending)
	assert(ops.convoys.routes.is_empty() and GameState.raw_silica == 40)

	talks = _start()
	_prepare_routes()
	talks._invite(EAST, "route", 120)
	assert(talks.auto_negotiate(2, 2) != "")
	talks._pause_trade(EAST, "", 45)
	assert(not ops.advisor.plans.approve("trade"))
	assert(ops.convoys.routes.is_empty() and GameState.raw_silica == 40)


func _ready() -> void:
	get_tree().quit(1)
	if FileAccess.file_exists(GameState.SAVE_PATH) or FileAccess.file_exists(GameState.SAVE_PATH + ".tmp"):
		push_error("Checkpoint exists. Use an empty test directory.")
		return
	AudioSynth.muted = true
	var talks: Diplomacy = _start()
	talks.tick(60.0)
	assert(talks.offer == WEST and talks.auto_negotiate(0, 2) == "")
	game.hud.toggle("diplomacy")
	assert(talks.auto_negotiate(3, 2) == "" and talks.offer == WEST)
	ops.cancel()
	assert(talks.auto_negotiate(2, 2) != "" and Commanders.allied("", WEST))
	talks._invite(EAST, "truce", 0)
	assert(talks.auto_negotiate(2, 2) != "" and not Commanders.peaceful("", EAST))
	assert(talks.offer == "" and ops.valid(ops.snapshot()))

	talks = _start()
	assert(talks.auto_negotiate(1, 2) == "")
	assert(talks.auto_negotiate(2, 2) != "" and Commanders.allied("", WEST))
	assert(talks.auto_negotiate(2, 2) != "" and ops.convoys.ships.size() == 2)
	_prepare_routes()
	assert(talks.auto_negotiate(2, 2) != "" and ops.advisor.plans.pending.trade.ip == WEST)
	assert(ops.convoys.routes.is_empty() and GameState.raw_silica == 40)
	assert(ops.advisor.plans.approve("trade") and ops.convoys.route(WEST).seller == "")
	assert(ops.convoys.ships.size() == 3 and GameState.raw_silica == 0)
	assert(talks.auto_negotiate(2, 2) == "")
	ops.advisor.set_priority("trade", 3)
	assert(talks.auto_negotiate(3, 3) != "" and ops.convoys.partners("") == 1)
	assert(ops.advisor.plans.approve("trade") and ops.convoys.partners("") == 2)
	_route_controls()

	talks = _start()
	talks.aggression(EAST, "")
	talks._pause_trade(WEST, "", 45)
	assert(talks.auto_negotiate(2, 1) != "" and Commanders.truce("", EAST))
	assert(not Commanders.peaceful("", WEST) and ops.valid(ops.snapshot()))

	talks = _start()
	var before: int = GameState.credits
	talks._invite(WEST, "sell", 300)
	assert(talks.auto_negotiate(2, 2) != "" and talks.offer == "")
	assert(GameState.credits == before - 200 and ops.convoys.ships[0].price == 200)
	GameState.credits = OpeningPlan.RESERVE
	talks._invite(EAST, "sell", 100)
	assert(talks.auto_negotiate(3, 2) != "" and talks.offer == "")
	assert(GameState.credits == OpeningPlan.RESERVE and ops.convoys.ships.size() == 1)

	talks = _start()
	ops.battle.reveal(WEST)
	ops.attack_core(WEST)
	talks._invite(WEST, "truce", 0)
	assert(talks.auto_negotiate(3, 1) != "" and not Commanders.peaceful("", WEST))
	assert(game.rover.target == WEST)
	print("AEGIS offers, manual control, alliances, routes, swaps, counteroffers, reserves and raid protection passed")
	get_tree().quit(0)
