class_name KharosPassageTest
extends Node

@onready var game: RelayField = $TacticalWorld
@onready var ops: FieldOperations = game.ops

var mode: String
var receipts: int
var ore: int
var elapsed: float


func _receipt(slip: Dictionary) -> void:
	receipts += 1
	ore += slip.delivered
	if receipts == 1:
		print("FIRST ", [mode, elapsed, slip.raw, slip.share, GameState.credits, GameState.raw_silica])


func _checkpoint(phase: String) -> void:
	var run: PlanetRun = GameState.planets
	var before: Array = [run.remaining, run.delivered.duplicate(), run.shares.duplicate(), GameState.credits, GameState.raw_silica, receipts, ops.orders.size()]
	var jobs: Array = []
	if phase == "extract":
		var data := ops.snapshot().duplicate(true)
		assert(ops.valid(data))
		var own: Dictionary = data.units.filter(func(row: Dictionary) -> bool: return row.faction == "" and row.has("haul")).front()
		assert(own.haul.state == "HARVESTING")
		own.holding = true
		assert(not ops.valid(data))
		own.holding = false
		own.haul.path = [[INF, 0]]
		assert(not ops.valid(data))
		own.erase("haul")
		assert(ops.valid(data))
	for bot: UnitBase in ops.units:
		if bot.code == "CrawlerHarvester" and not bot.holding and bot.state in ["SEEK_SILICA", "HARVESTING", "RETURN_TO_REFINERY"]:
			jobs.append([ops.units.find(bot), bot.mine, bot.state, bot.cargo, bot.heading, bot.speed, bot.path.duplicate()])
	assert(GameState.save_game().begins_with("Saved"))
	assert(GameState.load_game().begins_with("Loaded"))
	for job: Array in jobs:
		var worker: UnitBase = ops.units[job[0]]
		assert(worker.mine == job[1] and worker.state == job[2] and is_equal_approx(worker.cargo, job[3]))
		assert(is_zero_approx(angle_difference(worker.heading, job[4])) and is_equal_approx(worker.speed, job[5]) and worker.path == job[6])
	var drift: float = absf(before[0] - run.remaining)
	print("REOPEN ", [mode, phase, elapsed, before, drift])
	assert(drift < 0.0000001 and before.slice(1) == [run.delivered, run.shares, GameState.credits, GameState.raw_silica, receipts, ops.orders.size()])


func _decide(step: int, frequency: int) -> void:
	var pad: Vector2i = GridBuilder.HQ + Vector2i(-4, 4)
	if step == frequency:
		ops.blueprint("Foundation")
		assert(ops.reason(GridBuilder.HQ) != "")
		ops.place(GridBuilder.HQ)
		assert(ops.build == "Foundation")
	elif step == 2 * frequency:
		ops.cancel()
		assert(GameState.credits == 2000 + GameState.planets.grant)
	elif step == 3 * frequency:
		ops.blueprint("Foundation")
		assert(ops.reason(pad).is_empty())
		ops.place(pad)
		ops.blueprint("SilicaRefinery")
	elif step == 4 * frequency:
		assert(ops.reason(pad).is_empty())
		ops.place(pad)
		assert(GameState.credits == 1220 + GameState.planets.grant)
	elif step >= 25 * frequency and step % frequency == 0:
		for worker: UnitBase in ops.units:
			if worker.code != "CrawlerHarvester" or not worker.faction.is_empty() or worker.carrier:
				continue
			if worker.state == "HARVESTING" and ops.hazard.danger(worker) and worker.cargo >= 1.0:
				ops.select_unit(worker)
				ops.return_to_base(worker)
				print("WITHDRAW ", [elapsed, worker.cargo])
			elif worker.state == "IDLE" and worker.cargo == 0.0 and ops.hazard.warning <= 0.0:
				ops.select_unit(worker)
				for seam: int in ops.patches.size():
					if ops.known_ore(seam):
						ops.squad.armed = "HARVEST"
						var vein: Vector2 = ops.vein(seam)
						ops.map_order(vein, game.screen(vein), false)
						if worker.state == "SEEK_SILICA":
							break
				if not ops.squad.armed.is_empty():
					ops.cancel()
			if step == 25 * frequency:
				assert(worker.mine == 0 and worker.state == "SEEK_SILICA")
			return
		assert(step != 25 * frequency, "Missing first crawler")


func _play(control: String, film: bool, rate: int) -> void:
	mode = control
	elapsed = 0.0
	ore = 0
	receipts = 0
	GameState.planets = PlanetRun.new()
	game.open_setup()
	game.setup.seed_value = 173
	game.setup.campaign = true
	game.setup.destination = 0
	game.setup.faction = 0
	game.setup.rules = [1, 2, 1]
	game.setup.start.pressed.emit()
	game.parser.set_process(false)
	var run: PlanetRun = GameState.planets
	assert(run.protected and run.limit == 8100 and FieldOperations.kharos() and not GameState.practice)
	assert(run.number == 1 and run.rank == 1 and GameState.credits == 2000)
	if mode == "manual":
		ops.advisor.set_paused(true)
	elif mode == "auto":
		ops.advisor.set_autoplay(true)
	ops.speed = rate
	game.follow = false
	game.zoom = 52.0
	game._camera(0.0)
	var frequency: int = 30 if film else 4
	var duration: float = 1.0 / frequency
	var built: bool = false
	var returning: bool = false
	var grace: bool = false
	for step: int in 1800 * frequency:
		if mode == "manual":
			_decide(step, frequency)
		if not film and step == frequency:
			ops.paused = true
			game._process(0.25)
			assert(game.simulation_delta == 0)
			ops.paused = false
		game.edge_pan = Vector2.ZERO
		game.parser._process(duration)
		game._process(duration)
		elapsed += game.simulation_delta
		assert(run.protected and ore == run.delivered[0])
		if film and mode == "manual" and elapsed >= 70.0 and "--receipt" in OS.get_cmdline_user_args():
			assert(receipts == 1 and ore == 100)
			return
		if not film:
			if mode == "manual" and step in [27 * frequency, 44 * frequency]:
				_checkpoint("outbound" if step == 27 * frequency else "extract")
			elif not built and mode == "manual" and elapsed >= 12.0:
				built = true
				_checkpoint("build")
				assert(ops.grid.at(GridBuilder.HQ + Vector2i(-4, 4)).remaining > 0.0)
			elif not returning:
				for worker: UnitBase in ops.units:
					if worker.faction.is_empty() and worker.state in ["RETURN_TO_REFINERY", "UNLOADING"] and worker.cargo > 0.0:
						returning = true
						_checkpoint(worker.state)
						break
			if not grace and run.remaining <= 0.0:
				grace = true
				_checkpoint("grace")
		if run.result:
			break
		if film or step % 240 == 0:
			await get_tree().process_frame
	var total: int = 0
	for i: int in run.shares.size():
		total += run.delivered[i] - run.shares[i]
	print("FINISH ", [mode, rate, elapsed, run.result, run.delivered, run.shares, receipts, run.award, ops.units.size(), ops.orders.size(), GameState.credits])
	assert(total == 0 and run.result == "Seams depleted" and run.grace == 0.0 and run.saved)
	assert(receipts >= 2 and ore > 100 and run.award > 0)
	assert(film or (returning and grace and (built or mode != "manual")))
	if film:
		game.hud.world.open()
		for frame: int in 120:
			await get_tree().process_frame


func _ready() -> void:
	for path: String in [GameState.SAVE_PATH, PlanetRun.PROFILE]:
		if FileAccess.file_exists(path) or FileAccess.file_exists(path + ".tmp"):
			push_error("Use an isolated profile.")
			get_tree().quit(1)
			return
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var film: bool = "--film" in args
	AudioSynth.muted = not film
	game.set_process(false)
	ops.cargo_delivered.connect(_receipt)
	if film:
		await _play("auto" if "--fast" in args else "manual", true, 4 if "--fast" in args else 1)
	else:
		for control: String in ["manual", "assisted", "auto"]:
			await _play(control, false, 1)
	for layer: AudioStreamPlayer in AudioSynth._score:
		layer.stop()
	# Stop the field update too, or the bed and crawler loops restart during the tail.
	AudioSynth.muted = true
	for frame: int in 20:
		await get_tree().process_frame
	if film and "--receipt" in args and mode == "manual":
		print("Kharos first return passed / one receipt and 100 delivered")
	else:
		print("Kharos passage passed / peaceful settlement and reconciled standing")
	get_tree().quit()
