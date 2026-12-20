class_name OutpostTest
extends Node

@onready var game: RelayField = $TacticalWorld
@onready var ops: FieldOperations = game.ops
@onready var grid: GridBuilder = ops.grid
@onready var forward: ForwardBases = ops.forward


func _start() -> void:
	game.parser.submit("new 1 173 classic confirm")
	game.ops.opening.reset({}, false)
	game.parser.submit("ai off")


func _run(seconds: float) -> void:
	for step: int in range(roundi(seconds * 20.0)):
		game._process(0.05)


func _workers() -> int:
	var total: int = 0
	for bot: UnitBase in ops.units:
		if bot.code == "CrawlerHarvester" and bot.faction.is_empty():
			total += 1
	return total


func _attack(ip: String, point: Vector2) -> UnitBase:
	var bot: UnitBase = ops.spawn("VanguardRover", game._nearest(point + Vector2.UP * 7.0), ip)
	assert(ops.battle._advance_front(bot, point))
	assert(ops.battle.occupying(bot))
	return bot


func _territory() -> void:
	_start()
	var point: Vector2 = Vector2(18, 36)
	var cell: Vector2i = grid.cell_at(point)
	var east: String = NetworkSim.EAST
	var west: String = NetworkSim.WEST
	assert(grid.establish_outpost(cell, 891.0))
	var flank: Vector2i = cell + Vector2i(3, 0)
	assert(grid.place("Foundation", flank) and grid.place("BotFoundry", flank))
	ops.select_building(grid.at(cell))
	ops.vision.refresh()
	ops._contacts()
	assert(ops.vision._hubs[point] == 0)
	_attack(east, point)
	forward.tick(2.0)
	var terrain: KharosTerrain = game.terrain
	terrain._capture_lines(ops)
	assert(terrain._perimeters.size() == 2 and terrain._perimeters[0] == Vector3(point.x, point.y, ForwardBases.RADIUS))
	game.zoom = 17
	game.follow = false
	game.focus = CombatUnitAI.HOME
	game._camera(0.0)
	game.hud._prepare_field()
	assert(game.hud._capture_risk() == point)
	var blocker: UnitBase = _attack(west, point)
	forward.tick(ForwardBases.HOLD)
	assert(forward.holds[point].contested and forward.holds[point].progress == 0.0)
	assert(game.hud._capture_risk() == Vector2.INF and game.notice != ForwardBases.CAPTURE_WARNING)
	ops.destroy(blocker, "")
	forward.tick(3.0)
	assert(game.hud._capture_risk() == point and game.notice == ForwardBases.CAPTURE_WARNING)
	game.hud.locate_damage()
	assert(game.focus == point and ops.structure == grid.at(cell) and game.hud.reports.is_empty())
	var saved: Dictionary = JSON.parse_string(JSON.stringify(ops.snapshot()))
	assert(ops.valid(saved))
	var invalid: Dictionary = saved.duplicate(true)
	invalid.territory[0].hold.progress = 2
	assert(not ops.valid(invalid))
	invalid = saved.duplicate(true)
	invalid.erase("territory")
	assert(ops.valid(invalid))
	ops.reset(saved)
	assert(forward.threat_at(point) == east and is_equal_approx(forward.holds[point].progress, 0.5))
	ops.select_building(grid.at(cell))
	forward.tick(2.9)
	assert(grid.at(cell) != null)
	forward.tick(0.1)
	assert(grid.at(cell) == null and ops.structure == null and grid.at(flank) != null)
	terrain._capture_lines(ops)
	assert(terrain._perimeters.is_empty())
	assert(forward.lost(point, "") and forward.intel[point] == east)
	assert(game.hud._capture_risk() == Vector2.INF)
	assert(ops.industry.outpost_at(point).ip == east and ops.industry.outpost_at(point).hp == 891.0)
	assert(ops.vision._hubs[point] == 1 and GameState.power_mw == 50)
	for bot: UnitBase in ops.units.duplicate():
		if bot.pos.distance_to(point) < 20.0:
			ops.destroy(bot, "")
	ops.vision.refresh()
	ops._contacts()
	assert(not ops.vision._hubs.has(point))
	ops.alerts.clear()
	var raider: UnitBase = _attack(west, point)
	forward.tick(1.0)
	terrain._capture_lines(ops)
	assert(forward.holds.has(point) and terrain._perimeters.is_empty())
	forward.tick(ForwardBases.HOLD - 1.0)
	assert(ops.industry.outpost_at(point).ip == west and forward.lost(point, east))
	assert(forward.intel[point] == east and not ops.vision._hubs.has(point) and ops.alerts.is_empty())
	ops.destroy(raider, "")
	saved = JSON.parse_string(JSON.stringify(ops.snapshot()))
	assert(ops.valid(saved))
	ops.reset(saved)
	assert(forward.lost(point, east) and forward.objective(east).pos == point)
	raider = _attack(east, point)
	forward.tick(ForwardBases.HOLD)
	assert(ops.industry.outpost_at(point).ip == east and forward.lost(point, west) and not forward.lost(point, east))
	ops.destroy(raider, "")
	var player: UnitBase = ops.spawn("VanguardRover", game._nearest(point + Vector2.LEFT * 7.0))
	ops.select_unit(player)
	ops.vision.refresh()
	ops._contacts()
	assert(forward.capture(ops.industry.outpost_at(point)))
	forward.tick(3.0)
	saved = JSON.parse_string(JSON.stringify(ops.snapshot()))
	assert(ops.valid(saved))
	ops.reset(saved)
	assert(forward.target.pos == point)
	terrain._capture_lines(ops)
	assert(terrain._perimeters.size() == 2 and is_equal_approx(terrain._perimeters[1].y, FieldHUD.MINT.g))
	forward.tick(3.0)
	assert(grid.at(cell) and grid.at(cell).hp == 891.0 and not forward.lost(point, ""))
	assert(forward.lost(point, west) and forward.lost(point, east))
	assert(ops.valid(ops.snapshot()))


func _ready() -> void:
	get_tree().quit(1)
	AudioSynth.muted = true
	_start()
	var pad: Vector2i = grid.cell_at(Vector2(18, 36))
	var price: int = grid.cost("Outpost")
	assert(price == 780 and grid.footprint("Outpost") == 3)
	assert(not forward.place(pad) and GameState.credits == GameState.STARTING_CREDITS)
	assert(game.rover.travel(Vector2(23, 30), "MOVE"))
	_run(11.0)
	assert(ops.vision.sees(grid.center(pad)) and ops.vision.explored(ops.vein(9)))
	assert(not grid.reason("SilicaRefinery", pad).is_empty())
	assert(forward.reason(pad).is_empty())
	var available: float = ops.patches[9]
	ops.patches[9] = 0.0
	assert(not forward.place(pad))
	ops.patches[9] = available
	GameState.credits = price - 1
	assert(not forward.place(pad) and grid.at(pad) == null)
	GameState.credits = GameState.STARTING_CREDITS
	ops.blueprint("Outpost")
	assert(ops.ghost.model_name == "SilicaRefinery" and ops.reason(pad).is_empty())
	ops.place(pad)
	var plant: BuildingBase = grid.at(pad)
	assert(plant.outpost and not plant.powered and plant.remaining == 20.0)
	assert(GameState.credits == GameState.STARTING_CREDITS - price and not forward.place(pad))
	for tile: Vector2i in grid._tiles("Outpost", pad):
		assert(tile in grid.slabs and grid.at(tile) == plant)
	_run(20.1)
	assert(plant.powered and not plant.unstable and GameState.power_mw == 10 and _workers() == 1)
	var cash: int = GameState.credits
	_run(37.0)
	assert(ops.patches[9] < available and GameState.credits > cash)
	var adjacent: Vector2i = pad + Vector2i(3, 0)
	assert(grid.place("Foundation", adjacent) and grid.place("BotFoundry", adjacent))
	var foundry: BuildingBase = grid.at(adjacent)
	foundry.rally = Vector2(-14, 38)
	var saved: Dictionary = JSON.parse_string(JSON.stringify(ops.snapshot()))
	assert(ops.valid(saved))
	var invalid: Dictionary = saved.grid.duplicate(true)
	invalid.buildings[0].outpost = true
	assert(not grid.valid(invalid))
	invalid = saved.grid.duplicate(true)
	invalid.buildings[1].rally = [0, 0]
	assert(not grid.valid(invalid))
	invalid = saved.grid.duplicate(true)
	invalid.buildings[2].rally[0] = -191
	assert(not grid.valid(invalid))
	invalid.buildings[2].rally = [NAN, 1]
	assert(not grid.valid(invalid))
	var legacy: Dictionary = saved.grid.duplicate(true)
	for row: Dictionary in legacy.buildings:
		row.erase("outpost")
		row.erase("rally")
	assert(grid.valid(legacy))
	ops.reset(saved)
	assert(grid.at(pad).outpost and grid.at(adjacent).rally == Vector2(-14, 38) and _workers() == 1)

	_start()
	_run(120.0)
	var ip: String = NetworkSim.EAST
	var site: Dictionary = ops.industry.outpost(ip)
	var turret: Dictionary = ops.industry._site(ip, "PulseTurret", true)
	assert(not site.is_empty() and not turret.is_empty() and not forward.capture(site))
	var point: Vector2 = site.pos
	var cell: Vector2i = grid.cell_at(point)
	var captor: UnitBase = ops.spawn("VanguardRover", game._nearest(point + Vector2(12, 0)))
	captor.cooldown = 25.0
	ops.select_unit(captor)
	ops.vision.refresh()
	assert(not forward.capture(site) and not forward.capture(ops.industry._site(ip, "SilicaRefinery")))
	ops.industry.damage(turret, turret.maximum)
	ops.industry.damage(site, 123.0)
	assert(not forward.capture(site.duplicate()))
	assert(forward.capture(site) and captor.state == "CAPTURE")
	captor.stop()
	forward.tick(0.05)
	assert(forward.target.is_empty())
	for bot: UnitBase in ops.units.duplicate():
		if bot.hostile() and bot.code == "VanguardRover":
			ops.destroy(bot, "")
	ops.squad.armed = "CAPTURE"
	assert(ops.map_order(point, Vector2.INF, false) and is_same(forward.target, site))
	for step: int in range(100):
		game._process(0.05)
		if forward.progress > 0.0:
			break
	assert(forward.progress > 0.0 and forward.progress < 1.0 and not forward.contested)
	var enemy: UnitBase = ops.spawn("VanguardRover", game._nearest(point - Vector2(7, 0)), ip)
	forward.tick(0.05)
	assert(forward.contested and forward.progress == 0.0)
	ops.destroy(enemy, "")
	var prior_hp: float = site.hp
	# Simulate a replacement that broke ground just before the patrol arrived.
	ops.industry._build(ip, "PulseTurret", 8.0, turret.pos, site.mine)
	ops._refresh()
	assert(not ops.industry.guarding_outpost(ip))
	_run(3.0)
	saved = JSON.parse_string(JSON.stringify(ops.snapshot()))
	assert(ops.valid(saved))
	ops.reset(saved)
	assert(is_equal_approx(forward.progress, 0.5) and forward.target.ip == ip)
	for row: Dictionary in saved.units:
		if row.has("claim"):
			row.claim.progress = 1.2
	assert(not ops.valid(saved))
	site = forward.target
	var rival_worker: UnitBase = ops.industry._worker(ip, true)
	_run(2.9)
	assert(grid.at(cell) == null and forward.progress > 0.9)
	_run(0.2)
	var captured: BuildingBase = grid.at(cell)
	assert(captured and captured.outpost and captured.powered and captured.hp == prior_hp)
	assert(forward.target.is_empty() and ops.industry.outpost(ip).is_empty())
	assert(_workers() == 1 and not forward.capture(site))
	assert(rival_worker.mine == -1 and rival_worker.state == "RETURN")
	saved = JSON.parse_string(JSON.stringify(ops.snapshot()))
	assert(ops.valid(saved))
	ops.reset(saved)
	assert(grid.at(cell).outpost and grid.at(cell).hp == prior_hp and _workers() == 1)
	_territory()
	print("Outposts, takeover, recapture, contested holds, fog, rallies and save restoration passed")
	get_tree().quit(0)
