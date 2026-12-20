class_name KharosHaulTest
extends "res://tests/BasinTest.gd"


func _ready() -> void:
	set_process(false)
	game.set_process(false)
	game.parser.set_process(false)
	AudioSynth.muted = true
	for key: int in SEEDS:
		for shelf: bool in [true, false]:
			for hot: bool in [false, true]:
				if not _route(key, shelf, hot):
					push_error("Haul failed %d %s %s" % [key, shelf, hot])
					get_tree().quit(1)
					return
				await get_tree().process_frame
	if not _commands() or not _two_depots() or not _replace() or not _rival_knowledge():
		get_tree().quit(1)
		return
	for speed: int in [1, 4]:
		for offset: float in [-0.002, 0.0, 0.002]:
			if not _deadline(speed, offset):
				get_tree().quit(1)
				return
	print("Kharos haul passed / warning tradeoff, order, pause, recovery, rival knowledge and six final receipts")
	get_tree().quit()


func _distance(start: Vector2, path: PackedVector2Array) -> float:
	var result: float = 0.0
	for point: Vector2 in path:
		result += start.distance_to(point)
		start = point
	return result


func _route(key: int, shelf: bool, hot: bool) -> bool:
	_land(key, shelf)
	_survey()
	_plant()
	ops.select_unit(worker)
	ops.squad.armed = "HARVEST"
	var point: Vector2 = ops.vein(seam)
	ops.map_order(point, game.screen(point), false)
	if worker.mine != seam or worker.state != "SEEK_SILICA" or not ops.squad.armed.is_empty():
		return false
	var end: Vector2 = worker.path[-1]
	var distance: float = _distance(worker.pos, worker.path) + _distance(end, HarvesterAI.intake(ops, end).path)
	var estimate: float = distance / float(worker.config.speed_mps) + 100.0 / float(worker.config.silica_per_second) + HarvesterAI.UNLOAD_TIME
	var loaded: bool = false
	var warned: bool = false
	var locked: bool = false
	for i: int in 1400:
		if hot and not locked and worker.state == "HARVESTING":
			ops.hazard.heat = 99.99
			locked = true
		game._process(0.05)
		warned = warned or ops.hazard.danger(worker)
		if worker.hp <= 0.0 or worker not in ops.units:
			print("HAUL ", [key, seam, hot, estimate, (i + 1) * 0.05, warned, 0, GameState.credits])
			return hot and not shelf and warned and GameState.planets.delivered[0] == 0
		if GameState.planets.delivered[0] > 0:
			print("HAUL ", [key, seam, hot, estimate, (i + 1) * 0.05, warned, GameState.planets.delivered[0], GameState.credits])
			if not loaded or worker.cargo != 0.0 or GameState.raw_silica != 100 or GameState.credits != 1220:
				return false
			for step: int in 80:
				game._process(0.05)
			return (shelf or not hot) and GameState.credits == 1520 and GameState.raw_silica == 0 and GameState.planets.delivered[0] == 100
		if worker.state == "UNLOADING" and not loaded:
			loaded = true
			var due: float = worker.timer
			ops.paused = true
			game._process(0.2)
			ops.paused = false
			if worker.timer != due or worker.cargo < 99.99 or GameState.raw_silica != 0:
				return false
	return false


func _commands() -> bool:
	_land(173, false)
	_plant()
	ops.select_unit(worker)
	ops.squad.armed = "HARVEST"
	var unknown: Vector2 = ops.vein(4)
	ops.map_order(unknown, game.screen(unknown), false)
	if ops.known_ore(4) or "known" not in game.notice or ops.squad.armed.is_empty():
		return false
	_survey()
	ops.select_unit(worker)
	if not ops.seek(worker, 0):
		return false
	for i: int in 10:
		game._process(0.05)
	if not ops.seek(worker, 4) or worker.mine != 4 or worker.cargo != 0.0:
		return false
	if not ops.seek(worker, 0) or worker.mine != 0:
		return false
	var path: PackedVector2Array = worker.path
	var dry: Vector2 = ops.vein(4)
	ops.extract_ore(4, ops.patches[4])
	ops.squad.armed = "HARVEST"
	ops.map_order(dry, game.screen(dry), false)
	if worker.path != path or "dry" not in game.notice or worker.mine != 0:
		return false
	worker.path.clear()
	HarvesterAI.tick(ops, worker, 0.05)
	if worker.path.is_empty() or worker.cargo != 0.0 or worker.mine != 0:
		return false
	ops.cancel()
	var stock: float = ops.patches[0]
	ops.extract_ore(0, stock - 13.0)
	for tick: int in 700:
		game._process(0.05)
		if GameState.planets.delivered[0] > 0:
			break
	print("DRY ", worker.cargo, " ", GameState.planets.delivered, " ", GameState.raw_silica)
	return not ops.known_ore(0) and worker.cargo == 0 and GameState.planets.delivered[0] == 13


func _seal(point: Vector2, radius: int) -> void:
	for x: int in range(-radius, radius + 1):
		for z: int in range(-radius, radius + 1):
			if Vector2(x, z).length() <= radius:
				game.navigation.set_point_solid(Vector2i(point) + Vector2i(x, z))


func _two_depots() -> bool:
	_land(173, false)
	_plant()
	ops.select_unit(worker)
	_seal(ops.vein(0), 8)
	ops.squad.armed = "HARVEST"
	ops.map_order(ops.vein(0), game.screen(ops.vein(0)), false)
	print("BLOCK ", game.notice)
	if "No route" not in game.notice:
		return false
	ops.cancel()
	var first: BuildingBase = ops.grid.at(pad)
	var cell: Vector2i = GridBuilder.HQ + Vector2i(-5, 1)
	if not ops.grid.place("Foundation", cell) or not ops.grid.place("SilicaRefinery", cell):
		return false
	ops.grid.tick(20.0)
	var second: BuildingBase = ops.grid.at(cell)
	worker.cargo = ops.extract_ore(0, 60.0)
	worker.pos = game._nearest(first.world_pos + Vector2(16, 5))
	worker.align()
	_seal(first.world_pos, 9)
	var dock: Dictionary = HarvesterAI.intake(ops, worker.pos)
	print("BACKUP ", worker.pos, " ", first.world_pos, " ", second.world_pos, " ", dock)
	if ops.closest_plant(worker.pos) != first or dock.get("plant") != second or not ops.return_to_base(worker):
		return false
	for i: int in 550:
		game._process(0.05)
	return GameState.planets.delivered[0] == 60 and worker.pos.distance_to(second.world_pos) <= 8.5


func _replace() -> bool:
	_land(173, false)
	_plant()
	var first: BuildingBase = ops.grid.at(pad)
	worker.cargo = ops.extract_ore(0, 72.0)
	worker.pos = game._nearest(first.world_pos + Vector2.UP * 6.0)
	worker.align()
	if not ops.return_to_base(worker):
		return false
	game._process(0.05)
	if worker.state != "UNLOADING":
		return false
	ops.grid.damage(first, first.hp)
	for i: int in 60:
		game._process(0.05)
	if worker.cargo != 72 or GameState.raw_silica != 0 or GameState.planets.delivered[0] != 0:
		return false
	var other: Vector2i = GridBuilder.HQ + Vector2i(-4, 4)
	if not ops.grid.place("Foundation", other) or not ops.grid.place("SilicaRefinery", other):
		return false
	for i: int in 750:
		game._process(0.05)
	print("RECOVER ", worker.cargo, " ", GameState.planets.delivered, " ", GameState.raw_silica, " ", GameState.credits)
	return worker.cargo == 0 and GameState.planets.delivered[0] == 72 and GameState.raw_silica == 0


func _rival_knowledge() -> bool:
	_land(173, false)
	_plant()
	var east: String = NetworkSim.EAST
	var source: Vector2 = CombatUnitAI.BASES[east]
	for i: int in 310:
		game._process(0.05)
	var bot: UnitBase = ops.industry._worker(east)
	if not bot:
		return false
	var depot: Vector2 = ops.industry._site(east, "SilicaRefinery").pos
	var choice: Dictionary = ops.advisor._harvest_plan(bot.pos, depot, -1, bot)
	print("CHOOSE ", source, " ", depot, " ", bot.pos, " ", choice)
	if choice.is_empty() or choice.point.distance_to(source) > 28.0:
		return false
	ops.patches[0] = 0.0
	var same: Dictionary = ops.advisor._harvest_plan(bot.pos, depot, -1, bot)
	print("SURVEY ", choice.mine, " ", choice.load, " ", choice.point.distance_to(source))
	return same == choice and ops.industry.valid(ops.industry.snapshot())


func _deadline(speed: int, offset: float) -> bool:
	_land(173, false)
	_plant()
	var planet: PlanetRun = GameState.planets
	planet.completed = planet.number
	planet.remaining = 15.0
	worker.cargo = ops.extract_ore(0, 15.0)
	worker.pos = game._nearest(ops.grid.center(pad) + Vector2.UP * 6.0)
	worker.align()
	worker.state = "UNLOADING"
	worker.timer = 0.125
	planet.grace = worker.timer + offset
	ops.speed = speed
	var expected: int = 0 if offset < 0 else 15
	for tick: int in 60:
		game._process(1.0 / 60)
		if not planet.result.is_empty():
			break
	print("CUTOFF ", speed, " ", offset, " ", planet.delivered[0], " ", planet.result)
	return planet.result == "Seams depleted" and planet.delivered[0] == expected and planet.shares[0] == expected
