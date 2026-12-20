class_name KharosPlantTest
extends Node

@onready var game: RelayField = $TacticalWorld
@onready var ops: FieldOperations = game.ops
@onready var grid: GridBuilder = ops.grid
var states: Array[Array] = []
var pad: Vector2i


func _photo(label: String, center: Vector2, zoom: int = 17) -> void:
	if "--capture" not in OS.get_cmdline_user_args():
		return
	ops.vision.refresh()
	game.follow = false
	game.zoom = zoom
	game.hud.folded = true
	game.notice_seconds = 0.0
	for turn: int in 2:
		game.yaw = 0.37 + turn * PI
		game.focus = center + Vector2.UP.rotated(-game.yaw) * (3.3 if zoom == 17 else 0.0)
		game._process(0.0)
		game.hud.queue_redraw()
		await RenderingServer.frame_post_draw
		var path := "user://%s-%d.png" % [label, turn]
		assert(get_viewport().get_texture().get_image().save_png(path) == OK)


func _start() -> void:
	assert(GameState.start_game("Kinetix Corp", 173, 192, 2, 1, true, 0, [], [], true, 0))
	ops.advisor.set_paused(true)
	ops.opening.reset({}, false)
	ops.paused = false
	ops.vision.refresh()
	ops._contacts()
	pad = GridBuilder.HQ + Vector2i(-4, 4)
	assert(FieldOperations.kharos())


func _snapshot(plant: BuildingBase) -> Array:
	var model := plant.model
	var result := [plant.hp, snappedf(plant.remaining, 0.000001), plant.powered, model.construction_stage, model.contact_height(),
		ops.owned_count(), GameState.credits, GameState.power_mw]
	for part: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		if part.is_visible_in_tree():
			result.append([part.global_transform, part.mesh.get_aabb()])
	return result


func _assemble(replay: bool) -> bool:
	_start()
	var center := grid.center(pad)
	var before := ops.owned_count()
	ops.blueprint("SilicaRefinery")
	ops.cancel()
	assert(GameState.credits == 2000 and ops.history.worksites.is_empty())
	if not replay:
		await _photo("Bare", center)
	assert(grid.place("Foundation", pad))
	ops.history.tick(ops, 0.3)
	if not replay:
		await _photo("Survey", center)
	assert(grid.place("SilicaRefinery", pad))
	var plant := grid.at(pad)
	for progress: int in [10, 40, 53, 82, 99, 100]:
		grid.tick(plant.remaining - (100 - progress) * 0.2)
		ops.history.tick(ops, 0.3)
		var done := progress == 100
		assert(ops.owned_count() == before + int(done) and plant.powered == done)
		assert(GameState.power_mw == (10 if done else 50) and GameState.credits == 1220)
		if replay:
			assert(GameState.save_game().begins_with("Saved") and GameState.load_game().begins_with("Loaded"))
			plant = grid.at(pad)
			assert(_snapshot(plant) == states.pop_front(), "Reload %d" % progress)
			assert(is_zero_approx(plant.model._charge))
		else:
			states.append(_snapshot(plant))
		await _photo(("Load" if replay else "Build") + str(progress), center)
	return true


func _recovery() -> bool:
	var plant := grid.at(pad)
	var model := plant.model as BuildingBase.Foundry
	var center := plant.world_pos
	assert(model._live and model.discharge_socket().is_equal_approx(plant.position + Vector3(0, 3.97, 0.61)))
	assert(is_equal_approx(model._joint.rotation_degrees.x, -40.0))
	model.intake(0.5)
	assert(is_zero_approx(model._joint.rotation_degrees.x))
	model.intake(0.0)
	var count := ops.owned_count()
	grid.tick(1.0)
	assert(ops.owned_count() == count)
	grid.damage(plant, 960)
	assert(grid.repair_cost(plant) == 180 and is_equal_approx(model.skin.get_shader_parameter("loss"), 0.6))
	await _photo("Damage", center)
	assert(grid.repair(plant) and not grid.repair(plant))
	assert(is_zero_approx(model.skin.get_shader_parameter("loss")) and GameState.credits == 1040)
	await _photo("Repair", center)
	var turret := GridBuilder.HQ + Vector2i(-1, 4)
	var tap := GridBuilder.HQ + Vector2i(-5, 0)
	assert(grid.place("Foundation", turret) and grid.place("PulseTurret", turret))
	grid.tick(8)
	var gun := grid.at(turret)
	assert(gun._breaker.visible and GameState.power_mw == -5 and model._live and not ops.turret_ready(gun))
	var industrial := center + Vector2(1.5, -2.0)
	await _photo("Offline", industrial, 34)
	GameState.raw_silica = 1000
	var amount := GameState.credits
	ops._industry(1.0)
	assert(GameState.raw_silica == 970 and GameState.credits == amount + 30 * GameState.planets.ore_value)
	assert(grid.place("Foundation", tap) and grid.place("GeothermalTap", tap))
	grid.tick(9.9)
	assert(gun._breaker.visible and GameState.power_mw == -5)
	await _photo("Waiting", industrial, 34)
	grid.tick(0.1)
	assert(not gun._breaker.visible and GameState.power_mw == 145 and ops.turret_ready(gun))
	ops.defense.kind = "turrets"
	ops.defense.outage = 2
	assert(not ops.turret_ready(gun))
	ops.defense.outage = 0
	ops.defense.kind = ""
	var turbine := grid.at(tap).model as BuildingBase.Foundry
	assert(turbine._live)
	amount = GameState.credits
	ops._industry(1.0)
	assert(GameState.raw_silica == 940 and GameState.credits == amount + 30 * GameState.planets.ore_value)
	await _photo("Operating", industrial, 34)
	await _photo("Tactical", industrial, 52)
	grid.damage(grid.at(tap), 1000)
	assert(gun._breaker.visible and GameState.power_mw == -5)
	ops._industry(32.0)
	assert(GameState.raw_silica == 0)
	assert(grid.place("GeothermalTap", tap))
	grid.tick(10.0)
	assert(not gun._breaker.visible and GameState.power_mw == 145)
	grid.damage(plant, 1600)
	ops.history.tick(ops, 0.3)
	assert(not grid.at(pad) and pad in grid.slabs and ops.history.worksites[center] == 1.0)
	assert(not ops.history.scars.is_empty())
	if "--capture" in OS.get_cmdline_user_args():
		await get_tree().process_frame
	await _photo("Wreck", center)
	assert(grid.place("SilicaRefinery", pad))
	grid.tick(10)
	assert(ops.owned_count() == count)
	await _photo("Rebuild", center)
	grid.tick(10)
	assert(ops.owned_count() == count + 1 and GameState.power_mw == 145)
	assert(GameState.credits == 2230)
	return true


func _motion(speed: int) -> bool:
	_start()
	OrbitUI.motion = true
	ops.speed = speed
	game.follow = false
	game.zoom = 22
	game.yaw = 0.37
	game.focus = grid.center(pad) + Vector2.UP.rotated(-game.yaw) * 2.4
	assert(grid.place("Foundation", pad) and grid.place("SilicaRefinery", pad))
	var plant := grid.at(pad)
	var count := ops.owned_count()
	var contacts := {}
	var pulse := false
	for tick: int in ceili(21.3 * 30 / speed):
		game._process(1.0 / 30.0)
		var model := plant.model as BuildingBase.Foundry
		if plant.remaining > 0.0:
			assert(not model._live and ops.owned_count() == count)
			if model.construction_stage >= 2 and model.seat_age > 0 and model.seat_age < 0.25:
				assert(ops.renderer.bedding.multimesh.visible_instance_count > 0)
				contacts[model.construction_stage] = true
		else:
			assert(model._live and ops.owned_count() == count + 1)
			pulse = pulse or (model.skin.get_shader_parameter("ignition") > 0.5 and ops.renderer.dust.multimesh.visible_instance_count > 0)
		if "--film" in OS.get_cmdline_user_args():
			await RenderingServer.frame_post_draw
	assert(contacts.size() == 2 and pulse and is_zero_approx(plant.model._charge))
	return true


func _start_production() -> bool:
	_start()
	OrbitUI.motion = true
	assert(grid.place("Foundation", pad) and grid.place("SilicaRefinery", pad))
	var plant := grid.at(pad)
	var count := ops.owned_count()
	GameState.raw_silica = 2
	var frame := 1.0 / 30.0
	grid.tick(20.0 - 2.0 * frame)
	ops.tick(frame)
	assert(not plant.powered and ops.owned_count() == count and GameState.raw_silica == 2 and GameState.credits == 1220)
	ops.tick(frame)
	assert(plant.powered and ops.owned_count() == count + 1 and GameState.raw_silica == 1 and GameState.credits == 1223)
	var charge: float = plant.model._charge
	ops.paused = true
	game._process(frame)
	assert(charge == plant.model._charge and GameState.raw_silica == 1)
	assert(GameState.save_game().begins_with("Saved") and GameState.load_game().begins_with("Loaded"))
	assert(grid.at(pad).model._charge == 0.0)
	ops.tick(frame)
	assert(ops.owned_count() == count + 1 and GameState.raw_silica == 0 and GameState.credits == 1226)
	return true


func _ready() -> void:
	game.set_process(false)
	game.parser.set_process(false)
	AudioSynth.muted = true
	for stem: AudioStreamPlayer in AudioSynth._score:
		stem.stop()
	if "--film" not in OS.get_cmdline_user_args():
		OrbitUI.motion = false
		assert(await _assemble(false))
		assert(await _assemble(true))
		assert(await _recovery())
		assert(_start_production())
		assert(await _motion(1))
	assert(await _motion(4))
	print("Kharos plant passed. Six commissioning checkpoints, gate, damage, repair, power, loss and rebuild.")
	get_tree().quit(0)
