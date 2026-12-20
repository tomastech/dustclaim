class_name KharosTravelTest
extends "res://tests/BasinTest.gd"

const MODELS := ["KestrelScout", "BastionTank", "CrawlerHarvester", "CrawlerHarvester"]
const PATCH := [Vector3(1.22, -1.19, 1.19), Vector3(1.57, -1.40, 1.96), Vector3(1.23, -0.91, 1.23), Vector3(1.23, -0.91, 1.23)]
var convoy: Array[UnitBase] = []
var road: Vector2
var capture: bool
var timing: int
var shot: String
var lead: UnitBase
var crane: UnitBase
var history := PackedFloat32Array()
var frames := 0
var contact_low := INF
var contact_high := -INF
var contact_sum := 0.0
var contact_n := 0
var lift_jump := 0.0
var last_rig_y: float


func _ready() -> void:
	if FileAccess.file_exists(GameState.SAVE_PATH):
		push_error("Use an isolated test profile.")
		get_tree().quit(1)
		return
	game.set_process(false)
	game.parser.set_process(false)
	AudioSynth.muted = true
	for channel: AudioStreamPlayer in AudioSynth._score:
		channel.stop()
	shot = "reverse" if "--reverse" in args else ("high" if "--high" in args else "side")
	capture = "--capture" in args
	timing = 4 if "--fast" in args else 1
	OrbitUI.motion = not "--off" in args
	_land(173, true)
	game.hud.hide()
	_survey()
	_plant()
	_set_up()
	await _run_course()
	if OrbitUI.motion:
		assert(contact_sum / contact_n < 0.05 and contact_low > -0.07)
		assert(lift_jump < 0.65 * timing)
	_check_aim()
	print("CONTACT low ", contact_low, " high ", contact_high, " mean_abs ", contact_sum / contact_n, " lift_jump ", lift_jump)
	if capture:
		await get_tree().process_frame
	print("TRANSPORT ", shot, " ", timing, " ", OrbitUI.motion, " ", history.size(), " ", hash(history), " frames ", frames)
	print("Kharos travel, hard stop, turn and lift passed")
	get_tree().quit()


func _set_up() -> void:
	for ix: int in range(80, 146, 2):
		for iz: int in range(-78, 4, 2):
			var point := Vector2(ix, iz)
			if not game.terrain.clear_ground(point, 14.0) or point.distance_to(home) < 27.0:
				continue
			if KharosTerrain.VEINS.any(func(v: Vector3) -> bool: return point.distance_to(Vector2(v.x, v.z)) < 8.0):
				continue
			road = point
			break
		if road != Vector2.ZERO:
			break
	assert(road != Vector2.ZERO)
	print("ROAD ", road)
	for i: int in MODELS.size():
		var p := road + Vector2(-6, (i - 1.5) * 6.0)
		var unit := ops.spawn(MODELS[i], p)
		convoy.append(unit)
		unit.cargo = 100.0 if i == 3 else 0.0
		unit.holding = true
		unit.heading = -PI / 2
		unit.align()
		assert(unit.travel(p + Vector2(12, 0), "MOVE"))
	ops.vision.refresh()
	ops._contacts()
	for i: int in 2:
		ops.history.impact(road + Vector2(0, -6.0 + i * 12.0), 1.0, true)
	ops.history.tick(ops, 0.05)


func _place_camera(point: Vector2, flight: bool) -> void:
	game.focus = point
	game.zoom = 34.0 if not flight else 42.0
	game.yaw = PI if shot == "reverse" else 0.0
	if flight:
		game.yaw -= (ops.grid.center(pad) + Vector2(0, 6) - crane.lift_origin).angle()
	game._camera(0)
	var pitch: float = deg_to_rad(77 if shot == "high" else (42 if shot == "reverse" else 34))
	game.camera.rotation.x = -pitch
	game.camera.position = game.ground(point) + Vector3.UP * 1.2 + game.camera.basis.z * 68


func _draw_frame(n: int) -> void:
	ops.renderer.sync(ops.units, game.camera, Vector2(1200, 750), timing / 30.0)
	if lead:
		var y := lead.rig.global_position.y
		lift_jump = maxf(lift_jump, absf(y - last_rig_y))
		last_rig_y = y
	else:
		for i: int in convoy.size():
			var bot := convoy[i]
			var footprint: Vector3 = PATCH[i]
			for x: float in [-footprint.x, footprint.x]:
				for z: float in [footprint.y, footprint.z]:
					var p := bot.rig.to_global(Vector3(x, 0, z))
					var gap: float = p.y - game.terrain.height_at(p.x, p.z)
					contact_low = minf(contact_low, gap)
					contact_high = maxf(contact_high, gap)
					contact_sum += absf(gap)
					contact_n += 1
	if capture:
		await RenderingServer.frame_post_draw
		var pic := get_viewport().get_texture().get_image()
		assert(pic.save_jpg("user://Run-%04d.jpg" % n, 0.94) == OK)
	frames += 1


func _check_aim() -> void:
	_place_camera(road, false)
	var gun := convoy[1]
	var mark := convoy[3]
	var origin := gun.pos
	assert(gun.travel(origin + Vector2.UP * 5, "MOVE"))
	for i: int in 12:
		gun.advance(0.05)
	ops.vision.refresh()
	ops.battle._strike(gun.rig, gun.pos, mark.pos, Color.WHITE, mark)
	assert(not ops.battle.shots.is_empty())
	var ray: Dictionary = ops.battle.shots.back()
	for i: int in 3:
		gun.advance(0.04)
		ops.battle._advance_shots(0.04)
		ops.renderer.sync(ops.units, game.camera, Vector2(1200, 750), 0.04)
		var tip := gun.rig.muzzle()
		assert(tip.is_equal_approx(ray.muzzle))
		assert(tip.direction_to(ray.contact).dot(-gun.rig._turret_head.global_basis.z.normalized()) > 0.999)
	gun.pos = origin
	gun.align()
	assert(gun.trail.is_empty() and gun.wheel_phase == Vector2.ZERO)
	ops.renderer.sync(ops.units, game.camera, Vector2(1200, 750), 0.05)
	assert(gun.trail.is_empty())
	ops.squad.formation = 0
	ops.select_group([gun, convoy[0]])
	ops.squad.move(game, road + Vector2.LEFT * 7.0)
	assert(gun.trail.is_empty() and convoy[0].trail.is_empty())


func _run_course() -> void:
	_place_camera(road, false)
	for i: int in range(0, 192, timing):
		for j: int in timing:
			for unit: UnitBase in convoy:
				if i + j == 34:
					unit.stop()
				if i + j == 60:
					assert(unit.travel(unit.pos + Vector2(6.0, 2.0), "MOVE"))
				unit.advance(1.0 / 30)
				history.append_array(PackedFloat32Array([unit.pos.x, unit.pos.y, unit.heading, unit.speed]))
		await _draw_frame(frames)
		if i == 32 and OrbitUI.motion:
			assert(convoy[3]._spring.x > convoy[2]._spring.x)
			assert(convoy[3]._spring.z > convoy[2]._spring.z)
		if i == 40 and OrbitUI.motion:
			assert(convoy[0]._spring.x < 0 and convoy[1]._spring.x < 0)
		if not OrbitUI.motion:
			assert(convoy[1].rig.transform == Transform3D.IDENTITY and convoy[1].trail.is_empty())
		if i == 0:
			var rest := convoy[2].rig.global_transform
			ops.renderer.sync(ops.units, game.camera, Vector2(1200, 750), 0.0)
			assert(rest.is_equal_approx(convoy[2].rig.global_transform))
	for unit: UnitBase in convoy:
		assert(unit.path.is_empty() and unit.speed == 0)
		unit.cargo = 0.0
	var ridge: Vector2 = home + Vector2(RIDGE[0].x, RIDGE[0].z)
	var drop: Vector2 = ops.grid.center(pad) + Vector2(0, 6)
	var origin: Vector2 = game._nearest(ridge + (ridge - drop) * 0.7)
	lead = ops.spawn("VanguardRover", origin)
	last_rig_y = lead.rig.global_position.y
	crane = ops.spawn("SkyCraneDrone", origin)
	lead.hp = 150
	ops.battle.airlift(crane, 0.0)
	assert(crane.passenger == lead)
	_place_camera(origin.lerp(drop, 0.5), true)
	for i: int in range(0, 228, timing):
		for j: int in timing:
			if crane.passenger:
				crane.advance(1.0 / 30)
				if crane.path.is_empty():
					ops.battle.airlift(crane, 0.0)
			history.append_array(PackedFloat32Array([lead.pos.x, lead.pos.y, lead.heading, lead.hp, crane.position.y]))
		ops.vision.refresh()
		ops._contacts()
		await _draw_frame(frames)
		assert(lead.trail.is_empty())
		if crane.passenger:
			assert(is_equal_approx(crane.position.y - lead.position.y, 2.7))
			assert(lead.wheel_phase == Vector2.ZERO)
			for peak: Vector4 in game.terrain._summits.get(KharosTerrain._sector(crane.pos), []):
				if crane.pos.distance_to(Vector2(peak.x, peak.y)) <= peak.z:
					assert(lead.rig.global_position.y >= peak.w + 0.59)
			assert(ops.bot_pixel(crane).distance_to(game.screen(crane.pos, crane.contact_height())) < 0.001)
			assert(ops.under_cursor(ops.bot_pixel(crane), false) == crane)
	assert(not lead.carrier and lead.hp > 150 and not game.navigation.is_point_solid(Vector2i(lead.pos)))
