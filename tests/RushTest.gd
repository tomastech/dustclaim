class_name RushTest
extends Node

const FRAME: float = 1.0 / 60.0
const EAST: String = NetworkSim.EAST
const WIN: String = "Charter fulfilled"
const LOSS: String = "Rival claim"

@onready var game: RelayField = $TacticalWorld
@onready var ops: FieldOperations = game.ops
@onready var run: PlanetRun = GameState.planets


func _dock(bot: UnitBase, cargo: int, due: float) -> void:
	bot.stop()
	bot.mine = ops.patches.size() - 1
	bot.cargo = cargo
	bot.state = "UNLOADING"
	bot.timer = due
	bot.align()


func _checkpoint() -> bool:
	assert(GameState.start_game("Kinetix Corp", 173, 192, 2, 1, true, 0, [], [], true, Frontier.FIRST))
	assert(run.racing and run.chart.quota == 1400 and GameState.world_seed == 951060807)
	ops.opening.reset({}, false)
	var cell: Vector2i = ops.opening._pad("SilicaRefinery")
	assert(ops.grid.place("Foundation", cell) and ops.grid.place("SilicaRefinery", cell))
	ops.grid.tick(30)
	ops.industry.tick(RivalIndustry.FIRST_BUILD)
	# Debit both already delivered loads and the two loads still aboard.
	var ore: int = 2 * run.chart.quota
	for i: int in ops.patches.size():
		ore -= int(ops.extract_ore(i, ore))
		if ore == 0:
			break
	assert(ore == 0)
	run.deliver("", 1300)
	run.deliver(EAST, 1352)
	_dock(ops.industry._worker(""), 100, 0.025)
	_dock(ops.industry._worker(EAST), 48, 0.010)
	assert(GameState.save_game().begins_with("Saved"))
	var save: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(GameState.SAVE_PATH))
	var field: Dictionary = save.world.field
	field.battle.saved -= 3600
	save.checksum = JSON.stringify(save.world).sha256_text()
	assert(GameState.write_local(GameState.SAVE_PATH, JSON.stringify(save)))
	for row: Dictionary in field.units:
		if row.has("unload"):
			for invalid: float in [-0.01, HarvesterAI.UNLOAD_TIME + 0.01]:
				row.unload = invalid
				assert(not ops.valid(field))
			break
	return true


func _last_load() -> void:
	assert(GameState.load_game().begins_with("Loaded"))
	var player: UnitBase = ops.industry._worker("")
	var rival: UnitBase = ops.industry._worker(EAST)
	var drone: UnitBase = ops.spawn("SkyCraneDrone", player.pos)
	ops.battle.airlift(drone, FRAME)
	assert(player.state == "UNLOADING" and player.carrier == null)
	run.deliver("", 93)
	run.deliver(EAST, 41)
	assert(ops.patches[player.mine] > 1)
	var plant: Vector2 = rival.pos
	for bot: UnitBase in [player, rival]:
		bot.cargo = 6.9
		var seam: Vector2 = ops.vein(bot.mine)
		bot.pos = seam + seam.direction_to(bot.pos) * (KharosTerrain.VEINS[bot.mine].y + 2.2)
		bot.state = "HARVESTING"
	player.holding = true
	HarvesterAI.tick(ops, player, 0.05)
	assert(player.holding and player.cargo == 6.9)
	player.holding = false
	HarvesterAI.tick(ops, player, 0.05)
	ops.industry._haul(rival, plant, 0.05, {})
	assert(is_equal_approx(player.cargo, 7) and is_equal_approx(rival.cargo, 7))
	assert(player.state == "RETURN_TO_REFINERY", player.state)
	assert(run.delivered == [1393, 1393, 0])
	run.open_conflict = true
	var west: UnitBase = ops.industry._worker(NetworkSim.WEST)
	west.cargo = 17
	var east: Dictionary = ops.battle.rivals[EAST]
	east.credits = 0
	ops.battle._hit(west, 10000.0, EAST)
	assert(west not in ops.units and east.credits == 17 * run.ore_value and run.delivered[1] == 1393)


func _photo(label: String) -> void:
	for i: int in 3:
		await RenderingServer.frame_post_draw
	assert(get_viewport().get_texture().get_image().save_png("user://" + label + ".png") == OK)


func _race(speed: int, mode: String, scenario: String, capture: bool = false) -> bool:
	assert(GameState.load_game().begins_with("Loaded"))
	var player: UnitBase = ops.industry._worker("")
	var rival: UnitBase = ops.industry._worker(EAST)
	assert(run.delivered == [1300, 1352, 0] and run.remaining == run.limit - 2800)
	assert(ops.battle.offline == 0 and player.state == "UNLOADING" and rival.state == "UNLOADING")
	assert(player.cargo == 100 and rival.cargo == 48)
	assert(is_equal_approx(player.timer, 0.025) and is_equal_approx(rival.timer, 0.010))
	ops.advisor.set_autoplay(mode == "auto")
	ops.advisor.set_paused(mode == "manual")
	ops.speed = speed
	var result: String = LOSS
	var totals: Array[int] = [1300, 1400, 0]
	match scenario:
		"player", "deadline", "late":
			player.timer = 0.010
			rival.timer = 0.025
			result = WIN
			totals[0] = 1400
			totals[1] = 1352
			if scenario != "player":
				run.elapsed = run.chart.minutes * 60 - 0.010
			if scenario == "late":
				player.timer += 0.0001
				result = "Window closed"
				totals[0] = 1300
		"tie", "three", "rivals":
			if scenario != "rivals":
				player.timer = rival.timer
				result = WIN
				totals[0] = 1400
			if scenario != "tie":
				run.deliver(NetworkSim.WEST, 1352)
				_dock(ops.industry._worker(NetworkSim.WEST), 48, 0.010)
				totals[2] = 1400
		"grace", "dry":
			run.remaining = 0
			run.grace = 0.010 if scenario == "grace" else 0.0099
			if scenario == "dry":
				result = "Seams depleted"
				totals[1] = 1352
		"split":
			# The second crawler in iteration order unloads first, short of quota.
			player.cargo = 60
			_dock(ops.spawn("CrawlerHarvester", ops.closest_plant(player.pos).world_pos + Vector2.RIGHT * 5), 40, 0.006)
			totals[0] = 1340
	if capture:
		if get_viewport().size.x < 600:
			run.remaining = 0.0
			run.grace = 34.0
		player.pos = ops.closest_plant(player.pos).world_pos + Vector2(0, 6)
		player.align()
		game.zoom = 30
		game.follow = false
		game.focus = player.pos.lerp(CombatUnitAI.HOME, 0.55)
		ops.select_unit(player)
		game._process(0.0)
		await _photo("RushField")
		assert(game.hud.cargo_key.visible)
		ops.select_unit(game.rover)
		game.hud.cargo_key.pressed.emit()
		assert(game.focus == player.pos and ops.unit == game.rover and player.state == "UNLOADING" and ops.speed == speed)
	var start: float = run.elapsed
	game._process(FRAME)
	assert(run.result == result and run.secured == (result == WIN))
	assert(run.delivered == totals and run.shares == totals)
	if scenario == "tie":
		assert("Shared finish with East" in run._objectives(ops))
	elif scenario == "three":
		assert("3-way shared finish" in run._objectives(ops))
	elif scenario == "rivals":
		assert("2 rivals tied for first" in run._objectives(ops))
	elif result == LOSS:
		assert("East first" in run._objectives(ops))
	assert(is_equal_approx(run.elapsed - start, 0.0099 if scenario == "dry" else 0.010))
	if capture:
		game.hud.world.open()
		await _photo("RushCharter")
		game.hud.world.hide()
	return true


func _ready() -> void:
	var capture: bool = "--capture" in OS.get_cmdline_user_args()
	for path: String in [GameState.SAVE_PATH, PlanetRun.PROFILE]:
		if FileAccess.file_exists(path) or FileAccess.file_exists(path + ".tmp"):
			get_tree().quit(1)
			return
	if capture and DisplayServer.get_name() == "headless":
		get_tree().quit(1)
		return
	AudioSynth.muted = true
	for stem: AudioStreamPlayer in AudioSynth._score:
		stem.stop()
	game.set_process(false)
	if not _checkpoint():
		get_tree().quit(1)
		return
	_last_load()
	for mode: String in ["assisted", "manual", "auto"]:
		for speed: int in [4, 1]:
			for scenario: String in ["player", "rival", "tie", "split", "deadline", "late", "grace", "dry", "three", "rivals"]:
				if not await _race(speed, mode, scenario, capture):
					get_tree().quit(1)
					return
				capture = false
			await get_tree().process_frame
	assert(run.voyage.size() == 1 and run.voyage[0].result == WIN)
	print("Gold rush finish order, exact ties, split deliveries, window cutoff and aged reload passed in all 3 modes at 1x and 4x")
	get_tree().quit(0)
