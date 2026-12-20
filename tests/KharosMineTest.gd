class_name KharosMineTest
extends "res://tests/BasinTest.gd"

var record: bool
var ticks := 0
var contacts := 0
var volleys := 0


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
	record = "--capture" in args
	OrbitUI.motion = not "--off" in args
	var ok := GameState.start_game("Kinetix Corp", 173, 192, 2, 1, true, 0, [], [], true, 0)
	assert(ok)
	_policy()
	seam = 0
	pad = GridBuilder.HQ + Vector2i(-1, 4)
	_plant()
	ops.vision.refresh()
	ops.select_unit(worker)
	assert(ops.seek(worker, seam))
	game.focus = ops.vein(seam)
	var point := ops.vein(seam)
	var plant := ops.grid.center(pad)
	print("LANE ", plant, " ", point, " ", worker.path)
	for i: int in 600:
		game._process(1.0 / 30)
		if worker.pos.distance_to(point) < 6.6:
			break
	game.focus = point.lerp(worker.path[-1] if worker.path else worker.pos, 0.5)
	await _plate("Fresh")
	for i: int in 500:
		await _step()
		if worker.cargo >= 27.1:
			break
	assert(worker.digging() and worker.cargo > 27.0)
	print("WORK ", worker.pos, " ", point, " ", worker.heading, " ", worker.cargo)
	await _plate("Working")
	assert(contacts > 0 and (volleys > 0) == OrbitUI.motion)
	ops.hold()
	var load_before := worker.cargo
	var reserve := ops.patches[seam]
	for j: int in 8:
		game._process(0.05)
	assert(worker.holding and worker.cargo == load_before and ops.patches[seam] == reserve)
	ops.history.tick(ops, 1.1)
	await _plate("Held")
	var imprint := game.terrain._history._pixels.duplicate()
	var contour := game.terrain._history.height_bytes.duplicate()
	var height := game.terrain.ore_tips[seam]
	var pile := _piles()
	assert(not pile.is_empty() and pile.size() < 12)
	var center := game.focus
	assert(GameState.save_game().begins_with("Saved"))
	assert(GameState.load_game().begins_with("Loaded"))
	_policy()
	game.focus = center
	worker = null
	for unit: UnitBase in ops.units:
		if unit.code == "CrawlerHarvester" and unit.faction.is_empty():
			worker = unit
			break
	assert(worker and worker.holding and is_equal_approx(worker.cargo, load_before))
	ops.vision.refresh()
	ops.history.tick(ops, 1.1)
	ops.select_unit(worker)
	await _plate("Reloaded")
	assert(game.terrain._history._pixels == imprint and game.terrain._history.height_bytes == contour)
	assert(game.terrain.ore_tips[seam] == height)
	assert(_piles() == pile)
	var before := GameState.planets.delivered[0]
	assert(ops.seek(worker, seam))
	for i: int in 180:
		game._process(1.0 / 30)
		if worker.cargo >= 30:
			break
	var staged := ops.patches[seam] - 12.0
	assert(ops.extract_ore(seam, staged) == staged)
	ops.history.tick(ops, 1.1)
	var carried := worker.cargo
	print("LAST ", carried, " ", ops.patches[seam])
	await _plate("Twelve")
	var seen_last := false
	for i: int in 480:
		await _step()
		if not seen_last and ops.patches[seam] <= 1.0 and ops.patches[seam] >= FieldOperations.MIN_ORE:
			seen_last = true
			assert(game.terrain.ore_tips[seam] > 0.45 and ops.known_ore(seam))
			await _plate("Last")
		if ops.patches[seam] < FieldOperations.MIN_ORE:
			break
	assert(seen_last and ops.patches[seam] < FieldOperations.MIN_ORE and not ops.known_ore(seam))
	assert(game.terrain.ore_tips[seam] == 0 and is_equal_approx(worker.cargo, carried + 12.0))
	assert(_piles().size() == 12)
	await _plate("Dry")
	for i: int in 320:
		await _step()
		if GameState.planets.delivered[0] > before:
			break
	assert(GameState.planets.delivered[0] - before == roundi(carried + 12.0))
	ops.history.tick(ops, 1.1)
	await _plate("Clear")
	print("LEDGER ", load_before, " ", carried, " ", GameState.planets.delivered[0] - before, " ", ops.history.removed[seam], " ", ops.history.ruts.size())
	assert(ops.history.ruts.size() > 0)
	print("TOOL ", contacts, " ", volleys)
	var kit: Array[Mesh] = ops.renderer._loaders[worker.rig.team]
	var triangles := 0
	for shape: Mesh in kit:
		assert(shape.get_surface_count() == 1)
		triangles += shape.get_faces().size() / 3
	var ore_faces := game.terrain._ore.mesh.get_faces().size() / 3
	print("BUDGET ", triangles, " ", ore_faces, " ", triangles + 9 * ore_faces)
	assert(triangles + 9 * ore_faces <= worker.config.triangle_budget)
	if record:
		await get_tree().process_frame
	print("Kharos mine hold, reload, depletion and final delivery passed")
	get_tree().quit()


func _policy() -> void:
	ops.advisor.set_paused(true)
	ops.advisor.plans.drop("build")
	ops.opening.reset({}, false)
	game.follow = false
	game.hud.visible = "--hud" in args
	game.zoom = 34.0 if "--wide" in args else 17.0
	game.yaw = (PI if "--reverse" in args else 0.0) + 0.37
	if "--profile" in args:
		game.yaw = -0.588
	ops.speed = 4 if "--fast" in args else 1
	ops.paused = false


func _step() -> void:
	game._process(1.0 / 30)
	_sync_tool()
	if record:
		await RenderingServer.frame_post_draw
		var frame := get_viewport().get_texture().get_image()
		assert(frame.save_jpg("user://Run-%04d.jpg" % ticks, 0.96) == OK)
	ticks += 1


func _plate(title: String) -> void:
	game._process(0)
	_sync_tool()
	if record:
		for i: int in 2:
			await RenderingServer.frame_post_draw
		var frame := get_viewport().get_texture().get_image()
		assert(frame.save_png("user://" + title + ".png") == OK)
	print("PLATE ", title, " ", ticks)


func _piles() -> Array[Transform3D]:
	var result: Array[Transform3D] = []
	var batch := game.terrain._tailings.multimesh
	for i: int in batch.visible_instance_count:
		result.append(batch.get_instance_transform(i))
	return result


func _sync_tool() -> void:
	var renderer := ops.renderer
	if get_viewport().disable_3d:
		renderer.sync(ops.units, game.camera, Vector2(1200, 750), game.simulation_delta)
	if not renderer._loaders.has(worker.rig.team):
		return
	var kit: Array[Mesh] = renderer._loaders[worker.rig.team]
	var teeth: UnitRenderer.Batch = renderer.batches[kit[1]]
	if not teeth.multimesh.visible_instance_count:
		return
	if worker.digging() and worker.cargo > 0.0:
		var marker := teeth.poses[0] * UnitRenderer.Foundry.BITE
		var face := game.ground(ops.vein(seam)) + Vector3.UP * game.terrain.extraction_height(seam)
		if marker.distance_to(face) < 0.001:
			contacts += 1
		if renderer.chips.multimesh.visible_instance_count > 0:
			volleys += 1
	elif worker.holding or worker.state == "RETURN_TO_REFINERY":
		assert(renderer.chips.multimesh.visible_instance_count == 0)
