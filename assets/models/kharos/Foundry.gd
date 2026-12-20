class_name KharosFoundry
extends "res://scripts/world/RelayModels.gd"

const BUDGET := {"SilicaRefinery": 2200, "GeothermalTap": 1400, "CrawlerHarvester": 1150, "VanguardRover": 1400, "BastionTank": 1440}
const INTAKE := Vector3(0, 4.12, -0.5)
const FAN := Vector3(0, 4.4, 0)
const HATCH := Vector3(0.58, 0.12, 0.66)
const BITE := Vector3(0, -0.46, -0.46)

@export var simplified := false
var skin := ShaderMaterial.new()
static var _machines: Dictionary = {}
const BANK := "res://assets/models/kharos/machines.res"
static var _packed := false
static var _batteries: Dictionary = {}
static var _crawlers: Dictionary = {}
var field_machine := false
var _live := false
var _charge := 0.0
var _gate := 0.0


func _ready() -> void:
	set_process(false)
	assert(model_name in BUDGET)
	name = model_name
	instanced = true
	_mount = self
	if field_machine:
		_field_assembly()
		return
	match model_name:
		"SilicaRefinery": _mill()
		"GeothermalTap": _turbine()
		"CrawlerHarvester": _hauler()
		_: _battery(model_name == "BastionTank")
	skin.shader = preload("res://assets/models/kharos/Enamel.gdshader")
	skin.set_shader_parameter("palette", Trim.material().albedo_texture)
	for node: Node3D in [self, _mount]:
		Trim.merge(node)
		_finish_surface(node)
	pose(0.0, 1.0, 0.0, false)


func _structure() -> void:
	if model_name == "SilicaRefinery":
		_mill()
	elif model_name == "GeothermalTap":
		_turbine()
	else:
		super()


static func prepare() -> void:
	if _packed:
		return
	_packed = true
	if not ResourceLoader.exists(BANK):
		return
	var library: Resource = load(BANK)
	_machines = library.get_meta("machines")
	_batteries = library.get_meta("guns")
	var kits: Dictionary = library.get_meta("kits")
	for key: String in kits:
		var stages: Array[Mesh] = []
		stages.assign(kits[key])
		_kits[key] = stages
	var loaders: Dictionary = library.get_meta("crawlers")
	for livery: int in loaders:
		var parts: Array[Mesh] = []
		parts.assign(loaders[livery])
		_crawlers[livery] = parts


func _field_assembly() -> void:
	prepare()
	# Both permanent meshes are shared. Each site owns its gate, power and damage.
	var key := model_name + str(team)
	skin.shader = preload("res://assets/models/kharos/Enamel.gdshader")
	skin.set_shader_parameter("palette", Trim.material().albedo_texture)
	if not _machines.has(key):
		_structure()
		for node: Node3D in [self, _mount]:
			Trim.merge(node)
			_finish_surface(node)
		_machines[key] = {"body": _take_mesh(self), "moving": _take_mesh(_mount),
			"hit": $Hit.position, "outlet": $Discharge.position, "pivot": _joint.position}
	else:
		var saved: Dictionary = _machines[key]
		_socket("Hit", saved.hit)
		_socket("Discharge", saved.outlet)
		_pivot(saved.pivot)
		_joint.name = "Gate" if model_name == "SilicaRefinery" else "Rotor"
	_fit(self, _machines[key].body)
	_fit(_mount, _machines[key].moving)
	skin.set_shader_parameter("hotspot", $Hit.position)
	skin.set_shader_parameter("grain_map", KharosTerrain._grain)
	for root: Node3D in [self, _mount]:
		for part: Node in root.get_children():
			if part is MeshInstance3D:
				part.material_override = skin
	line_power(false)


func integrity(fraction: float) -> void:
	super(fraction)
	if field_machine:
		skin.set_shader_parameter("loss", 1.0 - clampf(fraction, 0.0, 1.0))


func construct(remaining: float, duration: float) -> void:
	var commissioning := construction_stage < 4 and remaining <= 0.0
	super(remaining, duration)
	if commissioning and OrbitUI.motion:
		_charge = 0.85


func line_power(live: bool) -> void:
	_live = live
	skin.set_shader_parameter("live", live)
	intake(_gate)
	if not live:
		_charge = 0.0
		_joint.rotation = Vector3.ZERO
	_update_charge()


func intake(phase_fraction: float) -> void:
	if not field_machine or model_name != "SilicaRefinery":
		return
	_gate = clampf(phase_fraction, 0.0, 1.0)
	var stroke := sin(PI * _gate) if OrbitUI.motion else float(_gate > 0.0 and _gate < 1.0)
	_joint.rotation.x = deg_to_rad(-40.0 * (1.0 - stroke)) if _live else 0.0


func _update_charge() -> void:
	var flash := sin(PI * sqrt(_charge / 0.85)) if OrbitUI.motion else 0.0
	skin.set_shader_parameter("ignition", flash)


func plant_step(dt: float) -> void:
	if not _live:
		return
	if _charge > 0.0:
		_charge = maxf(0.0, _charge - dt) if OrbitUI.motion else 0.0
		_update_charge()
	if model_name == "GeothermalTap":
		_joint.rotation.y = fposmod(_joint.rotation.y + dt * TAU / 2.04, TAU) if OrbitUI.motion else 0.0
	elif not OrbitUI.motion:
		intake(_gate)


func _finish_surface(node: Node3D) -> void:
	for part: Node in node.get_children():
		if not part is MeshInstance3D:
			continue
		var arrays: Array = part.mesh.surface_get_arrays(0)
		var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var paint: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
		var channels: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
		if node == self and not _pivots.is_empty():
			assert(points.size() == _pivots.size())
			arrays[Mesh.ARRAY_TEX_UV2] = _pivots
		for i: int in points.size():
			var p: Vector3 = points[i] if node == self else node.transform * points[i]
			var swatch := floori(channels[i].x * 16)
			var near_heat := clampf(1.0 - p.distance_to($Hit.position) / 3.0, 0.0, 1.0)
			var wear := 0.4 + near_heat * 0.6
			if swatch in [0, 1, 8, 9, 10, 11]:
				wear = 0.0
			elif swatch == 7 or (team >= 3 and swatch == 5):
				wear *= 0.42
			paint[i].a = wear
		arrays[Mesh.ARRAY_COLOR] = paint
		var surface := ArrayMesh.new()
		surface.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		part.mesh = surface
		part.material_override = skin
		part.name = "Shell" if node == self else "Mechanism"


func _socket(id: String, p: Vector3) -> void:
	var socket := Marker3D.new()
	socket.name = id
	socket.position = p
	_mount.add_child(socket)


func pose(phase: float, health: float, load_fraction: float, motion: bool, turns := Vector2.ZERO, powered := true) -> void:
	var cycle := clampf(phase, 0.0, 1.0) if motion and powered else 0.0
	var stroke := sin(PI * cycle)
	skin.set_shader_parameter("turns", turns if motion else Vector2.ZERO)
	skin.set_shader_parameter("loss", 1.0 - clampf(health, 0.0, 1.0))
	skin.set_shader_parameter("load_count", ceili(clampf(load_fraction, 0.0, 1.0) * 5))
	skin.set_shader_parameter("live", powered)
	match model_name:
		"SilicaRefinery":
			var closed := stroke if motion else float(powered and phase > 0.0 and phase < 1.0)
			_joint.rotation.x = deg_to_rad(-40.0 * (1.0 - closed))
		"GeothermalTap":
			_joint.rotation.y = TAU * cycle
		"CrawlerHarvester":
			_joint.rotation.x = deg_to_rad(-12.0) * stroke
		_:
			var distance := 0.44 if model_name == "BastionTank" else 0.18
			_turret_head.position = _bearing + _turret_head.basis.z * distance * stroke


func _plinth() -> void:
	if simplified:
		_armor(Vector3(0, 0.28, 0), Vector3(5.6, 0.56, 5.6), 0.68, 1)
	else:
		_foundation(5.6, 5.6, 7)


func _mill() -> void:
	_plinth()
	_socket("Hit", Vector3(1.65, 2.45, 1.32))
	_socket("Discharge", Vector3(0, 3.97, 0.61))
	_armor(Vector3(0, 1.44, 0), Vector3(4.87, 1.8, 4.65), 0.44, 4, 0.18)
	_armor(Vector3(0, 2.35, 0), Vector3(4.75, 0.27, 4.38), 0.45, 1)
	_box(Vector3(0, 1.39, 2.28), Vector3(2.62, 1.67, 0.45), 0)
	_box(Vector3(0, 2.05, 2.53), Vector3(2.35, 0.16, 0.1), 10)
	if not simplified:
		for i: int in 5:
			_box(Vector3(0, 0.71 + i * 0.25, 2.53), Vector3(2.2, 0.12, 0.2), 2)
	for side: int in [-1, 1]:
		var x := 1.76 * side
		_section = 1
		_box(Vector3(x, 1.46, 2.29), Vector3(0.62, 1.8, 0.55), 7)
		_section = 3
		_drum(Vector3(x, 3.81, -1.21), 0.61, 3.05, 2, 8 if simplified else 10)
		_drum(Vector3(x, 4.71, -1.21), 0.73, 0.35, 7)
		_drum(Vector3(x, 5.4, -1.21), 0.59, 0.4, 4)
		_drum(Vector3(x, 5.62, -1.21), 0.39, 0.14, 10)
		if not simplified:
			_drum(Vector3(x, 2.96, -1.21), 0.74, 0.36, 7)
			_box(Vector3(x, 2.54, 1.64), HATCH, 3)
			_beam(Vector3(x, 3.96, -1.09), Vector3(x, 3.4, 0.66), 0.38, 6)
			_beam(Vector3(x, 3.4, 0.66), Vector3(1.04 * side, 3.4, 0.66), 0.38, 8)
	_section = 2
	_armor(Vector3(0, 3.07, 0.58), Vector3(1.69, 1.4, 1.77), 0.3, 7, -0.46)
	_armor(Vector3(0, 3.82, 0.58), Vector3(2.94, 0.24, 2.82), 0.46, 4)
	_armor(Vector3(0, 3.96, 0.58), Vector3(2.52, 0.1, 2.22), 0.33, 0)
	for side: int in [-1, 1]:
		_box(Vector3(side * 1.23, 4.04, 0.6), Vector3(0.16, 0.14, 1.79), 10)
		_box(Vector3(0, 4.02, 0.6 + side * 0.62), Vector3(1.64, 0.1, 0.22), 9)
	_pivot(INTAKE)
	_joint.name = "Gate"
	_armor(Vector3(0, 0, 1.04), Vector3(2.24, 0.2, 2.12), 0.24, 7)
	for side: int in [-1, 1]:
		_box(Vector3(0, 0.112 * side, 1.07), Vector3(1.89, 0.08, 1.61), 1)
		_box(Vector3(0, 0.17 * side, 1.07), Vector3(1.55, 0.07, 0.37), 10)


func _turbine() -> void:
	_plinth()
	_socket("Hit", Vector3(-1.3, 2.83, 1.4))
	_socket("Discharge", FAN + Vector3.UP * 0.5)
	var sides := 8 if simplified else 12
	_drum(Vector3(0, 1.08, 0), 2.26, 1.13, 1, sides)
	_drum(Vector3(0, 1.71, 0), 2.14, 0.31, 7, sides)
	_section = 2
	_drum(Vector3(0, 2.42, 0), 1.58, 1.18, 2, sides)
	_drum(Vector3(0, 2.87, 0), 1.74, 0.3, 10, sides)
	_drum(Vector3(0, 3.54, 0), 1.88, 1.07, 4, sides)
	_drum(Vector3(0, 4.03, 0), 2.07, 0.32, 7, sides)
	_drum(Vector3(0, 4.22, 0), 1.88, 0.16, 0, sides)
	_section = 3
	for side: int in [-1, 1]:
		var x := side * 2.15
		_drum(Vector3(x, 2.9, -1.26), 0.46, 4.74, 6)
		_drum(Vector3(x, 5.31, -1.26), 0.61, 0.62, 7)
		_drum(Vector3(x, 5.65, -1.26), 0.47, 0.14, 0)
		if not simplified:
			for z: float in [-1.0, 1.0]:
				var elbow := Vector3(0.96 * side, 3.6, 2.13 * z)
				_beam(elbow, Vector3(elbow.x, 3.6, 1.31 * z), 0.4, 7)
				_beam(elbow, Vector3(elbow.x, 0.59, 2.13 * z), 0.4, 6)
				_box(Vector3(elbow.x, 2.43, elbow.z), HATCH, 1)
	_pivot(FAN)
	_joint.name = "Rotor"
	for i: int in 6:
		var step := i * PI / 3.0
		_box(Vector3.RIGHT.rotated(Vector3.UP, step) * 1.06, Vector3(1.28, 0.13, 0.54), 3, Vector3(17, i * 60, 0))
	_drum(Vector3.ZERO, 0.55, 0.46, 1)
	_drum(Vector3.UP * 0.27, 0.38, 0.16, 10)

func _tracks() -> void:
	var heavy := model_name == "BastionTank"
	var worker := model_name == "CrawlerHarvester"
	var radius: float = DRIVES[model_name].x
	var span: float = DRIVES[model_name].y
	var reach := 4.61 if heavy else (3.44 if worker else 3.88)
	var z := 0.27 if heavy else (0.16 if worker else 0.38)
	for side: int in [-1, 1]:
		var x := span * side
		_armor(Vector3(x, radius, z), Vector3(0.82 if heavy else 0.64, radius * 2, reach), 0.16, 0)
		_armor(Vector3(x, radius * 2 + 0.16, z), Vector3(1.05 if heavy else 0.73, 0.34, reach), 0.13, 7 if worker else 4)
		_box(Vector3(x, radius * 2 + 0.2, z - reach * 0.5), Vector3(0.51, 0.14, 0.09), 10)
		if simplified:
			continue
		var pitch := 0.84 if heavy else (1.07 if worker else 0.89)
		var total := 5 if heavy else (3 if worker else 4)
		var width := 0.14 if heavy else (0.69 if worker else 0.24)
		for i: int in total:
			var axle := Vector3((1.98 if heavy else (1.23 if worker else 1.44)) * side, radius, z + pitch * (i - 0.5 * (total - 1)))
			_wheel(axle, radius, width, 2 if heavy else 1, Vector3(width * 0.5, radius * 0.48, 0.05), 8 if worker else 3)
		for end: int in [-1, 1]:
			_box(Vector3(x, radius * 2 + 0.37, z + end * (reach * 0.5 - 0.55)), Vector3(0.57, 0.09, 0.45), 1 if worker else 7)

# Build once per livery for the field batches. Cargo comes from the live ore
# mesh, leaving the hub pivots free for the existing vehicle shader.
func field_crawler(livery: int) -> Array[Mesh]:
	prepare()
	if _crawlers.has(livery):
		return _crawlers[livery]
	model_name = "CrawlerHarvester"
	team = livery
	instanced = true
	_mount = self
	_hauler(false)
	Trim.merge(self)
	_finish_surface(self)
	Trim.merge(_mount)
	var chassis := _take_mesh(self)
	var scoop := _take_mesh(_mount)
	for side: int in [-1, 1]:
		var rail := Vector3(0.92 * side, 0.0, -0.5)
		_box(rail, Vector3(0.18, 0.2, 1.0), 3)
		_box(rail + Vector3.BACK * 0.24, Vector3(0.29, 0.28, 0.52), 7)
		_box(rail + Vector3.BACK * 0.06, Vector3(0.31, 0.31, 0.08), 1)
	Trim.merge(_mount)
	var pieces: Array[Mesh] = [chassis, scoop, _take_mesh(_mount)]
	_crawlers[livery] = pieces
	return pieces


func _hauler(fixed_load := true) -> void:
	_tracks()
	_socket("Hit", Vector3(-0.88, 1.69, -1.11))
	_socket("Discharge", Vector3(0, 1.58, 1.91))
	_armor(Vector3(0, 0.83, 0.16), Vector3(2.66, 0.89, 3.48), 0.36, 6)
	_armor(Vector3(0, 1.53, -1.02), Vector3(2.22, 1.11, 1.39), 0.24, 4, 0.15)
	_box(Vector3(0, 1.65, -1.69), Vector3(1.72, 0.51, 0.16), 0)
	_box(Vector3(0, 1.7, -1.78), Vector3(1.31, 0.13, 0.06), 10)
	_box(Vector3(0, 2.118, -1.04), HATCH, 7)
	_box(Vector3(0, 1.29, 0.79), Vector3(2.45, 0.22, 1.99), 0)
	_box(Vector3(0, 1.53, 1.88), Vector3(2.65, 0.77, 0.24), 7)
	for side: int in [-1, 1]:
		_box(Vector3(side * 1.21, 1.62, 0.74), Vector3(0.3, 0.78, 2.15), 7, Vector3(0, 0, -side * 12))
		if not simplified:
			_box(Vector3(side * 0.62, 2.11, -1.04), HATCH, 1)
			_box(Vector3(side * 0.84, 1.64, 1.99), Vector3(0.45, 0.16, 0.02), 11)
	for i: int in (5 if fixed_load else 0):
		var base := Vector3((i - 2) * 0.4, 1.36, 0.43 + (i % 2) * 0.64)
		var first := _pivots.size()
		_spike(base, base + Vector3(0.13, 0.68 + i * 0.05, 0.11), 0.36, 9 + i % 2)
		for j: int in range(first, _pivots.size()):
			_pivots[j] = Vector2(-1, i + 1)
	_pivot(SCOOP_HINGE)
	_joint.name = "Scoop"
	_socket("Bite", BITE)
	_box(Vector3(0, -0.1, -0.24), Vector3(2.91, 0.57, 0.24), 2, Vector3(16, 0, 0))
	_box(Vector3(0, 0.11, -0.34), Vector3(2.75, 0.14, 0.12), 7)
	if simplified:
		_box(Vector3(0, -0.34, -0.34), Vector3(2.78, 0.23, 0.25), 8)
	else:
		for i: int in 6:
			_box(Vector3((i - 2.5) * 0.51, -0.34, -0.34), Vector3(0.27, 0.23, 0.26), 8)

func _battery(heavy: bool) -> void:
	_tracks()
	var width := 3.22 if heavy else 2.52
	var length := 4.24 if heavy else 3.65
	var deck := 1.54 if heavy else 1.34
	_socket("Hit", Vector3(-width * 0.45, deck, -1.3))
	_armor(Vector3(0, 0.69, 0.34), Vector3(width, 0.63, length), 0.4, 1)
	_armor(Vector3(0, deck - 0.315, 0.32), Vector3(width, 0.63, length), 0.4, 7, 0.14)
	_drum(Vector3(0, deck + 0.1, 0.13), 1.26 if heavy else 0.92, 0.25, 0)
	if not simplified:
		_grille(Vector3(0, deck + 0.03, length * 0.5 - 0.21), 1.45, 3)
	if heavy:
		_weapon(Vector3(0, 2.1, 0.15))
		_armor(Vector3.ZERO, Vector3(2.81, 0.85, 2.7), 0.53, 4, 0.19)
		_armor(Vector3(0, 0.46, 0), Vector3(2.17, 0.16, 2.14), 0.32, 1)
		_box(Vector3(0, 0.55, 0), Vector3(0.52, 0.11, 2.06), 7)
		_box(Vector3(0, 0, -1.13), Vector3(1.08, 0.74, 0.71), 0)
		_drum(Vector3(0, 0, -2.13), 0.27, 1.98, 2, 8, Vector3(90, 0, 0))
		_box(Vector3(0, 0, -3.27), Vector3(0.82, 0.68, 0.73), 7)
		_box(Vector3(0, 0, -3.65), Vector3(0.63, 0.47, 0.08), 0)
		_box(Vector3(0, 0, -3.69), Vector3(0.4, 0.14, 0.05), 10)
		for side: int in [-1, 1]:
			_box(Vector3(side * 0.72, 0.58, 0.32), HATCH, 4)
		_socket("Discharge", _barrel_tip())
	else:
		_weapon(Vector3(0, 1.76, 0.06))
		_armor(Vector3.ZERO, Vector3(1.95, 0.51, 1.76), 0.32, 7, 0.16)
		_armor(Vector3(0, 0.3, 0.07), Vector3(1.6, 0.15, 1.43), 0.22, 5)
		_box(Vector3(0.37, 0.42, 0.16), HATCH, 1)
		_box(Vector3(0.37, 0.51, -0.14), Vector3(0.49, 0.18, 0.08), 10)
		for side: int in [-1, 1]:
			var rail := Vector3(ROVER_SPACING * side, 0, 0)
			_box(rail + Vector3.FORWARD * 0.87, Vector3(0.48, 0.46, 0.62), 1)
			_drum(rail + Vector3.FORWARD * 1.73, 0.15, 1.23, 2, 8, Vector3(90, 0, 0))
			_box(rail + Vector3.FORWARD * 2.12, Vector3(0.42, 0.45, 0.41), 0)
			_box(rail + Vector3.FORWARD * 2.345, Vector3(0.26, 0.17, 0.08), 10)
			_socket("Port" if side < 0 else "Starboard", rail + Vector3.FORWARD * 2.385)
