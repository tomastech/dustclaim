class_name FireTest
extends Node

const FRAME: float = 1.0 / 60.0
const PAD: Vector2i = Vector2i(22, 32)
const POST: Vector2 = Vector2(49, 42)

@onready var game: RelayField = $Main
@onready var ops: FieldOperations = game.ops

var turret: BuildingBase
var crane: UnitBase
var guard: UnitBase
var hauler: UnitBase


func _downed_lift(speed: int) -> bool:
	assert(GameState.start_game("Kinetix Corp", 173, 192, 2, 1, true, 0, [], [], true, 0))
	GameState.planets.open_conflict = true
	ops.opening.reset({}, false)
	ops.advisor.set_paused(true)
	ops.speed = speed
	OrbitUI.motion = speed == 1
	var pickup: Vector2 = Vector2(96, -114)
	var rider: UnitBase = game.rover if speed == 1 else ops.spawn("CrawlerHarvester", pickup)
	rider.pos = pickup
	rider.align()
	rider.hp = rider.maximum * 0.4
	var hp: float = rider.hp
	if rider != game.rover:
		rider.holding = true
		rider.cargo = 72.0
	crane = ops.spawn("SkyCraneDrone", pickup)
	ops.battle.airlift(crane, FRAME)
	assert(crane.passenger == rider)
	for step: int in 180:
		crane.advance(FRAME * speed)
		if crane.pos.distance_to(pickup) >= 16.0:
			break
	var crash: Vector2 = crane.pos
	assert(crane.contact_height() > 6.5)
	assert(is_equal_approx(crane.position.y - rider.position.y, 2.7))
	assert(game.navigation.is_point_solid(Vector2i(crash.round())))
	if rider != game.rover:
		# The nearest open pocket is isolated from the rest of the map.
		var pocket: Vector2i = Vector2i(game._nearest(crash))
		game.navigation.fill_solid_region(Rect2i(pocket - Vector2i.ONE, Vector2i(3, 3)), true)
		game.navigation.set_point_solid(pocket, false)
	ops.vision.refresh()
	ops.battle._hit(crane, crane.maximum * 2, NetworkSim.WEST, crash + Vector2(8, 0))
	assert(not rider.carrier and rider.state == "IDLE" and rider.hp == hp)
	assert(not game.navigation.is_point_solid(Vector2i(rider.pos)) and rider.pos.distance_to(crash) < 12)
	assert(not game.find_route(rider.pos, pickup, false).is_empty())
	assert(rider.position.is_equal_approx(game.ground(rider.pos) + game.ground_normal(rider.pos) * 0.08))
	assert(GameState.rover == rider.pos if rider == game.rover else (rider.holding and rider.cargo == 72.0))
	assert(ops.history.scars.is_empty())
	ops.battle._advance_shots(CombatUnitAI.AIR_FALL * minf(speed, 2.0))
	OrbitUI.motion = true
	return ops.history.scars == [Vector3(crash.x, 4.0, crash.y)]


func _delivery(speed: int) -> bool:
	assert(GameState.start_game("Kinetix Corp", 173, 192, 2, 1, true, 0, [], [], true, 0))
	ops.opening.reset({}, false)
	ops.advisor.set_paused(true)
	assert(ops.grid.place("SilicaRefinery", GridBuilder.HQ + Vector2i.LEFT * 4))
	ops.grid.tick(60.0)
	var rider: UnitBase = game.rover if speed == 1 else ops.units.back()
	var pickup: Vector2 = game._nearest(CombatUnitAI.HOME + Vector2(-44, 15))
	rider.pos = pickup
	rider.align()
	rider.hp = rider.maximum * 0.4
	if rider != game.rover:
		assert(rider.code == "CrawlerHarvester")
		rider.cargo = 100.0
	crane = ops.spawn("SkyCraneDrone", pickup)
	ops.battle.airlift(crane, FRAME)
	assert(crane.passenger == rider)
	var goal: Vector2 = crane.path[-1]
	ops.vision.refresh()
	ops.blueprint("GeothermalTap")
	ops.place(ops.grid.cell_at(goal))
	assert(game.navigation.is_point_solid(Vector2i(goal)))
	for step: int in 420:
		crane.advance(FRAME * speed)
		if crane.path.is_empty():
			break
	game._rebuild_grid()
	assert(rider.carrier == crane and rider.pos == goal)
	ops.battle.airlift(crane, FRAME)
	assert(not rider.carrier and rider.hp == rider.maximum * 0.75)
	assert(not game.navigation.is_point_solid(Vector2i(rider.pos)))
	assert(not game.find_route(rider.pos, pickup, false).is_empty())
	if rider == game.rover:
		return GameState.rover == rider.pos
	var before: int = GameState.raw_silica
	assert(rider.cargo == 100.0)
	for step: int in 120:
		rider.advance(FRAME * speed)
		HarvesterAI.tick(ops, rider, FRAME * speed)
	return rider.cargo == 0.0 and GameState.raw_silica == before + 100


func _volley(speed: int) -> bool:
	assert(GameState.start_game(CommandParser.FACTIONS[0], 173, 192, 2, 1, false))
	ops.opening.reset({}, false)
	ops.advisor.set_paused(true)
	assert(ops.grid.place("Foundation", PAD) and ops.grid.place("PulseTurret", PAD))
	ops.grid.tick(15.0)
	turret = ops.grid.at(PAD)
	assert(turret.powered)
	# Keep the crane just inside its convoy so the sentry acquires it naturally.
	crane = ops.spawn("SkyCraneDrone", turret.world_pos + Vector2(-11, 0), NetworkSim.EAST)
	var below: UnitBase = ops.spawn("CrawlerHarvester", crane.pos + Vector2(-0.2, 0), NetworkSim.EAST)
	var wing: UnitBase = ops.spawn("CrawlerHarvester", crane.pos + Vector2(-5, 1), NetworkSim.EAST)
	assert(crane.travel(crane.pos + Vector2(6, -5), "MOVE"))
	guard = ops.spawn("VanguardRover", POST)
	guard.face(Vector2.RIGHT, 1.0)
	ops.select_unit(guard)
	ops.hold()
	var heading: float = guard.heading
	hauler = ops.spawn("CrawlerHarvester", POST + Vector2.LEFT * 11.0, NetworkSim.WEST)
	# A simultaneous fight beyond sensor range still deals damage but must leave no beam.
	var unseen: UnitBase = ops.spawn("VanguardRover", Vector2(94, -4), NetworkSim.WEST)
	var hidden: UnitBase = ops.spawn("CrawlerHarvester", unseen.pos + Vector2.RIGHT * 8.0, NetworkSim.EAST)
	ops.vision.refresh()
	assert(not ops.vision.sees(unseen.pos) and not ops.vision.sees(hidden.pos))
	if speed == 4:
		game.hud._command(4)
		game.hud._command(4)
	assert(ops.speed == speed and ops.battle.shots.is_empty())
	game.focus = POST
	game.zoom = 16.0
	game._process(FRAME)
	assert(guard.holding and guard.pos == POST and guard.heading == heading)
	var guns: UnitRenderer.Batch = ops.renderer.batches[guard.rig.gun_mesh]
	assert(guns.multimesh.visible_instance_count == 1)
	assert(guns.poses[0].is_equal_approx(guard.rig._turret_head.global_transform))
	assert(hidden.hp < hidden.maximum and not hidden.rig.visible)
	assert(crane.speed > 0 and below.hp == below.maximum and wing.hp == wing.maximum)
	assert(ops.battle.shots.size() == 2)
	var gun: Dictionary = GameState.units_buildings.buildings.PulseTurret
	assert(_hit(turret.world_pos, crane, gun))
	assert(_hit(guard.pos, hauler, guard.config))
	# A 4x frame includes a second, shorter simulation step after both shots.
	var elapsed: float = maxf(0.0, FRAME * speed - 0.05)
	assert(is_equal_approx(ops.battle.sentries[turret], gun.cooldown_seconds - elapsed))
	assert(is_equal_approx(guard.cooldown, guard.config.cooldown_seconds - elapsed))
	return true


func _hit(source: Vector2, target: UnitBase, spec: Dictionary) -> bool:
	assert(is_equal_approx(target.hp, target.maximum - spec.damage * ops.expedition.armor(target)))
	assert(ops.spotted(target))
	for shot: Dictionary in ops.battle.shots:
		if shot.a != source:
			continue
		assert(shot.target == target and shot.b == target.pos and shot.life > 0)
		var contact: Vector3 = shot.contact
		var muzzle: Vector3 = shot.muzzle
		var model: RelayModels = turret.model if target.air else guard.rig
		assert(muzzle.is_equal_approx(model.muzzle()))
		assert(muzzle.direction_to(contact).dot(-model._turret_head.global_basis.z) > 0.9999)
		var expected: Vector3 = target.position + Vector3.UP * 0.8 if target.air else game.ground(target.pos) + Vector3.UP * 1.3
		assert(contact.is_equal_approx(expected))
		for event: Dictionary in ops.battle.reactions:
			if event.get("victim") == target:
				assert(event.origin.is_equal_approx(expected))
		assert(game.camera.unproject_position(contact).distance_to(ops.bot_pixel(target)) < 0.1)
		var offset: Vector2 = Vector2(muzzle.x, muzzle.z) - source
		assert(offset.dot(source.direction_to(target.pos)) > 1.5)
		assert(muzzle.y > game.ground(source).y + 1.0)
		return true
	return false


func _tracer(image: Image, target: UnitBase) -> bool:
	# Check the rendered HUD too. Sampling away from both flares tolerates the moving spark.
	var scale: Vector2 = Vector2(image.get_size()) / game.hud.size
	for shot: Dictionary in ops.battle.shots:
		if shot.target != target:
			continue
		var start: Vector2 = game.camera.unproject_position(shot.muzzle) * scale
		var end: Vector2 = ops.bot_pixel(target) * scale
		var hits: int = 0
		for i: int in range(1, 10):
			var pixel: Vector2i = Vector2i(start.lerp(end, i * 0.1))
			if not Rect2i(Vector2i.ZERO, image.get_size()).has_point(pixel):
				return false
			var sampled: Color = image.get_pixelv(pixel)
			var distance: Color = sampled - shot.color
			if Vector3(distance.r, distance.g, distance.b).length() < 0.12:
				hits += 1
		return hits >= 6
	return false


func _photo(label: String, target: UnitBase, focus: Vector2, yaw: float) -> bool:
	game.focus = focus
	game.yaw = yaw
	game.zoom = 18.0 if target.air else 16.0
	game._process(0.0)
	for i: int in 3:
		await RenderingServer.frame_post_draw
	var frame: Image = get_viewport().get_texture().get_image()
	if frame.save_png("user://" + label + ".png") != OK or not _tracer(frame, target):
		push_error("Missing or misaligned tracer in " + label)
		return false
	return true


func _guns(speed: int, motion: bool, capture: bool) -> bool:
	OrbitUI.motion = motion
	assert(GameState.start_game(CommandParser.FACTIONS[0], 173, 192, 2, 1, false))
	ops.opening.reset({}, false)
	ops.advisor.set_paused(true)
	var codes: Array[String] = ["KestrelScout", "VanguardRover", "BastionTank"]
	var reports: Array[String] = ["snap", "cannon", "siege"]
	var durations: Array[float] = [0.13, 0.26, 0.39]
	var line: Array[UnitBase] = []
	var rivals: Array[UnitBase] = []
	for i: int in codes.size():
		var post: Vector2 = Vector2(45.5, 34.5 + 6.0 * i)
		var gun: UnitBase = ops.spawn(codes[i], post)
		gun.face(Vector2.LEFT if i == 1 else Vector2.RIGHT, 1.0)
		line.append(gun)
		# Offset the return salvo so both sides' tracers are visible separately.
		var rival: UnitBase = ops.spawn("BastionTank", post + Vector2.LEFT * 9.0, NetworkSim.EAST)
		rival.face(Vector2.RIGHT, 1.0)
		rival.cooldown = 0.9
		rivals.append(rival)
	ops.select_group(line)
	ops.hold()
	ops.vision.refresh()
	if speed == 4:
		game.hud._command(4)
		game.hud._command(4)
	assert(ops.speed == speed)
	game.focus = Vector2(37.8, 41.5)
	game.yaw = 0.18
	game.zoom = 22.0
	for tick: int in 2:
		game._process(FRAME)
	assert(ops.battle.shots.size() == line.size())
	var elapsed: float = FRAME * speed * 2.0 - minf(FRAME * speed, 0.05)
	for shot: Dictionary in ops.battle.shots:
		var i: int = line.find(shot.source)
		assert(i >= 0 and shot.target == rivals[i])
		var gun: UnitBase = line[i]
		var rig: RelayModels = gun.rig
		var head: Node3D = rig._turret_head
		assert(gun.holding and gun.pos == Vector2(45.5, 34.5 + 6.0 * i))
		assert(is_equal_approx(gun.heading, PI * 0.5 if i == 1 else -PI * 0.5))
		assert(is_equal_approx(gun.cooldown, gun.config.cooldown_seconds - elapsed))
		assert(is_equal_approx(rivals[i].hp, rivals[i].maximum - gun.config.damage * ops.expedition.armor(rivals[i])))
		assert(shot.color == Commanders.color("") and shot.report == reports[i])
		assert(is_equal_approx(shot.duration, durations[i]) and shot.life > 0)
		assert(shot.muzzle.is_equal_approx(rig.muzzle()))
		assert(shot.muzzle.direction_to(shot.contact).dot(-head.global_basis.z) > 0.9999)
		assert((-head.global_basis.z).dot(Vector3.LEFT) > 0.95)
		assert((head.position.distance_to(rig._bearing) > 0.01) == motion)
	if capture and motion:
		for frame: int in 3:
			await RenderingServer.frame_post_draw
		if get_viewport().get_texture().get_image().save_png("user://Guns-%dx.png" % speed) != OK:
			return false
	for tick: int in range(2 * speed, 60, speed):
		game._process(FRAME)
	assert(ops.battle.shots.size() == rivals.size())
	for shot: Dictionary in ops.battle.shots:
		assert(shot.source in rivals and shot.target in line and shot.color == Commanders.color(NetworkSim.EAST))
	for gun: UnitBase in line:
		assert(gun.rig._turret_head.position.is_equal_approx(gun.rig._bearing))
	return true


func _brackets(frame: Image, plane: UnitBase) -> bool:
	var scale: Vector2 = Vector2(frame.get_size()) / game.hud.size
	var center: Vector2 = ops.bot_pixel(plane)
	var half: Vector2 = game.hud._air_half(plane)
	var tint: Color = game.hud._unit_color(plane)
	for side: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		var tip: Vector2 = center + half * side
		var hits: int = 0
		for i: int in range(2, 9):
			var pixel: Vector2i = Vector2i((tip - Vector2(side.x * i, 0)) * scale)
			var diff: Color = frame.get_pixelv(pixel) - tint
			if Vector3(diff.r, diff.g, diff.b).length() < 0.14:
				hits += 1
		if hits < 2:
			return false
	return true


func _air_marks(capture: bool) -> bool:
	var point: Vector2 = Vector2(41, 42)
	for hostile: bool in [false, true]:
		assert(GameState.start_game(CommandParser.FACTIONS[0], 173, 192, 2, 1, false))
		ops.opening.reset({}, false)
		ops.advisor.set_paused(true)
		game.hud.folded = true
		game.follow = false
		game.focus = point
		var rover: UnitBase = ops.spawn("VanguardRover", point)
		var plane: UnitBase = ops.spawn("SkyCraneDrone", point + Vector2.LEFT * 7, NetworkSim.EAST if hostile else "")
		plane.face(Vector2.RIGHT, 1.0)
		assert(plane.travel(point + Vector2.RIGHT * 8, "MOVE"))
		for i: int in 220:
			plane.advance(FRAME)
			if plane.pos.x >= point.x:
				break
		assert(plane.pos.distance_to(point) < 0.3)
		ops.vision.refresh()
		ops._contacts()
		ops.select_unit(rover if hostile else plane)
		if hostile:
			assert(ops.battle.focus_fire(rover, plane))
		for bearing: int in 2:
			if bearing == 1:
				# Exercise the crowded multi-selection pass after the solo pass.
				for i: int in 6:
					var flank: UnitBase = ops.spawn("VanguardRover", point + Vector2(i % 3 - 1, -1 if i < 3 else 1) * 8)
					if i == 0 and not hostile:
						ops.select_group([plane, flank])
				ops._contacts()
			game.yaw = 0.11 + PI * 0.5 * bearing
			for zoom: float in [34.0, 86.0]:
				game.zoom = zoom
				game._process(0.0)
				assert(ops.under_cursor(ops.bot_pixel(plane), hostile) == plane)
				assert(ops.under_cursor(game.screen(plane.pos), false) == rover)
				if capture:
					for i: int in 3:
						await RenderingServer.frame_post_draw
					var file: String = "user://Air-%s-%d-%d.png" % ["focus" if hostile else "selected", int(zoom), bearing]
					var frame: Image = get_viewport().get_texture().get_image()
					if frame.save_png(file) != OK or not _brackets(frame, plane):
						push_error("Missing or misaligned aircraft selection in " + file)
						return false
	return true


func _lanes(speed: int) -> void:
	assert(GameState.start_game("Kinetix Corp", 173, 192, 2, 1, false))
	ops.opening.reset({}, false)
	ops.advisor.set_paused(true)
	ops.speed = speed
	ops.select_group([])
	game.follow = false
	game.focus = Vector2(41, 42)
	game.zoom = 18
	game.yaw = 0.0
	game.hud.folded = true
	game.notice_seconds = 0
	game._camera(0.0)


func _armor(speed: int) -> bool:
	_lanes(speed)
	var crew: UnitBase = ops.spawn("VanguardRover", game.focus + Vector2.LEFT * 5)
	var enemy: UnitBase = ops.spawn("VanguardRover", game.focus + Vector2.RIGHT * 5, NetworkSim.EAST)
	ops.vision.refresh()
	ops._contacts()
	var mix: CassetteSynth = AudioSynth
	var voice: AudioStreamPlayer2D = mix._voices.armor
	var center: float = game.hud.size.x * 0.5
	mix.muted = false
	mix._armor_quiet_until = 0
	for gun: UnitBase in [crew, enemy]:
		var target: UnitBase = enemy if gun == crew else crew
		mix._next_play.clear()
		gun.cooldown = 0
		target.cooldown = 10
		var hp: float = target.hp
		game._process(FRAME)
		assert(target.hp < hp and mix._next_play.has_all(["armor", "cannon"]))
		var origin: float = mix._voices.cannon.position.x - center
		var contact: float = voice.position.x - center
		assert(origin * contact < 0 and (contact > 0) == (target == enemy))
		assert(absf(contact + origin) < 0.01 and voice.volume_db < mix._voices.cannon.volume_db)
		mix._next_play.erase("armor")
		game._process(FRAME)
		assert(not mix._next_play.has("armor"))
	crew.cooldown = 10
	enemy.cooldown = 10
	# A winning contact is selected before the real-time limiter. Reverse the order of the hits.
	for first: bool in [true, false]:
		mix._next_play.clear()
		for friendly: bool in [first, not first]:
			ops.battle._hit(crew if friendly else enemy, 28.0, NetworkSim.EAST if friendly else "")
		game._process(FRAME)
		assert(mix._next_play.has("armor") and voice.position.x < center)
		var deadline: int = mix._next_play.armor
		mix.armor_at(enemy.pos, 1.0)
		assert(mix._next_play.armor == deadline and voice.position.x < center)
	mix._next_play.clear()
	ops.battle._hit(enemy, 72.0, "")
	ops.battle._hit(crew, 16.0, NetworkSim.EAST)
	game._process(FRAME)
	assert(mix._next_play.has("armor") and voice.position.x > center)
	var full: float = voice.volume_db
	mix._next_play.clear()
	mix._levels.effects = 50
	ops.battle._hit(enemy, 72.0, "")
	game._process(FRAME)
	assert(absf(voice.volume_db - full - linear_to_db(0.5)) < 0.01)
	mix._levels.effects = 100
	mix._next_play.clear()
	for alert: String in ["sentry", "touchdown", "impact"]:
		mix.play_at(alert, crew.pos)
		ops.battle._hit(crew, 16.0, NetworkSim.EAST)
		game._process(FRAME)
		assert(mix._next_play.has(alert) and not mix._next_play.has("armor"))
	mix._armor_quiet_until = 0
	mix.muted = true
	ops.battle._hit(enemy, 16.0, "")
	game._process(FRAME)
	mix.muted = false
	mix._levels.effects = 0
	ops.battle._hit(enemy, 16.0, "")
	game._process(FRAME)
	mix._levels.effects = 100
	var hidden: UnitBase = ops.spawn("VanguardRover", Vector2(116, 95), NetworkSim.EAST)
	ops.battle._hit(hidden, 16.0, "")
	game._process(FRAME)
	assert(not ops.spotted(hidden) and not mix._next_play.has("armor"))
	ops.battle._hit(crew, 1.0, NetworkSim.EAST)
	ops.battle._hit(crew, 10000.0, NetworkSim.EAST)
	game._process(FRAME)
	assert(mix._next_play.has("impact") and not mix._next_play.has("armor"))
	mix.muted = true
	return true


func _record_mix() -> bool:
	AudioSynth.muted = false
	for speed: int in [1, 4]:
		_lanes(speed)
		var contacts: int = 0
		var shots: int = 0
		var crews: Array[String] = ["VanguardRover"]
		if speed == 4:
			crews.assign(["KestrelScout", "VanguardRover", "BastionTank", "VanguardRover"])
			game.zoom = 29
		for i: int in crews.size():
			var center: Vector2 = game.focus + Vector2.DOWN * ((i - (crews.size() - 1) * 0.5) * 5.2)
			for side: int in [-1, 1]:
				var unit: UnitBase = ops.spawn(crews[i], center + Vector2.RIGHT * side * 5.0, "" if side < 0 else NetworkSim.EAST)
				unit.face(Vector2.LEFT * side, 1.0)
				unit.holding = true
				unit.cooldown = (0.50 if side < 0 else 1.25) + i * 0.23
		ops.vision.refresh()
		ops._contacts()
		for frame: int in (180 if speed == 1 else 390):
			var before: int = AudioSynth._next_play.get("armor", 0)
			game._process(FRAME)
			for shot: Dictionary in ops.battle.shots:
				if not shot.has("heard"):
					shot.heard = true
					shots += 1
			if AudioSynth._next_play.get("armor", 0) != before:
				contacts += 1
				if speed == 1:
					print("Pan ", frame, "  gun ", AudioSynth._voices.cannon.position.x, "  armor ", AudioSynth._voices.armor.position.x)
			await RenderingServer.frame_post_draw
		print("Mix ", speed, "x  shots ", shots, "  armor ", contacts, "  scars ", ops.history.scars.size())
		if contacts == 0 or (speed == 4 and contacts * 2 >= shots):
			return false
	return true


func _ready() -> void:
	if "--mix" in OS.get_cmdline_user_args():
		game.set_process(false)
		game.set_process_input(false)
		game.set_process_unhandled_input(false)
		var ok: bool = await _record_mix()
		AudioSynth.muted = true
		for stem: AudioStreamPlayer in AudioSynth._score:
			stem.stop()
		get_tree().quit(0 if ok else 1)
		return
	AudioSynth.muted = true
	for stem: AudioStreamPlayer in AudioSynth._score:
		stem.stop()
	var capture: bool = "--capture" in OS.get_cmdline_user_args()
	if capture and DisplayServer.get_name() == "headless":
		push_error("Use a graphical display for --capture.")
		get_tree().quit(1)
		return
	# Drive the normal frame loop by hand so the renderer can sample a single volley.
	game.set_process(false)
	for speed: int in [1, 4]:
		if not _downed_lift(speed) or not _delivery(speed) or not _armor(speed) or not _volley(speed):
			get_tree().quit(1)
			return
		if capture:
			ops.select_building(turret)
			if not await _photo("SkyCrane-%dx" % speed, crane, crane.pos + Vector2(3, -4), -0.15):
				get_tree().quit(1)
				return
			ops.select_unit(guard)
			if not await _photo("RearGuard-%dx" % speed, hauler, guard.pos + Vector2(-8.5, -2.0), 0.30):
				get_tree().quit(1)
				return
		for i: int in range(0, 40, speed):
			game._process(FRAME)
		if not ops.battle.shots.is_empty() or guard.cooldown <= 0 or ops.battle.sentries[turret] <= 0:
			push_error("The volley should have faded while both weapons are still reloading.")
			get_tree().quit(1)
			return
		for motion: bool in [true, false]:
			if not await _guns(speed, motion, capture):
				get_tree().quit(1)
				return
		OrbitUI.motion = true
	if not await _air_marks(capture):
		get_tree().quit(1)
		return
	if capture:
		print("Fire captures saved to ", OS.get_user_data_dir())
	print("SkyCrane, rear guard, armor mix, fog and three weapon profiles passed at 1x and 4x")
	get_tree().quit(0)
