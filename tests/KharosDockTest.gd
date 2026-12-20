class_name KharosDockTest
extends "res://tests/BasinTest.gd"

var slips: Array[Dictionary] = []
var fleet: Array[UnitBase] = []


func _stage(key: int, rate: int, length: float = 6.0) -> void:
	_land(key, false)
	_plant()
	ops.speed = rate
	game.focus = ops.grid.center(pad)
	game.zoom = 34
	game.yaw = 0.37
	game._camera(0)
	fleet = []
	for side: Vector2 in [Vector2.DOWN, Vector2.RIGHT, Vector2.LEFT]:
		var station: Vector2 = game._nearest(game.focus + side * length)
		var crawler: UnitBase = worker if fleet.is_empty() else ops.spawn("CrawlerHarvester", station)
		crawler.pos = station
		crawler.stop()
		crawler.heading = atan2(side.x, side.y)
		crawler.align()
		crawler.cargo = ops.extract_ore(seam, 100.0)
		fleet.append(crawler)
		assert(ops.return_to_base(crawler))
	ops.select_unit(worker)
	ops.vision.refresh()
	game._message("")
	slips.clear()


func _lineup() -> bool:
	for index: int in fleet.size():
		var bot: UnitBase = fleet[index]
		bot.stop()
		bot.pos = game._nearest(game.focus + Vector2.DOWN * (10.0 + 5.0 * index))
		bot.align()
	var before: Array[Vector2i] = []
	var area := Rect2i(Vector2i(game.focus) - Vector2i(16, 16), Vector2i(32, 40))
	for x: int in range(area.position.x, area.end.x):
		for y: int in range(area.position.y, area.end.y):
			if not game.navigation.is_point_solid(Vector2i(x, y)):
				before.append(Vector2i(x, y))
	for bot: UnitBase in fleet:
		if not ops.return_to_base(bot):
			return false
	for cell: Vector2i in before:
		if game.navigation.is_point_solid(cell):
			return false
	return true


func _ready() -> void:
	game.set_process(false)
	game.parser.set_process(false)
	AudioSynth.muted = true
	ops.cargo_delivered.connect(func(slip: Dictionary) -> void: slips.append(slip))
	for key: int in SEEDS:
		for rate: int in [1, 4]:
			for scenario: String in ["queue", "reload", "theft", "destroy", "approach", "train"]:
				OrbitUI.motion = key == SEEDS[0]
				if not _convoy(key, rate, scenario):
					push_error("Convoy failed %d %d %s" % [key, rate, scenario])
					get_tree().quit(1)
					return
				await get_tree().process_frame
	for rate: int in [1, 4]:
		for mode: String in ["hold", "lift", "emptied", "loss", "low", "blocked"]:
			if not _interrupt(rate, mode):
				push_error("Transfer interruption failed %s %d" % [mode, rate])
				get_tree().quit(1)
				return
			await get_tree().process_frame
		for offset: float in [-0.002, 0.0, 0.002]:
			if not _cutoff(rate, offset):
				get_tree().quit(1)
				return
	print("Kharos dock passed / 24 convoys, 12 interruptions and six final receipts")
	get_tree().quit()


func _carried() -> int:
	var total: int = 0
	for bot: UnitBase in fleet:
		total += roundi(bot.cargo)
	return total


func _reload(rate: int) -> bool:
	var delivered: int = GameState.planets.delivered[0]
	var raw: int = GameState.raw_silica
	var credits: int = GameState.credits
	var left: float = GameState.planets.remaining
	var stock: int = _carried()
	var timer: float = _remaining_transfer()
	var count: int = slips.size()
	var saved: String = GameState.save_game()
	var loaded: String = GameState.load_game()
	if not saved.begins_with("Saved") or not loaded.begins_with("Loaded"):
		print(saved, " ", loaded)
		return false
	ops.speed = rate
	fleet.clear()
	for bot: UnitBase in ops.units:
		if bot.faction.is_empty() and bot.code == "CrawlerHarvester":
			fleet.append(bot)
	print("RELOAD ", [GameState.world_seed, rate, left, stock, delivered, raw, credits, count, timer, _remaining_transfer()])
	return GameState.planets.delivered[0] == delivered and GameState.raw_silica == raw and GameState.credits == credits \
		and is_equal_approx(GameState.planets.remaining, left) and _carried() == stock and is_equal_approx(_remaining_transfer(), timer) \
		and count == slips.size() and ops.receipts.is_empty()


func _remaining_transfer() -> float:
	var due: float = -1.0
	for bot: UnitBase in fleet:
		if bot.state == "UNLOADING":
			if due >= 0.0:
				return -2.0
			due = bot.timer
	return due


func _convoy(key: int, rate: int, scenario: String) -> bool:
	_stage(key, rate, 14.0 if scenario == "approach" else 6.0)
	if scenario == "train" and not _lineup():
		return false
	var closest: float = INF
	var first: BuildingBase = ops.grid.at(pad)
	var cell: Vector2i = GridBuilder.HQ + Vector2i(-5, 1)
	var seized: int = 0
	var ticks: Array[int] = []
	var last: int = 0
	var failure: bool = scenario == "destroy"
	if failure:
		if not ops.grid.place("Foundation", cell) or not ops.grid.place("SilicaRefinery", cell):
			return false
		ops.grid.tick(20.0)
		ops.units.back().holding = true
	var price: int = GameState.credits
	for step: int in int(1800 / rate):
		game._process(1.0 / 60)
		for i: int in fleet.size():
			closest = minf(closest, fleet[i].pos.distance_to(fleet[(i + 1) % 3].pos))
		if _remaining_transfer() < -1.0:
			return false
		if step == 0 and scenario not in ["approach", "train"] and _remaining_transfer() < 0:
			return false
		if step == int(48 / rate):
			match scenario:
				"destroy":
					ops.grid.damage(first, first.hp)
				"theft":
					ops.diplomacy.load_silica("")
					seized = Diplomacy.CARGO
					if not _reload(rate):
						return false
				"reload":
					if not _reload(rate):
						return false
		if step == int(136 / rate) and scenario == "reload" and not _reload(rate):
			return false
		var credit: int = GameState.planets.delivered[0]
		if _carried() + credit + seized != 300 or GameState.planets.shares[0] != credit:
			return false
		if credit != last:
			ticks.append(step + 1)
			if slips.size() != ticks.size():
				return false
			var slip: Dictionary = slips.back()
			if slip.raw != credit - last or slip.share != slip.raw or slip.delivered != slip.raw:
				return false
			if failure and slip.point != ops.grid.center(cell):
				return false
			last = credit
		if not failure and GameState.credits - price + GameState.raw_silica * 3 != 3 * credit:
			return false
		if slips.size() == 3 and GameState.raw_silica == 0:
			break
	print("DOCK ", [key, rate, scenario, ticks, _carried(), seized, last, GameState.raw_silica, price, GameState.credits, GameState.planets.remaining, closest])
	if closest < 4.0 or (scenario in ["queue", "reload", "theft"] and ticks != ([97, 193, 289] if rate == 1 else [25, 49, 73])):
		return false
	if scenario in ["reload", "theft"] and not _reload(rate):
		return false
	for i: int in 15:
		game._process(1.0 / 60)
	var relief: int = 10 if failure else 0
	return slips.size() == 3 and _carried() == 0 and last == 300 - seized and GameState.raw_silica == 0 \
		and ops.docks.is_empty() and GameState.credits == price + relief + last * 3


func _single(rate: int, amount: int) -> void:
	_land(173, false)
	_plant()
	ops.speed = rate
	slips.clear()
	worker.cargo = ops.extract_ore(seam, amount)
	worker.pos = game._nearest(ops.grid.center(pad) + Vector2.UP * 6.0)
	worker.align()
	ops.select_unit(worker)
	assert(ops.return_to_base(worker))


func _interrupt(rate: int, mode: String) -> bool:
	_single(rate, Diplomacy.CARGO if mode == "emptied" else 100)
	var plant: BuildingBase = ops.grid.at(pad)
	if mode == "blocked":
		worker.stop()
		worker.pos = game._nearest(plant.world_pos + Vector2(16, 5))
		for x: int in range(-9, 10):
			for z: int in range(-9, 10):
				game.navigation.set_point_solid(Vector2i(plant.world_pos) + Vector2i(x, z))
		ops.handle(plant.world_pos, game.screen(plant.world_pos, 2.8), true)
		if "Intake blocked" not in game.notice or worker.cargo != 100:
			return false
		game._rebuild_grid()
		ops.handle(plant.world_pos, game.screen(plant.world_pos, 2.8), true)
		if worker.state != "RETURN_TO_REFINERY" or worker.path.is_empty():
			return false
	else:
		for i: int in int(90 / rate):
			game._process(1.0 / 60)
		if worker.state != "UNLOADING" or worker.timer > 0.25 or not slips.is_empty():
			return false
		ops.paused = true
		var timer: float = worker.timer
		game._process(0.25)
		ops.paused = false
		if worker.timer != timer:
			return false
		match mode:
			"hold":
				ops.hold()
				for step: int in 60:
					game._process(1.0 / 60)
				if not slips.is_empty() or worker.cargo != 100 or plant.has_meta(&"unloader"):
					return false
				ops.handle(plant.world_pos, game.screen(plant.world_pos, 2.8), true)
			"lift":
				var drone: UnitBase = ops.spawn("SkyCraneDrone", worker.pos)
				ops.battle.airlift(drone, 0.05)
				if worker.carrier != drone:
					return false
			"emptied":
				ops.diplomacy.load_silica("")
			"loss":
				ops.destroy(worker, "Interception")
			"low":
				var cell: Vector2i = GridBuilder.HQ + Vector2i(-5, 1)
				if not ops.grid.place("Foundation", cell) or not ops.grid.place("SilicaRefinery", cell):
					return false
				ops.grid.tick(20.0)
				if GameState.power_mw >= 0:
					return false
	for i: int in int(900 / rate):
		game._process(1.0 / 60)
		if mode == "lift" and worker.carrier and not slips.is_empty():
			return false
	var count: int = 0 if mode in ["emptied", "loss"] else 1
	print("INTERRUPT ", [rate, mode, GameState.power_mw, slips.size(), GameState.planets.delivered[0], GameState.credits])
	return slips.size() == count and GameState.planets.delivered[0] == 100 * count and ops.docks.is_empty()


func _cutoff(rate: int, offset: float) -> bool:
	_single(rate, 15)
	game._process(1.0 / 60)
	var run: PlanetRun = GameState.planets
	run.completed = run.number
	run.remaining = 0.0
	worker.timer = 0.125
	run.grace = worker.timer + offset
	for i: int in 60:
		game._process(1.0 / 60)
		if run.result:
			break
	var expected: int = 0 if offset < 0 else 15
	print("CUTOFF ", [rate, offset, run.delivered[0], run.shares[0], slips.size(), worker.cargo])
	return run.result == "Seams depleted" and run.delivered[0] == expected and run.shares[0] == expected and slips.size() == int(expected > 0)
