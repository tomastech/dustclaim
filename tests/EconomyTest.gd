class_name EconomyTest
extends Node

const WEST: Vector2i = Vector2i(22, 32)
const SOUTH: Vector2i = Vector2i(27, 37)
const CORNER: Vector2i = Vector2i(22, 37)
const STEP: float = 0.05

@onready var game: RelayField = $TacticalWorld
@onready var ops: FieldOperations = game.ops


func _run(seconds: float) -> void:
	for i: int in range(roundi(seconds / STEP)):
		game._process(STEP)


func _construct(code: String, cell: Vector2i) -> BuildingBase:
	ops.blueprint("Foundation")
	ops.place(cell)
	ops.blueprint(code)
	ops.place(cell)
	return ops.grid.at(cell)


func _return_after_construction() -> bool:
	assert(GameState.start_game(CommandParser.FACTIONS[0], 173, 192, 2, 1, false))
	ops.opening.reset({}, false)
	ops.advisor.set_paused(true)
	assert(ops.grid.place("Foundation", SOUTH) and ops.grid.place("SilicaRefinery", SOUTH))
	ops.grid.tick(20.0)
	var bot: UnitBase = ops.units.back()
	ops.select_unit(bot)
	ops.vision.refresh()
	assert(bot.code == "CrawlerHarvester" and ops.seek(bot, 4))
	for tick: int in 260:
		game._process(STEP)
		if bot.cargo > 1.0:
			break
	assert(bot.cargo > 1.0)
	assert(ops.grid.place("Foundation", WEST) and ops.grid.place("GeothermalTap", WEST))
	var plant: BuildingBase = ops.grid.at(SOUTH)
	# The tap closes the western exit. A loaded crawler must use the lane north of the core.
	var core: Vector2 = ops.grid.at(Vector2i(27, 32)).world_pos
	var crossed: bool = false
	for tick: int in 1100:
		game._process(STEP)
		if bot.state == "RETURN_TO_REFINERY":
			assert(bot.cargo == bot.config.cargo_capacity)
			assert(not game.navigation.is_point_solid(Vector2i(bot.pos.round())))
			if absf(bot.pos.x - core.x) < 0.1 and bot.pos.y <= core.y - 6.0:
				crossed = true
		if GameState.raw_silica > 0:
			return crossed and bot.pos.distance_to(plant.world_pos) <= 8.5 and bot.cargo == 0.0 and GameState.raw_silica == bot.config.cargo_capacity
	return false


func _ready() -> void:
	get_tree().quit(1)
	AudioSynth.muted = true
	if FileAccess.file_exists(GameState.SAVE_PATH) or FileAccess.file_exists(GameState.SAVE_PATH + ".tmp"):
		push_error("Checkpoint exists. Run this test in an empty user data directory.")
		return
	assert(_return_after_construction())
	game.parser.submit("new 1 173 classic confirm")
	game.ops.opening.reset({}, false)
	var plant: BuildingBase = _construct("SilicaRefinery", WEST)
	assert(plant != null and not plant.unstable and ops.owned_count() == 3)
	assert(GameState.credits == GameState.STARTING_CREDITS - 780)
	_run(19.5)
	assert(not plant.powered and ops.owned_count() == 3)
	_run(0.6)
	assert(plant.powered and ops.owned_count() == 4)
	var crawler: UnitBase = ops.units.back()
	assert(crawler.code == "CrawlerHarvester")
	var credits: int = GameState.credits
	var mine: int = -1
	var returning: bool = false
	var unloading: bool = false
	for tick: int in range(800):
		game._process(STEP)
		if crawler.state == "HARVESTING":
			mine = crawler.mine
		elif crawler.state == "RETURN_TO_REFINERY":
			returning = crawler.cargo == crawler.config.cargo_capacity
		elif crawler.state == "UNLOADING":
			unloading = crawler.pos.distance_to(plant.world_pos) <= 8.5
		if GameState.raw_silica > 0:
			break
	assert(mine >= 0 and returning and unloading)
	assert(ops.patches[mine] == FieldOperations.DEPOSIT - 100 and crawler.cargo == 0.0)
	assert(GameState.raw_silica == 100)
	ops.select_unit(crawler)
	ops.hold()
	_run(3.5)
	assert(GameState.raw_silica == 0 and GameState.credits == credits + 300)
	ops.move_selected(Vector2(6, 1))
	_run(13.0)
	ops.hold()
	assert(ops.hazard.exposed(crawler))
	var hazard: SeismicLeviathan = ops.hazard
	OrbitUI.motion = false
	hazard.vibrate(crawler, 100.0)
	assert(hazard.danger(crawler) and hazard.ring.visible and not hazard.ring is GeometryInstance3D)
	var anchor: Transform3D = hazard.ring.global_transform
	_run(SeismicLeviathan.WARNING - 0.1)
	assert(hazard.ring.global_transform == anchor and hazard.danger(crawler))
	_run(0.2)
	assert(hazard.beast.visible and not hazard.ring.visible)
	assert(crawler not in ops.units and game.rover.visible)
	var still: Transform3D = hazard.beast.transform
	var jaw_angle: float = hazard._angle
	_run(0.2)
	assert(still == hazard.beast.transform and jaw_angle == hazard._angle)
	OrbitUI.motion = true
	_run(0.05)
	var open: Transform3D = hazard._jaws.get_instance_transform(1)
	var spread: float = hazard._angle
	_run(0.2)
	assert(hazard._angle - spread > 0.48 and hazard._rests.size() == 14)
	if DisplayServer.get_name() != "headless":
		var bite: Transform3D = hazard._jaws.get_instance_transform(1)
		assert(open.origin == bite.origin and open.basis.y.dot(bite.basis.y) < open.basis.y.length_squared() * 0.9)
	_run(2.0)
	assert(not hazard.beast.visible and hazard.breach == 0.0)
	assert(Vector3(hazard.center.x, 4.0, hazard.center.y) in ops.history.scars)
	game.parser.submit("new 1 173 classic confirm")
	game.ops.opening.reset({}, false)
	GameState.credits = 6000
	var foundry: BuildingBase = _construct("BotFoundry", WEST)
	var radar: BuildingBase = _construct("RadarArray", CORNER)
	_run(25.0)
	assert(GameState.power_mw == -50 and not radar.powered and ops.shortage)
	ops.select_building(foundry)
	credits = GameState.credits
	ops.train("SkyCraneDrone")
	assert(ops.orders.size() == 1 and GameState.credits == credits - 550)
	_run(4.0)
	assert(is_equal_approx(ops.orders[0].time, 16.0))
	var tap: BuildingBase = _construct("GeothermalTap", SOUTH)
	_run(3.0)
	assert(not tap.powered and is_equal_approx(ops.orders[0].time, 14.5))
	credits = GameState.credits
	assert(GameState.save_game().begins_with("Saved"))
	game.parser.submit("new 2 640 classic confirm")
	assert(ops.orders.is_empty() and ops.grid.buildings.size() == 1)
	assert(GameState.load_game().begins_with("Loaded"))
	assert(GameState.world_seed == 173 and GameState.credits == credits)
	assert(ops.orders.size() == 1 and is_equal_approx(ops.orders[0].time, 14.5))
	assert(is_equal_approx(ops.grid.at(SOUTH).remaining, 7.0))
	_run(7.1)
	assert(GameState.power_mw == 100 and ops.grid.at(CORNER).powered and not ops.shortage)
	var left: float = ops.orders[0].time
	_run(2.0)
	assert(is_equal_approx(ops.orders[0].time, left - 2.0))
	_run(9.5)
	assert(ops.orders.is_empty() and ops.owned_count() == 4)
	var drone: UnitBase = ops.units.back()
	assert(drone.code == "SkyCraneDrone")
	ops.select_unit(game.rover)
	ops.move_selected(Vector2(6, 1))
	_run(2.5)
	assert(ops.hazard.exposed(game.rover))
	ops.hazard.vibrate(game.rover, 100.0)
	var airborne: bool = false
	for tick: int in range(190):
		game._process(STEP)
		if game.rover.carrier == drone:
			assert(not SquadOrders.available(drone) and not SquadOrders.available(game.rover))
			airborne = drone.passenger == game.rover and not ops.hazard.exposed(game.rover)
	assert(airborne and drone.passenger == null and game.rover.carrier == null)
	assert(ops.hazard.beast.visible and game.rover.visible and ops.respawn == 0.0)
	assert(ops.grid.basalt(ops.grid.cell_at(game.rover.pos)))
	# A visible breach disturbs the sand even if a crane rescues the target.
	assert(Vector3(hazard.center.x, 4.0, hazard.center.y) in ops.history.scars)
	var envelope: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(GameState.SAVE_PATH))
	envelope.world.version = 1.0
	envelope.world.erase("field")
	envelope.world.structures = {"CommandCore": 1.0}
	envelope.checksum = JSON.stringify(envelope.world).sha256_text()
	var file: FileAccess = FileAccess.open(GameState.SAVE_PATH, FileAccess.WRITE)
	file.store_string(JSON.stringify(envelope))
	file.close()
	assert(GameState.load_game().begins_with("Loaded"))
	assert(GameState.credits == credits and ops.grid.buildings.size() == 1 and ops.owned_count() == 3)
	assert(DirAccess.remove_absolute(GameState.SAVE_PATH) == OK)
	print("Economy integration passed")
	get_tree().quit(0)
