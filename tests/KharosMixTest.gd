class_name KharosMixTest
extends Node

const STEP := 1.0 / 30.0
const EAST := NetworkSim.EAST
const PAD := Vector2i(97, 23)
@onready var game: RelayField = $TacticalWorld
@onready var ops: FieldOperations = game.ops
var take := OS.get_cmdline_user_args()
var frame := 0
var heard: Array[String] = []
var keys: Dictionary = {}
var peak := 0
var attacks := 0
var late := 0
var worker: UnitBase
var west: UnitBase
var east: UnitBase


func _ready() -> void:
	if FileAccess.file_exists(GameState.SAVE_PATH):
		push_error("Use an isolated test profile.")
		get_tree().quit(1)
		return
	game.set_process(false)
	game.parser.set_process(false)
	game.set_process_input(false)
	game.set_process_unhandled_input(false)
	AudioSynth.set_process(false)
	AudioSynth.muted = "--silent" in take
	if "--score" not in take:
		for score: AudioStreamPlayer in AudioSynth._score:
			score.stop()
	_start()
	if "--mix" in take:
		await _film()
	else:
		_controls()
	AudioSynth.muted = true
	# Release streaming music before the dummy device closes.
	if "--score" in take:
		for score: AudioStreamPlayer in AudioSynth._score:
			score.stop()
	if "--score" in take or "--mix" not in take:
		await get_tree().create_timer(0.25).timeout
	else:
		await get_tree().process_frame
	print("Kharos mix passed / spatial cues, receipt, gates and bounded voices")
	get_tree().quit()


func _start() -> void:
	assert(GameState.start_game("Kinetix Corp", 173, 192, 2, 1, true, 0, [], [], true, 0))
	GameState.planets.open_conflict = true
	ops.advisor.set_paused(true)
	ops.opening.reset({}, false)
	OrbitUI.motion = not "--off" in take
	game.follow = false
	game.edge_pan = Vector2.ZERO
	game.rover.cooldown = 120
	game.focus = Vector2(141, -17)
	game.zoom = 34.0
	game.yaw = 0.19
	game.hud.folded = true
	ops.speed = 4
	ops.select_group([])
	game._process(0.0)
	AudioSynth.field_mix.sounded.connect(_log)
	AudioSynth._levels.effects = 25 if "--quiet" in take else 100


func _log(event: String, sample: String, serial: int, pan: float, db: float) -> void:
	if serial > 0:
		var id := event + str(serial)
		assert(not keys.has(id))
		keys[id] = true
	if frame >= 390:
		late += 1
	heard.append(sample)
	print("VOICE ", frame, " ", event, " ", sample, " ", serial, " ", snappedf(pan, 0.001), " ", snappedf(db, 0.1))


func _step(dt: float) -> void:
	game._process(dt)
	AudioSynth._process(dt)
	var mix := AudioSynth.field_mix
	peak = maxi(peak, mix._active.size())
	attacks = maxi(attacks, mix._times.size())
	assert(peak <= mix.LIMIT and attacks <= mix.BURST)


func _commission() -> void:
	assert(ops.grid.place("GeothermalTap", PAD))
	ops.grid.tick(20.0)
	var other := GridBuilder.HQ + Vector2i(-1, 4)
	assert(ops.grid.place("Foundation", other))
	assert(ops.grid.place("SilicaRefinery", other))
	ops.grid.tick(20.0)
	worker = ops.units.back()
	assert(worker.code == "CrawlerHarvester")
	ops.extract_ore(0, ops.patches[0] - 12.0)
	assert(ops.seek(worker, 0))


func _sides() -> void:
	game.focus = KharosTerrain.HOME + Vector2(10, -31)
	west = ops.spawn("VanguardRover", game.focus - Vector2(5, 0))
	east = ops.spawn("VanguardRover", game.focus + Vector2(5, 0), EAST)
	for bot: UnitBase in [west, east]:
		bot.cooldown = 100
		bot.holding = true
		bot.state = "MOVE"
	ops.vision.refresh()
	ops._contacts()
	game._camera(0.0)


func _fire(home: bool, kill := false) -> void:
	var gun := west if home else east
	var target := east if home else west
	ops.battle._strike(gun.rig, gun.pos, target.pos, ops.battle._tint(gun.faction), target)
	ops.battle._hit(target, 900.0 if kill else 28.0, gun.faction, gun.pos)
	ops.battle.play_contact()


func _controls() -> void:
	var mix := AudioSynth.field_mix
	_sides()
	_fire(true)
	assert("confirmed" in heard and AudioSynth._voices.armor.position.x > game.hud.size.x * 0.5)
	var full: float = AudioSynth._voices.armor.volume_db
	var count := heard.size()
	ops.battle.play_contact()
	assert(heard.size() == count)
	AudioSynth._levels.effects = 25
	AudioSynth._next_play.clear()
	_step(STEP)
	_fire(true)
	assert("confirmed_b" in heard)
	assert(absf(AudioSynth._voices.armor.volume_db - full - linear_to_db(0.25)) < 0.01)
	mix.stop()
	AudioSynth._next_play.clear()
	AudioSynth._levels.effects = 100
	_step(STEP)
	_fire(false)
	assert("received" in heard and AudioSynth._voices.armor.position.x < game.hud.size.x * 0.5)
	assert(game.wheel.open_at(game.hud.wheel_rect().get_center(), FieldWheel.NONE))
	game.wheel._focus(0)
	count = heard.size()
	game.wheel._focus(0)
	assert(count == heard.size())
	_step(STEP)
	assert(mix.focused() and "focus" in heard)
	assert(mix._quiet("idle", Time.get_ticks_msec()) <= -8)
	AudioSynth.play("sentry")
	AudioSynth.play("sentry")
	assert(heard.count("warning") == 1 and mix._quiet("idle", Time.get_ticks_msec()) <= -12)
	ops.paused = true
	_step(STEP)
	assert(not mix.focused() and not mix._active.has("bed") and not mix._active.has("armor"))
	assert(mix._alarm_until == 0 and mix._quiet("idle", Time.get_ticks_msec()) == 0)
	ops.paused = false
	_step(STEP)
	assert(mix._active.has("bed"))
	AudioSynth._notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
	_step(STEP)
	assert(mix._active.is_empty())
	AudioSynth._notification(NOTIFICATION_APPLICATION_FOCUS_IN)
	_step(STEP)
	assert(mix._active.has("bed"))
	AudioSynth.muted = true
	count = heard.size()
	AudioSynth.play("danger")
	assert(mix._active.is_empty() and heard.size() == count)
	AudioSynth.muted = false
	AudioSynth._levels.effects = 0
	AudioSynth.play("danger")
	_step(STEP)
	assert(mix._active.is_empty() and heard.size() == count)
	AudioSynth._levels.effects = 100
	mix.stop()
	AudioSynth._next_play.clear()
	assert(game.wheel.open_at(game.hud.wheel_rect().get_center(), FieldWheel.NONE))
	game.wheel.invalidate("No active squad")
	count = heard.size()
	game.wheel._activate(0)
	assert(game.wheel.visible and heard.size() == count + 1 and heard[-1] == "disabled")
	game.wheel._activate(-1)
	assert(not game.wheel.visible and heard[-1] == "cancel")
	mix.stop()
	AudioSynth._next_play.clear()
	count = heard.size()
	for event: String in ["snap", "cannon", "siege", "pulse", "bite", "impact", "sentry", "danger"]:
		AudioSynth.play_at(event, east.pos)
	assert(heard.size() == count + mix.BURST)
	assert(heard[-3] == "pulse" and heard[-2] == "collapse" and heard[-1] == "warning")
	AudioSynth._next_play.clear()
	mix.stop()
	AudioSynth._armor_quiet_until = 0
	count = heard.size()
	AudioSynth.play_at("bite", west.pos + Vector2(150, 0))
	AudioSynth.armor_at(west.pos + Vector2(150, 0), 1.0, 0, "confirmed")
	assert(heard.size() == count)
	AudioSynth.play("deposit")
	assert(heard[-1] == "ready")
	assert(GameState.start_game("Kinetix Corp", 173, 192, 2, 1, true, 0, [], [], true, 1))
	assert(not AudioSynth.field_mix)
	assert(AudioSynth._voices.cannon.max_polyphony == 2 and AudioSynth._voices.armor.stream.resource_path.ends_with("/fx/armor.wav"))


func _film() -> void:
	var start := Time.get_ticks_msec()
	for tick: int in 480:
		frame = tick
		# Keep this recorded take foregrounded if another native test opens.
		if AudioSynth.field_mix.inactive:
			print("FOCUS ", frame)
			AudioSynth._notification(NOTIFICATION_APPLICATION_FOCUS_IN)
		match tick:
			5:
				# Native movie windows often begin in the background. Stage a
				# foreground session before driving the first field input.
				AudioSynth._notification(NOTIFICATION_APPLICATION_FOCUS_IN)
				start = Time.get_ticks_msec() - 166
			7: _commission()
			180: _sides()
			192: _fire(true)
			212: _fire(false)
			233: assert(game.wheel.open_at(game.hud.wheel_rect().get_center(), FieldWheel.NONE))
			241: game.wheel._focus(0)
			248:
				var distant := ops.spawn("CrawlerHarvester", game.focus - Vector2(70, 0))
				distant.holding = true
				ops.vision.refresh()
				ops.battle._hit(distant, 30, EAST)
				ops.battle._hit(distant, 30, EAST)
			260: game.wheel._activate(-1)
			271: ops.paused = true
			294: ops.paused = false
			302: _fire(true, true)
			338:
				for i: int in 4:
					for side: int in [-1, 1]:
						var unit := ops.spawn(["KestrelScout", "BastionTank", "VanguardRover", "VanguardRover"][i], game.focus + Vector2(5 * side, i * 5 - 8), "" if side < 0 else EAST)
						unit.holding = true
						unit.cooldown = (0.50 if side < 0 else 0.96) + i * 0.22
				ops.vision.refresh()
				ops._contacts()
		_step(STEP)
		var left := start + roundi((frame + 1) * 1000 / 30.0) - Time.get_ticks_msec()
		if left > 0:
			OS.delay_msec(left)
		await RenderingServer.frame_post_draw
	print("MIX ", GameState.planets.delivered[0], " ", worker.cargo, " ", peak, " ", attacks, " ", heard.size())
	assert(GameState.planets.delivered[0] == 12 and worker.cargo == 0.0)
	if "--silent" in take:
		assert(heard.is_empty())
	else:
		assert(late > 5)
		assert(heard.count("deposit") == 1 and heard.count("warning") == 1)
		for sample: String in ["confirmed", "received", "collapse", "bite", "power", "open", "focus", "cancel"]:
			assert(sample in heard)
