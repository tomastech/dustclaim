class_name UnitRenderer
extends Node3D

const STEP: float = 0.10
const LENGTH: int = 6
const SHARD_LIMIT: int = 96
const CHIP_LIMIT: int = 72
const DUST_LIMIT: int = 48
const SPALL_LIMIT := 36
enum Surface { SAND, BASALT, SILICA, BREACH }
const Foundry = preload("res://assets/models/kharos/Foundry.gd")
var _loaders: Dictionary = {}

class Batch extends MultiMeshInstance3D:
	var count: int = 0
	var poses: Array[Transform3D] = []
	var custom: PackedColorArray = []

	func _init(shape: Mesh, skin: ShaderMaterial = null, tinted := false) -> void:
		multimesh = MultiMesh.new()
		multimesh.transform_format = MultiMesh.TRANSFORM_3D
		multimesh.use_custom_data = skin != null
		multimesh.use_colors = skin != null or tinted
		multimesh.mesh = shape
		material_override = skin if skin else SilicaTrim.material()

	func put(pose: Transform3D, state: Color = Color.TRANSPARENT) -> void:
		if count == poses.size():
			poses.resize(nearest_po2(count + 1))
			if multimesh.use_colors:
				custom.resize(poses.size())
		poses[count] = pose
		if not custom.is_empty():
			custom[count] = state
		count += 1

	func flush() -> void:
		if count > multimesh.instance_count:
			multimesh.instance_count = poses.size()
			# Compatibility packs custom data beside instance colour. Keep the trim multiplier neutral.
			if multimesh.use_custom_data:
				for i: int in multimesh.instance_count:
					multimesh.set_instance_color(i, Color.WHITE)
		for i: int in count:
			multimesh.set_instance_transform(i, poses[i])
			if multimesh.use_custom_data:
				multimesh.set_instance_custom_data(i, custom[i])
			elif multimesh.use_colors:
				multimesh.set_instance_color(i, custom[i])
		if multimesh.visible_instance_count != count:
			multimesh.visible_instance_count = count
		count = 0


var batches: Dictionary = {}
var silhouettes: Dictionary = {}
var _selection: ShaderMaterial
var dust: Batch
var spall: Batch
var kharos_primed: bool = false
var debris: Batch
var pod: Batch
var rotor: Batch
var drop_shadow: Batch
var chips: Batch
var loads: Batch
var bedding: Batch
var flash: OmniLight3D = OmniLight3D.new()
var _skin: ShaderMaterial
var _scatters: Array[Dictionary] = []


func _ready() -> void:
	var grain: BoxMesh = BoxMesh.new()
	grain.size = Vector3(0.42, 0.18, 0.31)
	var puff: SurfaceTool = SurfaceTool.new()
	puff.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i: int in 4:
		var turn: Basis = Basis(Vector3.UP, i * 1.8).rotated(Vector3.RIGHT, i * 0.61)
		puff.append_from(grain, 0, Transform3D(turn, Vector3(i * 0.74 - 1.11, i % 2 * 0.17, sin(i * 4.0) * 0.23)))
	var wake: ShaderMaterial = ShaderMaterial.new()
	wake.shader = preload("res://scripts/world/WheelWake.gdshader")
	wake.set_shader_parameter("grain_map", KharosTerrain._grain)
	wake.render_priority = -95
	dust = Batch.new(QuadMesh.new(), wake)
	dust.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(dust)
	bedding = Batch.new(SilicaTrim.paint(puff.commit(), 15))
	bedding.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(bedding)
	chips = Batch.new(null)
	var crystal: StandardMaterial3D = SilicaTrim.material().duplicate() as StandardMaterial3D
	crystal.emission_enabled = true
	crystal.emission_energy_multiplier = 0.38
	chips.material_override = crystal
	chips.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(chips)
	loads = Batch.new(null)
	loads.material_override = crystal
	loads.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(loads)
	var plate: BoxMesh = BoxMesh.new()
	plate.size = Vector3(0.55, 0.16, 0.34)
	var scrap: SurfaceTool = SurfaceTool.new()
	scrap.begin(Mesh.PRIMITIVE_TRIANGLES)
	scrap.append_from(SilicaTrim.paint(plate, 0), 0, Transform3D.IDENTITY)
	var rim: Transform3D = Transform3D(Basis.from_scale(Vector3(0.28, 1.1, 1.1)), Vector3.RIGHT * 0.15)
	scrap.append_from(SilicaTrim.paint(plate, 8), 0, rim)
	debris = Batch.new(scrap.commit())
	pod = Batch.new(RelayModels.wreck_pod())
	rotor = Batch.new(RelayModels.wreck_rotor())
	drop_shadow = Batch.new(PlaneMesh.new())
	var stain: GradientTexture2D = GradientTexture2D.new()
	stain.gradient = Gradient.new()
	stain.gradient.colors = PackedColorArray([Color("110e1ed4"), Color("110e1e00")])
	stain.fill = GradientTexture2D.FILL_RADIAL
	stain.fill_from = Vector2(0.5, 0.5)
	stain.fill_to = Vector2(0.5, 0)
	var shade: StandardMaterial3D = StandardMaterial3D.new()
	shade.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	shade.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	shade.albedo_texture = stain
	drop_shadow.material_override = shade
	for batch: Batch in [debris, pod, rotor, drop_shadow]:
		batch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(batch)
	flash.name = "WreckLight"
	flash.light_color = Color("ffac60")
	flash.omni_range = 9.0
	flash.omni_attenuation = 0.9
	flash.shadow_enabled = false
	flash.hide()
	add_child(flash)


# Compile the first-use WebGL variants behind the opaque landing menu.
func prime(ops: FieldOperations, landing: bool = false) -> void:
	var bot: UnitBase = ops.game.rover
	var pose: Transform3D = bot.transform * bot.rig.transform
	_silhouette(bot, pose, ops.vision.mask)
	for group: Batch in silhouettes.values():
		group.flush()
	chips.multimesh.mesh = bedding.multimesh.mesh
	var samples: Array[Batch] = [dust, bedding, chips, drop_shadow]
	# Campaign state starts on deployment. Use the covered landing's destination here.
	var kharos: bool = landing or (ops.game.setup.campaign and ops.game.setup.destination == 0)
	if kharos:
		kharos_primed = true
		if not spall:
			spall = _splinter()
		samples.append_array([spall, debris])
		flash.position = bot.position + Vector3.UP * 2.35
		flash.show()
	for sample: Batch in samples:
		sample.put(pose, Color.WHITE)
		sample.flush()
	var panel: MeshInstance3D = MeshInstance3D.new()
	panel.mesh = bot.rig.hull
	panel.material_override = SilicaTrim.weathered()
	panel.transform = pose
	add_child(panel)
	# Compile Kharos commissioning and discharge programs behind the opening art.
	var enamel := ShaderMaterial.new()
	enamel.shader = preload("res://assets/models/kharos/Enamel.gdshader")
	enamel.set_shader_parameter("palette", SilicaTrim.material().albedo_texture)
	var sample_hull := MeshInstance3D.new()
	sample_hull.mesh = panel.mesh
	sample_hull.material_override = enamel
	panel.add_child(sample_hull)
	var strata := ShaderMaterial.new()
	strata.shader = preload("res://scripts/world/Strata.gdshader")
	strata.set_shader_parameter("grain", KharosTerrain._grain)
	strata.set_shader_parameter("fault", KharosTerrain._joints)
	var crag := MeshInstance3D.new()
	crag.mesh = panel.mesh
	crag.material_override = strata
	panel.add_child(crag)
	var arm := HarvesterAI._coupler(bot.rig)
	await RenderingServer.frame_post_draw
	if kharos:
		flash.hide()
		# WebGL needs both lit and ordinary materials before the first battle.
		if landing or ops.game.setup.visible:
			await RenderingServer.frame_post_draw
	# Immediate landfall may already have replaced the rover rig.
	if is_instance_valid(arm):
		arm.queue_free()
	panel.queue_free()
	for sample: Batch in samples:
		sample.flush()
	for group: Batch in silhouettes.values():
		group.flush()


func _vehicle_material() -> ShaderMaterial:
	if not _skin:
		_skin = SilicaTrim.weathered()
	return _skin


func _put(mesh: Mesh, pose: Transform3D, state: Color = Color(0, 0, 0, -1)) -> void:
	var group: Batch = batches.get(mesh)
	if not group:
		group = Batch.new(mesh, _vehicle_material() if state.a >= 0.0 else null)
		batches[mesh] = group
		add_child(group)
	group.put(pose, state)


func _silhouette(bot: UnitBase, chassis: Transform3D, survey: ImageTexture, shell: Mesh = null) -> void:
	var rig: RelayModels = bot.rig
	var hull: Mesh = shell if shell else rig.hull
	var roof: float = (chassis * hull.get_aabb()).end.y
	var mount: Transform3D
	if rig.gun_mesh:
		mount = chassis * rig._turret_head.transform
		roof = maxf(roof, (mount * rig.gun_mesh.get_aabb()).end.y)
	elif bot.code == "CrawlerHarvester":
		roof = maxf(roof, chassis.origin.y + 2.5)
	if not _selection:
		_selection = ShaderMaterial.new()
		_selection.shader = preload("res://scripts/world/Selection.gdshader")
		_selection.render_priority = -98
		_selection.set_shader_parameter("survey", survey)
	for mesh: Mesh in [hull, rig.gun_mesh]:
		if not mesh:
			continue
		var group: Batch = silhouettes.get(mesh)
		if not group:
			group = Batch.new(mesh, _selection)
			group.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			silhouettes[mesh] = group
			add_child(group)
		var deck: bool = mesh == rig.gun_mesh
		group.put(mount if deck else chassis, Color(roof + 0.05, float(deck), 0.0))


func sync(units: Array[UnitBase], camera: Camera3D, viewport: Vector2, delta: float) -> void:
	var view: Transform3D = camera.global_transform.affine_inverse()
	var bounds: Vector2 = viewport * (camera.size * 0.5 / maxf(1, viewport.y)) + Vector2(8, 8)
	var ops: FieldOperations = get_parent() as FieldOperations
	var detail := smoothstep(5.0, 20.0, viewport.y / camera.size)
	var kharos := FieldOperations.kharos()
	if kharos and ops and ops.battle:
		for bot: UnitBase in units:
			if not bot._rolling:
				continue
			var eye := view * bot.position
			if bot.visible and bot.rig.visible and absf(eye.x) <= bounds.x and absf(eye.y) <= bounds.y:
				bot._settle(delta, detail)
			elif delta > 0.0:
				bot._forget_travel()
		# The chassis moved after the simulation sampled the gun. Refit the live ray
		# to the same contact without firing, changing barrels or advancing time.
		for shot: Dictionary in ops.battle.shots:
			if is_instance_valid(shot.source) and shot.source._rolling and is_instance_valid(shot.rig):
				shot.rig.track(shot.contact)
				shot.rig.recoil(shot.life / shot.duration)
				shot.muzzle = shot.rig.muzzle()
	for i: int in units.size():
		var bot: UnitBase = units[i]
		if bot.wear_seed < 0:
			# Bind the wear pattern to the vehicle, independent of visibility and batch ordering.
			bot.wear_seed = fposmod((i + 1) * 0.61803398875, 1.0)
		if not bot.visible or not bot.rig.visible:
			if not bot.trail.is_empty():
				bot.trail.clear()
			continue
		var eye: Vector3 = view * bot.position
		if absf(eye.x) > bounds.x or absf(eye.y) > bounds.y:
			if not bot.trail.is_empty() and (delta > 0.0 or not OrbitUI.motion or not ops.spotted(bot)):
				bot.trail.clear()
			continue
		var mesh: Mesh = bot.rig.hull
		if mesh:
			if kharos and bot.code == "CrawlerHarvester":
				var livery := bot.rig.team
				if not _loaders.has(livery):
					var builder := Foundry.new()
					_loaders[livery] = builder.field_crawler(livery)
					builder.free()
				mesh = _loaders[livery][0]
			var chassis: Transform3D = bot.transform * bot.rig.transform
			var state: Color = Color(bot.wheel_phase.x, bot.wheel_phase.y, clampf(1.0 - bot.hp / bot.maximum, 0.0, 1.0), bot.wear_seed)
			_put(mesh, chassis, _contact_heat(bot, state) if kharos and bot._hurt > 0.0 else state)
			if ops and bot.faction.is_empty() and bot.hp > 0.0 and not bot.carrier and not bot.hostile() and bot in ops.squad.members \
					and ops.vision.sees(bot.pos) and not ops.game.terrain.clear_ground(bot.pos, 14.0):
				_silhouette(bot, chassis, ops.vision.mask, mesh)
			if bot.rig.gun_mesh:
				_put(bot.rig.gun_mesh, chassis * bot.rig._turret_head.transform, state)
			elif bot.code == "CrawlerHarvester" and ops:
				_crawler(ops, bot, chassis)
		var rolling: bool = not bot._rolling or delta == 0.0 or bot._ground_speed > 0.0
		if rolling and bot.trailing and bot.speed > 1.0 and OrbitUI.motion and not bot.air and not bot.carrier and ops.spotted(bot):
			_trail(bot, camera, delta)
		elif not bot.trail.is_empty():
			bot.trail.clear()
			bot.trail_age = 0.0
	chips.flush()
	loads.flush()
	if ops and ops.convoys:
		for ship: FreightConvoy in ops.convoys.ships:
			if not ship.visible:
				continue
			var eye: Vector3 = view * ship.position
			if absf(eye.x) <= bounds.x and absf(eye.y) <= bounds.y:
				ship.draw_running_gear()
	var peak: float = 0.0
	var center: Vector2
	if OrbitUI.motion and ops and ops.battle:
		var hazard: SeismicLeviathan = ops.hazard
		if (hazard.warning > 0 or hazard.breach > 0) and ops.vision.sees(hazard.center):
			_heave(ops, hazard, view * hazard.position, bounds)
		for b: BuildingBase in ops.grid.buildings:
			if b.model is Foundry and b.model.construction_stage >= 2:
				_seat(ops, b.model, view * b.position, bounds)
			elif b.remaining > 0.0:
				_bed(ops, b.world_pos, b.code, b.model.seat_age, view * b.position, bounds)
		for site: Dictionary in ops.industry.sites:
			if site.remaining > 0.0 and site.model.visible:
				_bed(ops, site.pos, site.code, site.model.seat_age, view * site.model.position, bounds)
		# Reserve the distinctive parts first so a crowded volley cannot spend every slot on chips.
		var parts: int = 0
		for event: Dictionary in ops.battle.reactions:
			if not event.destroyed or not ops.vision.sees(event.point):
				continue
			var eye: Vector3 = view * Vector3(event.origin)
			if absf(eye.x) <= bounds.x and absf(eye.y) <= bounds.y:
				if event.height >= 5.0:
					if parts + pod.count + rotor.count <= SHARD_LIMIT - 2:
						_air_wreck(ops, event)
				else:
					_scatters.append(event)
					if event.has("wreck") and parts + pod.count + rotor.count < SHARD_LIMIT and _ground_wreck(ops, event):
						parts += 1
				if event.has("housing"):
					_collapse(ops, event)
				# One shared light keeps simultaneous kills from stacking exposure.
				var age: float = event.age
				if event.height >= 5.0:
					age -= CombatUnitAI.AIR_FALL
				var pulse: float = smoothstep(0.0, 0.055, age) * (1.0 - smoothstep(0.07, 0.36, age))
				if pulse > peak:
					peak = pulse
					center = event.point
		var available: int = SHARD_LIMIT - parts - pod.count - rotor.count
		if kharos and detail > 0.25:
			for event: Dictionary in _scatters:
				if not event.has("shell") or event.age >= 0.76 or available <= 0:
					continue
				var lean := smoothstep(0.06, 0.40, event.age)
				var drop := smoothstep(0.26, 0.76, event.age)
				var pose: Transform3D = event.pose
				pose = pose.rotated_local(Vector3.FORWARD, (-0.46 if event.angle > PI else 0.46) * lean)
				pose.origin.y -= lean * 0.48 + drop * 3.4
				_put(event.shell, pose, Color(0, 0, 1, event.angle / TAU))
				available -= 1
		for event: Dictionary in _scatters:
			if debris.count >= available:
				break
			_fragments(ops, event, available)
		_scatters.clear()
		if kharos and detail > 0.0 and not ops.battle.reactions.is_empty():
			_contacts(ops, camera, view, bounds, detail, mini(SPALL_LIMIT, available - debris.count))
	var energy: float = 4.0 * peak * smoothstep(3.0, 20.0, viewport.y / camera.size)
	if energy > 0.01:
		flash.position = ops.game.ground(center) + Vector3.UP * 2.35
		flash.light_energy = energy
		flash.show()
	else:
		flash.hide()
	for group: Batch in silhouettes.values():
		group.flush()
	for group: Batch in batches.values():
		group.flush()
	dust.flush()
	if spall:
		spall.flush()
	bedding.flush()
	debris.flush()
	pod.flush()
	rotor.flush()
	drop_shadow.flush()


func _heave(ops: FieldOperations, hazard: SeismicLeviathan, eye: Vector3, bounds: Vector2) -> void:
	if absf(eye.x) > bounds.x or absf(eye.y) > bounds.y:
		return
	var eruption: bool = hazard.breach > 0
	var age: float = SeismicLeviathan.BREACH - hazard.breach if eruption else 3.2 - hazard.warning
	if age < 0.0 or age > 1.5 and eruption:
		return
	for i: int in 16:
		var phase: float = (age - (i % 5) * 0.04) / (1.3 if eruption else 0.78)
		if not eruption:
			phase = fposmod(phase, 1.42)
		if phase <= 0.0 or phase >= 1.0:
			continue
		var angle: float = i * 2.4
		var push: float = 3.6 * phase if eruption else 1.4 * phase + sin(i) * 1.1
		var point: Vector2 = hazard.center + Vector2.from_angle(angle) * (3.4 + push)
		if not ops.vision.sees(point) or ops.grid.basalt(ops.grid.cell_at(point)):
			continue
		var lift: float = phase * (1.0 - phase) * (7.2 if eruption else 1.7)
		var grain: Vector3 = ops.game.ground(point) + Vector3.UP * lift
		var width: float = sin(PI * phase) * (0.53 if eruption else 0.26)
		bedding.put(Transform3D(Basis(Vector3.UP, -angle + 1.57).scaled(Vector3.ONE * width), grain))


func _collapse(ops: FieldOperations, event: Dictionary) -> void:
	var point: Vector2 = event.point
	if ops.grid.at(ops.grid.cell_at(point)):
		event.erase("housing")
		return
	for site: Dictionary in ops.industry.sites:
		if site.pos.distance_squared_to(point) < 16.0:
			event.erase("housing")
			return
	var edge: Vector3 = Vector3.RIGHT.rotated(Vector3.UP, event.angle)
	var drop: float = smoothstep(0.0, 0.42, event.age)
	var settle: float = smoothstep(0.63, CombatUnitAI.BLAST_TIME, event.age)
	var sink: float = 1.15 * drop + 3.65 * settle
	var origin: Vector3 = ops.game.ground(point) + edge * 0.52 * drop - Vector3.UP * sink
	_put(event.housing, Transform3D(Basis(Vector3.UP.cross(edge), 0.31 * drop), origin))


func _seat(ops: FieldOperations, model: Foundry, eye: Vector3, bounds: Vector2) -> void:
	var commissioning := model.construction_stage == 4
	var age: float = 0.85 - model._charge if commissioning else model.seat_age
	if age < -0.000001 or age >= 0.85 or absf(eye.x) > bounds.x or absf(eye.y) > bounds.y:
		return
	var mill := model.model_name == "SilicaRefinery"
	var face := ops.game.camera.global_basis
	var wind := ops.game.terrain.wind
	for side: int in [-1, 1]:
		var point := model.global_position
		if model.construction_stage >= 3:
			point += Vector3(1.76 * side, 5.7 if commissioning else 2.45, -1.21) if mill else Vector3(2.15 * side, 5.72 if commissioning else 0.7, -1.26)
		else:
			point += Vector3(0.9 * side, 2.5, 0.61) if mill else Vector3(1.66 * side, 1.86, 0.0)
		for i: int in 3:
			if dust.count >= DUST_LIMIT * 2:
				return
			var t := (age + 0.02 - i * 0.06) / 0.74
			if t <= 0.0 or t >= 1.0:
				continue
			var center := point + Vector3(wind.x, 2.1 if commissioning else 0.43, wind.y) * t
			center.x += side * t * (0.25 if commissioning else 0.87)
			if not ops.vision.sees(Vector2(center.x, center.z)):
				continue
			if not commissioning and i == 0 and bedding.count < DUST_LIMIT:
				var flecks := Basis(Vector3.UP, side * t).scaled(Vector3.ONE * 0.21 * (1.0 - t))
				bedding.put(Transform3D(flecks, center))
			var span := 0.98 + t * 1.64
			var color := Color("b8e4de") if commissioning else Color("f6ca92")
			color.a = 0.63 * (1.0 - t)
			dust.put(Transform3D(face.scaled_local(Vector3(span, span * 0.78, 1.0)), center), color)


func _bed(ops: FieldOperations, point: Vector2, code: String, age: float, eye: Vector3, bounds: Vector2) -> void:
	if absf(eye.x) > bounds.x or absf(eye.y) > bounds.y or not ops.vision.sees(point):
		return
	if age < -0.000001 or age > 0.98:
		return
	var reach: float = ops.grid.footprint(code)
	for i: int in 8:
		if bedding.count >= DUST_LIMIT:
			return
		var phase: float = (age + 0.016 - (i % 3) * 0.06) / 0.86
		if phase <= 0.0 or phase >= 1.0:
			continue
		var normal: Vector2 = Vector2.RIGHT.rotated(floori(i / 2.0) * PI * 0.5)
		var corner: Vector2 = normal.orthogonal() * (1.0 if i % 2 else -1.0)
		var p: Vector2 = point + normal * (reach + phase * 1.1) + corner * (reach - 0.74)
		p += ops.game.terrain.wind * phase * 0.46
		if not ops.vision.sees(p):
			continue
		var center: Vector3 = ops.game.ground(p) + Vector3.UP * (0.08 + 1.4 * phase * (1.0 - phase))
		var scale_m: float = sin(PI * phase) * 0.37
		bedding.put(Transform3D(Basis(Vector3.UP, -normal.angle() + 1.3).scaled(Vector3.ONE * scale_m), center))


func _crawler(ops: FieldOperations, bot: UnitBase, chassis: Transform3D) -> void:
	var working: bool = bot.digging() and ops.vision.sees(bot.pos)
	var mining := OrbitUI.motion and working
	var phase := fposmod(bot.cargo, 4.0) * 0.25
	if bot._rolling:
		if working:
			# Shorten a partial last stroke to the remaining material in sight.
			var stroke := phase * 4.0
			phase = stroke / minf(4.0, stroke + ops.patches[bot.mine])
		_loader_tool(ops, bot, chassis, working, phase)
	else:
		var bite: float = sin(phase * PI) if mining else 0.0
		var scoop := Transform3D(Basis(Vector3.RIGHT, -deg_to_rad(12) * bite), RelayModels.SCOOP_HINGE)
		_put(RelayModels.scoop_mesh, chassis * scoop)
	if bot.cargo <= 0.0:
		return
	var crystals: MultiMeshInstance3D = ops.game.terrain.get_node_or_null("AetherSilica") as MultiMeshInstance3D
	if not crystals:
		return
	if chips.multimesh.mesh != crystals.multimesh.mesh:
		chips.multimesh.mesh = crystals.multimesh.mesh
		loads.multimesh.mesh = crystals.multimesh.mesh
		(chips.material_override as StandardMaterial3D).emission = KharosTerrain.MINERALS[KharosTerrain.biome]
	var fill: float = bot.cargo_ratio() * 5.0
	for i: int in ceili(fill):
		var center: Vector3 = Vector3((i - 2) * 0.4, 1.38, 0.5 + (i % 2) * 0.56)
		var height: float = (0.62 + i * 0.07) * clampf(fill - i, 0.22, 1.0)
		var tilt: Basis = Basis(Vector3(0.13, 0.0, -0.22).normalized(), 0.25)
		loads.put(chassis * Transform3D(tilt.scaled_local(Vector3(2.0, height, 2.0)), center))
	if mining:
		_extract(ops, bot, phase)


func _loader_tool(ops: FieldOperations, bot: UnitBase, chassis: Transform3D, working: bool, phase: float) -> void:
	var kit: Array[Mesh] = _loaders[bot.rig.team]
	var hinge := RelayModels.SCOOP_HINGE
	var bucket := Transform3D(Basis.IDENTITY, hinge)
	if working:
		var seam := ops.vein(bot.mine)
		var face := ops.game.ground(seam) + Vector3.UP * ops.game.terrain.extraction_height(bot.mine)
		var contact := chassis.affine_inverse() * face
		var t := phase if OrbitUI.motion else 0.4
		# Hold the teeth against the face for a complete 4x frame at 30 Hz.
		var reach := smoothstep(0.08, 0.28, t) * (1.0 - smoothstep(0.54, 0.85, t))
		var lift := smoothstep(0.50, 0.67, t) * (1.0 - smoothstep(0.72, 0.97, t))
		var press := smoothstep(0.0, 0.09, t) * (1.0 - smoothstep(0.49, 0.62, t))
		bucket.basis = Basis(Vector3.RIGHT, deg_to_rad(32.0 * lift - 12.0 * press))
		bucket.origin = hinge.lerp(contact - bucket.basis * Foundry.BITE, reach)
		bucket.origin.y += lift * 0.57
		var shaft := bucket.origin - hinge
		if shaft.length_squared() > 0.0004:
			var back := -shaft.normalized()
			var right := Vector3.RIGHT.slide(back).normalized()
			var arm := Basis(right, back.cross(right), -shaft)
			_put(kit[2], chassis * Transform3D(arm, hinge))
	_put(kit[1], chassis * bucket)


func _extract(ops: FieldOperations, bot: UnitBase, stroke: float) -> void:
	var seam: Vector2 = ops.vein(bot.mine)
	var origin: Vector3 = ops.game.ground(seam) + Vector3.UP * ops.game.terrain.extraction_height(bot.mine)
	var bin: Vector3 = bot.rig.to_global(Vector3(0, 1.7, 0.79)) if bot._rolling else bot.to_global(Vector3(0, 1.7, 0.79))
	var lateral: Vector3 = origin.direction_to(bin).cross(Vector3.UP)
	for i: int in 4:
		if chips.count >= CHIP_LIMIT:
			return
		# Cargo is the clock. Pausing the field also arrests every chip in flight.
		var phase: float = fposmod(bot.cargo * 0.27 + i * 0.25, 1.0)
		if bot._rolling:
			phase = (stroke - 0.35 - i * 0.034) / 0.53
			if phase <= 0.0 or phase >= 1.0:
				continue
		var arc: float = phase * (1.0 - phase) * 4.0
		var center: Vector3 = origin.lerp(bin, phase) + lateral * (i - 1.5) * 0.21 * arc
		if not ops.vision.sees(Vector2(center.x, center.z)):
			continue
		center.y = maxf(center.y + arc * (2.05 + i * 0.19), ops.game.terrain.height_at(center.x, center.z) + 0.16)
		var spin: Basis = Basis(Vector3(1, 0, 1).normalized(), phase * 7.0 + i * 2.1)
		var width: float = 0.82 + 0.21 * (i % 2)
		chips.put(Transform3D(spin.scaled_local(Vector3(width, 0.48, width) * minf(1.0, arc * 3.0)), center))


func _air_wreck(ops: FieldOperations, event: Dictionary) -> void:
	var age: float = event.age
	var t: float = minf(1.0, age / CombatUnitAI.AIR_FALL)
	var contact: float = maxf(0.0, age - CombatUnitAI.AIR_FALL)
	var bounce: float = minf(1.0, contact / 0.23)
	var hop: float = 4.0 * bounce * (1.0 - bounce)
	var slide: float = 1.0 - (1.0 - bounce) * (1.0 - bounce)
	var sink: float = smoothstep(0.40, CombatUnitAI.AIR_END - CombatUnitAI.AIR_FALL, contact)
	var side: Vector2 = Vector2.from_angle(event.angle)
	var point: Vector2 = event.point + side * (0.34 * slide + 0.84 * (1.0 - t))
	if ops.vision.sees(point):
		var up: Vector3 = ops.game.ground_normal(point)
		var floor_m: Vector3 = ops.game.ground(point)
		var rest: Basis = Basis(Quaternion(Vector3.UP, up)) * Basis(Vector3.UP, -event.angle)
		var spin: Basis = Basis(Vector3.RIGHT, (t - 1.0) * 7.6 + hop * 0.41)
		var height: float = 0.54 + hop * 0.24 - sink * 1.4
		var engine: Vector3 = floor_m + up * height + Vector3.UP * ((event.height - 0.54) * (1.0 - t * t))
		pod.put(Transform3D(rest * spin, engine))
		var span: float = (1.92 - t * t * 0.73) * (1.0 - sink)
		drop_shadow.put(Transform3D(rest.scaled_local(Vector3(span, 1, span * 0.85)), floor_m + up * 0.08))
	point = event.point - side * (0.48 + 1.02 * t + slide * 0.38)
	if ops.vision.sees(point):
		var up: Vector3 = ops.game.ground_normal(point)
		var turn: Basis = Basis(Quaternion(Vector3.UP, up)) * Basis(Vector3.UP, -event.angle + 9.0 * t + 0.52 * slide)
		var tilt: Basis = Basis(Vector3.RIGHT, (t - 1.0) * 4.4 - hop * 0.28)
		var blade: Vector3 = ops.game.ground(point) + up * (0.20 + hop * 0.18 - sink * 0.94)
		blade.y += (event.height + 0.15) * (1.0 - t * t) + 1.6 * t * (1.0 - t)
		rotor.put(Transform3D(turn * tilt, blade))


func _ground_wreck(ops: FieldOperations, event: Dictionary) -> bool:
	var part: Mesh = RelayModels.wreck_part(event.wreck, event.team)
	var weight: float = event.intensity
	var flight: float = lerpf(0.66, 0.43, weight)
	var t: float = minf(1.0, event.age / flight)
	var bounce: float = clampf((event.age - flight) / 0.19, 0.0, 1.0)
	var hop: float = 4.0 * bounce * (1.0 - bounce) * (0.32 - 0.22 * weight)
	var sink: float = smoothstep(0.91, CombatUnitAI.BLAST_TIME, event.age)
	var side: float = -PI * 0.5 if event.wreck == "CrawlerHarvester" else (PI if event.angle > PI else 0.0)
	var ray: Vector2 = Vector2.from_angle(side - event.heading + 0.38 * sin(event.angle))
	var point: Vector2 = event.point + ray * (t * (3.45 - 1.58 * weight) + 0.38 * bounce * (2.0 - bounce))
	if not ops.vision.sees(point):
		return false
	var up: Vector3 = ops.game.ground_normal(point)
	var rest: Basis = Basis(Quaternion(Vector3.UP, up)) * Basis(Vector3.UP, event.heading + sin(event.angle))
	var spin: Basis = Basis(Vector3(0.93, 0.28, 0.21).normalized(), (t - 1.0) * (8.5 - 5.2 * weight) + hop)
	var floor_m: Vector3 = ops.game.ground(point)
	var bounds: AABB = part.get_aabb()
	var base: float = -bounds.position.y
	var center: Vector3 = floor_m + up * (base + hop - sink * (bounds.size.y + 0.45))
	center.y += (event.height - base) * (1.0 - t) + 0.5 * 32.0 * flight * flight * t * (1.0 - t)
	_put(part, Transform3D(rest * spin, center), Color(0, 0, 0.83, event.angle / TAU))
	var span: float = (1.45 + weight * 1.6) * (1.0 - sink)
	drop_shadow.put(Transform3D(rest.scaled_local(Vector3(span, 1.0, span * 0.8)), floor_m + up * 0.08))
	return true


func _fragments(ops: FieldOperations, event: Dictionary, available: int) -> void:
	var age: float = event.age
	var mass: float = (0.6 + 0.65 * event.intensity) * (1.0 - smoothstep(0.66, CombatUnitAI.BLAST_TIME, age))
	var vehicle: bool = event.has("wreck")
	var count: int = 5 + roundi(7.0 * event.intensity) if vehicle else 9
	for i: int in range(1 if vehicle else 0, count):
		if debris.count >= available:
			return
		var ray: Vector2 = Vector2.from_angle(event.angle + i * 2.4)
		var flight: float = CombatUnitAI.AIR_FALL if i == 0 else 0.40 + (i % 5) * 0.11
		var time: float = minf(1.0, age / flight)
		var travel: float = 0.0 if i == 0 else time * (2.1 + (i % 4) * 0.96)
		var point: Vector2 = event.point + ray * travel
		if i != 0:
			point += ops.game.terrain.wind * flight * time * time * 0.13
		if not ops.vision.sees(point):
			continue
		var position_m: Vector3 = ops.game.ground(point)
		position_m.y += 0.12 + event.height * (1.0 - time * time)
		if i != 0:
			position_m.y += (4.0 + i % 4) * time * (1.0 - time)
		var rotation_m: Basis = Basis(Vector3(ray.x, 0.0, ray.y), time * (7.0 + i))
		var radius: float = mass * (1.7 if i == 0 else 0.62 + (i % 3) * 0.26)
		debris.put(Transform3D(rotation_m.scaled(Vector3.ONE * radius), position_m))


# Keep wheel fractions intact. Vehicle.gdshader reads the whole turns as
# sixteen hull sectors and eight steps of heat, on the struck hull only.
func _contact_heat(bot: UnitBase, state: Color) -> Color:
	if not OrbitUI.motion or not bot._impact_origin.is_finite() or not bot.game.ops.vision.sees(bot._impact_origin):
		return state
	var age := CombatUnitAI.HIT_TIME - bot._hurt
	var heat := roundi(bot._impact_power * 8.0 * (1.0 - smoothstep(0.01, 0.21, age)))
	if heat > 0:
		var front := bot._impact_axis.cross(Vector3.UP)
		state.r += posmod(roundi(atan2(-front.z, -front.x) * 16.0 / TAU), 16)
		state.g += heat + 1
	return state


func _surface(ops: FieldOperations, point: Vector2) -> Surface:
	if ops.game.terrain.is_basalt(point):
		return Surface.BASALT
	for i: int in ops.game.terrain.ore_tips.size():
		if ops.game.terrain.ore_tips[i] > 0.0 and point.distance_squared_to(ops.vein(i)) < 5.76 and ops.vision.sees(ops.vein(i)):
			return Surface.SILICA
	return Surface.SAND


func _splinter() -> Batch:
	var shard := CylinderMesh.new()
	shard.top_radius = 0.17
	shard.bottom_radius = 0.54
	shard.height = 1.0
	shard.radial_segments = 4
	shard.rings = 0
	var stone := StandardMaterial3D.new()
	stone.vertex_color_use_as_albedo = true
	stone.vertex_color_is_srgb = true
	var pool := Batch.new(shard, null, true)
	pool.material_override = stone
	pool.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(pool)
	return pool


func _contacts(ops: FieldOperations, camera: Camera3D, view: Transform3D, bounds: Vector2, detail: float, limit: int) -> void:
	var seen := {}
	var clouds := dust.count + (18 if detail < 0.45 else 36)
	for i: int in range(ops.battle.reactions.size() - 1, -1, -1):
		var hit: Dictionary = ops.battle.reactions[i]
		var eye: Vector3 = view * Vector3(hit.origin)
		if absf(eye.x) > bounds.x or absf(eye.y) > bounds.y or seen.has(hit.origin) or not ops.vision.sees(hit.point):
			continue
		seen[hit.origin] = true
		var air: bool = hit.height >= 5.0
		var age: float = hit.age
		var strength: float = hit.intensity
		var surface := Surface.SAND
		var origin: Vector3 = hit.origin
		var hull := is_instance_valid(hit.get("victim"))
		var site := false
		if hit.destroyed:
			if air:
				age -= CombatUnitAI.AIR_FALL
			if age < 0.0 or age > 0.64:
				continue
			origin = ops.game.ground(hit.point) + Vector3.UP * 0.1
			site = hit.has("housing")
		elif not hull:
			var building: BuildingBase = ops.grid.at(ops.grid.cell_at(hit.point))
			site = building and building.world_pos == hit.point
			if site and building.model.construction_stage >= 3:
				var socket := building.model.get_node_or_null("Hit") as Marker3D
				if socket:
					origin = socket.global_position
			elif not site and hit.height > 1.5:
				site = true
		if not air or hit.destroyed:
			surface = Surface.BREACH if site else _surface(ops, hit.point)
		var directed: bool = hit.has("attacker") and ops.vision.sees(hit.attacker)
		var normal: Vector2 = hit.point.direction_to(hit.attacker) if directed else Vector2.ZERO
		if hull:
			origin += Vector3(normal.x, 0, normal.y) * 0.93
		if not hit.destroyed and (site or (hull and strength > 0.48)):
			_smudge(ops, camera, origin, age, strength, site, clouds)
		if not air or hit.destroyed:
			if surface == Surface.SAND and (hit.destroyed or strength >= 0.35):
				_sand(ops, camera, hit, normal, age, detail, clouds)
		if limit <= 0 or (spall and spall.count >= limit):
			continue
		if not hit.destroyed and (hull or site):
			_throw(ops, origin, normal, hit, age, Surface.BREACH, detail, limit, site)
		if (not air or hit.destroyed) and surface in [Surface.BASALT, Surface.SILICA] and (hit.destroyed or strength >= 0.35):
			_throw(ops, ops.game.ground(hit.point) + Vector3.UP * 0.11, Vector2.ZERO, hit, age, surface, detail, limit, false)


func _throw(ops: FieldOperations, origin: Vector3, normal: Vector2, hit: Dictionary, age: float, surface: Surface, detail: float, limit: int, site: bool) -> void:
	var metal := surface == Surface.BREACH
	var silica := surface == Surface.SILICA
	var strength: float = hit.intensity
	var phase := age / (0.62 if hit.destroyed else CombatUnitAI.HIT_TIME)
	var count := roundi(detail * (1.4 + (6.0 if site else 4.0) * strength))
	if phase >= 1.0 or count <= 0 or (detail < 0.45 and strength < 0.4):
		return
	if not spall:
		spall = _splinter()
	for j: int in count:
		if spall.count >= limit:
			break
		var axis := Vector2.from_angle(hit.angle + j * 2.4)
		if not normal.is_zero_approx():
			axis = normal.rotated(sin(1.6 + j * 2.4) * 1.12)
		var speed := (1.42 + j % 4 * 0.44 + strength * 0.91) * (1.3 if site else 1.0)
		var delta := axis * speed * phase * (2.0 - phase)
		var point := Vector2(origin.x, origin.z) + delta
		if not ops.vision.sees(point):
			continue
		var height := lerpf(origin.y, ops.game.terrain.height_at(point.x, point.y) + 0.13, phase * phase)
		height += (3.4 + j % 3 + strength * 1.9) * phase * (1.0 - phase)
		var size_m := Vector3(0.16, 0.62, 0.15) if silica else Vector3(0.39, 0.34, 0.45)
		var tint := Color("78f5ea") if silica else Color("524557")
		if metal:
			size_m = Vector3(0.33, 0.51, 0.09) * (1.46 if site else 1.0)
			tint = Color("ffcb73").lerp(Color("372931"), smoothstep(0.0, 0.66 - j % 3 * 0.15, phase))
		size_m *= (0.54 + 0.65 * strength) * (1.0 - smoothstep(0.68, 1.0, phase))
		var spin := Basis(Vector3(axis.y, 0, -axis.x), 0.6 + phase * (6.0 + j))
		spall.put(Transform3D(spin.scaled_local(size_m), Vector3(point.x, height, point.y)), tint)


func _smudge(ops: FieldOperations, camera: Camera3D, origin: Vector3, age: float, strength: float, site: bool, cap: int) -> void:
	for j: int in (3 if site else 1):
		var t := (age - 0.046 * j) / CombatUnitAI.HIT_TIME
		if t < 0.0 or dust.count >= cap:
			return
		var drift := ops.game.terrain.wind * t * t * 1.6
		var point := origin + Vector3(drift.x, t * (2.22 if site else 1.51), drift.y)
		if ops.vision.sees(Vector2(point.x, point.z)):
			var width := (1.25 + 2.78 * t) * (0.54 + 0.7 * strength)
			var pose := camera.global_basis.scaled_local(Vector3(width, width * 1.24, 1))
			var tint := Color("2f242a", 0.91 * (1.0 - smoothstep(0.25, 1.0, age / CombatUnitAI.HIT_TIME)))
			dust.put(Transform3D(pose, point), tint)


func _sand(ops: FieldOperations, camera: Camera3D, hit: Dictionary, normal: Vector2, age: float, detail: float, cap: int) -> void:
	var phase := age / (0.63 if hit.destroyed else CombatUnitAI.HIT_TIME)
	var weight: float = 0.44 + hit.intensity * 0.67
	var count := roundi(detail * (6.0 if hit.destroyed else 4.0))
	for j: int in count:
		if phase >= 1.0 or dust.count >= cap:
			return
		var ray := Vector2.from_angle(hit.angle + j * 2.4)
		if not normal.is_zero_approx():
			ray = normal.rotated((j - 0.5 * (count - 1)) * 0.63)
		var p: Vector2 = hit.point + ray * (0.72 + sqrt(phase) * 3.08 * weight) + ops.game.terrain.wind * age * 0.65
		if not ops.vision.sees(p):
			continue
		var origin := ops.game.ground(p) + Vector3.UP * (0.18 + (2.2 + j % 3) * phase * (1.0 - phase) * weight)
		var width := (1.58 + 2.99 * phase) * weight
		var pose := camera.global_basis.scaled_local(Vector3(width, width * (0.68 + j % 2 * 0.24), 1))
		dust.put(Transform3D(pose, origin), Color("e3b279", 0.87 * (1.0 - phase)))


func _trail(bot: UnitBase, camera: Camera3D, delta: float) -> void:
	bot.trail_age += delta
	if delta > 0.0 and (bot.trail.is_empty() or bot.trail_age >= STEP):
		var rear: float = UnitBase.AXLES[bot.code].z if bot._rolling else 1.85
		var current: Transform3D = bot.transform.translated_local(Vector3.BACK * rear)
		if bot.trail.is_empty() or bot.trail_age >= STEP * LENGTH:
			bot.trail.assign([current])
		else:
			var last: Vector3 = bot.trail[0].origin
			for i: int in floori(bot.trail_age / STEP):
				var sample: Transform3D = current
				sample.origin = last.lerp(current.origin, (i + 1) * STEP / bot.trail_age)
				if bot.trail.size() == LENGTH:
					bot.trail.pop_back()
				bot.trail.push_front(sample)
		bot.trail_age = fmod(bot.trail_age, STEP)
	var biome: int = KharosTerrain.biome
	var tint: Color = KharosTerrain.CREST[biome].lerp(KharosTerrain.LOWLAND[biome], 0.30).lightened(0.24)
	var drive: Vector2 = RelayModels.DRIVES.get(bot.code, Vector2(0.41, 1.21))
	var length: float = clampf(168.0 / camera.size, 2.0, LENGTH)
	var density: float = clampf((bot._ground_speed if bot._rolling else bot.speed) * 0.11, 0.22, 0.62)
	var face: Basis = camera.global_basis
	for i: int in bot.trail.size():
		var age: float = (bot.trail_age / STEP + i) / length
		if age >= 1.0:
			break
		var stamp: Transform3D = bot.trail[i]
		var alpha: float = density * pow(1.0 - age, 1.35)
		for side: int in [-1, 1]:
			var gust: float = sin(stamp.origin.x * 3.1 + stamp.origin.z * 7.7 + side * 2.1)
			var point: Vector3 = stamp * Vector3((drive.y + age * 0.72) * side, 0, 0.23 + age * 0.48 + gust * 0.16)
			var drift: Vector2 = bot.game.terrain.wind * age * (0.6 + gust * 0.21)
			point.x += drift.x
			point.z += drift.y
			if not bot.game.ops.vision.sees(Vector2(point.x, point.z)):
				continue
			point.y = maxf(point.y, bot.game.terrain.height_at(point.x, point.z)) + 0.24 + age * (1.55 - age) * (0.82 + 0.24 * gust)
			var span: float = 1.46 + age * 2.5 + gust * 0.24
			var pose: Transform3D = Transform3D(face.scaled_local(Vector3(span, span * 0.78, 1.0)), point)
			dust.put(pose, Color(tint, alpha))
