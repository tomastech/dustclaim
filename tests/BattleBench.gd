class_name BattleBench
extends Node

const WARMUP: int = 24
const FRAMES: int = 150
const PER_TEAM: int = 20

@onready var game: RelayField = $Main
var previous: int
var count: int = 0
var frame_ms: Array[float] = []
var step_ms: Array[float] = []
var calls: Array[int] = []
var world_calls: Array[int] = []
var peak_shots: int = 0
var peak_wakes: int = 0
var fast: bool = ProjectSettings.get_setting("benchmark/fast", false)
var storm: bool = ProjectSettings.get_setting("benchmark/storm", false)
var lit_frames: int = 0
var proof_index: int = 0


func _ready() -> void:
	set_process_input(false)
	AudioSynth.muted = true
	game.set_process(false)
	game.zoom = 34.0 if fast else 54.0
	game.yaw = 0.0
	game.focus = Vector2(12, 19)
	game._camera(0.0)
	var ops: FieldOperations = game.ops
	ops.speed = 4.0 if fast else 1.0
	if storm:
		# Benchmark the overlay in isolation, keeping the encounter and travel speeds identical.
		ops.events._front.kind = 0
		ops.events._front.world = PlanetEvents.World.KHAROS
		ops.events._front.elapsed = 5.5
		ops.events._front.show()
	for rival: Dictionary in ops.battle.rivals.values():
		rival.units = 0
	for i: int in range(PER_TEAM * 2):
		var side: String = "" if i < PER_TEAM else NetworkSim.EAST
		var sign_x: float = -1.0 if side.is_empty() else 1.0
		var p: Vector2 = game.focus + Vector2(sign_x * (6 + (i % 4) * 5), (int(i % PER_TEAM / 4.0) - 2) * 5)
		var point: Vector2 = game._nearest(p)
		var bot: UnitBase
		if i < 3:
			bot = ops.units[i]
			bot.configure(game, "VanguardRover", point)
		else:
			bot = ops.spawn("VanguardRover", point, side)
		bot.cooldown = (i % 11) * 0.095
		bot.heading = sign_x * PI * 0.5
		bot.align()
		bot.travel(point - Vector2(sign_x * 14, 0), "MOVE")
	ops.select_army()
	ops.vision.refresh()
	previous = Time.get_ticks_usec()


func _process(_delta: float) -> void:
	var start: int = Time.get_ticks_usec()
	var dt: float = 1.0 / (60.0 if fast else 30.0)
	if storm:
		game.ops.events._front.clock += dt * minf(game.ops.speed, 2.0)
	game._process(dt)
	peak_wakes = maxi(peak_wakes, game.ops.renderer.dust.multimesh.visible_instance_count)
	peak_shots = maxi(peak_shots, game.ops.battle.shots.size())
	if count >= WARMUP:
		if game.ops.renderer.flash.visible:
			lit_frames += 1
		step_ms.append((Time.get_ticks_usec() - start) / 1000.0)
		frame_ms.append((start - previous) / 1000.0)
		calls.append(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
		world_calls.append(get_viewport().get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE, Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME))
	previous = start
	count += 1
	if count != WARMUP + FRAMES:
		return
	frame_ms.sort()
	step_ms.sort()
	calls.sort()
	world_calls.sort()
	var mid: int = FRAMES >> 1
	var tail: int = ceili(FRAMES * 0.95) - 1
	var closest: float = INF
	var overlaps: int = 0
	for i: int in game.ops.units.size():
		for j: int in i:
			var distance: float = game.ops.units[i].pos.distance_to(game.ops.units[j].pos)
			closest = minf(closest, distance)
			if distance < 2.0:
				overlaps += 1
	print("BATTLE ", JSON.stringify({"frame_ms":frame_ms[mid], "p95_ms":frame_ms[tail], "step_ms":step_ms[mid],
		"p99_ms":frame_ms[ceili(FRAMES * 0.99) - 1], "max_ms":frame_ms[-1],
		"step_p95_ms":step_ms[tail], "calls":calls[mid], "calls_p95":calls[tail], "world":world_calls[mid],
		"world_p95":world_calls[tail], "units":game.ops.units.size(),
		"speed":game.ops.speed, "storm":storm, "zoom":game.zoom, "peak_wakes":peak_wakes, "peak_shots":peak_shots, "lit_frames":lit_frames, "closest_m":closest, "pairs_under_2m":overlaps}))
	set_process(false)
	if OS.has_feature("web"):
		set_process_input(true)
	else:
		get_tree().quit(0 if peak_shots > 0 else 1)


func _input(event: InputEvent) -> void:
	# Chrome requests four views after the report. Never advance the measured encounter.
	if not event is InputEventKey or not event.pressed or event.echo or event.keycode != KEY_PERIOD or proof_index >= 4:
		return
	game.ops.paused = true
	game.zoom = (34.0 if fast else 54.0) if proof_index < 2 else 86.0
	OrbitUI.motion = proof_index % 2 == 0
	proof_index += 1
	game.ops.battle._advance_shots(0.0)
	game._process(0.0)
	await RenderingServer.frame_post_draw
	print("BATTLE_FRAME ", JSON.stringify({"zoom": game.zoom, "motion": OrbitUI.motion, "clock": game.ops.battle.clock,
		"shots": game.ops.battle.shots.size(), "units": game.ops.units.size(),
		"wakes": game.ops.renderer.dust.multimesh.visible_instance_count}))
