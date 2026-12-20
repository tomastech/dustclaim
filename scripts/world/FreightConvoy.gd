class_name FreightConvoy
extends Node3D

const CRUISE: float = 5.4
const RADIUS: float = 0.56
const AXLES: Array[float] = [-2.04, -0.68, 0.68, 2.04]

var game: RelayField
var serial: int
var sender: String
var receiver: String
var cargo: String
var price: int
var pos: Vector2
var heading: float = 0.0
var speed: float = 0.0
var hp: float = 200.0
var path: PackedVector2Array = []

static var _bodies: Dictionary = {}
static var _wheel: Mesh
var _rig: RelayModels
var _wheels: UnitRenderer.Batch
var _dust: UnitRenderer.Batch
var _beacon: MeshInstance3D
var _spin: float = 0.0
var _phase: float = 0.0


func configure(field: RelayField, id: int, origin: String, destination: String, goods: String, cost: int, at: Vector2) -> void:
	game = field
	serial = id
	sender = origin
	receiver = destination
	cargo = goods
	price = cost
	pos = at
	_phase = float(serial % 7)


func _ready() -> void:
	_rig = RelayModels.new()
	_rig.model_name = "TradeConvoy"
	add_child(_rig)
	if _rig.get_child_count() == 0:
		_build()
	else:
		for group: String in ["Silica", "Tech"]:
			var loadout: Node3D = _rig.find_child(group, true, false) as Node3D
			if loadout:
				loadout.visible = cargo == group.to_lower()
	_dust = UnitRenderer.Batch.new(game.ops.renderer.bedding.multimesh.mesh)
	_dust.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_dust)
	_align()


func _build() -> void:
	_rig.team = CommandParser.FACTIONS.find(GameState.syndicate) if sender.is_empty() else Commanders.model(sender)
	var key: String = cargo + str(_rig.team)
	if _bodies.has(key):
		var body: MeshInstance3D = MeshInstance3D.new()
		body.mesh = _bodies[key]
		body.material_override = SilicaTrim.material()
		_rig.add_child(body)
	else:
		_chassis()
		# Freight colors must remain legible across all eight faction liveries.
		_rig.team = 0
		_loadout()
		SilicaTrim.merge(_rig)
		_bodies[key] = (_rig.get_child(0) as MeshInstance3D).mesh
	if not _wheel:
		var tire: RelayModels = RelayModels.new()
		tire._mount = tire
		tire._drum(Vector3.ZERO, RADIUS, 0.59, 0, 10, Vector3(0, 0, 90))
		tire._drum(Vector3(0.31, 0, 0), 0.32, 0.07, 2, 8, Vector3(0, 0, 90))
		tire._box(Vector3(0.35, 0.12, 0), Vector3(0.038, 0.29, 0.09), 4)
		SilicaTrim.merge(tire)
		_wheel = (tire.get_child(0) as MeshInstance3D).mesh
		tire.free()
	_wheels = UnitRenderer.Batch.new(_wheel)
	add_child(_wheels)
	_beacon = MeshInstance3D.new()
	var bar: BoxMesh = BoxMesh.new()
	bar.size = Vector3(0.51, 0.17, 0.19)
	_beacon.mesh = bar
	_beacon.position = Vector3(0, 2.47, -1.61)
	SilicaTrim.apply(_beacon, 8 if cargo == "silica" else 10)
	add_child(_beacon)


func _chassis() -> void:
	_rig._armor(Vector3(0, 0.8, 0), Vector3(2.42, 0.74, 5.46), 0.26, 1)
	_rig._armor(Vector3(0, 1.21, 0), Vector3(3.12, 0.23, 5.45), 0.26, 7)
	_rig._armor(Vector3(0, 1.53, -1.7), Vector3(2.62, 0.56, 1.96), 0.26, 4)
	_rig._armor(Vector3(0, 1.96, -1.64), Vector3(2.53, 0.46, 1.82), 0.26, 0, 0.17)
	_rig._box(Vector3(0, 1.97, -2.48), Vector3(1.75, 0.22, 0.06), 10, Vector3(-20, 0, 0))
	_rig._armor(Vector3(0, 2.24, -1.61), Vector3(2.43, 0.16, 1.64), 0.2, 7)
	_rig._drum(Vector3(0, 2.35, -1.61), 0.31, 0.1, 0)
	_rig._box(Vector3(0, 0.86, -2.7), Vector3(2.88, 0.44, 0.27), 2)
	_rig._box(Vector3(0, 1.49, -2.7), Vector3(1.21, 0.24, 0.09), 0)
	for side: int in [-1, 1]:
		_rig._box(Vector3(side * 1.01, 1.47, -2.68), Vector3(0.44, 0.19, 0.13), 5)
		_rig._box(Vector3(side * 1.11, 1.16, 2.73), Vector3(0.34, 0.18, 0.09), 11)
		_rig._box(Vector3(side * 1.36, 1.43, 1.01), Vector3(0.23, 0.21, 3.19), 2)


func _loadout() -> void:
	if cargo == "silica":
		for z: float in [0.19, 1.86]:
			_rig._armor(Vector3(0, 1.83, z), Vector3(2.47, 1.01, 1.54), 0.17, 8, 0.08)
			_rig._box(Vector3(0, 2.35, z), Vector3(1.96, 0.1, 1.12), 7)
			for x: float in [-0.73, 0.73]:
				_rig._box(Vector3(x, 1.9, z), Vector3(0.16, 1.12, 1.59), 1)
	else:
		_rig._armor(Vector3(0, 1.79, 1.04), Vector3(2.48, 0.92, 3.17), 0.26, 9)
		_rig._armor(Vector3(0, 2.27, 1.04), Vector3(2.48, 0.17, 3.17), 0.26, 0)
		for z: float in [0.39, 1.69]:
			_rig._drum(Vector3(0, 2.385, z), 0.55, 0.07, 10, 10)
			_rig._drum(Vector3(0, 2.43, z), 0.3, 0.04, 1)
		for x: float in [-1.24, 1.24]:
			_rig._box(Vector3(x, 1.92, 1.04), Vector3(0.05, 0.17, 2.36), 10)


func _align() -> void:
	var right: Vector3 = game.ground(pos + Vector2.RIGHT) - game.ground(pos - Vector2.RIGHT)
	var back: Vector3 = game.ground(pos + Vector2.DOWN) - game.ground(pos - Vector2.DOWN)
	var normal: Vector3 = back.cross(right).normalized()
	var facing: Vector3 = Vector3(sin(heading), 0.0, cos(heading))
	basis = Basis(normal.cross(facing).normalized(), normal, facing.slide(normal).normalized())
	position = game.ground(pos) + normal * 0.05


func draw_running_gear() -> void:
	if _wheels:
		_beacon.rotation.y = _phase * 2.0
		for side: int in [-1, 1]:
			var rotation_basis: Basis = Basis(Vector3.RIGHT, _spin) * Basis(Vector3.UP, PI if side < 0 else 0.0)
			for axle: float in AXLES:
				_wheels.put(Transform3D(rotation_basis, Vector3(1.27 * side, RADIUS, axle)))
		_wheels.flush()
	else:
		_rig.activity(speed > 0.1)
	if speed > 1.0 and OrbitUI.motion:
		for i: int in 4:
			var age: float = fposmod(-_spin / TAU + i * 0.25, 1.0)
			var offset: Vector3 = Vector3(sin(i * 3.7) * 0.22, 0.31 + age * 0.66, 2.56 + age * RADIUS * TAU)
			_dust.put(Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * (1.0 - age)), offset))
	_dust.flush()


func advance(delta: float) -> void:
	while not path.is_empty() and pos.is_equal_approx(path[0]):
		path.remove_at(0)
	if path.is_empty():
		speed = 0.0
	else:
		var offset: Vector2 = path[0] - pos
		var desired: float = atan2(-offset.x, -offset.y)
		heading = rotate_toward(heading, desired, 3.6 * delta)
		var aligned: bool = absf(angle_difference(heading, desired)) < 0.32
		var target: float = minf(CRUISE, sqrt(18.0 * offset.length())) if path.size() == 1 else CRUISE
		speed = move_toward(speed, target if aligned else 0.0, delta * 9.0)
		if aligned:
			var step: float = minf(offset.length(), speed * delta)
			pos = pos.move_toward(path[0], step)
			_spin = fmod(_spin - step / RADIUS, TAU)
			if pos.is_equal_approx(path[0]):
				path.remove_at(0)
				if path.is_empty():
					speed = 0.0
	_phase = fmod(_phase + delta * 2.0, TAU)
	_align()
