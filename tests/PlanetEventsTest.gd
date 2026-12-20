class_name PlanetEventsTest
extends Node

const WEST: String = NetworkSim.WEST
@onready var game: RelayField = $TacticalWorld
@onready var ops: FieldOperations = game.ops
@onready var events: PlanetEvents = ops.events


func _start(id: int = 0) -> void:
	assert(GameState.start_game("Kinetix Corp", 173, 192, 2, 1, true, 0, [], [], true, id))
	ops.advisor.set_paused(true)
	assert(events.active and events.reserved(events.site))
	assert(game._nearest(events.site) == events.site)
	assert(GameState.planets.protected)


func _perimeter() -> void:
	_start(PlanetEvents.World.NACRE)
	var terrain: KharosTerrain = game.terrain
	var first: Vector2 = events.site
	terrain._capture_lines(ops)
	assert(not ops.vision.sees(first) and terrain._perimeters.is_empty())
	game.rover.pos = first + Vector2.RIGHT * 7.1
	ops.vision.refresh()
	events.tick(0.1)
	terrain._capture_lines(ops)
	assert(events.site == first and terrain._perimeters.size() == 2)
	assert(terrain._perimeters[0] == Vector3(first.x, first.y, 7.0))
	assert(terrain._perimeters[1] == Vector3(FieldHUD.GOLD.r, FieldHUD.GOLD.g, FieldHUD.GOLD.b))
	assert(events._marker.get_child_count() == 1 and events._marker.get_child(0) is RelayModels)
	game.rover.pos = first + Vector2.RIGHT * 7.0
	events.tick(0.1)
	var second: Vector2 = events.site
	assert(events._second and second != first)
	events.reset(events.snapshot())
	terrain._capture_lines(ops)
	assert(terrain._perimeters.is_empty())
	game.rover.pos = second
	ops.vision.refresh()
	terrain._capture_lines(ops)
	assert(terrain._perimeters[0] == Vector3(second.x, second.y, 7.0))
	events.tick(0.1)
	game.rover.pos = events.site
	ops.vision.refresh()
	events.tick(0.1)
	terrain._capture_lines(ops)
	assert(events.recording() and terrain._perimeters.is_empty() and events._marker.visible)


func _weather() -> void:
	_start()
	var ally: UnitBase = ops.spawn("VanguardRover", game._nearest(CombatUnitAI.BASES[WEST] + Vector2.UP * 8.0), WEST)
	var initial: float = ops.expedition.mobility(ally)
	var ore: float = ops.expedition.extraction(ally)
	events.tick(80.0)
	assert(events.forecast().begins_with("Sandstorm") and events._front.visible)
	assert(ops.expedition.mobility(game.rover) == 0.7 and ops.expedition.mobility(ally) < initial)
	assert(ops.expedition.extraction(ally) < ore and ops.expedition.extraction(game.rover) == 0.75)
	var data: Dictionary = events.snapshot()
	ops.paused = true
	game._process(0.25)
	assert(data == events.snapshot())
	events.tick(28.0)
	assert(events.harvest_factor == 1.0 and events.travel_factor == 1.0)
	events.tick(66.0)
	assert(events.harvest_factor == 1.5 and ops.expedition.extraction(ally) > ore)
	events.tick(32.0)
	events.tick(64.0)
	assert(events.travel_factor == 1.25)
	events.reset(data)
	assert(events.snapshot() == data and events.travel_factor == 0.7)
	data.weather = 3
	assert(not events.valid(data))


func _journey() -> void:
	_start()
	assert(not events.dispatch(true))
	var first: Vector2 = events.site
	assert(PactChange.set_ally(ops, WEST, true))
	assert(events.dispatch(true) and events.partner == WEST)
	assert(game.rover.state == "SCOUT" and ops.allies._guard(WEST))
	for i: int in 60:
		game._process(0.25)
	assert(events.completed == 0 and events._checked_in)
	var saved: String = GameState.save_game()
	assert(saved.begins_with("Saved"), saved)
	var loaded: String = GameState.load_game()
	assert(loaded.begins_with("Loaded"), loaded)
	assert(events.site == first and events.partner == WEST and events._checked_in)
	var trust: int = ops.diplomacy.trust(WEST)
	var cash: int = GameState.credits
	for i: int in 280:
		var before: int = ops.battle.rivals[WEST].credits
		game._process(0.25)
		if events.completed == 1:
			assert(ops.battle.rivals[WEST].credits >= before + 360)
			break
	assert(ops.diplomacy.trust(WEST) > trust and events.completed == 1)
	assert(GameState.credits >= cash + 360 and not events.reserved(first))
	assert(events.partner.is_empty() and not ops.allies._guard(WEST))
	cash = GameState.credits
	for leg: int in 3:
		var waypoint: Vector2 = events.site
		assert(events.dispatch())
		for i: int in 200:
			game._process(0.25)
			if events.site != waypoint:
				break
		assert(events.site != waypoint and events.completed == [1, 2, 3][leg])
		assert(GameState.planets.has_tech(PlanetEvents.World.KHAROS) == (leg >= 1))
		if leg == 1:
			assert("Parallax lens" in ops.alerts.back())
	assert(GameState.credits >= cash + 800 and not events.site.is_finite() and not events.dispatch())
	var final: Dictionary = events.snapshot()
	events.reset(final)
	assert(not events.site.is_finite() and events.valid(final))
	final.second = true
	assert(not events.valid(final))


func _maps() -> void:
	for i: int in GameState.SIZES.size():
		assert(GameState.start_game("Kinetix Corp", 610 + i, GameState.SIZES[i], GameState.MAX_BOTS[i], 1, true, 0, [], [], true))
		assert(events._sites.size() == 4)
		for point: Vector2 in events._sites:
			assert(game._nearest(point) == point and events.reserved(point))
			assert(not game.find_route(game.rover.pos, point, false).is_empty())


func _climates() -> void:
	var names: Array[String] = []
	for id: int in PlanetRun.WORLDS.size():
		_start(id)
		assert(events.forecast().begins_with(PlanetEvents.hazard_for(id)))
		assert(events.impact() == PlanetEvents.impact_for(id))
		assert(events.title().begins_with(PlanetEvents.quest_for(id)))
		for quest: Dictionary in PlanetEvents.QUESTS[id]:
			assert(quest.title not in names)
			names.append(quest.title)
		var legacy: Dictionary = events.snapshot()
		legacy.erase("target")
		assert(events.valid(legacy))
		events._remaining = PlanetEvents.DURATION[id]
		events.tick(0.5)
		var rover: UnitBase = game.rover
		assert(events._front.visible and events._front.world == id)
		var before: float = rover.hp
		rover.pos = ops.vein(0)
		assert(ops.hazard.exposed(rover))
		rover.speed = 3.0
		events.tick(1.0)
		match id:
			PlanetEvents.World.EMBER:
				assert(rover.hp == before - 1.0)
				rover.pos = CombatUnitAI.HOME
				events.tick(1.0)
				assert(rover.hp == before - 1.0)
			PlanetEvents.World.NACRE:
				assert(events.travel_factor == 0.55 and events.harvest_factor == 0.7)
			PlanetEvents.World.MERIDIAN:
				assert(ops.hazard.heat > 0.0)
			PlanetEvents.World.VESPER:
				var pulse: Dictionary = events.snapshot()
				for speed: int in [1, 2, 4]:
					ops.speed = speed
					events._weather = 0
					events._remaining = PlanetEvents.DURATION[id]
					events._apply_weather()
					for phase: int in 6:
						var label: String = "FAST" if phase % 2 else "SLOW"
						assert(events.pulse_phase() == label + " 5s")
						assert(events.travel_factor == (1.25 if phase % 2 else 0.4))
						for step: int in range(0, 36, speed):
							events.tick(0.125 * speed)
						assert(events.pulse_phase() == label + " 1s")
						events.tick(0.5)
					assert(events.pulse_phase().is_empty() and events.travel_factor == 1.0)
				ops.speed = 1
				events.reset(pulse)
			PlanetEvents.World.GLASSWATER:
				assert(events.travel_factor < 1.0 and events.harvest_factor > 1.0)
		for kind: int in 2:
			events.tick(events._remaining)
			assert(events.harvest_factor == 1.0 and events.travel_factor == 1.0)
			events.tick(events._remaining - PlanetEvents.DURATION[id])
			assert(not events.impact().is_empty() and (events.harvest_factor > 1.0 or events.travel_factor > 1.0))


func _joint_probe() -> void:
	_start(PlanetEvents.World.VESPER)
	assert(PactChange.set_ally(ops, WEST, true) and events.dispatch(true))
	var marker: Vector2 = events.site
	game.rover.pos = marker
	GameState.rover = marker
	ops.allies._guard(WEST).pos = marker
	events.tick(0.25)
	assert(events.recording() and events.partner == WEST and not ops.allies._guard(WEST))
	events._remaining = 25.0
	events.tick(1.0)
	assert(events._target == 15.0 and events.valid(events.snapshot()))
	assert(events.forecast() == "Rift pulse · FAST 4s")
	assert(GameState.save_game().begins_with("Saved"))
	_start()
	assert(GameState.load_game().begins_with("Loaded"))
	assert(events._target == 15.0 and events.site == marker and events.partner == WEST)
	assert(events.pulse_phase() == "FAST 4s" and events.travel_factor == 1.25)
	var cash: int = GameState.credits
	var ally_cash: int = ops.battle.rivals[WEST].credits
	events.tick(5.0)
	assert(events.completed == 1 and not events.recording())
	assert(GameState.credits == cash + 360 and ops.battle.rivals[WEST].credits == ally_cash + 360)


func _cache_trace() -> void:
	_start(PlanetEvents.World.VESPER)
	var progress: Dictionary = events.snapshot()
	progress.completed = 2
	events.reset(progress)
	game.rover.pos = events.site
	events.tick(0.1)
	var trace: Vector2 = events.site
	var index: int = ops.expedition.points.find(trace)
	assert(index in ops.expedition.known and events.reserved(trace))
	var save: Dictionary = events.snapshot()
	assert(events.valid(save))
	events.reset(save)
	assert(events.site == trace and not events.recording())
	game.rover.pos = trace + Vector2.RIGHT * 5.0
	ops.vision.refresh()
	game.terrain._capture_lines(ops)
	assert(game.terrain._perimeters[0] == Vector3(trace.x, trace.y, 7.0))
	ops.expedition.resolve_pickups()
	assert(ops.expedition.owners[index] == "-")
	game.rover.pos = trace + Vector2.RIGHT * 8.0
	save.target = 0
	assert(not events.valid(save))
	ops.expedition._claim(index, WEST)
	var cash: int = GameState.credits
	events.tick(0.1)
	assert(events.completed == 2 and GameState.credits == cash and "empty crate" in events.brief())
	game.rover.pos = trace
	events.tick(0.1)
	assert(events.completed == 3 and GameState.credits == cash + 460 and ops.expedition.owners[index] == WEST)
	game.terrain._capture_lines(ops)
	assert(game.terrain._perimeters.is_empty() and not events._marker.visible)


func _campaigns() -> void:
	for id: int in range(1, PlanetRun.WORLDS.size()):
		assert(GameState.start_game("Kinetix Corp", 173, 144, 0, 1, true, 0, [], [], true, id))
		ops.advisor.set_autoplay(true)
		var stages: Array[int] = []
		for step: int in 1200:
			game.parser._process(0.25)
			game._process(0.25)
			assert(GameState.planets.has_tech(id) == (events.completed >= 2))
			if events.recording() and events.completed not in stages:
				stages.append(events.completed)
				assert(not events.objective(game.rover).is_finite() and not events.dispatch())
				assert(not events.brief().is_empty())
				var save: Dictionary = events.snapshot()
				assert(events.valid(save))
				events.reset(save)
				assert(events.snapshot() == save)
				save.target = -1
				assert(not events.valid(save))
			if events.completed == 3:
				break
		print(GameState.planets.title, " / missions ", events.completed, " / ", events.brief(), " / ", stages)
		assert(not stages.is_empty() and events.completed == 3 and not events.site.is_finite())


func _technology() -> void:
	var career: PlanetRun = PlanetRun.new()
	career.read_profile()
	assert(career.profile_ok and career.discoveries == (1 << PlanetRun.WORLDS.size()) - 1)
	assert(career.xp == 0 and career.completed == 0)
	_start()
	assert(not GameState.planets.discover_tech())
	var rover: UnitBase = game.rover
	var expedition: Expedition = ops.expedition
	assert(expedition.sensor(rover) == 4.0)
	assert(is_equal_approx(expedition.armor(rover), 0.9 * 0.92))
	assert(is_equal_approx(expedition.mobility(rover), 1.1))
	assert(is_equal_approx(expedition.extraction(rover), 1.1))
	assert(is_equal_approx(GameState.foundry_speed, 1.1))
	rover.pos = ops.vein(0)
	ops.hazard.vibrate(rover, 10.0)
	assert(ops.hazard.heat == 7.5)
	var scout: UnitBase = ops.spawn("VanguardRover", CombatUnitAI.BASES[WEST], WEST)
	assert(expedition.sensor(scout) == 0.0 and GameState.planets.drill_rate(false) == 1.0)
	assert(expedition.armor(scout) >= 0.9)
	assert(GameState.load_game().begins_with("Loaded"))
	assert(GameState.planets.discoveries == career.discoveries)


func _frame() -> Image:
	for i: int in 3:
		await RenderingServer.frame_post_draw
	return get_viewport().get_texture().get_image()


func _mesa_pixels(a: Image, b: Image, center: Vector2i) -> int:
	var count: int = 0
	for y: int in range(center.y - 90, center.y + 90):
		for x: int in range(center.x - 90, center.x + 90):
			var d: Color = a.get_pixel(x, y) - b.get_pixel(x, y)
			if maxf(absf(d.r), maxf(absf(d.g), absf(d.b))) > 0.08:
				count += 1
	return count


func _mesa_frames() -> bool:
	game.process_mode = Node.PROCESS_MODE_DISABLED
	_start(PlanetEvents.World.EMBER)
	ops.opening.reset({}, false)
	OrbitUI.motion = false
	game.hud.hide()
	game.zoom = 30
	var disc: Vector3 = Vector3.ZERO
	for candidate: Vector3 in game.terrain.obstacles():
		if candidate.y > disc.y and maxf(absf(candidate.x), absf(candidate.z)) < 170:
			disc = candidate
	var peak: Vector2 = Vector2(disc.x, disc.z)
	var rover: UnitBase = game.rover
	ops.select_unit(rover)
	for label: String in ["Full", "Partial", "Reverse", "Unselected"]:
		rover.pos = Vector2(-62, -84) if label == "Partial" else Vector2(-69, -81)
		rover.align()
		GameState.rover = rover.pos
		ops.vision.refresh()
		ops._contacts()
		if label == "Unselected":
			ops.select_group([])
		game.focus = rover.pos
		var axis: Vector2 = rover.pos.direction_to(peak)
		game.yaw = atan2(axis.x, axis.y) + (PI if label == "Reverse" else 0.0)
		game._process(0.0)
		var center: Vector2i = Vector2i(ops.bot_pixel(rover))
		var shown: Image = await _frame()
		assert(shown.save_png("user://Mesa-%s.png" % label) == OK)
		for group: Node3D in ops.renderer.silhouettes.values():
			group.hide()
		var plain: Image = await _frame()
		rover.rig.hide()
		ops.renderer.sync(ops.units, game.camera, game.hud.size, 0.0)
		var empty: Image = await _frame()
		rover.rig.show()
		for group: Node3D in ops.renderer.silhouettes.values():
			group.show()
		var hull: int = _mesa_pixels(plain, empty, center)
		var outline: int = _mesa_pixels(shown, plain, center)
		print("Mesa ", label, " / visible hull ", hull, " / silhouette ", outline)
		assert((hull > 0) == (label in ["Partial", "Reverse"]))
		assert((outline > 0) == (label in ["Full", "Partial"]))
		if label == "Reverse":
			assert(shown.get_data() == plain.get_data())
		if label == "Full":
			# Put the occluder behind the veil while leaving the selected model submitted.
			var visible: Image = ops.vision.mask.get_image()
			var fog: Image = Image.create(visible.get_width(), visible.get_height(), false, visible.get_format())
			fog.fill(Color.BLACK)
			ops.vision.mask.update(fog)
			ops.renderer.sync(ops.units, game.camera, game.hud.size, 0.0)
			var covered: Image = await _frame()
			for group: Node3D in ops.renderer.silhouettes.values():
				group.hide()
			var hidden: Image = await _frame()
			assert(covered.get_data() == hidden.get_data())
			ops.vision.mask.update(visible)
			for group: Node3D in ops.renderer.silhouettes.values():
				group.show()
	return true


func _weather_frames() -> bool:
	# Only advance the weather between samples. Freeze unrelated rig animations.
	game.process_mode = Node.PROCESS_MODE_DISABLED
	for id: int in PlanetRun.WORLDS.size():
		_start(id)
		ops.opening.reset({}, false)
		game.hud.hide()
		game.follow = false
		game.focus = CombatUnitAI.HOME + Vector2(6, 1)
		game.zoom = 29
		for kind: int in PlanetEvents.WEATHER.size():
			var label: String = PlanetEvents.WEATHER[kind][id]
			for motion: bool in [false, true]:
				OrbitUI.motion = motion
				game.yaw = 0.25
				game._process(0.0)
				events._weather = kind
				events._remaining = PlanetEvents.DURATION[id] - 5.5
				events._apply_weather()
				var before: Image = await _frame()
				events.tick(0.25)
				var after: Image = await _frame()
				assert((before.get_data() != after.get_data()) == motion, "%s motion=%s" % [label, motion])
				ops.paused = true
				game._process(0.25)
				var paused: Image = await _frame()
				assert(after.get_data() == paused.get_data(), "%s drifted on pause" % label)
				ops.paused = false
				if motion and kind == 0 and id in [PlanetEvents.World.KHAROS, PlanetEvents.World.NACRE]:
					assert(after.save_png("user://Weather-%s.png" % label) == OK)
					game.yaw += PI
					game._camera(0.0)
					events._front.queue_redraw()
					var reverse: Image = await _frame()
					assert(reverse.save_png("user://Weather-%s-Reverse.png" % label) == OK)
	return true


func _ready() -> void:
	AudioSynth.muted = true
	for path: String in [GameState.SAVE_PATH, PlanetRun.PROFILE]:
		if FileAccess.file_exists(path) or FileAccess.file_exists(path + ".tmp"):
			push_error("Use an empty test directory.")
			get_tree().quit(1)
			return
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if "--mesa" in args or "--weather" in args or "--capture" in args:
		for stem: AudioStreamPlayer in AudioSynth._score:
			stem.stop()
		if "--mesa" in args:
			if DisplayServer.get_name() == "headless" or not await _mesa_frames():
				get_tree().quit(1)
				return
			print("Mesa occlusion and selection checks passed in ", OS.get_user_data_dir())
			get_tree().quit(0)
			return
		if "--weather" in args:
			if DisplayServer.get_name() == "headless" or not await _weather_frames():
				get_tree().quit(1)
				return
			print("18 weather effects passed motion and pause checks in ", OS.get_user_data_dir())
			get_tree().quit(0)
			return
		for shot: int in PlanetRun.WORLDS.size() + 2:
			_start(maxi(0, shot - 2))
			game.focus = events.site
			game.rover.pos = events.site + Vector2.UP * 8.0
			game.rover.align()
			ops.vision.refresh()
			ops.paused = true
			events._weather = shot if shot < 3 else 0
			events._remaining = 21.0
			events._apply_weather()
			for frame: int in 3:
				await RenderingServer.frame_post_draw
			assert(game.marker.has_area() and not game.marker.intersects(game.hud.deck))
			assert(not game.marker.intersects(game.hud.control_card) and not game.marker.intersects(game.minimap))
			var image: Image = get_viewport().get_texture().get_image()
			if image.save_png("user://weather%d.png" % shot) != OK:
				get_tree().quit(1)
				return
		print("Weather captures saved to ", OS.get_user_data_dir())
		await get_tree().create_timer(0.3).timeout
		get_tree().quit(0)
		return
	get_tree().quit(1)
	_perimeter()
	_weather()
	_journey()
	_maps()
	_climates()
	_joint_probe()
	_cache_trace()
	_campaigns()
	_technology()
	_start()
	assert(PactChange.set_ally(ops, WEST, true) and events.dispatch(true))
	assert(PactChange.set_ally(ops, WEST, false) and events.partner.is_empty())
	assert(ops.valid(ops.snapshot()))
	assert(GameState.start_game("Kinetix Corp", 173, 192, 2, 1))
	assert(not events.active and events.snapshot().is_empty() and not events.site.is_finite())
	assert(ops.expedition.sensor(game.rover) == 0.0 and GameState.foundry_speed == 1.0)
	assert(GameState.planets.drill_rate(true) == 1.0 and ops.expedition.armor(game.rover) == 0.9)
	assert(ops.expedition.mobility(game.rover) == 1.0)
	var malformed: String = JSON.stringify({"xp": 0, "worlds": 0, "discoveries": 64})
	assert(GameState.write_local(PlanetRun.PROFILE, malformed))
	var broken: PlanetRun = PlanetRun.new()
	broken.read_profile()
	assert(not broken.profile_ok and broken.discoveries == 0)
	broken.start(true)
	assert(broken.discover_tech() and not broken.saved and FileAccess.get_file_as_string(PlanetRun.PROFILE) == malformed)
	assert(DirAccess.remove_absolute(GameState.SAVE_PATH) == OK)
	assert(DirAccess.remove_absolute(PlanetRun.PROFILE) == OK)
	print("Six climates, 18 expeditions, six tech discoveries, allied travel, Full Auto, shared payouts and expedition saves passed")
	get_tree().quit(0)
