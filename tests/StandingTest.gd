class_name StandingTest
extends Node

@onready var game: RelayField = $TacticalWorld
@onready var ops: FieldOperations = game.ops
@onready var ai: FieldAdvisor = ops.advisor
@onready var orders: AegisStandingOrders = ai.standing
@onready var plans: AegisPlans = ai.plans


func _new() -> void:
	assert(GameState.start_game("Kinetix Corp", 173, 192, 2, 1))
	assert(orders.reserve == 0 and orders.avoided.is_empty() and orders.approvals.is_empty() and orders.guard_target() == 0)


func _persist() -> void:
	_new()
	var hq: BuildingBase = ops.grid.at(GridBuilder.HQ)
	game.hud.standing.toggle()
	assert(ops.menu == "standing" and game.hud.standing.base == hq)
	game.hud.standing._cycle(1)
	assert(game.hud.standing.base == null)
	game.hud.standing._guards(1)
	assert(game.hud.standing.pick(game.screen(hq.world_pos, 2.8)))
	game.hud.standing._guards(1)
	game.hud.standing._guards(1)
	orders.reserve = 1200
	orders.set_avoid(NetworkSim.WEST, true)
	for kind: String in AegisPlans.KINDS:
		orders.set_required(kind, true)
	assert(GameState.save_game().begins_with("Saved"))
	_new()
	assert(GameState.load_game().begins_with("Loaded"))
	assert(orders.guards(null) == 1 and orders.guards(ops.grid.at(GridBuilder.HQ)) == 2)
	assert(orders.guard_target() == 2 and orders.reserve == 1200 and orders.avoids(NetworkSim.WEST))
	assert(orders.approvals.size() == 4 and plans.pending.has("build"))
	var state: Dictionary = ai.snapshot()
	assert(ai.valid(state))
	for bad: Dictionary in [{"guards": [[[0.5, 0], 1]]}, {"guards": [[[0, 0], 7]]}, {"posts": -1},
			{"reserve": 1.2}, {"reserve": "200"}, {"avoid": ["other"]}, {"ask": ["raid", "raid"]}, {"ask": ["skip"]}]:
		var broken: Dictionary = state.duplicate(true)
		broken.standing.merge(bad, true)
		assert(not ai.valid(broken))
	state.erase("standing")
	assert(ai.valid(state))
	ai.reset(state)
	assert(orders.avoided.is_empty() and orders.guard_target() == 0 and orders.reserve == 0)
	assert(orders.approvals.is_empty())


func _outpost() -> void:
	game.parser.submit("new 1 173 classic confirm")
	var cell: Vector2i = ops.grid.cell_at(Vector2(18, 36))
	orders.set_guards(null, 1)
	assert(ops.grid.establish_outpost(cell, 891.0))
	var post: BuildingBase = ops.grid.at(cell)
	assert(orders.guards(post) == 1)
	ops.select_building(post)
	game.hud.standing.toggle()
	assert(game.hud.standing.base == post)
	game.hud.standing._guards(1)
	assert(ai.garrisons.count(post) == 2 and ai.garrisons.arrived(post) == 0)
	assert(GameState.save_game().begins_with("Saved") and GameState.load_game().begins_with("Loaded"))
	post = ops.grid.at(cell)
	assert(orders.guards(post) == 2 and orders.guards(null) == 1)
	ai.tick(0.5)
	assert(ai.garrisons.count(post) == 2)
	orders.set_guards(post, 1)
	orders.set_guards(null, 0)
	assert(orders.guards(post) == 0 and ai.garrisons.count(post) == 0)


func _budget() -> void:
	_new()
	game.hud.standing._funds(1000)
	game.hud.standing._funds(100)
	assert(orders.reserve == 1100)
	game.hud.standing._funds(-1000)
	game.hud.standing._funds(-1000)
	assert(orders.reserve == 0)
	var cell: Vector2i = plans.pending.build.cell
	orders.set_required("build", true)
	orders.reserve = 1300
	for i: int in 60:
		game._process(0.25)
	assert(plans.pending.build.seconds == OpeningPlan.COUNTDOWN and not plans.approve("build"))
	assert(GameState.credits == 2000 and cell not in ops.grid.slabs)
	orders.reserve = 1200
	assert(plans.approve("build") and GameState.credits == 1220)
	assert(ops.grid.at(cell).code == "SilicaRefinery")
	_new()
	orders.reserve = GameState.credits
	ops.diplomacy._invite(NetworkSim.WEST, "sell", 300)
	ops.diplomacy.auto_negotiate(3, 2)
	assert(GameState.credits == 2000 and ops.convoys.ships.is_empty())
	var hq: BuildingBase = ops.grid.at(GridBuilder.HQ)
	hq.hp = hq.max_hp * 0.6
	assert(ai._damaged(true) == null)
	orders.reserve = 0
	assert(ai._damaged(true) == hq)
	orders.reserve = GameState.credits
	assert(ops.grid.repair(hq) and GameState.credits < orders.reserve)
	GameState.structures.SilicaRefinery = 1
	var seller: UnitBase = ops.spawn("CrawlerHarvester", CombatUnitAI.BASES[NetworkSim.WEST], NetworkSim.WEST)
	seller.cargo = Diplomacy.CARGO
	ops.convoys.open_route(NetworkSim.WEST, "")
	assert(ops.convoys.status(NetworkSim.WEST) == "CR RESERVE" and ops.convoys.ships.is_empty())
	orders.reserve = GameState.credits - ConvoyFleet.FREIGHT
	ops.convoys._service(ops.convoys.route(NetworkSim.WEST))
	assert(ops.convoys.ships.size() == 1 and GameState.credits == orders.reserve)


func _industry() -> void:
	_new()
	orders.reserve = 100
	GameState.credits = ops.grid.cost("SilicaRefinery")
	for i: int in 32:
		game._process(0.25)
	assert(ops.grid.buildings.size() == 1 and GameState.credits == ops.grid.cost("SilicaRefinery"))
	orders.reserve = 0
	orders.set_required("build", true)
	for i: int in 24:
		game._process(0.25)
	assert(plans.pending.build.code == "SilicaRefinery" and plans.approve("build"))
	assert(GameState.credits == 0 and ops.grid.buildings[1].unstable)
	_new()
	GameState.credits = 20000
	for i: int in 480:
		game._process(0.25)
		if GameState.structures.has("BotFoundry"):
			break
	assert(GameState.structures.has("BotFoundry"))
	orders.set_required("build", true)
	orders.set_guards(ops.grid.at(GridBuilder.HQ), 6)
	var before: int = ops.owned_count()
	var held: String = ""
	for i: int in 500:
		game._process(0.25)
		if "build" in plans.pending and held.is_empty():
			held = plans.pending.build.code
		if ai.garrisons.count(ops.grid.at(GridBuilder.HQ)) >= 5:
			break
	assert(not held.is_empty() and plans.pending.build.code == held and ops.owned_count() > before)
	assert(ai.garrisons.count(ops.grid.at(GridBuilder.HQ)) >= 5)


func _approval() -> void:
	_new()
	ai.set_autoplay(true)
	for kind: String in AegisPlans.KINDS:
		orders.set_required(kind, true)
	assert(plans.propose("outpost", "", "Outpost", Vector2i.ZERO, "Mine"))
	assert(plans.propose("trade", NetworkSim.WEST, "", Vector2i.ZERO, "Export"))
	assert(plans.propose("raid", NetworkSim.EAST, "", Vector2i.ZERO, "Raid"))
	plans.tick(400)
	assert(plans.pending.size() == 4 and plans.pending.raid.seconds == AegisPlans.WINDOW)
	orders.set_required("build", false)
	game.hud.plans.toggle()
	assert(plans.reviewing == "outpost")
	ops.cancel()
	plans.tick(7)
	assert(plans.pending.size() == 3 and not plans.pending.has("build") and GameState.credits == 1220)
	orders.set_avoid(NetworkSim.EAST, true)
	assert(not plans.pending.has("raid") and plans.pending.has("trade") and not ai.paused)
	_new()
	ops.opening.reset({}, false)
	ai.set_priority("expansion", 2)
	orders.set_required("build", true)
	assert(ops.opening._build("RadarArray") and plans.pending.build.code == "RadarArray")
	assert(ops.valid(ops.snapshot()))
	plans.tick(20)
	assert(GameState.credits == 2000 and plans.approve("build"))
	assert(ops.valid(ops.snapshot()))


func _ready() -> void:
	get_tree().quit(1)
	if FileAccess.file_exists(GameState.SAVE_PATH) or FileAccess.file_exists(GameState.SAVE_PATH + ".tmp"):
		push_error("Checkpoint exists. Use an empty test directory.")
		return
	AudioSynth.muted = true
	_persist()
	_outpost()
	_budget()
	_industry()
	_approval()
	print("AEGIS standing orders, floors, approval gates, late construction and save compatibility passed")
	get_tree().quit(0)
