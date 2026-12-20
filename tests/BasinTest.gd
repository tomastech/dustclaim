class_name BasinTest
extends Node

const SEEDS: Array[int] = [173, 951060807]
const RIDGE := KharosTerrain.PRACTICE_RIDGE

@onready var game: RelayField = $TacticalWorld
@onready var ops: FieldOperations = game.ops
var args: PackedStringArray = OS.get_cmdline_user_args()
var home: Vector2
var pad: Vector2i
var seam: int
var worker: UnitBase


func _ready() -> void:
	if "--play" in args:
		if FileAccess.file_exists(GameState.SAVE_PATH):
			push_error("Use an isolated practice profile.")
			get_tree().quit(1)
			return
		_land(SEEDS[int("--alternate" in args)], "--shelf" in args)
		if "--replay" in args:
			_survey()
			_plant()
			ops.select_unit(worker)
			ops.seek(worker, seam)
			_overlook(52, 0.37)
		ops.paused = true
		return
	game.set_process(false)
	game.parser.set_process(false)
	AudioSynth.muted = true
	if not await _check():
		get_tree().quit(1)
		return
	print("Basin routes, formations, lift, sight, rival access and map isolation passed")
	get_tree().quit()


func _land(key: int, shelf: bool) -> void:
	game._launching = true
	var ok: bool = GameState.start_game("Kinetix Corp", key, 192, 2, 1, true, Commanders.Mode.FREE, [], [], true, 0)
	assert(ok and key in SEEDS and GameState.planets.limit == 8100 and GameState.planets.protected)
	home = KharosTerrain.HOME
	game.terrain.practice_basin()
	game._land()
	game.follow = false
	game.edge_pan = Vector2.ZERO
	ops.advisor.set_paused(true)
	ops.advisor.plans.drop("build")
	ops.opening.reset({}, false)
	ops.speed = 4 if "--fast" in args else 1
	ops.paused = false
	ops.vision.refresh()
	seam = 4 if shelf else 0
	pad = GridBuilder.HQ + Vector2i(-4 if shelf else -1, 4)
	game.focus = home + Vector2(-7, -9)
	game.zoom = 62
	game._camera(0)
	game._message("Practice / Rear intake to Vein 05 across basalt" if shelf else "Practice / Forward intake to Vein 01 across sand")


func _plant() -> void:
	for code: String in ["Foundation", "SilicaRefinery"]:
		ops.blueprint(code)
		assert(ops.reason(pad).is_empty())
		ops.place(pad)
	ops.grid.tick(20.0)
	worker = ops.units.back()
	assert(worker.code == "CrawlerHarvester" and GameState.credits == 1220 and GameState.power_mw == 10)


func _survey() -> void:
	assert(not ops.known_ore(4))
	ops.select_unit(game.rover)
	ops.squad.move(game, home + Vector2(-11, -21))
	for i: int in 360:
		game._process(0.05)
		if game.rover.path.is_empty():
			break
	ops.vision.refresh()
	assert(ops.known_ore(4))
	print("SCOUT ", GameState.world_seed," ", game.rover.pos - home," ", ops.vision.sees(ops.vein(4)))


func _overlook(distance: float, bearing: float) -> void:
	game.focus = ops.vein(seam).lerp(ops.grid.center(pad), 0.5)
	game.zoom = distance
	game.yaw = bearing
	game._camera(0.0)


func _bearings() -> bool:
	var worst: float = 0.0
	for bearing: float in [0.37, 0.37 + PI]:
		for distance: float in [52.0, 86.0]:
			_overlook(distance, bearing)
			for point: Vector2 in [ops.grid.center(pad), ops.vein(seam)]:
				var pixel: Vector2 = game.screen(point)
				if not get_viewport().get_visible_rect().has_point(pixel) or not ops.vision.sees(point):
					return false
				worst = maxf(worst, game.project(pixel).distance_to(point))
	print("BEARINGS ", worst)
	return worst < 0.5


func _check() -> bool:
	if FileAccess.file_exists(GameState.SAVE_PATH):
		push_error("Use an isolated test profile.")
		return false
	for key: int in SEEDS:
		if not GameState.start_game("Kinetix Corp", key, 192, 2, 1, true, 0, [], [], true, 0):
			return false
		var generated: Array = game.terrain.obstacles().duplicate()
		var deposits: Array = KharosTerrain.VEINS.duplicate()
		var starts: Array = ops.industry.sites.map(func(site: Dictionary) -> Vector2: return site.pos)
		for shelf: bool in [true, false]:
			_land(key, shelf)
			assert(game.terrain._stone.get_shader_parameter("basin") and game.terrain._cliffs != null)
			if not _access(starts, deposits):
				return false
			_survey()
			_plant()
			if not _bearings():
				return false
			ops.select_unit(worker)
			for pass_id: int in 5:
				if not _trip(pass_id):
					return false
			if not _formation() or not _lift():
				return false
			for ip: String in CombatUnitAI.BASES:
				if not _rival(ip):
					return false
			await get_tree().process_frame
		if not GameState.start_game("Kinetix Corp", key, 192, 2, 1, true, 0, [], [], true, 0):
			return false
		if generated != game.terrain.obstacles() or deposits != KharosTerrain.VEINS:
			return false
	for generated: bool in [false, true]:
		if not GameState.start_game("Kinetix Corp", 173, 192, 2, 1, generated, 0, [], [], generated, 2 if generated else 0):
			return false
		var rocks: Array = game.terrain.obstacles().duplicate()
		if not GameState.save_game().begins_with("Saved"):
			return false
		_land(173, true)
		if not GameState.load_game().begins_with("Loaded") or game.terrain.obstacles() != rocks:
			return false
		assert(not game.terrain._stone.get_shader_parameter("basin") and game.terrain._cliffs == null)
		print("RELOAD ", GameState.generated, " ", KharosTerrain.biome, " ", rocks.size())
	return true


func _access(starts: Array, deposits: Array) -> bool:
	if KharosTerrain.VEINS != deposits or starts.size() != 2 or not ops.known_ore(0) or ops.known_ore(4):
		return false
	for index: int in starts.size():
		var site: Dictionary = ops.industry.sites[index]
		if site.pos != starts[index] or not game.terrain.is_basalt(site.pos):
			return false
		var dock: Vector2 = ops.industry.depot(site.ip)
		for mine: int in [0, 4]:
			var end: Vector2 = game._nearest(ops.vein(mine))
			var path: PackedVector2Array = game.find_route(dock, end, false)
			if path.is_empty() or not game.path_open(dock, path):
				return false
	for offset: Vector2i in [Vector2i(-4, 4), Vector2i(-1, 4)]:
		ops.blueprint("Foundation")
		var error: String = ops.reason(GridBuilder.HQ + offset)
		ops.cancel()
		if not error.is_empty():
			return false
	print("SITE ", GameState.world_seed, " ", seam, " ", starts, " ", ops.vein(seam), " ", ops.grid.center(pad))
	return true


func _rival(ip: String) -> bool:
	var start: Vector2 = worker.pos
	var cargo: UnitBase = ops.spawn("CrawlerHarvester", start, ip)
	var plant: Vector2 = ops.grid.center(pad)
	var slot: int = Commanders.index(ip)
	var before: int = GameState.planets.delivered[slot]
	cargo.outpost_mine = seam
	if not ops.seek(cargo, seam):
		return false
	var account: Dictionary = {"stranded": 0.0}
	for frame: int in 1600:
		cargo.advance(0.05)
		if cargo.path.is_empty():
			ops.industry._haul(cargo, plant, 0.05, account)
		if GameState.planets.delivered[slot] != before:
			var delivered: int = GameState.planets.delivered[slot] - before
			print("RIVAL ", slot, " ", delivered, " ", (frame + 1) * 0.05)
			ops.units.erase(cargo)
			cargo.queue_free()
			return delivered == 48 and cargo.pos.distance_to(plant) <= 6.6 and cargo.cargo == 0.0
	return false


func _formation() -> bool:
	var direction: Vector2 = Vector2.UP if seam == 4 else Vector2.RIGHT
	var start: Vector2 = home + (Vector2(-14, 1) if seam == 4 else Vector2(-9, 17))
	var goal: Vector2 = home + (Vector2(-14, -21) if seam == 4 else Vector2(9, 17))
	var group: Array[UnitBase] = []
	ops.squad.formation = 0 if seam == 4 else 2
	for offset: Vector2 in ops.squad.offsets(3, direction):
		group.append(ops.spawn("VanguardRover", game._nearest(start + offset)))
	ops.select_group(group)
	ops.squad.move(game, goal, direction)
	if ops.squad.orders.size() != 3:
		return false
	var minimum: float = INF
	for frame: int in 300:
		game._process(0.05)
		var arrived: bool = true
		for i: int in group.size():
			var bot: UnitBase = group[i]
			arrived = arrived and bot.pos.distance_to(ops.squad.orders[i]) < 0.1
			for j: int in i:
				minimum = minf(minimum, bot.pos.distance_to(group[j].pos))
		if arrived:
			print("FORMATION ", (frame + 1) * 0.05, " ", minimum)
			return minimum >= 2.0
	print("BLOCKED ", ops.squad.orders, " ", group.map(func(bot: UnitBase) -> Vector2: return bot.pos))
	return false


func _lift() -> bool:
	var ridge: Vector2 = home + Vector2(RIDGE[0].x, RIDGE[0].z)
	var drop: Vector2 = ops.grid.center(pad) + Vector2(0, 6)
	var origin: Vector2 = game._nearest(ridge + (ridge - drop) * 0.7)
	var rider: UnitBase = ops.spawn("VanguardRover", origin)
	var crane: UnitBase = ops.spawn("SkyCraneDrone", origin)
	rider.hp = 150
	ops.battle.airlift(crane, 0.0)
	if crane.passenger != rider:
		print("OUT OF REACH ", crane.passenger, " ", ops.hazard.warning)
		return false
	var clearance: float = INF
	for frame: int in 600:
		crane.advance(1.0 / 60)
		for peak: Vector4 in game.terrain._summits.get(KharosTerrain._sector(crane.pos), []):
			if crane.pos.distance_to(Vector2(peak.x, peak.y)) <= peak.z:
				clearance = minf(clearance, rider.position.y - peak.w)
		if crane.path.is_empty():
			ops.battle.airlift(crane, 0.0)
			print("LIFT ", (frame + 1) / 60.0, " ", clearance)
			return is_finite(clearance) and clearance >= 0.59 and rider.carrier == null and rider.hp > 150 and not game.navigation.is_point_solid(Vector2i(rider.pos))
	return false


func _trip(index: int) -> bool:
	var start: float = GameState.planets.remaining
	var score: int = GameState.planets.delivered[0]
	if not ops.seek(worker, seam):
		return false
	var distance: float = 0.0
	var exposed: float = 0.0
	var last: Vector2 = worker.pos
	var state: String = worker.state
	var phases: Array = []
	var frame: int = 0
	var elapsed: int = 0
	while elapsed < 1800:
		game._process(0.05)
		frame += 1
		elapsed += 1
		var moved: float = last.distance_to(worker.pos)
		distance += moved
		if ops.hazard.exposed(worker):
			exposed += moved
		last = worker.pos
		if worker.hp <= 0:
			print("LOST ", index," ", worker.state," ", last - home)
			return false
		if ops.hazard.danger(worker) and worker.state == "HARVESTING" and worker.cargo > 0.0:
			ops.return_to_base(worker)
		if worker.state == state:
			continue
		phases.append([state, snappedf(distance, 0.01), snappedf(frame / 20.0, 0.01), last - home, snappedf(exposed, 0.01)])
		distance = 0.0
		exposed = 0.0
		frame = 0
		state = worker.state
		if GameState.planets.delivered[0] > score:
			if phases.size() != 4 or phases[2][0] != "RETURN_TO_REFINERY":
				return false
			if seam == 4 and (phases[2][1] < 25 or phases[2][4] > 0):
				return false
			if seam == 0 and (phases[2][1] > 8 or phases[2][4] <= 0):
				return false
			print("TRIP ", index," ", GameState.planets.delivered[0]-score," ", phases)
			while ops.hazard.warning > 0 or ops.hazard.breach > 0:
				game._process(0.05)
			return worker.cargo == 0.0 and last.distance_to(ops.grid.center(pad)) <= 8.5 and GameState.planets.remaining < start
	return false
