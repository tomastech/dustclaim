class_name RelayModels
extends Node3D

const Trim = preload("res://scripts/world/Trim.gd")

const ACCENTS: Array[int] = [7, 9, 8, 11]
const KESTREL_PIVOT: Vector3 = Vector3(0, 2.68, 0.92)
const KESTREL_TIP: Vector3 = Vector3(0, 0, -1.65)
const ROVER_SPACING: float = 0.39
const SCOOP_HINGE: Vector3 = Vector3(0, 0.58, -1.53)
# Rolling radius and lateral distance to the centre of each running gear, in metres.
const DRIVES: Dictionary = {
	"VanguardRover": Vector2(0.41, 1.21),
	"BastionTank": Vector2(0.41, 1.57),
	"KestrelScout": Vector2(0.49, 1.22),
	"CrawlerHarvester": Vector2(0.5, 1.23),
}
static var scoop_mesh: Mesh
static var _wreck_parts: Dictionary = {}
static var _wreck_pod: Mesh
static var _wreck_rotor: Mesh

@export var model_name: String = "CommandCore"
@export_range(0, 9) var team: int = 0

const LIBRARY: String = "res://assets/models/field.res"
static var _loaded: bool = false
static var _frames: Dictionary = {}
static var _hulls: Dictionary = {}
var hull: Mesh
var gun_mesh: Mesh
var _barrel: int = -1
var _bearing: Vector3
var instanced: bool = false
var _mount: Node3D
var _joint: Node3D
var _counter_rotor: Node3D
var _turret_head: Node3D
var _player: AnimationPlayer
var _phase: float = 0.0
var _active: bool = true
var _on_screen: bool = true

const SEATS: Array[float] = [0.0, 0.20, 0.50, 0.78]
const LIFT: float = 0.065
static var _kits: Dictionary = {}
var seat_age: float = 0.0
var construction_stage: int = 4
var _section: int = 0
var _baking: bool = false
var _modules: Array[MeshInstance3D] = []
var _axle: Vector2
var _pivots: PackedVector2Array = []
var _wear: ShaderMaterial


# Keep GPU reads and primitive merging off the frame that places a building.
static func load_library() -> void:
	_loaded = true
	if not ResourceLoader.exists(LIBRARY):
		return
	var bank: Resource = load(LIBRARY)
	_hulls = bank.get_meta("hulls")
	_frames = bank.get_meta("frames")
	var kits: Dictionary = bank.get_meta("kits")
	for key: String in kits:
		var pieces: Array[Mesh] = []
		pieces.assign(kits[key])
		_kits[key] = pieces
	scoop_mesh = bank.get_meta("scoop")


func _fit(parent: Node3D, mesh: Mesh) -> void:
	var part: MeshInstance3D = MeshInstance3D.new()
	part.mesh = mesh
	part.material_override = Trim.material()
	parent.add_child(part)


func _assemble(frame: Dictionary) -> void:
	_mount = self
	if frame.has("weapon"):
		_weapon(frame.weapon)
	elif frame.has("joint"):
		_pivot(Vector3.ZERO)
		_joint.transform = frame.joint
		if frame.has("inner"):
			_mount = Node3D.new()
			_mount.transform = frame.inner
			_joint.add_child(_mount)
	if frame.has("moving"):
		_fit(_mount, frame.moving)
	_fit(self, frame.body)
	_animate_joint()


func _ready() -> void:
	set_process(false)
	if team < 3 and model_name in ["RivalCore", "HostileRover", "HostileTurret"]:
		team = 3
	var path: String = "res://assets/models/%s.glb" % model_name
	if ResourceLoader.exists(path):
		var packed: PackedScene = load(path) as PackedScene
		if packed:
			var model: Node = packed.instantiate()
			add_child(model)
			_turret_head = model.find_child("TurretHead", true, false) as Node3D
			_player = model.find_child("AnimationPlayer", true, false) as AnimationPlayer
			if _player and _player.has_animation("Idle"):
				_player.play("Idle")
			_active = false
			if _player:
				_watch_camera()
			return
	if not _loaded:
		load_library()
	# Instances share both meshes but aim their gun decks independently.
	var key: String = model_name + str(team)
	if instanced and _hulls.has(key):
		hull = _hulls[key][0]
		gun_mesh = _hulls[key][1]
		if gun_mesh:
			_weapon(_hulls[key][2])
		return
	if not instanced:
		var variant: String = "catalog_" + key if get_parent() is SubViewport else key
		if _frames.has(variant):
			_assemble(_frames[variant])
			return
	_generate(key)


func _generate(key: String) -> void:
	_mount = self
	match model_name:
		"CommandCore": _command()
		"Sundial": _sundial()
		"SurveyCache": _cache()
		"ColdStorage": _storage()
		"PrecursorVault": _vault()
		"Mesa": _mesa()
		"ConcreteSlab": _box(Vector3(0, 0.05, 0), Vector3(2, 0.1, 2), 3)
		"GeothermalTap", "SilicaRefinery", "RadarArray", "BotFoundry", "PulseTurret", "HostileTurret": _structure()
		"VanguardRover", "HostileRover": _rover()
		"KestrelScout": _kestrel()
		"BastionTank": _bastion()
		"CrawlerHarvester": _crawler()
		"SpectreSaboteur": _spectre()
		"SkyCraneDrone": _drone()
		"RivalCore": _rival()
		"SeismicLeviathan": _leviathan()
	Trim.merge(self)
	if _turret_head:
		for part: Node3D in _turret_head.get_children():
			part.position -= _turret_head.position
	if _mount != self:
		Trim.merge(_mount)
	if instanced and not _joint:
		hull = _take_mesh(self)
		if not _pivots.is_empty():
			# SurfaceTool.append_from preserves each part's vertex order. Bake pivots once per hull.
			var data: Array = hull.surface_get_arrays(0)
			assert(data[Mesh.ARRAY_VERTEX].size() == _pivots.size())
			data[Mesh.ARRAY_TEX_UV2] = _pivots
			var driven: ArrayMesh = ArrayMesh.new()
			driven.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, data)
			hull = driven
			_pivots.clear()
		if _turret_head:
			gun_mesh = _take_mesh(_turret_head)
		if hull:
			_hulls[key] = [hull, gun_mesh, _turret_head.position if gun_mesh else Vector3.ZERO]
	_animate_joint()


func _animate_joint() -> void:
	if _joint:
		if model_name == "SkyCraneDrone":
			_counter_rotor = _joint.duplicate() as Node3D
			_counter_rotor.position.x *= -1
			add_child(_counter_rotor)
		set_process(_active)
		_watch_camera()


func _watch_camera() -> void:
	if not is_inside_tree() or get_viewport() != get_tree().root or DisplayServer.get_name() == "headless":
		return
	# Leave room for rotors, the projected shadow and the first frame of a fast pan.
	var bounds: VisibleOnScreenNotifier3D = VisibleOnScreenNotifier3D.new()
	bounds.aabb = AABB(Vector3(-12, -4, -12), Vector3(24, 16, 24))
	bounds.screen_entered.connect(_camera_active.bind(true))
	bounds.screen_exited.connect(_camera_active.bind(false))
	add_child(bounds)
	_camera_active(false)


func _camera_active(shown: bool) -> void:
	_on_screen = shown
	if _joint:
		set_process(_active and shown)
	if _player:
		_player.active = shown


func _structure() -> void:
	match model_name:
		"GeothermalTap": _tap()
		"SilicaRefinery": _refinery()
		"RadarArray": _array()
		"BotFoundry": _foundry()
		"PulseTurret", "HostileTurret": _turret()


# Bake rigid lifts once per design and livery. Animated joints stay parked until commissioning.
func _bake_kit() -> Array[Mesh]:
	var rig: RelayModels = get_script().new()
	rig._baking = true
	rig.team = team
	rig.model_name = model_name
	rig._mount = rig
	rig._structure()
	var lifts: Array[SurfaceTool] = []
	for i: int in SEATS.size():
		var lift: SurfaceTool = SurfaceTool.new()
		lift.begin(Mesh.PRIMITIVE_TRIANGLES)
		lifts.append(lift)
	for part: MeshInstance3D in rig.find_children("*", "MeshInstance3D", true, false):
		var stage: int = part.get_meta("lift")
		if stage >= SEATS.size():
			continue
		var pose: Transform3D = part.transform
		if part.get_parent() == rig._joint:
			pose = rig._joint.transform * pose
		lifts[stage].append_from(part.mesh, 0, pose)
	rig.free()
	var meshes: Array[Mesh] = []
	for lift: SurfaceTool in lifts:
		meshes.append(lift.commit())
	return meshes


func kit() -> Array[Mesh]:
	var variant: String = "" if get_script() == RelayModels else get_script().resource_path
	var key: String = variant + model_name + str(team)
	if not _kits.has(key):
		_kits[key] = _bake_kit()
	return _kits[key]


func discharge_socket() -> Vector3:
	var socket: Marker3D = get_node_or_null("Discharge")
	return socket.global_position if socket else global_position + Vector3.UP * contact_height()


func intake(_phase_fraction: float) -> void:
	pass


func line_power(_live: bool) -> void:
	pass


static func open_breaker() -> Node3D:
	# Raised split switch. Visible from above and from both sides with motion off.
	var rig := RelayModels.new()
	rig._mount = rig
	rig._armor(Vector3.ZERO, Vector3(2.44, 0.22, 1.64), 0.22, 0)
	for sign_x: int in [-1, 1]:
		rig._box(Vector3(sign_x * 0.81, 0.24, 0), Vector3(0.39, 0.28, 1.23), 8)
	rig._box(Vector3(-0.2, 0.78, 0), Vector3(1.37, 0.28, 0.64), 8, Vector3(0, 0, 42))
	Trim.merge(rig)
	var lever: Node3D = rig.get_child(0)
	rig.remove_child(lever)
	rig.free()
	return lever


func integrity(fraction: float) -> void:
	var damaged: bool = fraction < 1.0
	if damaged != (_wear != null):
		var previous: Material = _wear if _wear else Trim.material()
		_wear = Trim.weathered() if damaged else null
		for part: MeshInstance3D in find_children("*", "MeshInstance3D", true, false):
			if part.material_override == previous:
				part.material_override = _wear if damaged else Trim.material()
	if _wear:
		var offset: float = fposmod(global_position.x * 0.173 + global_position.z * 0.119, 1.0)
		_wear.set_shader_parameter("structure", Vector2(1.0 - fraction, offset))


func construct(remaining: float, duration: float) -> void:
	if remaining <= 0.0:
		if construction_stage != 4:
			for part: MeshInstance3D in _modules:
				part.free()
			_modules.clear()
			for child: Node3D in get_children():
				child.show()
			construction_stage = 4
		return
	if _modules.is_empty():
		for child: Node3D in get_children():
			child.hide()
		for mesh: Mesh in kit():
			var module: MeshInstance3D = MeshInstance3D.new()
			module.mesh = mesh
			module.material_override = _wear if _wear else Trim.material()
			add_child(module)
			_modules.append(module)
	var progress: float = clampf(1.0 - remaining / duration, 0.0, 1.0)
	for i: int in SEATS.size():
		var elapsed: float = progress - SEATS[i]
		var module: MeshInstance3D = _modules[i]
		module.visible = elapsed >= -0.000001
		if module.visible:
			construction_stage = i
			seat_age = (elapsed - (LIFT if i > 0 else 0.0)) * duration
			var descent: float = clampf(elapsed / LIFT, 0.0, 1.0)
			module.position.y = 0.56 * (1.0 - descent * descent) if OrbitUI.motion and i > 0 else 0.0


func contact_height() -> float:
	return [0.47, 1.15, 1.87, 2.4, 2.4][construction_stage]


func label_height() -> float:
	if construction_stage <= 1:
		return 3.6 if construction_stage == 0 else 5.6
	if model_name in ["PulseTurret", "HostileTurret"]:
		return 5.9
	return 8.65


static func _take_mesh(parent: Node3D) -> Mesh:
	for part: Node in parent.get_children():
		if part is MeshInstance3D:
			var mesh: Mesh = part.mesh
			part.free()
			return mesh
	return null


func _weapon(pivot: Vector3) -> void:
	_bearing = pivot
	_turret_head = Node3D.new()
	_turret_head.name = "TurretHead"
	_turret_head.position = pivot
	add_child(_turret_head)
	_mount = _turret_head


func _barrel_tip() -> Vector3:
	match model_name:
		"PulseTurret", "HostileTurret": return Vector3(_barrel * 0.93, 0, -2.66)
		"BastionTank": return Vector3(0, 0, -3.715)
		"KestrelScout": return KESTREL_TIP
		"SpectreSaboteur": return Vector3(_barrel * 0.46, 1.49, -0.29)
	return Vector3(_barrel * ROVER_SPACING, 0, -2.385)


func muzzle(next: bool = false) -> Vector3:
	var tip := _barrel_tip()
	if next and model_name != "KestrelScout":
		tip.x = -tip.x
	if not _turret_head:
		return to_global(tip)
	return _turret_head.to_global(tip)


func fire_at(contact: Vector3) -> void:
	_barrel *= -1
	track(contact)
	animate("Attack")


func track(contact: Vector3, brace: float = 0.0) -> void:
	if _turret_head:
		var offset: float = _barrel_tip().x
		if brace > 0.0 and model_name != "KestrelScout":
			offset = -offset
		var base: Vector3 = _bearing if _mount else _turret_head.position
		var axis: Vector3 = _turret_head.get_parent_node_3d().to_local(contact) - base
		var reach: float = maxf(Vector2(axis.x, axis.z).length(), 0.001)
		# Converge the live barrel on the target, including above and below the gun.
		var correction: float = asin(clampf(offset / reach, -1.0, 1.0))
		_turret_head.rotation = Vector3(atan2(axis.y, reach * cos(correction)), atan2(-axis.x, -axis.z) + correction, 0)
		if brace > 0.0 and OrbitUI.motion:
			_turret_head.rotation.x += (0.13 if model_name == "BastionTank" else 0.047) * sin(PI * brace)


func recoil(light: float) -> void:
	if _turret_head and _mount:
		var stroke: float = 0.18
		match model_name:
			"BastionTank": stroke = 0.44
			"KestrelScout": stroke = 0.065
		var travel: float = stroke * minf(1.0, (1.0 - light) * 6.0) * light if OrbitUI.motion else 0.0
		_turret_head.position = _bearing + _turret_head.basis.z * travel


func animate(clip: String) -> void:
	if not _player or not _player.has_animation(clip):
		return
	if clip == "Attack":
		_player.stop()
		_player.play(clip, 0.06)
		var resume: String = "Move" if _active else "Idle"
		if _player.has_animation(resume):
			_player.queue(resume)
	elif _player.current_animation != clip:
		_player.play(clip, 0.12)


func activity(active: bool) -> void:
	if _active == active:
		return
	_active = active
	animate("Move" if active else "Idle")
	if _joint:
		set_process(active and _on_screen)


func _process(delta: float) -> void:
	if not OrbitUI.motion or get_viewport().disable_3d or (GameState.field is FieldOperations and GameState.field.paused):
		return
	if GameState.field is FieldOperations and FieldOperations.kharos() and not get_parent() is SubViewport:
		delta = GameState.field.game.simulation_delta
	_phase = fmod(_phase + delta * 0.44, TAU)
	match model_name:
		"Sundial":
			_joint.rotation.y = -0.35 + sin(_phase) * 0.5
		"RadarArray":
			_joint.rotation.y = _phase * 2
		"BotFoundry":
			_joint.position.x = sin(_phase * 4) * 1.24
		"GeothermalTap":
			_joint.rotation.y = _phase * 7
		"SkyCraneDrone":
			_joint.rotation.y = _phase * 23
			_counter_rotor.rotation.y = -_joint.rotation.y
		_:
			_joint.rotation.y = _phase


func _part(mesh: Mesh, position_m: Vector3, swatch: int, rotation_deg: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var part: MeshInstance3D = MeshInstance3D.new()
	part.mesh = mesh
	if _baking:
		# The luminous collars support the top of the stack even before power is connected.
		if swatch == 10 and _mount == self and model_name in ["GeothermalTap", "RadarArray"]:
			swatch = 1
		part.set_meta("lift", 4 if swatch == 10 else (_section if _mount == self else 3))
	part.position = position_m
	part.rotation_degrees = rotation_deg
	var tint: Color = Color.WHITE
	if team >= 3 and swatch in [7, 10, 11]:
		swatch = 5
		tint = Commanders.COLORS[team - 2]
	elif swatch == 7:
		swatch = ACCENTS[team]
	elif team >= 3 and swatch in [4, 5]:
		swatch -= 2
	# Reserve highlight headroom on sunlit enamel. Keep the separately lit catalog unchanged.
	if team < 3 and not get_parent() is SubViewport:
		if swatch == 4:
			tint = Color(0.82, 0.86, 0.93)
		elif swatch == 5:
			tint = Color(0.85, 0.89, 0.94)
		elif swatch == 8 and model_name == "Sundial":
			tint = Color(0.88, 0.85, 0.8)
		if model_name == "Sundial" and _mount != self and swatch in [4, 5]:
			tint *= Color(0.84, 0.88, 0.95)
	Trim.apply(part, swatch, tint)
	if instanced and _mount == self and (model_name in DRIVES or model_name == "HostileRover"):
		var first: int = _pivots.size()
		_pivots.resize(first + part.mesh.surface_get_array_len(0))
		if _axle.x > 0:
			for i: int in range(first, _pivots.size()):
				_pivots[i] = _axle
	_mount.add_child(part)
	return part


func _box(p: Vector3, size: Vector3, swatch: int, angle: Vector3 = Vector3.ZERO) -> void:
	var box: BoxMesh = BoxMesh.new()
	box.size = size
	_part(box, p, swatch, angle)


func _beam(a: Vector3, b: Vector3, width: float, swatch: int) -> void:
	var box: BoxMesh = BoxMesh.new()
	box.size = Vector3(width, a.distance_to(b), width)
	_part(box, (a + b) * 0.5, swatch).quaternion = Quaternion(Vector3.UP, a.direction_to(b))


func _drum(p: Vector3, radius: float, height: float, swatch: int, sides: int = 8, angle: Vector3 = Vector3.ZERO) -> void:
	var drum: CylinderMesh = CylinderMesh.new()
	drum.top_radius = radius
	drum.bottom_radius = radius
	drum.height = height
	drum.radial_segments = sides
	drum.rings = 0
	_part(drum, p, swatch, angle)


# A single contrasting spoke makes the direction legible even on a small octagonal hub.
func _wheel(center: Vector3, radius: float, width: float, tire: int, cap: Vector3, hub: int, sides: int = 8) -> void:
	_axle = Vector2(center.y, center.z)
	var out: Vector3 = Vector3.RIGHT * signf(center.x)
	var angle: Vector3 = Vector3(0, 0, 90)
	_drum(center, radius, width, tire, sides, angle)
	_drum(center + out * cap.x, cap.y, cap.z, hub, 8 if sides == 10 else 6, angle)
	if instanced:
		var face: Vector3 = center + out * (cap.x + cap.z * 0.5 + 0.008)
		var turn: float = center.z * 1.76
		var mark: Vector3 = (Vector3.UP * radius * 0.43).rotated(Vector3.RIGHT, turn)
		_box(face + mark, Vector3(0.025, radius * 0.56, radius * 0.34), 0 if hub == 8 else 8, Vector3(rad_to_deg(turn), 0, 0))
	_axle = Vector2.ZERO


func _face(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3) -> void:
	st.add_vertex(a)
	st.add_vertex(b)
	st.add_vertex(c)


func _armor(p: Vector3, size: Vector3, bevel: float, swatch: int, inset: float = 0.0) -> void:
	var st: SurfaceTool = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	var half: Vector3 = size * 0.5
	var upper: Vector3 = half - Vector3(inset, 0, inset)
	var low: PackedVector3Array = _outline(half, bevel, -half.y)
	var high: PackedVector3Array = _outline(upper, bevel, half.y)
	for i: int in 8:
		var j: int = (i + 1) % 8
		_face(st, low[i], low[j], high[j])
		_face(st, high[j], high[i], low[i])
		if i >= 1 and i < 7:
			_face(st, high[0], high[i], high[j])
			_face(st, low[0], low[j], low[i])
	st.generate_normals()
	st.index()
	_part(st.commit(), p, swatch)


func _outline(h: Vector3, c: float, y: float) -> PackedVector3Array:
	return PackedVector3Array([
		Vector3(c - h.x, y, -h.z), Vector3(h.x - c, y, -h.z),
		Vector3(h.x, y, c - h.z), Vector3(h.x, y, h.z - c),
		Vector3(h.x - c, y, h.z), Vector3(c - h.x, y, h.z),
		Vector3(-h.x, y, h.z - c), Vector3(-h.x, y, c - h.z)
	])


func _pivot(p: Vector3) -> void:
	_joint = Node3D.new()
	_joint.position = p
	add_child(_joint)
	_mount = _joint


func _foundation(width: float, depth: float, stripe: int) -> void:
	_armor(Vector3(0, 0.19, 0), Vector3(width, 0.38, depth), 0.68, 0, 0.12)
	_armor(Vector3(0, 0.46, 0), Vector3(width - 0.35, 0.2, depth - 0.35), 0.59, 2)
	for x: int in [-1, 1]:
		for z: int in [-1, 1]:
			var foot: Vector3 = Vector3(x * (width * 0.5 - 0.79), 0.36, z * (depth * 0.5 - 0.7))
			_box(foot, Vector3(1.13, 0.72, 1.1), 1)
			_box(foot + Vector3.UP * 0.44, Vector3(1.05, 0.16, 0.94), stripe)
			_box(foot + Vector3.UP * 0.55, Vector3(0.7, 0.08, 0.45), 0)

	_section = 1


func _grille(p: Vector3, width: float, count: int) -> void:
	_box(p, Vector3(width, 0.1, count * 0.22 + 0.1), 0)
	for i: int in count:
		_box(p + Vector3(0, 0.07, (i - 0.5 * (count - 1)) * 0.22), Vector3(width - 0.11, 0.09, 0.1), 2)


func _command() -> void:
	_foundation(10, 8, 7)
	_armor(Vector3(0, 1.23, -0.13), Vector3(8.7, 1.4, 6.05), 0.58, 1, 0.22)
	_armor(Vector3(0, 1.91, -0.13), Vector3(8.31, 0.32, 5.72), 0.58, 4)
	_armor(Vector3(-1.72, 3.04, -0.92), Vector3(4.09, 2.15, 3.65), 0.4, 4, 0.44)
	_armor(Vector3(-1.72, 3.92, -0.92), Vector3(3.96, 0.41, 3.48), 0.45, 7)
	_armor(Vector3(-1.72, 4.52, -0.92), Vector3(4.38, 0.84, 3.68), 0.5, 0, -0.13)
	_armor(Vector3(-1.72, 5.06, -0.92), Vector3(4.86, 0.3, 4.15), 0.64, 5, 0.15)
	_box(Vector3(-1.72, 4.56, 1.01), Vector3(3.32, 0.22, 0.13), 9)
	for i: int in 5:
		_box(Vector3(-3.02 + i * 0.65, 4.56, 1.08), Vector3(0.5, 0.09, 0.08), 10)
	_box(Vector3(-1.72, 5.23, -0.92), Vector3(0.52, 0.05, 3.75), 7)
	_box(Vector3(-0.88, 5.24, -0.92), Vector3(0.18, 0.06, 3.75), 7)
	_grille(Vector3(-2.87, 5.24, -0.78), 1.03, 7)
	_drum(Vector3(-1.72, 5.48, -1.35), 0.69, 0.51, 1)
	_drum(Vector3(-1.72, 5.82, -1.35), 0.41, 0.18, 7)
	_drum(Vector3(-1.72, 6.35, -1.35), 0.14, 1.11, 2)
	_box(Vector3(-3.71, 6.48, -2.04), Vector3(0.1, 2.63, 0.1), 0)
	_box(Vector3(-3.71, 7.84, -2.04), Vector3(0.17, 0.19, 0.17), 10)
	_box(Vector3(-3.04, 7.18, -2.04), Vector3(1.29, 0.75, 0.06), 7)
	_box(Vector3(-2.68, 7.18, -2.04), Vector3(0.18, 0.77, 0.08), 5)
	_armor(Vector3(2.26, 2.56, -1.09), Vector3(3.21, 1.08, 3.43), 0.41, 2, 0.15)
	_armor(Vector3(2.26, 3.16, -1.09), Vector3(3.18, 0.25, 3.38), 0.42, 4)
	for x: float in [1.62, 2.91]:
		_drum(Vector3(x, 3.56, -1.62), 0.6, 0.58, 6, 10)
		_drum(Vector3(x, 3.92, -1.62), 0.53, 0.21, 7, 10)
		_drum(Vector3(x, 4.04, -1.62), 0.4, 0.06, 0, 10)
	_grille(Vector3(2.26, 3.31, -0.07), 2.22, 4)
	for left: int in [-1, 1]:
		_box(Vector3(left * 3.07, 1.39, 2.75), Vector3(1.72, 1.63, 0.56), 7)
		_grille(Vector3(left * 3.07, 2.24, 2.02), 1.51, 7)
		_box(Vector3(left * 3.07, 1.59, 3.05), Vector3(1.2, 0.48, 0.11), 0)
		_box(Vector3(left * 3.07, 1.64, 3.13), Vector3(0.91, 0.14, 0.08), 10)
		_box(Vector3(left * 1.68, 1.49, 2.56), Vector3(0.66, 2.01, 1.29), 4)
		_beam(Vector3(left * 4.14, 2.03, 1.85), Vector3(left * 4.14, 0.68, 3.21), 0.4, 4)
		_box(Vector3(left * 4.23, 1.28, -0.86), Vector3(0.65, 1.53, 3.05), 6)
		for y: float in [1.28, 1.88]:
			_drum(Vector3(left * 4.47, y, -0.86), 0.19, 3.64, 7, 8, Vector3(90, 0, 0))
			for z: float in [-2.49, 0.75]:
				_drum(Vector3(left * 4.47, y, z), 0.25, 0.24, 1, 8, Vector3(90, 0, 0))
	_box(Vector3(0, 1.33, 2.91), Vector3(2.76, 1.52, 0.26), 0)
	for i: int in 5:
		_box(Vector3(0, 0.82 + i * 0.25, 3.06), Vector3(2.54, 0.16, 0.08), 2)
	_box(Vector3(0, 2.28, 2.74), Vector3(3.51, 0.31, 1.15), 7)
	_box(Vector3(0, 2.2, 3.32), Vector3(1.85, 0.08, 0.07), 10)
	_pivot(Vector3(-1.72, 6.94, -1.35))
	_box(Vector3.ZERO, Vector3(2.62, 0.54, 0.25), 0)
	_box(Vector3(0, 0, 0.14), Vector3(2.37, 0.23, 0.07), 9)
	for x: int in [-1, 1]:
		_box(Vector3(x * 1.26, 0, 0), Vector3(0.23, 0.64, 0.34), 7)
		_box(Vector3(x * 1.26, 0.39, 0), Vector3(0.18, 0.18, 0.18), 10)


func _sundial() -> void:
	_foundation(7, 6, 8)
	_armor(Vector3(0, 0.94, 0), Vector3(5.35, 0.8, 4.65), 0.8, 4, 0.38)
	_drum(Vector3(0, 1.48, 0), 1.86, 0.35, 0, 12)
	_drum(Vector3(0, 1.81, 0), 1.57, 0.34, 8, 12)
	_drum(Vector3(0, 2.61, 0), 0.9, 1.68, 2)
	for side: int in [-1, 1]:
		_beam(Vector3(side * 1.79, 1.32, 0), Vector3(side * 0.76, 3.25, 0), 0.5, 8)
		_box(Vector3(side * 2.41, 1.02, 0), Vector3(0.83, 1.1, 2.44), 1)
		_grille(Vector3(side * 2.41, 1.59, 0), 0.72, 7)
	_box(Vector3(0, 1, 2.18), Vector3(2.42, 0.7, 0.56), 0)
	_box(Vector3(0, 1.04, 2.48), Vector3(1.86, 0.22, 0.08), 8)
	_drum(Vector3(0, 3.6, 0), 0.82, 0.54, 0)
	_pivot(Vector3(0, 3.34, 0))
	_joint.rotation.y = -0.35
	_mount = Node3D.new()
	_mount.position = Vector3(0, 0.96, 0)
	_mount.rotation_degrees.x = 36.0
	_joint.add_child(_mount)
	var rings: Array[Vector2] = [Vector2(0, -0.5), Vector2(1.5, -0.06), Vector2(2.92, 0.75),
		Vector2(2.92, 1.02), Vector2(2.68, 1.02), Vector2(1.63, 0.36), Vector2(0, 0.05)]
	var colors: Array[int] = [1, 2, 8, 8, 4, 5]
	for i: int in colors.size():
		var st: SurfaceTool = SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		st.set_smooth_group(-1)
		for j: int in 20:
			var a: Vector3 = Vector3.RIGHT.rotated(Vector3.UP, j * TAU / 20.0)
			var b: Vector3 = Vector3.RIGHT.rotated(Vector3.UP, (j + 1) * TAU / 20.0)
			var p: Vector2 = rings[i]
			var q: Vector2 = rings[i + 1]
			var u: Vector3 = a * p.x + Vector3.UP * p.y
			var v: Vector3 = b * p.x + Vector3.UP * p.y
			var w: Vector3 = b * q.x + Vector3.UP * q.y
			var t: Vector3 = a * q.x + Vector3.UP * q.y
			if p.x > 0:
				_face(st, u, w, v)
			if q.x > 0:
				_face(st, u, t, w)
		st.generate_normals()
		st.index()
		_part(st.commit(), Vector3.ZERO, colors[i])
	for i: int in 4:
		var arm: Vector3 = Vector3.RIGHT.rotated(Vector3.UP, i * PI * 0.5 + PI * 0.25)
		_beam(arm * 2.74 + Vector3.UP, Vector3(0, 2.48, 0), 0.105, 1)
		_beam(arm * 2.97 + Vector3.UP * 0.97, arm * 2.58 + Vector3.UP, 0.19, 0)
	_drum(Vector3(0, 0.22, 0), 0.69, 0.21, 2)
	_drum(Vector3(0, 2.47, 0), 0.44, 0.72, 8)
	_drum(Vector3(0, 2.9, 0), 0.36, 0.2, 0)
	_drum(Vector3(0, 3.06, 0), 0.27, 0.18, 10)


func _storage() -> void:
	_foundation(6, 6, 9)
	_armor(Vector3(0, 1.36, 0), Vector3(5.29, 1.65, 4.91), 0.39, 2, 0.27)
	_armor(Vector3(0, 2.21, 0), Vector3(5.06, 0.43, 4.79), 0.32, 9)
	for x: float in [-1.57, 0.0, 1.57]:
		var center: Vector3 = Vector3(x, 0, -0.25)
		_drum(center + Vector3.UP * 3.45, 0.75, 2.17, 4, 10)
		for y: float in [2.67, 4.13]:
			_drum(center + Vector3.UP * y, 0.81, 0.26, 9, 10)
		_drum(center + Vector3.UP * 4.56, 0.66, 0.22, 0, 10)
		_drum(center + Vector3.UP * 4.73, 0.48, 0.18, 10, 10)
		_beam(Vector3(x, 3.79, 0.46), Vector3(x, 3.79, 1.63), 0.31, 2)
		_beam(Vector3(x, 3.79, 1.52), Vector3(x, 2.39, 1.52), 0.31, 3)
		_box(Vector3(x, 2.51, 1.52), Vector3(0.61, 0.21, 0.61), 1)
		_box(Vector3(x, 1.33, 2.38), Vector3(1.12, 1.39, 0.42), 0)
		_box(Vector3(x, 1.61, 2.62), Vector3(0.73, 0.16, 0.07), 10)
	_grille(Vector3(0, 2.5, -1.78), 4.11, 3)


func _vault() -> void:
	_foundation(6, 6, 8)
	_armor(Vector3(0, 1.01, 0), Vector3(5.63, 0.97, 5.63), 1.02, 1, 0.34)
	_armor(Vector3(0, 1.54, 0), Vector3(4.91, 0.23, 4.91), 0.95, 8)
	_drum(Vector3(0, 1.87, 0), 2.31, 0.55, 0, 12)
	_drum(Vector3(0, 2.13, 0), 1.65, 0.12, 9, 12)
	_drum(Vector3(0, 2.19, 0), 1.42, 0.11, 0, 12)
	for i: int in 4:
		var axis: Vector3 = Vector3.RIGHT.rotated(Vector3.UP, i * PI * 0.5)
		var rot: Vector3 = Vector3(0, i * 90, 0)
		_box(axis * 2.02 + Vector3.UP * 3.03, Vector3(0.73, 3.28, 1.33), 1, rot)
		_box(axis * 2.02 + Vector3.UP * 4.62, Vector3(0.87, 0.42, 1.43), 8, rot)
		_box(axis * 2.42 + Vector3.UP * 3.17, Vector3(0.14, 1.86, 0.23), 10, rot)
		_box(axis * 1.55 + Vector3.UP * 4.32, Vector3(0.4, 0.88, 0.99), 2, rot)
	_box(Vector3(0, 3.49, 0), Vector3(1.45, 1.45, 1.45), 10, Vector3(45, 0, 35.264))
	_drum(Vector3(0, 2.3, 0), 0.71, 0.21, 8)


func _mesa() -> void:
	_foundation(6, 6, 8)
	_armor(Vector3(0, 1.22, 0), Vector3(5.1, 1.38, 4.9), 0.62, 4, 0.36)
	_armor(Vector3(0, 1.99, 0), Vector3(4.79, 0.38, 4.51), 0.59, 6)
	_grille(Vector3(0, 2.21, 1.05), 3.59, 6)
	for side: int in [-1, 1]:
		var x: float = side * 1.45
		_box(Vector3(x, 2.69, -0.86), Vector3(0.77, 1.07, 1.45), 0)
		_beam(Vector3(x, 3.11, -0.86), Vector3(x, 4.38, -0.86), 0.36, 8)
		_box(Vector3(x, 1.38, 2.32), Vector3(1.06, 0.64, 0.36), 0)
		_box(Vector3(x, 1.39, 2.52), Vector3(0.7, 0.22, 0.06), 8)
	_box(Vector3(0, 4.17, -0.86), Vector3(4.4, 1.65, 0.38), 0, Vector3(-23, 0, 0))
	for i: int in 7:
		_box(Vector3((i - 3) * 0.6, 4.28, -0.62), Vector3(0.49, 1.37, 0.19), 9, Vector3(-23, 0, 0))
	_box(Vector3(0, 4.96, -1.18), Vector3(4.46, 0.13, 0.4), 8, Vector3(-23, 0, 0))


func _kestrel() -> void:
	_armor(Vector3(0, 0.79, 0), Vector3(1.42, 0.54, 3.2), 0.45, 0)
	_armor(Vector3(0, 1.17, 0), Vector3(1.6, 0.43, 3.1), 0.38, 7, 0.12)
	_armor(Vector3(0, 1.5, -0.46), Vector3(1.17, 0.45, 1.45), 0.2, 1, 0.13)
	_box(Vector3(0, 1.57, -1.14), Vector3(0.78, 0.19, 0.12), 10, Vector3(15, 0, 0))
	_box(Vector3(0, 1.73, -0.39), Vector3(0.72, 0.08, 0.87), 4)
	_drum(Vector3(0, 1.85, 0.92), 0.17, 1.01, 2)
	_drum(Vector3(0, 2.38, 0.92), 0.93, 0.18, 4, 12)
	_drum(Vector3(0, 2.49, 0.92), 0.78, 0.11, 7, 12)
	for side: int in [-1, 1]:
		for end: int in [-1, 1]:
			var wheel: Vector3 = Vector3(1.22 * side, 0.49, end * 1.19)
			_beam(Vector3(0.4 * side, 0.83, end * 0.63), wheel, 0.32, 2)
			_wheel(wheel, 0.49, 0.41, 0, Vector3(0.22, 0.29, 0.07), 4, 10)
			_box(wheel + Vector3.UP * 0.54, Vector3(0.56, 0.14, 0.83), 7)
		_box(Vector3(side * 0.46, 1.09, -1.47), Vector3(0.27, 0.15, 0.08), 10)
		_box(Vector3(side * 0.46, 1.09, 1.47), Vector3(0.27, 0.15, 0.08), 11)
	# The scanner disc stays level. Only its optical head pitches and traverses.
	_weapon(KESTREL_PIVOT)
	_drum(KESTREL_PIVOT, 0.4, 0.32, 0)
	_drum(KESTREL_PIVOT + Vector3.UP * 0.2, 0.31, 0.1, 10)
	_box(KESTREL_PIVOT + Vector3.FORWARD * 0.8, Vector3(0.28, 0.24, 1.29), 1)
	_box(KESTREL_PIVOT + Vector3(0, 0.13, -0.8), Vector3(0.12, 0.05, 0.88), 4)
	var lens: Vector3 = KESTREL_PIVOT + KESTREL_TIP
	_drum(lens + Vector3.BACK * 0.19, 0.21, 0.3, 7, 8, Vector3(90, 0, 0))
	_drum(lens + Vector3.BACK * 0.025, 0.14, 0.05, 10, 8, Vector3(90, 0, 0))


func _bastion() -> void:
	_armor(Vector3(0, 0.78, 0.28), Vector3(3.42, 0.79, 4.12), 0.47, 0)
	_armor(Vector3(0, 1.24, 0.28), Vector3(3.22, 0.61, 4.24), 0.42, 7, 0.15)
	_grille(Vector3(0, 1.58, 1.83), 1.55, 3)
	_drum(Vector3(0, 1.63, 0.15), 1.26, 0.29, 0, 10)
	_weapon(Vector3(0, 2.1, 0.15))
	_armor(Vector3(0, 2.06, 0.16), Vector3(2.81, 0.85, 2.7), 0.52, 4, 0.18)
	_armor(Vector3(0, 2.5, 0.16), Vector3(2.34, 0.15, 2.27), 0.39, 2)
	_box(Vector3(0, 2.6, 0.12), Vector3(0.58, 0.09, 2.12), 7)
	_box(Vector3(0, 2.1, -1.06), Vector3(1.13, 0.73, 0.67), 0)
	_drum(Vector3(0, 2.1, -2.05), 0.26, 1.78, 2, 8, Vector3(90, 0, 0))
	_box(Vector3(0, 2.1, -3.08), Vector3(0.72, 0.69, 0.77), 7)
	_box(Vector3(0, 2.1, -3.49), Vector3(0.59, 0.56, 0.07), 0)
	_box(Vector3(0, 2.1, -3.54), Vector3(0.37, 0.12, 0.05), 10)
	for side: int in [-1, 1]:
		_mount = self
		var x: float = side * 1.57
		_armor(Vector3(x, 0.57, 0.27), Vector3(0.83, 1.11, 4.61), 0.19, 0)
		for i: int in 5:
			var yoke: Vector3 = Vector3(side * 1.98, 0.49, -1.4 + 0.84 * i)
			_wheel(yoke, 0.41, 0.14, 2, Vector3(0.08, 0.21, 0.07), 1)
		_armor(Vector3(x, 1.29, 0.27), Vector3(1.05, 0.44, 4.72), 0.21, 4, 0.1)
		for z: float in [-1.34, 0.29, 1.89]:
			_box(Vector3(x, 1.53, z), Vector3(0.82, 0.09, 0.51), 7)
		_box(Vector3(x, 1.21, -2.08), Vector3(0.55, 0.19, 0.09), 10)
		_mount = _turret_head
		_box(Vector3(side * 0.73, 2.65, 0.28), Vector3(0.51, 0.26, 0.93), 4)
		_box(Vector3(side * 0.73, 2.67, -0.2), Vector3(0.4, 0.11, 0.07), 10)


func _rover() -> void:
	_armor(Vector3(0, 0.63, 0.42), Vector3(2.58, 0.65, 3.58), 0.38, 0)
	_armor(Vector3(0, 1.02, 0.35), Vector3(2.52, 0.62, 3.65), 0.35, 7, 0.16)
	_armor(Vector3(0, 1.33, 0.35), Vector3(2.18, 0.13, 3.41), 0.3, 4)
	_grille(Vector3(0, 1.42, 1.63), 1.35, 3)
	_drum(Vector3(0, 1.48, 0.06), 0.93, 0.19, 0, 10)
	_weapon(Vector3(0, 1.76, 0.06))
	_armor(Vector3(0, 1.75, 0.06), Vector3(1.95, 0.5, 1.76), 0.32, 7, 0.16)
	_armor(Vector3(0, 2.03, 0.06), Vector3(1.61, 0.15, 1.41), 0.22, 5)
	_box(Vector3(0, 2.12, 0.06), Vector3(0.35, 0.07, 1.4), 7)
	_box(Vector3(0.36, 2.22, 0.12), Vector3(0.55, 0.23, 0.66), 0)
	_box(Vector3(0.36, 2.27, -0.22), Vector3(0.46, 0.14, 0.08), 10)
	_box(Vector3(-0.49, 2.21, 0.37), Vector3(0.23, 0.22, 0.19), 2)
	_box(Vector3(-0.49, 2.355, 0.37), Vector3(0.16, 0.09, 0.17), 10)
	for side: int in [-1, 1]:
		_mount = self
		var x: float = side * 1.21
		_armor(Vector3(x, 0.49, 0.38), Vector3(0.63, 0.93, 3.88), 0.14, 0)
		for i: int in 4:
			var axle: Vector3 = Vector3(side * 1.44, 0.41, -0.96 + 0.89 * i)
			_wheel(axle, 0.41, 0.24, 1, Vector3(0.13, 0.21, 0.06), 3)
		for z: float in [-1.57, 2.3]:
			for y: float in [0.23, 0.54, 0.85]:
				_box(Vector3(x, y, z), Vector3(0.63, 0.13, 0.09), 2)
		_armor(Vector3(x, 1.03, 0.38), Vector3(0.72, 0.28, 3.9), 0.15, 4)
		for z: float in [-0.91, 1.61]:
			_box(Vector3(x, 1.19, z), Vector3(0.7, 0.07, 0.35), 7)
		_box(Vector3(x, 1.01, -1.58), Vector3(0.4, 0.19, 0.09), 10)
		_box(Vector3(x, 1.01, 2.34), Vector3(0.4, 0.18, 0.07), 11)
		_mount = _turret_head
		var gun: Vector3 = Vector3(ROVER_SPACING * side, 1.76, 0)
		_box(gun + Vector3.FORWARD * 0.91, Vector3(0.48, 0.46, 0.59), 1)
		_drum(gun + Vector3.FORWARD * 1.66, 0.143, 1.14, 2, 8, Vector3(90, 0, 0))
		_box(gun + Vector3.FORWARD * 2.07, Vector3(0.42, 0.41, 0.39), 0)
		_box(gun + Vector3.FORWARD * 1.98, Vector3(0.46, 0.45, 0.14), 7)
		_box(gun + Vector3.FORWARD * 2.29, Vector3(0.24, 0.18, 0.07), 10)


func _spike(a: Vector3, b: Vector3, radius: float, swatch: int) -> void:
	var tip: CylinderMesh = CylinderMesh.new()
	tip.top_radius = 0
	tip.bottom_radius = radius
	tip.height = a.distance_to(b)
	tip.radial_segments = 5
	tip.rings = 0
	_part(tip, (a + b) * 0.5, swatch).quaternion = Quaternion(Vector3.UP, a.direction_to(b))


func _tap() -> void:
	_foundation(5.6, 5.6, 7)
	_drum(Vector3(0, 1.08, 0), 2.26, 1.12, 0, 12)
	_drum(Vector3(0, 1.75, 0), 2.05, 0.28, 7, 12)
	_drum(Vector3(0, 2.3, 0), 1.63, 1.03, 1, 12)
	_drum(Vector3(0, 2.86, 0), 1.54, 0.32, 10, 12)
	_section = 2
	_drum(Vector3(0, 3.5, 0), 1.81, 1.06, 4, 12)
	_drum(Vector3(0, 4.12, 0), 1.96, 0.28, 7, 12)
	_drum(Vector3(0, 4.28, 0), 1.63, 0.09, 0, 12)
	_section = 3
	for side: int in [-1, 1]:
		var x: float = 2.15 * side
		_drum(Vector3(x, 2.99, -0.96), 0.47, 4.75, 6)
		_drum(Vector3(x, 5.29, -0.96), 0.57, 0.36, 4)
		_drum(Vector3(x, 5.56, -0.96), 0.49, 0.26, 7)
		_drum(Vector3(x, 5.7, -0.96), 0.32, 0.04, 0)
		_beam(Vector3(0.73 * side, 3.63, 1.32), Vector3(0.73 * side, 3.63, 2.27), 0.44, 7)
		_beam(Vector3(0.73 * side, 3.63, 2.12), Vector3(0.73 * side, 0.59, 2.12), 0.44, 6)
		for y: float in [1.32, 2.88]:
			_box(Vector3(0.73 * side, y, 2.12), Vector3(0.58, 0.24, 0.58), 1)
	_pivot(Vector3(0, 4.4, 0))
	for i: int in 6:
		var offset: Vector3 = Vector3.RIGHT.rotated(Vector3.UP, i * PI / 3)
		_box(offset * 0.86, Vector3(1.17, 0.09, 0.39), 3, Vector3(21, i * 60, 0))
	_drum(Vector3.ZERO, 0.47, 0.41, 1)
	_drum(Vector3.UP * 0.24, 0.27, 0.11, 10)


func _refinery() -> void:
	_foundation(5.6, 5.6, 7)
	_armor(Vector3(0, 1.36, 0), Vector3(4.87, 1.66, 4.65), 0.52, 4, 0.2)
	_armor(Vector3(0, 2.22, 0), Vector3(4.65, 0.27, 4.39), 0.42, 1)
	_box(Vector3(0, 1.31, 2.28), Vector3(2.57, 1.53, 0.45), 0)
	_box(Vector3(0, 2.06, 2.51), Vector3(2.27, 0.18, 0.12), 10)
	for i: int in 5:
		_box(Vector3(0, 0.67 + 0.25 * i, 2.5), Vector3(2.21, 0.11, 0.23), 2)
	for x: float in [-1.76, 1.76]:
		_section = 1
		_box(Vector3(x, 1.4, 2.31), Vector3(0.58, 1.73, 0.56), 7)
		_grille(Vector3(x, 2.39, 1.37), 0.8, 5)
		_section = 2
		_drum(Vector3(x, 3.81, -1.21), 0.61, 3.05, 2, 10)
		for y: float in [2.78, 4.71]:
			_drum(Vector3(x, y, -1.21), 0.73, 0.31, 7, 10)
		_drum(Vector3(x, 5.45, -1.21), 0.55, 0.23, 4, 10)
		_drum(Vector3(x, 5.62, -1.21), 0.31, 0.14, 10, 10)
		_beam(Vector3(x, 4.2, -0.81), Vector3(x, 4.2, 0.54), 0.32, 6)
		_beam(Vector3(x, 4.2, 0.38), Vector3(0, 4.2, 0.38), 0.32, 6)
	_section = 3
	_drum(Vector3(0, 2.68, 0.41), 0.89, 0.88, 6, 10)
	_armor(Vector3(0, 3.55, 0.41), Vector3(1.77, 1.33, 1.77), 0.3, 7, -0.5)
	_armor(Vector3(0, 4.22, 0.41), Vector3(2.94, 0.31, 2.94), 0.51, 4)
	_armor(Vector3(0, 4.39, 0.41), Vector3(2.49, 0.09, 2.49), 0.43, 0)
	_section = 4
	for i: int in 7:
		var foot: Vector3 = Vector3.RIGHT.rotated(Vector3.UP, i * 2.4) * (0.32 + i * 0.088)
		var base: Vector3 = Vector3(0, 4.43, 0.41) + foot
		_spike(base, base + Vector3.UP * (1.24 - i * 0.1) + foot * 0.39, 0.39, 9 + i % 2)


func _array() -> void:
	_foundation(5.6, 5.6, 7)
	_armor(Vector3(0, 1.04, 0), Vector3(4.39, 1, 4.39), 0.6, 4, 0.28)
	_drum(Vector3(0, 1.68, 0), 1.76, 0.35, 7, 12)
	_section = 2
	_drum(Vector3(0, 2.72, 0), 0.86, 2.08, 1)
	_drum(Vector3(0, 3.76, 0), 1.08, 0.28, 10)
	_drum(Vector3(0, 4, 0), 1.19, 0.26, 0)
	for side: int in [-1, 1]:
		_grille(Vector3(side * 1.37, 1.6, 1.43), 0.91, 4)
		_beam(Vector3(side * 1.97, 0.71, 0), Vector3(side * 0.74, 3.52, 0), 0.45, 7)
	_pivot(Vector3(0, 4.11, 0))
	_box(Vector3(0, 0.83, 0), Vector3(4.75, 1.79, 0.51), 1)
	for side: int in [-1, 1]:
		_box(Vector3(side * 2.4, 0.83, 0), Vector3(0.36, 1.85, 0.7), 7)
		for i: int in 8:
			var x: float = (i - 3.5) * 0.55
			_box(Vector3(x, 0.82, side * 0.33), Vector3(0.43, 1.47, 0.18), 9)
			_box(Vector3(x, 0.82, side * 0.45), Vector3(0.34, 0.18, 0.08), 10)
	_box(Vector3(0, 1.74, 0), Vector3(4.54, 0.19, 0.62), 4)


func _foundry() -> void:
	_foundation(5.6, 5.6, 7)
	_box(Vector3(0, 1.88, -1.84), Vector3(4.67, 2.78, 1.08), 1)
	_box(Vector3(0, 0.77, 0.45), Vector3(3.21, 0.44, 4.19), 0)
	for i: int in 8:
		_box(Vector3(0, 1, -0.9 + 0.45 * i), Vector3(2.79, 0.13, 0.24), 2)
	for side: int in [-1, 1]:
		var x: float = side * 1.99
		_section = 1
		_armor(Vector3(x, 1.89, 0), Vector3(1.23, 2.71, 4.82), 0.26, 4)
		_armor(Vector3(x, 3.29, 0), Vector3(1.34, 0.35, 4.96), 0.28, 7)
		_grille(Vector3(x, 3.52, -1.19), 0.95, 7)
		_box(Vector3(x, 1.99, 2.43), Vector3(0.85, 1.84, 0.29), 1)
		_box(Vector3(x, 2.14, 2.59), Vector3(0.27, 1.31, 0.08), 10)
		_section = 2
		_box(Vector3(x, 4.18, 0.78), Vector3(0.62, 1.55, 0.62), 2)
		_beam(Vector3(x, 4.64, 0.78), Vector3(x, 3.55, 1.95), 0.28, 6)
	_section = 3
	_box(Vector3(0, 5, 0.78), Vector3(4.86, 0.47, 0.77), 7)
	_box(Vector3(0, 4.74, 0.78), Vector3(4.01, 0.18, 0.51), 1)
	for i: int in 6:
		_box(Vector3((i - 2.5) * 0.62, 5.02, 0.78), Vector3(0.23, 0.51, 0.8), 0, Vector3(0, 0, -26))
	_pivot(Vector3(0, 4.59, 0.78))
	_box(Vector3.ZERO, Vector3(0.93, 0.58, 0.91), 2)
	_drum(Vector3.DOWN * 0.62, 0.31, 0.83, 7)
	_drum(Vector3.DOWN * 1.12, 0.2, 0.28, 10)
	for side: int in [-1, 1]:
		_beam(Vector3(side * 0.31, -0.47, 0), Vector3(side * 0.59, -1.45, 0), 0.17, 1)


func _turret() -> void:
	_foundation(5.6, 5.6, 7)
	_armor(Vector3(0, 1.12, 0), Vector3(4.31, 1.23, 4.31), 0.93, 4, 0.58)
	_section = 2
	_drum(Vector3(0, 1.81, 0), 1.51, 0.39, 7, 10)
	_drum(Vector3(0, 2.12, 0), 1.35, 0.37, 0, 10)
	_weapon(Vector3(0, 2.87, 0))
	_armor(Vector3(0, 2.85, 0), Vector3(3.41, 1.28, 2.18), 0.39, 2, 0.24)
	_armor(Vector3(0, 3.53, 0), Vector3(2.93, 0.25, 1.69), 0.27, 4)
	_box(Vector3(0, 3.81, 0), Vector3(0.79, 0.46, 1.14), 0)
	_box(Vector3(0, 3.87, -0.59), Vector3(0.61, 0.17, 0.12), 10)
	for side: int in [-1, 1]:
		var x: float = 0.93 * side
		_box(Vector3(x, 3.63, 0), Vector3(0.36, 0.17, 1.74), 7)
		_box(Vector3(x, 2.87, -1.09), Vector3(0.96, 0.98, 0.79), 1)
		_drum(Vector3(x, 2.87, -1.86), 0.34, 1.21, 7, 8, Vector3(90, 0, 0))
		_box(Vector3(x, 2.87, -2.31), Vector3(0.78, 0.78, 0.58), 0)
		_box(Vector3(x, 2.87, -2.62), Vector3(0.57, 0.39, 0.08), 10)
		_box(Vector3(x, 2.87, 1.05), Vector3(0.81, 0.27, 0.29), 10)


func _scoop() -> void:
	if instanced and scoop_mesh:
		return
	var hinge: Vector3 = SCOOP_HINGE if instanced else Vector3.ZERO
	if instanced:
		_mount = Node3D.new()
	_box(Vector3(0, 0.46, -1.79) - hinge, Vector3(2.9, 0.56, 0.25), 2, Vector3(16, 0, 0))
	for i: int in 6:
		_box(Vector3((i - 2.5) * 0.51, 0.25, -1.87) - hinge, Vector3(0.27, 0.23, 0.26), 8)
	if instanced:
		Trim.merge(_mount)
		scoop_mesh = _take_mesh(_mount)
		_mount.free()
		_mount = self


func _crawler() -> void:
	_armor(Vector3(0, 0.84, 0.16), Vector3(2.66, 0.89, 3.48), 0.34, 6)
	_armor(Vector3(0, 1.53, -1.02), Vector3(2.22, 1.11, 1.39), 0.24, 4, 0.13)
	_box(Vector3(0, 1.66, -1.67), Vector3(1.69, 0.46, 0.15), 0)
	_box(Vector3(0, 1.73, -1.76), Vector3(1.38, 0.13, 0.06), 10)
	_grille(Vector3(0, 2.11, -1.01), 1.43, 3)
	_scoop()
	_box(Vector3(0, 1.28, 0.79), Vector3(2.45, 0.22, 1.99), 0)
	_box(Vector3(0, 1.53, 1.88), Vector3(2.65, 0.77, 0.24), 7)
	for side: int in [-1, 1]:
		var x: float = side * 1.23
		_armor(Vector3(x, 0.55, 0.16), Vector3(0.62, 1, 3.44), 0.16, 0)
		for i: int in 3:
			var wheel: Vector3 = Vector3(x, 0.5, -0.91 + i * 1.07)
			_wheel(wheel, 0.5, 0.69, 1, Vector3(0.35, 0.24, 0.04), 8)
		_box(Vector3(x, 1.56, 0.71), Vector3(0.29, 0.84, 2.15), 7, Vector3(0, 0, -side * 12))
		_box(Vector3(x, 1.2, -0.97), Vector3(0.72, 0.26, 1.44), 7)
		_box(Vector3(x, 1.23, -1.71), Vector3(0.48, 0.13, 0.1), 10)
	# Field cargo is instanced by UnitRenderer. Only the catalog shows a fixed load.
	if instanced:
		return
	for i: int in 5:
		var p: Vector3 = Vector3((i - 2) * 0.4, 1.37, 0.5 + (i % 2) * 0.56)
		_spike(p, p + Vector3(0.22, 0.62 + i * 0.07, 0.13), 0.37, 9 + i % 2)


func _spectre() -> void:
	_armor(Vector3(0, 0.78, 0), Vector3(1.49, 0.79, 3.38), 0.47, 0, 0.21)
	_armor(Vector3(0, 1.23, 0.15), Vector3(1.17, 0.24, 2.48), 0.37, 1, 0.08)
	_box(Vector3(0, 1.36, -0.42), Vector3(0.26, 0.12, 1.16), 7)
	_box(Vector3(0, 0.95, -1.6), Vector3(0.67, 0.17, 0.14), 10)
	for side: int in [-1, 1]:
		var x: float = side * 1.11
		for end: int in [-1, 1]:
			var knee: Vector3 = Vector3(x, 1.07, end * 0.83)
			_beam(Vector3(side * 0.55, 0.77, end * 0.56), knee, 0.36, 2)
			_beam(knee, Vector3(side * 1.43, 0.19, end * 1.32), 0.32, 0)
			_box(knee, Vector3(0.48, 0.29, 0.73), 7, Vector3(0, -side * end * 21, 0))
			_box(Vector3(side * 1.43, 0.16, end * 1.32), Vector3(0.39, 0.32, 0.73), 1)
			_box(Vector3(side * 1.43, 0.31, end * 1.32), Vector3(0.25, 0.09, 0.45), 9)
		var pod: Vector3 = Vector3(side * 0.46, 1.49, 0.51)
		_drum(pod, 0.29, 1.36, 9, 8, Vector3(90, 0, 0))
		for z: float in [-0.48, 0.48]:
			_drum(pod + Vector3.BACK * z, 0.32, 0.18, 1, 8, Vector3(90, 0, 0))
		_drum(pod + Vector3.FORWARD * 0.72, 0.21, 0.16, 10, 8, Vector3(90, 0, 0))
		_spike(Vector3(side * 0.56, 1.01, 0.84), Vector3(x, 1.77, 1.92), 0.33, 2)


func _drone() -> void:
	_armor(Vector3(0, 0.96, 0), Vector3(1.55, 0.93, 3.42), 0.42, 4, 0.19)
	_armor(Vector3(0, 0.77, -1.29), Vector3(1.44, 0.63, 1.37), 0.34, 0, 0.12)
	_box(Vector3(0, 0.83, -1.95), Vector3(0.82, 0.21, 0.11), 10)
	_box(Vector3(0, 1.43, 0), Vector3(0.33, 0.13, 2.97), 7)
	_box(Vector3(0, 0.26, 0.13), Vector3(0.57, 0.52, 0.71), 2)
	_box(Vector3(0, 0.14, 0.13), Vector3(0.88, 0.23, 0.91), 7)
	for side: int in [-1, 1]:
		var x: float = side * 1.94
		_beam(Vector3(0, 0.88, 0.33), Vector3(x, 1.27, 0), 0.49, 2)
		_beam(Vector3(0, 0.83, -0.71), Vector3(x, 1.27, 0), 0.29, 7)
		_drum(Vector3(x, 1.24, 0), 0.52, 0.92, 0)
		_drum(Vector3(x, 1.46, 0), 0.57, 0.27, 7)
		_drum(Vector3(x, 1.76, 0), 0.26, 0.28, 3)
		_box(Vector3(0.73 * side, 0.18, 0), Vector3(0.16, 0.17, 2.29), 1)
		for z: float in [-0.72, 0.72]:
			_beam(Vector3(side * 0.53, 0.69, z), Vector3(side * 0.73, 0.18, z), 0.16, 2)
		_box(Vector3(0.58 * side, 1.19, 1.39), Vector3(0.18, 1.15, 0.7), 7, Vector3(0, 0, -side * 24))
	_pivot(Vector3(1.94, 1.95, 0))
	_drum(Vector3.ZERO, 0.29, 0.24, 2)
	_drum(Vector3.UP * 0.14, 0.19, 0.09, 10)
	for i: int in 3:
		var axis: Vector3 = Vector3.RIGHT.rotated(Vector3.UP, i * TAU / 3)
		_box(axis * 0.82, Vector3(1.33, 0.1, 0.26), 0, Vector3(9, i * 120, 0))
		_box(axis * 1.53, Vector3(0.21, 0.12, 0.28), 8, Vector3(9, i * 120, 0))


static func _wreck_piece(body: RelayModels) -> Mesh:
	Trim.merge(body)
	var mesh: Mesh = _take_mesh(body)
	mesh.surface_set_material(0, Trim.material())
	body.free()
	return mesh


static func wreck_part(code: String, owner: int) -> Mesh:
	var key: String = "%s/%d" % [code, owner]
	if _wreck_parts.has(key):
		return _wreck_parts[key]
	var part: RelayModels = RelayModels.new()
	part.team = owner
	part._mount = part
	match code:
		"KestrelScout":
			# The wheel lands hub up, with its suspension arm still caught under the tyre.
			var hub: Vector3 = Vector3(0.25, -0.035, 0)
			part._drum(hub, DRIVES[code].x, 0.41, 0, 10)
			part._drum(hub + Vector3.UP * 0.22, 0.29, 0.07, 4)
			part._drum(hub + Vector3.UP * 0.25, 0.14, 0.12, 1, 6)
			part._box(hub + Vector3(0, 0.235, -0.21), Vector3(0.14, 0.045, 0.14), 8)
			part._beam(Vector3(-0.15, -0.08, 0), Vector3(-0.63, 0.04, 0.21), 0.24, 2)
			part._box(Vector3(-0.41, 0.14, 0), Vector3(0.26, 0.12, 0.68), 7, Vector3(13, -17, 18))
		"VanguardRover":
			part._armor(Vector3(0, -0.08, 0.67), Vector3(1.82, 0.48, 1.32), 0.29, 7, 0.15)
			part._armor(Vector3(0, 0.2, 0.67), Vector3(1.5, 0.14, 1.03), 0.21, 3)
			part._box(Vector3(0, 0.28, 0.56), Vector3(0.43, 0.06, 0.8), 7)
			for side: int in [-1, 1]:
				var breech: Vector3 = Vector3(ROVER_SPACING * side, 0, 0)
				part._box(breech, Vector3(0.48, 0.46, 0.59), 1)
				var end: Vector3 = Vector3(breech.x + (0.18 if side > 0 else 0.0), 0, -1.14)
				part._beam(breech, end, 0.26, 2)
				part._box(end, Vector3(0.42, 0.41, 0.39), 0, Vector3(0, -11 if side > 0 else 0, 0))
				part._box(end + Vector3.BACK * 0.09, Vector3(0.46, 0.45, 0.14), 7)
		"CrawlerHarvester":
			part._box(Vector3(0, 0, -0.12), Vector3(2.9, 0.56, 0.25), 2, Vector3(16, 0, 0))
			for tooth: int in [0, 1, 2, 4, 5]:
				part._box(Vector3((tooth - 2.5) * 0.51, -0.16, -0.32), Vector3(0.27, 0.23, 0.41), 8)
			for side: int in [-1, 1]:
				part._beam(Vector3(side * 0.94, 0, -0.1), Vector3(side * 0.82, side * 0.13, 0.44), 0.26, 7)
		"BastionTank":
			part._armor(Vector3(0, -0.14, 0.49), Vector3(2.66, 0.71, 1.92), 0.45, 3, 0.18)
			part._armor(Vector3(0, 0.25, 0.49), Vector3(2.2, 0.17, 1.54), 0.33, 1)
			part._box(Vector3(0, 0.36, 0.43), Vector3(0.58, 0.09, 1.42), 7)
			part._box(Vector3(-0.73, 0.38, 0.56), Vector3(0.51, 0.24, 0.93), 4, Vector3(0, 9, 0))
			part._box(Vector3(0, -0.03, -0.43), Vector3(1.13, 0.73, 0.67), 0)
			part._drum(Vector3(0.09, 0, -0.99), 0.26, 0.86, 2, 8, Vector3(90, -15, 0))
			part._drum(Vector3(0.2, 0, -1.41), 0.17, 0.05, 0, 8, Vector3(90, -15, 0))
		"SpectreSaboteur":
			part._armor(Vector3(0, -0.19, 0), Vector3(1.42, 0.3, 0.96), 0.2, 7)
			for side: int in [-1, 1]:
				var axis: Vector3 = Vector3(90, side * 11, 0)
				var can: Vector3 = Vector3(side * 0.46, 0.04, side * 0.12)
				part._drum(can, 0.29, 1.36, 9, 8, axis)
				for end: int in [-1, 1]:
					var ring: Vector3 = can + Vector3.BACK.rotated(Vector3.UP, deg_to_rad(axis.y)) * end * 0.48
					part._drum(ring, 0.32, 0.18, 1, 8, axis)
		_:
			part.free()
			return null
	_wreck_parts[key] = _wreck_piece(part)
	return _wreck_parts[key]


static func wreck_pod() -> Mesh:
	if _wreck_pod:
		return _wreck_pod
	var pod: RelayModels = RelayModels.new()
	pod._mount = pod
	# The motor can has buckled its orange collar and sheared the bearing off axis.
	pod._drum(Vector3(0, -0.13, 0), 0.52, 0.82, 0)
	pod._drum(Vector3(0, -0.43, 0), 0.54, 0.1, 2)
	pod._drum(Vector3(0, 0.13, 0), 0.57, 0.27, 7, 8, Vector3(7, 0, -8))
	pod._drum(Vector3(0.04, 0.36, 0.04), 0.26, 0.22, 3, 8, Vector3(10, 0, -9))
	pod._drum(Vector3(0.06, 0.478, 0.06), 0.15, 0.044, 0, 8, Vector3(10, 0, -9))
	# A folded spar still carries a pair of exposed, uneven teeth.
	pod._box(Vector3(-0.49, -0.11, 0.07), Vector3(0.32, 0.33, 0.38), 2, Vector3(0, 12, -14))
	pod._spike(Vector3(-0.58, -0.02, 0.15), Vector3(-0.82, 0.23, 0.19), 0.116, 3)
	pod._spike(Vector3(-0.58, -0.18, 0.06), Vector3(-0.73, -0.31, 0.02), 0.09, 6)
	pod._box(Vector3(0.49, 0.14, 0.18), Vector3(0.16, 0.29, 0.14), 0, Vector3(26, -18, 9))
	pod._box(Vector3(0.56, 0.2, 0.09), Vector3(0.31, 0.064, 0.19), 7, Vector3(12, 14, 37))
	_wreck_pod = _wreck_piece(pod)
	return _wreck_pod


static func wreck_rotor() -> Mesh:
	if _wreck_rotor:
		return _wreck_rotor
	var rotor: RelayModels = RelayModels.new()
	rotor._mount = rotor
	rotor._drum(Vector3.ZERO, 0.29, 0.24, 2)
	rotor._drum(Vector3(0, 0.14, 0), 0.19, 0.09, 1)
	rotor._drum(Vector3(0, -0.15, 0), 0.12, 0.1, 3, 6)
	# Leave one gold-tipped blade straight to show how the second bent on impact.
	var axis: Vector3 = Vector3.RIGHT.rotated(Vector3.UP, TAU / 3.0)
	rotor._box(axis * 0.82, Vector3(1.33, 0.1, 0.26), 0, Vector3(9, 120, 0))
	rotor._box(axis * 1.53, Vector3(0.21, 0.12, 0.28), 8, Vector3(9, 120, 0))
	axis = Vector3.RIGHT.rotated(Vector3.UP, 2.0 * TAU / 3.0)
	var fold: Vector3 = axis * 0.88
	rotor._box(axis * 0.52, Vector3(0.77, 0.1, 0.26), 0, Vector3(9, 240, 0))
	var kink: Vector3 = Vector3(-16, 258, 7)
	var outer: Vector3 = Basis.from_euler(kink * (PI / 180.0)).x
	rotor._box(fold + outer * 0.28, Vector3(0.65, 0.1, 0.26), 1, kink)
	rotor._box(fold + outer * 0.65, Vector3(0.19, 0.12, 0.28), 8, kink)
	# The third blade ends at a torn spar, with no live beacon in the hub.
	rotor._box(Vector3(0.42, 0, 0), Vector3(0.56, 0.1, 0.26), 0, Vector3(9, 0, 0))
	rotor._spike(Vector3(0.66, 0, -0.06), Vector3(0.93, 0.11, -0.09), 0.074, 3)
	rotor._spike(Vector3(0.66, 0, 0.07), Vector3(0.79, -0.064, 0.1), 0.066, 2)
	_wreck_rotor = _wreck_piece(rotor)
	return _wreck_rotor


func _rival() -> void:
	_foundation(8, 8, 7)
	_armor(Vector3(0, 1.33, 0), Vector3(7.21, 1.58, 6.72), 0.76, 1, 0.38)
	_armor(Vector3(0, 2.12, 0), Vector3(6.58, 0.35, 6.14), 0.57, 7)
	_armor(Vector3(0, 3.55, -0.65), Vector3(4.46, 2.65, 4.12), 0.72, 0, 0.38)
	_armor(Vector3(0, 4.92, -0.65), Vector3(4.21, 0.42, 3.92), 0.57, 7)
	_armor(Vector3(0, 5.41, -0.65), Vector3(4.52, 0.66, 4.26), 0.58, 1, 0.23)
	_grille(Vector3(0, 5.79, -0.65), 2.74, 8)
	_box(Vector3(0, 1.34, 3.11), Vector3(2.81, 1.7, 0.54), 0)
	_box(Vector3(0, 1.74, 3.41), Vector3(2.29, 0.26, 0.11), 7)
	for side: int in [-1, 1]:
		var x: float = side * 2.58
		_armor(Vector3(x, 3.32, 0.12), Vector3(1.44, 2.19, 4.61), 0.36, 2)
		_armor(Vector3(x, 4.53, 0.12), Vector3(1.47, 0.29, 4.65), 0.39, 7)
		_drum(Vector3(x, 5.54, -1.25), 0.43, 1.97, 0)
		_drum(Vector3(x, 6.53, -1.25), 0.51, 0.26, 7)
		_box(Vector3(x, 5.43, 1.78), Vector3(0.13, 4.11, 0.13), 0)
		_box(Vector3(x, 7.38, 1.78), Vector3(1.58, 0.18, 0.19), 1)
		_box(Vector3(x, 6.07, 1.87), Vector3(1.33, 2.53, 0.09), 7)
		_box(Vector3(x, 6.44, 1.93), Vector3(0.69, 0.69, 0.07), 0, Vector3(0, 0, 45))
		_box(Vector3(x, 6.44, 1.98), Vector3(0.3, 0.3, 0.08), 8, Vector3(0, 0, 45))
		_beam(Vector3(x, 0.61, 3.42), Vector3(x, 3.36, 2.17), 0.61, 0)
		_box(Vector3(side * 0.72, 3.72, 1.33), Vector3(1.48, 0.33, 0.33), 7, Vector3(0, 0, 21 * side))


func _leviathan() -> void:
	_drum(Vector3(0, 0.05, 0), 2.64, 1.41, 12, 14)
	_drum(Vector3(0, 0.79, 0), 2.25, 0.49, 6, 14)
	_drum(Vector3(0, 1.01, 0), 1.86, 0.21, 11, 14)
	_drum(Vector3(0, 1.12, 0), 1.41, 0.17, 0, 14)
	# All fourteen hinged jaws use one mesh, built around its lower pivot.
	_mount = Node3D.new()
	_spike(Vector3.ZERO, Vector3(0.89, 2.34, 0), 0.79, 7)
	_spike(Vector3.ZERO, Vector3(0.22, 3.09, 0), 0.76, 12)
	_spike(Vector3(0.22, 1.46, 0), Vector3(-0.98, 2.91, 0), 0.46, 5)
	Trim.merge(_mount)
	var jaws: MultiMesh = MultiMesh.new()
	jaws.mesh = _take_mesh(_mount)
	_mount.free()
	_mount = self
	jaws.transform_format = MultiMesh.TRANSFORM_3D
	jaws.use_colors = true
	jaws.instance_count = 14
	var crown: MultiMeshInstance3D = MultiMeshInstance3D.new()
	crown.name = "Mandibles"
	crown.multimesh = jaws
	crown.material_override = Trim.material()
	add_child(crown)
	for i: int in jaws.instance_count:
		var turn: Basis = Basis(Vector3.UP, i * TAU / jaws.instance_count)
		var axis: Vector3 = turn.x
		var odd: int = i % 2
		var jaw: Vector3 = axis * 2.2 + Vector3.UP * 0.49
		jaws.set_instance_transform(i, Transform3D(turn.scaled(Vector3(1, 1.0 + odd * 0.23, 1)), jaw))
		jaws.set_instance_color(i, Color.WHITE if odd else Color(0.77, 0.63, 0.53))
		_spike(axis * 1.37 + Vector3.UP, axis * 0.61 + Vector3.UP * (1.63 + odd * 0.36), 0.28, 8)


func _cache() -> void:
	_armor(Vector3(0, 0.44, 0), Vector3(2.6, 0.88, 1.72), 0.23, 2)
	_armor(Vector3(0, 1.0, 0), Vector3(2.65, 0.28, 1.76), 0.22, 7)
	for x: float in [-0.82, 0.82]:
		_box(Vector3(x, 0.72, 0), Vector3(0.23, 0.97, 1.8), 3)
	_box(Vector3(0, 0.7, 0.89), Vector3(0.86, 0.33, 0.08), 10)
	_drum(Vector3(0, 1.31, 0), 0.38, 0.36, 4, 8)
	_drum(Vector3(0, 1.73, 0), 0.16, 0.52, 10, 8)
