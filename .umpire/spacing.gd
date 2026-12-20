class_name BattleSpacing
extends SceneTree

const FRAMES: int = 360
var ids: Dictionary = {}
var streaks: Dictionary = {}
var longest: int = 0
var minimum: float = INF
var minimum_frame: int
var under_one: int = 0
var under_two: int = 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var bench: Node = load("res://tests/BattleBench.tscn").instantiate()
	root.add_child(bench)
	current_scene = bench
	bench.set_process(false)
	var fast: bool = "fast" in OS.get_cmdline_user_args()
	var hz: int = 60 if fast else 30
	bench.game.ops.speed = 4.0 if fast else 1.0
	var endpoints: Dictionary = {}
	# Run the same simulation step without the timer's native quit at frame 174.
	for frame: int in range(1, FRAMES + 1):
		await process_frame
		bench.game._process(1.0 / hz)
		var sample: Dictionary = _sample(bench.game.ops.units, frame)
		if frame == bench.WARMUP + bench.FRAMES or frame == FRAMES:
			endpoints[str(frame)] = sample
	print("SPACING ", JSON.stringify({"frames": FRAMES, "hz": hz, "speed": bench.game.ops.speed, "closest_m": minimum,
		"closest_frame": minimum_frame, "frames_under_1m": under_one, "frames_under_2m": under_two,
		"longest_pair_frames_under_2m": longest, "longest_pair_seconds_under_2m": float(longest) / hz,
		"endpoints": endpoints}))
	quit()


func _sample(units: Array, frame: int) -> Dictionary:
	var nearest: float = INF
	var current: Dictionary = {}
	for i: int in units.size():
		var bot: Node = units[i]
		# Stable IDs survive removal of casualties from the units array.
		ids.get_or_add(bot.get_instance_id(), ids.size())
		for j: int in i:
			var other: Node = units[j]
			var distance: float = bot.pos.distance_to(other.pos)
			nearest = minf(nearest, distance)
			if distance < 2.0:
				var a: int = ids[bot.get_instance_id()]
				var b: int = ids[other.get_instance_id()]
				var pair: Vector2i = Vector2i(mini(a, b), maxi(a, b))
				current[pair] = streaks.get(pair, 0) + 1
				longest = maxi(longest, current[pair])
	streaks = current
	if nearest < minimum:
		minimum = nearest
		minimum_frame = frame
	under_one += int(nearest < 1.0)
	under_two += int(nearest < 2.0)
	return {"units": units.size(), "closest_m": nearest, "pairs_under_2m": current.size()}
