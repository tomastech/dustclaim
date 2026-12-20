class_name RenderTest
extends Node

@onready var game: RelayField = $Main
@onready var ops: FieldOperations = game.ops


func _sync() -> void:
	ops.vision.refresh()
	ops._contacts()
	game._camera(0.0)
	ops.renderer.sync(ops.units, game.camera, game.hud.size, 0.05)


func _check_fog() -> void:
	for z: int in FieldVision.SIZE:
		for x: int in FieldVision.SIZE:
			var p: Vector2 = Vector2(x, z) * 2.0 - Vector2(191, 191)
			var alpha: int = ops.vision._pixels[(z * FieldVision.SIZE + x) * 4 + 3]
			assert((alpha == 0) == ops.vision.sees(p))
			assert((alpha != 255) == ops.vision.explored(p))


func _wakes(enemy: UnitBase) -> bool:
	var batch: UnitRenderer.Batch = ops.renderer.dust
	var mesh: MultiMesh = batch.multimesh
	assert(mesh.visible_instance_count == 2 and mesh.use_custom_data)
	assert(batch.multimesh.mesh != ops.renderer.bedding.multimesh.mesh)
	var first: Transform3D = batch.poses[0]
	var clock: float = enemy.trail_age
	ops.renderer.sync(ops.units, game.camera, game.hud.size, 0.0)
	assert(mesh.visible_instance_count == 2 and batch.poses[0] == first and enemy.trail_age == clock)
	var start: Vector2 = enemy.pos
	enemy.pos += Vector2.LEFT * 1.4
	enemy.align()
	ops.renderer.sync(ops.units, game.camera, game.hud.size, 4.0 / 20)
	assert(enemy.trail.size() == 3 and mesh.visible_instance_count == 6)
	var poses: Array[Transform3D] = batch.poses.duplicate()
	var before: Transform3D = game.camera.global_transform
	game.camera.global_position += Vector3.RIGHT * 220
	ops.renderer.sync(ops.units, game.camera, game.hud.size, 0.0)
	assert(mesh.visible_instance_count == 0 and enemy.trail.size() == 3)
	game.camera.global_transform = before
	ops.renderer.sync(ops.units, game.camera, game.hud.size, 0.0)
	assert(mesh.visible_instance_count == 6 and batch.poses == poses)
	var middle: float = enemy.trail[1].origin.x
	assert(middle > enemy.trail[0].origin.x and middle < enemy.trail[2].origin.x)
	game.zoom = 86
	game._camera(0.0)
	ops.renderer.sync(ops.units, game.camera, game.hud.size, 0.0)
	assert(mesh.visible_instance_count == 4 and enemy.trail.size() == 3)
	game.zoom = 44
	enemy.pos = Vector2(164, 184)
	enemy.align()
	assert(enemy.rig.visible and not ops.vision.sees(enemy.pos))
	ops.renderer.sync(ops.units, game.camera, game.hud.size, 0.05)
	assert(mesh.visible_instance_count == 0 and enemy.trail.is_empty())
	enemy.pos = start
	enemy.align()
	OrbitUI.motion = false
	_sync()
	assert(mesh.visible_instance_count == 0 and enemy.trail.is_empty())
	OrbitUI.motion = true
	var drone: UnitBase = ops.spawn("SkyCraneDrone", start)
	drone.trailing = true
	drone.speed = 6.0
	enemy.carrier = drone
	_sync()
	assert(mesh.visible_instance_count == 0)
	enemy.carrier = null
	enemy.speed = 0.0
	_sync()
	assert(mesh.visible_instance_count == 0)
	ops.destroy(drone, "")
	enemy.speed = 7.0
	return true


func _camera_work() -> void:
	var dish: RelayModels = game.sites[1]
	game.follow = false
	game.zoom = 24
	OrbitUI.motion = true
	for watching: bool in [true, false, true]:
		game.focus = RelayField.LOCATIONS[1] if watching else Vector2(140, 140)
		game._camera(0.0)
		for frame: int in 4:
			await RenderingServer.frame_post_draw
		var phase: float = dish._phase
		await RenderingServer.frame_post_draw
		assert(dish.is_processing() == watching and (dish._phase != phase) == watching)
	game.terminal_view()
	game._field_visibility()
	assert(get_viewport().disable_3d and not game.terrain.is_processing())
	var stopped: float = dish._phase
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	assert(dish._phase == stopped)
	game.field_view()
	game._field_visibility()
	assert(not get_viewport().disable_3d and game.terrain.is_processing())


func _capture_wakes() -> bool:
	game.set_process(false)
	game.set_process_input(false)
	game.set_process_unhandled_input(false)
	for stem: AudioStreamPlayer in AudioSynth._score:
		stem.stop()
	await _camera_work()
	var center: Vector2 = Vector2(41, 42)
	for biome: int in KharosTerrain.LANDSCAPES.size():
		assert(GameState.start_game("Kinetix Corp", 173, 192, 2, 1, true, 0, [], [], true, Frontier.FIRST + biome))
		OrbitUI.motion = true
		game.hud.hide()
		game.follow = false
		game.focus = center
		game.zoom = 21
		game.yaw = 0.36
		game._camera(0.0)
		var bot: UnitBase = ops.spawn("VanguardRover", center - Vector2(8, 0))
		bot.face(Vector2.RIGHT, 1.0)
		bot.path.append(center + Vector2(20, 0))
		ops.vision.refresh()
		for i: int in 74:
			bot.advance(1.0 / 60)
			ops.renderer.sync(ops.units, game.camera, game.hud.size, 1.0 / 60)
		var dust: UnitRenderer.Batch = ops.renderer.dust
		assert(dust.multimesh.visible_instance_count == UnitRenderer.LENGTH * 2)
		assert(dust.custom[0].a > dust.custom[4].a and dust.poses[0].basis.x.length() < dust.poses[4].basis.x.length())
		assert((dust.material_override as ShaderMaterial).get_shader_parameter("grain_map") == KharosTerrain._grain)
		game.focus = bot.pos - Vector2(1.5, 0)
		game._camera(0.0)
		for motion: bool in [true, false]:
			OrbitUI.motion = motion
			ops.renderer.sync(ops.units, game.camera, game.hud.size, 0.0)
			assert((dust.multimesh.visible_instance_count > 0) == motion)
			for i: int in 3:
				await RenderingServer.frame_post_draw
			var path: String = "user://Wake%d%s.png" % [biome, "On" if motion else "Off"]
			assert(get_viewport().get_texture().get_image().save_png(path) == OK)
	return true


func _overview(scout: UnitBase) -> bool:
	var key: InputEventKey = InputEventKey.new()
	key.keycode = KEY_MINUS
	key.pressed = true
	var wheel: InputEventMouseButton = InputEventMouseButton.new()
	wheel.button_index = MOUSE_BUTTON_WHEEL_DOWN
	wheel.pressed = true
	game.focus = Vector2.ZERO
	game.zoom = 54.0
	scout.pos = Vector2(0, -92)
	scout.align()
	_sync()
	var team: MultiMesh = ops.renderer.batches[scout.rig.hull].multimesh
	var count: int = team.visible_instance_count
	game._unhandled_input(key)
	assert(game.zoom > 54.0)
	for step: int in 20:
		game._unhandled_input(wheel)
	_sync()
	assert(game.zoom == 144.0 and team.visible_instance_count > count)
	for point: Vector2 in [Vector2(0, -104), Vector2(0, 104)]:
		assert(game.camera.is_position_in_frustum(game.ground(point)))
		assert(game.project(game.screen(point)).distance_to(point) < 0.1)
	wheel.button_index = MOUSE_BUTTON_WHEEL_UP
	game._unhandled_input(wheel)
	assert(game.zoom < 144.0)
	key.keycode = KEY_EQUAL
	for step: int in 24:
		game._unhandled_input(key)
	_sync()
	assert(game.zoom == 16.0 and is_equal_approx(game.camera.far, 146.0))
	return true


func _ready() -> void:
	AudioSynth.muted = true
	if "--capture" in OS.get_cmdline_user_args():
		if DisplayServer.get_name() == "headless" or not await _capture_wakes():
			get_tree().quit(1)
			return
		print("Six biome wheel wakes and Motion Off passed")
		get_tree().quit(0)
		return
	get_tree().quit(1)
	if ResourceLoader.exists(RelayModels.LIBRARY):
		assert(RelayModels._frames.size() >= 89 and RelayModels._hulls.size() == 50)
		for team_id: int in 10:
			for code: String in ["GeothermalTap", "SilicaRefinery", "RadarArray", "BotFoundry", "PulseTurret"]:
				var key: String = code + str(team_id)
				assert(RelayModels._frames.has(key) and RelayModels._kits[key].size() == RelayModels.SEATS.size())
	var enemy: UnitBase = ops.spawn("VanguardRover", Vector2(181, 184), NetworkSim.EAST)
	var scout: UnitBase = ops.spawn("VanguardRover", Vector2(190, 190))
	assert(scout.rig.hull and scout.rig.hull == game.rover.rig.hull)
	assert(scout.rig.hull != enemy.rig.hull)
	assert(scout.rig.gun_mesh and scout.rig.gun_mesh == game.rover.rig.gun_mesh)
	assert(scout.rig.gun_mesh != enemy.rig.gun_mesh)
	assert(scout.rig._turret_head != game.rover.rig._turret_head)
	var tank: UnitBase = ops.spawn("BastionTank", CombatUnitAI.HOME)
	for rigged: UnitBase in [scout, tank]:
		var vertices: int = rigged.rig.hull.get_faces().size() + rigged.rig.gun_mesh.get_faces().size()
		assert(vertices > 0 and vertices <= rigged.config.triangle_budget * 3)
	ops.destroy(tank, "Tank removed")
	game.focus = Vector2(179, 179)
	game.yaw = 0.0
	game.zoom = 44
	enemy.trailing = true
	enemy.speed = 7.0
	_sync()
	var team: MultiMesh = ops.renderer.batches[scout.rig.hull].multimesh
	var hostile: MultiMesh = ops.renderer.batches[enemy.rig.hull].multimesh
	var guns: MultiMesh = ops.renderer.batches[scout.rig.gun_mesh].multimesh
	var hostile_guns: MultiMesh = ops.renderer.batches[enemy.rig.gun_mesh].multimesh
	assert(team.visible_instance_count == 1 and hostile.visible_instance_count == 1)
	assert(guns.visible_instance_count == 1 and hostile_guns.visible_instance_count == 1)
	assert(_wakes(enemy))
	assert(ops.vision.explored(Vector2(191, 191)))
	assert(not ops.vision.explored(Vector2(192, 191)) and not ops.vision.sees(Vector2(192, 191)))
	_check_fog()
	ops.battle._strike(scout.rig, scout.pos, enemy.pos, Color.WHITE, enemy)
	assert(ops.battle.shots.size() == 1)
	var initial: Vector2 = enemy.pos
	enemy.pos = Vector2(90, 90)
	ops.battle._advance_shots(0.01)
	assert(ops.battle.shots.is_empty())
	enemy.pos = initial
	game.focus = Vector2.ZERO
	_sync()
	assert(hostile.visible_instance_count == 0 and ops.renderer.dust.multimesh.visible_instance_count == 0)
	assert(hostile_guns.visible_instance_count == 0)
	for point: Vector2 in [Vector2(-64, 120), Vector2(64, -120)]:
		scout.pos = point
		ops.vision.refresh()
		_check_fog()
	assert(_overview(scout))
	game.zoom = 44
	scout.pos = Vector2(-190, -190)
	scout.align()
	game.focus = Vector2(179, 179)
	_sync()
	assert(not enemy.rig.visible and hostile.visible_instance_count == 0)
	assert(hostile_guns.visible_instance_count == 0)
	assert(ops.vision.explored(Vector2(-192, -192)) and ops.vision.explored(Vector2(191, 191)))
	assert(not ops.vision.explored(Vector2(-193, -192)))
	assert(not ops.vision.sees(Vector2(191, 191)))
	_check_fog()
	game.focus = Vector2(-179, -179)
	_sync()
	assert(team.visible_instance_count == 1)
	ops.destroy(scout, "Scout lost")
	_sync()
	assert(team.visible_instance_count == 0 and guns.visible_instance_count == 0)
	print("Shared hulls and gun decks, mesh budgets, dust, camera culling, zoom limits and fog passed")
	get_tree().quit(0)
