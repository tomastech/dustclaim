class_name HistoryTest
extends Node

const PAD: Vector2i = Vector2i(22, 32)
const SEAM: int = 4
const DISTANT: int = 12

@onready var game: RelayField = $TacticalWorld
@onready var ops: FieldOperations = game.ops
@onready var history: FieldHistory = ops.history
var capture: bool = "--capture" in OS.get_cmdline_user_args()


func _photo(label: String) -> void:
	if not capture:
		return
	game._camera(0)
	for i: int in 3:
		await RenderingServer.frame_post_draw
	assert(get_viewport().get_texture().get_image().save_png("user://" + label + ".png") == OK)


func _survey(point: Vector2) -> void:
	game.rover.pos = point
	ops.vision.refresh()
	history.tick(ops, 0.3)


func _view() -> void:
	ops.advisor.set_paused(true)
	ops.advisor.plans.drop("build")
	game.hud.folded = true
	game.focus = Vector2(-17, -4.5)
	game.zoom = 21
	game.yaw = 1.15


func _tracks(surface: RegolithHistory) -> Dictionary:
	var marks: Dictionary = {}
	var side: int = surface.texture.get_width()
	for pixel: int in side * side:
		var alpha: int = surface._pixels[pixel * 4 + 3]
		if alpha > 0:
			var center: Vector2 = Vector2(pixel % side, floori(float(pixel) / side)) + Vector2.ONE * 0.5
			marks[(center / side * 2.0 - Vector2.ONE) * KharosTerrain.EXTENT] = alpha
	return marks


func _pick_crystal() -> bool:
	assert(GameState.start_game("Kinetix Corp", 173, 192, 2, 1, true, 0, [], [], true, 4))
	_view()
	game.follow = false
	var seam: Vector2 = ops.vein(SEAM)
	_survey(seam + Vector2(7, 6))
	game.focus = seam
	game.zoom = 18.0
	game.yaw = 0.1
	game._camera(0.0)
	var bot: UnitBase = ops.spawn("CrawlerHarvester", seam + Vector2(9, 0), "")
	ops.select_unit(bot)
	var height: float = game.terrain.ore_tips[SEAM]
	assert(height > 4.0)
	var pixel: Vector2 = game.screen(seam, height * 0.9).round()
	var point: Vector2 = game.project(pixel)
	assert(point.distance_to(seam) > 2.6)
	assert(not ops._ore_pick(SEAM, point, pixel + Vector2(20, 0)))
	assert(not ops._ore_pick(SEAM, point, game.screen(seam, height) + Vector2(0, -6)))
	assert(ops.handle(point, pixel, false) and bot.state == "SEEK_SILICA" and bot.mine == SEAM)
	var count: int = game.terrain._shards.size() / KharosTerrain.VEINS.size()
	if count > 1:
		game.yaw += PI
		game._camera(0.0)
		var shoulder := game.screen(seam, height * 0.72) + Vector2.LEFT * 12
		assert(game.project(shoulder).distance_to(seam) > 2.6)
		assert(ops.handle(game.project(shoulder), shoulder, false) and bot.state == "SEEK_SILICA" and bot.mine == SEAM)
		game.yaw -= PI
		game._camera(0.0)
		var outer: Transform3D = game.terrain._shards[SEAM * count + 5]
		var branch: Vector2 = game.camera.unproject_position(outer * (Vector3.UP * 0.85)).round()
		var gap: Vector2 = pixel.lerp(branch, 0.5)
		assert(game.project(branch).distance_to(seam) > 2.6)
		assert(ops.handle(game.project(gap), gap, false) and bot.state == "MOVE")
		assert(ops.handle(game.project(branch), branch, false) and bot.state == "SEEK_SILICA" and bot.mine == SEAM)
		assert(ops.extract_ore(SEAM, 450) == 450)
		history.tick(ops, 0.3)
		assert(ops.handle(game.project(branch), branch, false) and bot.state == "MOVE")
	assert(ops.extract_ore(SEAM, ops.patches[SEAM] - 1.0) > 0.0)
	history.tick(ops, 0.3)
	assert(ops.known_ore(SEAM) and game.terrain.ore_tips[SEAM] < 1.0)
	return ops.handle(game.project(pixel), pixel, false) and bot.state == "MOVE"


func _cuts() -> bool:
	assert(GameState.start_game("Kinetix Corp", 173, 192, 2, 1, false, 0, [], [], true, 0))
	_view()
	OrbitUI.motion = false
	var seam: Vector2 = ops.vein(SEAM)
	var surface: RegolithHistory = game.terrain._history
	var previous: float = 0.0
	var last: int = 0
	var shallow: PackedByteArray
	var lift: float = game.terrain.extraction_height(SEAM)
	for amount: int in [0, 12, 22, 23, 45, 100, 450, 850, 899, 900]:
		assert(ops.extract_ore(SEAM, amount - previous) == amount - previous)
		previous = amount
		history.tick(ops, 1.0 / 60.0 if amount == 900 else 0.3)
		assert(game.terrain.extraction_height(SEAM) <= lift)
		lift = game.terrain.extraction_height(SEAM)
		if amount == 45:
			var shallow_cut: Dictionary = history.snapshot()
			var middle: int = SEAM * (game.terrain._shards.size() / KharosTerrain.VEINS.size())
			var base: float = game.terrain._shards[middle].origin.y
			var floor_y: float = game.terrain.height_at(seam.x, seam.y)
			history.impact(seam + Vector2(0.35, 0.25), 1.0, true)
			history.tick(ops, 0.3)
			var shift: float = game.terrain.height_at(seam.x, seam.y) - floor_y
			var settled: float = game.terrain._shards[middle].origin.y
			assert(shift < -0.01 and is_equal_approx(settled, base + shift))
			history.reset(ops, shallow_cut)
			history.tick(ops, 0.3)
			assert(game.terrain._shards[middle].origin.y == base)
		if amount == 899:
			assert(lift > 0.35 and lift < 0.65)
			assert(GameState.save_game().begins_with("Saved"))
			assert(GameState.load_game().begins_with("Loaded"))
			assert(game.terrain.extraction_height(SEAM) == lift)
			previous += ops.extract_ore(SEAM, 0.25)
			ops.select_group([])
			game._camera(0.0)
			assert(ops.handle(seam, game.screen(seam, lift), false))
			assert("1 remaining." in game.notice)
		var side: int = surface.texture.get_width()
		var pixel: Vector2i = Vector2i((seam / (KharosTerrain.EXTENT * 2.0) + Vector2.ONE * 0.5) * side)
		var strength: int = surface._pixels[(pixel.y * side + pixel.x) * 4 + 1]
		assert(strength >= last and (strength > last or amount in [0, 23]))
		if amount == 22:
			shallow = surface._pixels.duplicate()
		if amount == 23:
			assert(surface._pixels == shallow and strength < 55)
		last = strength
		await _photo("Ore%d" % amount)
	assert(history.mines[seam] == 1.0 and lift == 0.0)
	var mask: PackedByteArray = surface._pixels.duplicate()
	var heights: PackedByteArray = surface.height_bytes.duplicate()
	var snapshot: Dictionary = history.snapshot()
	game.terrain.update_history([], [], [])
	history.reset(ops, snapshot)
	history.tick(ops, 0.3)
	assert(heights == surface.height_bytes and mask == surface._pixels)
	# Extraction without a vehicle leaves a cut, never tyre marks.
	assert(_tracks(surface).is_empty())
	var pad: Vector2i = PAD + Vector2i.UP
	assert(ops.grid.place("Foundation", pad) and ops.grid.place("SilicaRefinery", pad))
	history.tick(ops, 0.3)
	var built: PackedByteArray = surface._pixels.duplicate()
	assert(built != mask and _tracks(surface).is_empty())
	snapshot = history.snapshot()
	game.terrain.update_history([], [], [])
	history.reset(ops, snapshot)
	history.tick(ops, 0.3)
	assert(surface._pixels == built)
	OrbitUI.motion = true
	return true


func _haul(speed: int) -> bool:
	assert(GameState.start_game("Kinetix Corp", 173, 192, 2, 1, false))
	_view()
	OrbitUI.motion = speed == 1
	ops.opening.reset({}, false)
	ops.speed = speed
	var pad: Vector2i = PAD + Vector2i.DOWN
	assert(ops.grid.place("Foundation", pad) and ops.grid.place("SilicaRefinery", pad))
	ops.grid.tick(20.0)
	var bot: UnitBase = ops.units.back()
	ops.vision.refresh()
	assert(bot.code == "CrawlerHarvester" and ops.seek(bot, SEAM))
	game.follow = false
	ops.select_group([])
	game.focus = Vector2(-16, -5.1)
	game.zoom = 12
	game.yaw = -2.04
	var surface: RegolithHistory = game.terrain._history
	for frame: int in range(0, 900, speed):
		game._process(0.05)
		if bot.state == "RETURN_TO_REFINERY":
			break
	assert(bot.state == "RETURN_TO_REFINERY" and bot.path.size() == 1)
	assert(is_equal_approx(bot.cargo, bot.config.cargo_capacity))
	var departure: Vector2 = bot.pos
	var heading: float = bot.heading
	game._process(0.25 / speed)
	assert(bot.pos == departure and absf(angle_difference(heading, bot.heading)) > 0.5)
	assert(_tracks(surface).is_empty())
	if speed == 1:
		await _photo("Haul-Loaded")
	for frame: int in 60:
		game._process(0.05)
		if bot.pos.distance_to(departure) > 1.0:
			break
	var parked: Vector2 = bot.pos
	assert(parked != departure and bot.state == "RETURN_TO_REFINERY")
	var held: PackedByteArray = surface._pixels.duplicate()
	ops.paused = true
	game._process(0.25)
	assert(bot.pos == parked and held == surface._pixels)
	ops.paused = false
	for frame: int in 60:
		game._process(0.05)
		if bot.state == "UNLOADING":
			break
	assert(bot.state == "UNLOADING")
	history.tick(ops, 0.3 * speed)
	var marks: Dictionary = _tracks(surface)
	# This dock is a single straight leg west of the seam. The core is east.
	var wheels: Dictionary = {}
	for point: Vector2 in marks:
		if marks[point] > 80:
			var nearest: Vector2 = Geometry2D.get_closest_point_to_segment(point, departure, bot.pos)
			assert(point.distance_to(nearest) <= 1.9 and point.x < ops.vein(SEAM).x)
			wheels[signf((bot.pos - departure).cross(point - departure))] = true
	assert(wheels.has(-1.0) and wheels.has(1.0))
	if speed == 1:
		await _photo("Haul-Parked")
	for frame: int in 38:
		game._process(0.05)
		if bot.cargo == 0:
			break
	assert(bot.cargo == 0 and bot.travel(bot.pos + Vector2.UP * 9.0, "MOVE"))
	for frame: int in 120:
		game._process(0.05)
		if bot.path.is_empty():
			break
	assert(_tracks(surface) == marks)
	if speed == 1:
		await _photo("Haul-Clear")
	var extra: Vector2i = Vector2i(19, 31)
	assert(ops.grid.place("Foundation", extra) and ops.grid.place("GeothermalTap", extra))
	history.tick(ops, 0.3 * speed)
	assert(_tracks(surface) == marks)
	var built: PackedByteArray = surface._pixels.duplicate()
	assert(GameState.save_game().begins_with("Saved"))
	game.terrain.update_history([], [], [])
	assert(GameState.load_game().begins_with("Loaded"))
	assert(game.terrain._history._pixels == built)
	var checkpoint: Dictionary = history.snapshot()
	assert(history.valid(checkpoint, ops))
	checkpoint.ruts[0][1] = -1
	assert(not history.valid(checkpoint, ops))
	checkpoint.ruts.resize(RegolithHistory.MAX_RUTS + 1)
	assert(not history.valid(checkpoint, ops))
	assert(_rival_tracks())
	OrbitUI.motion = true
	return true


func _rival_tracks() -> bool:
	var count: int = history.ruts.size()
	var mine: Vector2 = ops.vein(DISTANT)
	var worker: UnitBase = ops.spawn("CrawlerHarvester", mine + Vector2.RIGHT * 4.0, NetworkSim.EAST)
	worker.mine = DISTANT
	worker.state = "RETURN_TO_REFINERY"
	worker.cargo = 60
	worker.face(Vector2.RIGHT, 1.0)
	worker.path = PackedVector2Array([worker.pos + Vector2.RIGHT * 6.0])
	for phase: int in 3:
		if phase == 1:
			_survey(mine)
		game.focus = mine if phase != 1 else CombatUnitAI.HOME
		game._camera(0.0)
		var start: Vector2 = worker.pos
		for i: int in 10:
			worker.advance(0.025)
		assert(worker.pos != start)
		assert((history.ruts.size() > count) == (phase == 2))
	return true


func _assembly_view(plant: BuildingBase) -> void:
	_view()
	ops.select_group([])
	game.focus = plant.world_pos + Vector2(0.9, -3.1)
	game.zoom = 17
	game.yaw = -0.79
	game._process(0.0)


func _visible_top(model: RelayModels) -> float:
	var top: float = 0.0
	for part: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		if part.is_visible_in_tree() and part.mesh:
			var bounds: AABB = part.global_transform * part.get_aabb()
			top = maxf(top, bounds.end.y - model.global_position.y)
	return top


func _touchdown(plant: BuildingBase, stage: int, speed: int) -> bool:
	var dust: MultiMesh = ops.renderer.bedding.multimesh
	var frame: float = 1.0 / 60.0
	var remaining: float = (1.0 - RelayModels.SEATS[stage] - RelayModels.LIFT) * 20.0
	ops.speed = speed
	ops.grid.tick(plant.remaining - remaining - frame * speed)
	game._process(0.0)
	var module: MeshInstance3D = plant.model._modules[stage]
	assert(module.position.y > 0 and plant.model.seat_age < 0 and dust.visible_instance_count == 0)
	game._process(frame)
	assert(is_zero_approx(module.position.y) and is_zero_approx(plant.model.seat_age) and dust.visible_instance_count > 0)
	game._process(frame)
	assert(plant.model.seat_age > 0 and dust.visible_instance_count > 0)
	OrbitUI.motion = false
	game._process(0.0)
	assert(dust.visible_instance_count == 0)
	OrbitUI.motion = true
	ops.speed = 1
	return true


func _assembly() -> bool:
	assert(GameState.start_game("Kinetix Corp", 173, 192, 2, 1, false, 0, [], [], true, 0))
	assert(ops.grid.place("Foundation", PAD) and ops.grid.place("SilicaRefinery", PAD))
	var plant: BuildingBase = ops.grid.at(PAD)
	var initial: int = ops.owned_count()
	var duration: float = plant.remaining
	var percentages: Array[int] = [10, 45, 60, 85, 100]
	var previous: float = 0.0
	for stage: int in percentages.size():
		var percent: int = percentages[stage]
		ops.grid.tick(plant.remaining - duration * (100 - percent) / 100.0)
		history.tick(ops, 0.3)
		_assembly_view(plant)
		var model: RelayModels = plant.model
		var top: float = _visible_top(model)
		assert(model.scale.is_equal_approx(Vector3.ONE) and model.construction_stage == stage)
		assert(model.contact_height() > 0 and model.contact_height() <= top)
		assert(top >= previous - 0.01)
		if stage == 0:
			assert(top < 1.5 and model.contact_height() < 1.0)
		if percent < 100:
			assert(plant.build_text().begins_with("%d%%" % percent), plant.build_text())
			assert(not plant.powered and ops.owned_count() == initial)
		else:
			assert(top > 5.0 and is_equal_approx(model.contact_height(), 2.4))
			assert(plant.powered and ops.owned_count() == initial + 1)
			assert(ops.units[-1].code == "CrawlerHarvester")
		await _photo("Assembly-%03d" % percent)
		if capture:
			assert(_plant_marker(plant, true) == (percent < 100))
			assert(not _plant_marker(plant))
		if stage < 2:
			assert(_touchdown(plant, stage + 1, 1 if stage == 0 else 4))
		if percent == 60:
			assert(GameState.save_game().begins_with("Saved"))
			assert(GameState.load_game().begins_with("Loaded"))
			plant = ops.grid.at(PAD)
			_assembly_view(plant)
			assert(plant.remaining == 8.0 and not plant.powered and ops.owned_count() == initial)
			assert(plant.model.construction_stage == stage and is_equal_approx(top, _visible_top(plant.model)))
			await _photo("Assembly-060-reloaded")
		previous = top
	return true


func _plant_wear() -> bool:
	assert(GameState.start_game("Kinetix Corp", 173, 192, 2, 1, false))
	OrbitUI.motion = false
	assert(ops.grid.place("Foundation", PAD) and ops.grid.place("SilicaRefinery", PAD))
	var plant: BuildingBase = ops.grid.at(PAD)
	ops.grid.tick(12.0)
	ops.grid.damage(plant, plant.max_hp * 0.5)
	assert(plant.model._modules[2].material_override == plant.model._wear)
	assert(GameState.save_game().begins_with("Saved") and GameState.load_game().begins_with("Loaded"))
	plant = ops.grid.at(PAD)
	var skin: ShaderMaterial = plant.model._wear
	assert(skin and skin.get_shader_parameter("structure").x == 0.5)
	assert(plant.model._modules[2].material_override == skin)
	ops.grid.tick(plant.remaining)
	ops.grid.damage(plant, plant.max_hp * 0.35)
	assert(is_equal_approx(skin.get_shader_parameter("structure").x, 0.85))
	assert(ops.grid.at(GridBuilder.HQ).model._wear == null)
	_assembly_view(plant)
	await _photo("Refinery-Damage")
	assert(ops.grid.repair(plant) and plant.model._wear == null)
	for part: MeshInstance3D in plant.model.find_children("*", "MeshInstance3D", true, false):
		assert(part.material_override == SilicaTrim.material())
	game.hud.queue_redraw()
	await _photo("Refinery-Repaired")
	if capture:
		assert(not _plant_marker(plant))
		return await _turret_bars()
	return true


func _plant_marker(plant: BuildingBase, construction: bool = false) -> bool:
	var roof: Vector2 = game.screen(plant.world_pos, plant.model.label_height())
	for tag: Rect2 in game.hud.tags:
		if absf(tag.get_center().x - roof.x) > 0.5:
			continue
		if construction:
			if tag.size.y == 25 and is_equal_approx(tag.end.y, roof.y):
				return true
		elif tag.size == Vector2(50, 8) or tag.size == Vector2(36, 8):
			return true
	return false


func _turret_bars() -> bool:
	assert(GameState.start_game("Kinetix Corp", 173, 192, 2, 1, false))
	_view()
	game.follow = false
	game.focus = ops.grid.center(PAD)
	game.yaw = 0.36
	ops.select_unit(game.rover)
	assert(ops.grid.place("Foundation", PAD) and ops.grid.place("PulseTurret", PAD))
	ops.grid.tick(10.0)
	var turret: BuildingBase = ops.grid.at(PAD)
	for state: int in 3:
		if state == 1:
			ops.grid.damage(turret, turret.max_hp * 0.63)
		elif state == 2:
			assert(ops.grid.repair(turret))
		for zoom: int in [17, 108]:
			game.zoom = zoom
			game._process(0.0)
			game.hud.queue_redraw()
			await RenderingServer.frame_post_draw
			assert(_plant_marker(turret) == (state == 1), "Turret HP at zoom %d, state %d" % [zoom, state])
	return true


func _machinery() -> bool:
	assert(GameState.start_game("Kinetix Corp", 173, 192, 2, 1, false))
	OrbitUI.motion = false
	for code: String in ["GeothermalTap", "RadarArray", "BotFoundry"]:
		var model: RelayModels = RelayModels.new()
		model.model_name = code
		game.add_child(model)
		for stage: int in 5:
			model.construct([100, 80, 50, 22, 0][stage], 100)
			assert(model.scale.is_equal_approx(Vector3.ONE) and model.construction_stage == stage)
			assert(_visible_top(model) > model.contact_height() and model._joint.visible == (stage == 4))
			for module: MeshInstance3D in model._modules:
				assert(module.position.y == 0.0)
		model.free()
	OrbitUI.motion = true
	assert(ops.grid.place("Foundation", PAD) and ops.grid.place("PulseTurret", PAD))
	var post: BuildingBase = ops.grid.at(PAD)
	var gun: RelayModels = post.model
	var enemy: UnitBase = ops.spawn("VanguardRover", post.world_pos + Vector2.UP * 9.0, NetworkSim.EAST)
	enemy.objective = post.world_pos
	ops.vision.refresh()
	ops.grid.tick(4.0)
	assert(gun.construction_stage == 2 and not gun._turret_head.visible and not post.powered)
	ops.battle._bombard(enemy, 1.0)
	assert(post.hp < post.max_hp and ops.battle.shots.size() == 1)
	var hit: Dictionary = ops.battle.shots[0]
	assert(hit.contact.is_equal_approx(game.ground(post.world_pos) + Vector3.UP * gun.contact_height()))
	assert(hit.lift < 2.4 and is_equal_approx(ops.battle.reactions.back().height, hit.lift))
	ops.grid.tick(4.0)
	assert(post.powered and gun._turret_head.visible and gun._turret_head.position == gun._bearing)
	ops.battle._defenses(0.05)
	var shot: Dictionary = ops.battle.shots.back()
	assert(shot.rig == gun and shot.target == enemy and shot.muzzle.is_equal_approx(gun.muzzle()))
	assert(shot.muzzle.direction_to(shot.contact).dot(-gun._turret_head.global_basis.z) > 0.9999)
	return true


func _breach() -> bool:
	assert(GameState.start_game("Kinetix Corp", 173, 192, 2, 1, false))
	ops.opening.reset({}, false)
	ops.advisor.set_autoplay(true)
	ops.advisor.set_priority("expansion", 2)
	var center: Vector2 = ops.vein(5)
	var bot: UnitBase = ops.spawn("CrawlerHarvester", center)
	bot.cargo = 25.0
	bot.align()
	ops.select_unit(bot)
	ops.hold()
	_survey(center + Vector2(7, 7))
	var hazard: SeismicLeviathan = ops.hazard
	var hud: FieldHUD = game.hud
	hazard.vibrate(bot, 100.0)
	assert(hud.breach_visible() and hud._breach_status(ops) == "25 ORE   /   1 ON HOLD")
	hud.folded = false
	game.focus = CombatUnitAI.HOME + Vector2(60, 55)
	game.zoom = 29
	game._process(0.0)
	await _photo("TremorAway")
	if capture:
		assert(hud.breach_key.visible and not hud.breach_key.get_rect().intersects(hud.control_card))
		assert(not game.marker.intersects(hud.control_card))
	hud.breach_key.pressed.emit()
	assert(game.focus == center and bot.holding and bot in ops.squad.members)
	ops.speed = 4
	for i: int in 110:
		game._process(1.0 / 60)
	await _photo("Tremor")
	OrbitUI.motion = false
	game._process(0.0)
	assert(ops.renderer.bedding.multimesh.visible_instance_count == 0)
	await _photo("TremorStill")
	OrbitUI.motion = true
	ops.move_selected(center + Vector2(10, 0))
	assert(hud._breach_status(ops).ends_with("1 LEAVING"))
	bot.pos = center + Vector2(10, 0)
	bot.stop()
	bot.align()
	assert(hud._breach_status(ops).begins_with("CREW CLEAR"))
	for i: int in 30:
		game._process(1.0 / 60)
	assert(hazard.breach > 0 and not hud.breach_visible() and bot.hp > 0 and not history.scars.is_empty())
	await _photo("Breach")
	for i: int in 4:
		game._process(1.0 / 60)
	await _photo("Snap")
	for i: int in 36:
		game._process(1.0 / 60)
	assert(hazard.breach == 0 and not hazard.beast.visible)
	await _photo("AfterBreach")
	return true


func _drive(bot: UnitBase) -> bool:
	var order: String = bot.state
	for step: int in 1200:
		bot.advance(0.1)
		ops.vision.tick(0.1)
		HarvesterAI.tick(ops, bot, 0.1)
		history.tick(ops, 0.1)
		if bot.state != order:
			return true
	return false


func _dispatch(hidden: Vector2) -> bool:
	var bot: UnitBase = ops.units[-1]
	assert(bot.code == "CrawlerHarvester" and not ops.known_ore(DISTANT))
	_survey(hidden)
	assert(history.mines[hidden] == 0.5 and ops.known_ore(DISTANT))
	var observed: float = game.terrain.extraction_height(DISTANT)
	assert(observed > 0.0)
	_survey(CombatUnitAI.HOME)
	assert(not ops.vision.sees(hidden) and ops.seek(bot, DISTANT))
	var route: PackedVector2Array = bot.path.duplicate()
	bot.stop()
	# AEGIS can plan from the surveyed staging area without a route across unexplored ground.
	var stage: Vector2 = route[-1]
	var plan: Dictionary = ops.advisor._harvest_plan(stage, stage)
	assert(plan.get("mine", -1) == DISTANT and not plan.live)
	assert(ops.extract_ore(DISTANT, 900) == 450)
	history.tick(ops, 0.3)
	assert(history.mines[hidden] == 0.5 and ops.known_ore(DISTANT))
	assert(game.terrain.extraction_height(DISTANT) == observed)
	assert(ops.advisor._harvest_plan(stage, stage) == plan)
	assert(ops.seek(bot, DISTANT) and bot.path == route)
	assert(GameState.save_game().begins_with("Saved"))
	assert(ops.grid.place("SilicaRefinery", PAD))
	ops.grid.tick(20)
	assert(_drive(bot) and ops.vision.sees(hidden) and not ops.known_ore(DISTANT))
	assert(bot.cargo == 0 and bot.state == "RETURN_TO_REFINERY")
	assert(ops.alerts.back().contains("Deposit dry"))
	assert(_drive(bot) and bot.state == "IDLE" and bot.cargo == 0)
	# Rewind to dispatch. A rover can confirm the loss instead.
	assert(GameState.load_game().begins_with("Loaded"))
	bot = ops.units[-1]
	assert(not ops.vision.sees(hidden) and history.mines[hidden] == 0.5 and ops.known_ore(DISTANT))
	assert(game.terrain.extraction_height(DISTANT) == observed)
	assert(ops.seek(bot, DISTANT))
	ops.speed = 4 # Both surveys happen before the next terrain mesh refresh.
	_survey(hidden)
	assert(history.mines[hidden] == 1.0 and not ops.known_ore(DISTANT) and not ops.seek(bot, DISTANT))
	_survey(CombatUnitAI.HOME)
	ops.speed = 1
	history.tick(ops, 0.3)
	assert(game.terrain.extraction_height(DISTANT) == 0.0)
	assert(not ops.vision.sees(hidden) and not ops.known_ore(DISTANT) and not ops.seek(bot, DISTANT))
	assert(ops.advisor._harvest_plan(stage, stage).get("mine", -1) != DISTANT)
	return true


func _scar_limit() -> bool:
	var parked: Vector2 = Vector2(41, 42)
	for wrecks_only: bool in [false, true]:
		assert(GameState.start_game("Kinetix Corp", 173, 192, 2, 1, false, 0, [], [], true, 0))
		GameState.rover = parked
		_survey(parked)
		ops.record_hit(parked, 1.3, 1.0, true)
		for i: int in range(FieldHistory.SCAR_LIMIT - 1):
			history.impact(Vector2(-85 + i % 16 * 3, -76 + i / 16 * 3), 1.0, wrecks_only)
		history.tick(ops, 0.3)
		var before: Array[Vector3] = history.scars.duplicate()
		var height: float = game.rover.position.y
		var next: Vector2 = Vector2(12, 72)
		history.impact(next, 0.4, false)
		history.tick(ops, 0.3)
		assert(history.scars.size() == FieldHistory.SCAR_LIMIT and history.scars[0] == before[0])
		if wrecks_only:
			assert(history.scars == before)
		else:
			assert(history.scars[1] == before[2] and before[1] not in history.scars)
		assert(is_equal_approx(game.rover.position.y, height))
		var saved: Array[Vector3] = history.scars.duplicate()
		assert(GameState.save_game().begins_with("Saved"))
		assert(GameState.load_game().begins_with("Loaded"))
		assert(history.scars == saved and is_equal_approx(game.rover.position.y, height))
		history.impact(next, 1.0, true)
		assert(history.scars.size() == FieldHistory.SCAR_LIMIT and history.scars[-1] == Vector3(next.x, 4, next.y))
		assert(history.scars[0] == (before[1] if wrecks_only else before[0]))
	return true


func _field() -> bool:
	assert(GameState.start_game("Kinetix Corp", 173, 192, 2, 1, false, 0, [], [], true, 0))
	_view()
	var plant: Vector2 = ops.grid.center(PAD)
	var seam: Vector2 = ops.vein(SEAM)
	var hidden: Vector2 = ops.vein(DISTANT)
	assert(ops.vision.sees(seam) and not ops.vision.sees(hidden))
	assert(not game.terrain.is_basalt(seam) and history.mines.is_empty() and not history.scars)
	await _photo("Untouched")
	assert(ops.grid.place("Foundation", PAD) and ops.grid.place("SilicaRefinery", PAD))
	ops.grid.tick(10)
	assert(ops.extract_ore(SEAM, 450) == 450)
	assert(ops.extract_ore(DISTANT, 450) == 450)
	ops.record_hit(hidden, 2.4, 1.0, true)
	history.tick(ops, 0.3)
	assert(not history.scars and not history.mines.has(hidden))
	assert(history.mines[seam] == 0.5 and history.worksites[plant] == 0.5)
	assert(ops.grid.at(PAD).model.construction_stage == 2)
	await _photo("Earthworks")
	ops.grid.tick(10)
	ops.extract_ore(SEAM, 900)
	history.tick(ops, 0.3)
	assert(history.mines[seam] == 1.0 and history.worksites[plant] == 1.0)
	assert(ops.grid.at(PAD).model.construction_stage == 4 and not game.terrain.is_basalt(seam))
	await _photo("Exhausted")
	ops.grid.damage(ops.grid.at(PAD), 10000)
	history.tick(ops, 0.3)
	assert(ops.grid.at(PAD) == null and PAD in ops.grid.slabs and history.scars.size() == 1)
	assert(ops.grid.reason("SilicaRefinery", PAD).is_empty())
	var wreck: Dictionary = ops.battle.reactions.back()
	assert(wreck.has("housing"))
	ops.battle._advance_shots(0.42)
	game._process(0.0)
	var shell: UnitRenderer.Batch = ops.renderer.batches[wreck.housing]
	assert(shell.multimesh.visible_instance_count == 1 and shell.poses[0].basis.y.y < 1.0)
	await _photo("Collapse")
	OrbitUI.motion = false
	game._process(0.0)
	assert(shell.multimesh.visible_instance_count == 0)
	OrbitUI.motion = true
	ops.battle._advance_shots(CombatUnitAI.BLAST_TIME)
	game._process(0.0)
	assert(shell.multimesh.visible_instance_count == 0)
	await _photo("Cleared")
	var original: Dictionary = history.snapshot()
	var bad: Dictionary = original.duplicate(true)
	bad.removed[SEAM] = NAN
	assert(not history.valid(bad, ops))
	bad = original.duplicate(true)
	bad.scars[0][1] = 100
	assert(not history.valid(bad, ops))
	var save: String = GameState.save_game()
	assert(save.begins_with("Saved"), save)
	assert(GameState.load_game().begins_with("Loaded"))
	assert(history.scars.size() == 1 and history.mines[seam] == 1.0 and not history.mines.has(hidden))
	assert(PAD in ops.grid.slabs and history.worksites[plant] == 1.0)
	_view()
	await _photo("Reloaded")
	assert(_dispatch(hidden))
	assert(ops.grid.place("SilicaRefinery", PAD))
	ops.grid.tick(9)
	ops.grid.damage(ops.grid.at(PAD), 10000)
	assert(ops.battle.reactions.back().has("housing") and ops.grid.place("PulseTurret", PAD))
	game._process(0.0)
	assert(not ops.battle.reactions.back().has("housing"))
	var intact: int = DISTANT + 1
	_survey(ops.vein(intact))
	var pristine: float = game.terrain.extraction_height(intact)
	_survey(CombatUnitAI.HOME)
	assert(not ops.vision.sees(ops.vein(intact)) and ops.known_ore(intact) and ops.known_ore(1))
	GameState.planets.remaining = 100
	assert(ops.extract_ore(0, 900) == 100)
	history.tick(ops, 0.3)
	assert(ops.patches.max() == 0 and not ops.known_ore(1) and not ops.known_ore(intact))
	assert(history.removed[1] == 0 and not history.mines.has(ops.vein(1)))
	_survey(ops.vein(intact))
	assert(history.removed[intact] == 0 and not history.mines.has(ops.vein(intact)))
	assert(game.terrain.extraction_height(intact) == pristine)
	# Stationary units also follow the terrain when a nearby strike displaces it.
	var parked: Vector2 = Vector2(41, 42)
	_survey(parked)
	game.rover.align()
	var original_y: float = game.ground(parked).y
	ops.record_hit(parked, 1.3, 1.0, true)
	history.tick(ops, 0.3)
	assert(game.ground(parked).y < original_y - 0.02)
	assert((game.rover.position - game.rover.basis.y * 0.08).distance_to(game.ground(parked)) < 0.001)
	assert(GameState.start_game("Kinetix Corp", 391065256, 336, 7, 1, true, 0, [], [], true, 2))
	assert(history.mines.is_empty() and history.scars.is_empty() and history.worksites.is_empty())
	assert(history.removed.max() == 0 and history.removed.size() == KharosTerrain.VEINS.size())
	for i: int in 140:
		history.impact(CombatUnitAI.HOME + Vector2(i % 14, i / 14) * 2.2, 0.4, true)
	history.tick(ops, 0.3)
	assert(history.scars.size() == FieldHistory.SCAR_LIMIT)
	if capture:
		game.zoom = 99
		for i: int in 35:
			game.focus = CombatUnitAI.HOME + Vector2(i * 0.45, i * 0.2)
			game.yaw += 0.016
			game._camera(0)
			await RenderingServer.frame_post_draw
		await _photo("TitanSweep")
	return true


func _ready() -> void:
	if FileAccess.file_exists(GameState.SAVE_PATH) or FileAccess.file_exists(GameState.SAVE_PATH + ".tmp") or FileAccess.file_exists(PlanetRun.PROFILE):
		get_tree().quit(1)
		return
	AudioSynth.muted = true
	for stem: AudioStreamPlayer in AudioSynth._score:
		stem.stop()
	game.set_process(false)
	if not _pick_crystal() or not await _cuts() or not await _haul(1) or not await _haul(4) or not await _assembly() or not await _plant_wear() or not _machinery() or not await _breach() or not _scar_limit() or not await _field():
		get_tree().quit(1)
		return
	print("Five staged structures, per-site damage, repairs, turret commissioning, breach warning and recovery, depletion, 1×/4× haul tracks, capped wreck relief, hidden ore dispatch, dry return, rescout, checkpoint recovery and Titan surface history passed")
	get_tree().quit(0)
