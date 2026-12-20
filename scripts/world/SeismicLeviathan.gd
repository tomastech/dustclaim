class_name SeismicLeviathan
extends Node3D

const RANGE: float = 8.0
const WARNING: float = 9.0
const BREACH: float = 2.4

var ops: FieldOperations
var heat: float = 0.0
var center: Vector2
var warning: float = 0.0
var breach: float = 0.0
var beast: RelayModels
var ring: Node3D
var _jaws: MultiMesh
var _rests: Array[Transform3D] = []
var _angle: float = INF


func _ready() -> void:
	beast = RelayModels.new()
	beast.model_name = "SeismicLeviathan"
	add_child(beast)
	beast.scale = Vector3.ONE * 1.18
	beast.hide()
	var crown: MultiMeshInstance3D = beast.get_node_or_null("Mandibles")
	if crown:
		_jaws = crown.multimesh
		for i: int in _jaws.instance_count:
			_rests.append(_jaws.get_instance_transform(i))
	# FieldHUD draws the perimeter. The warning anchor stays fixed on the ground.
	ring = Node3D.new()
	ring.name = "Warning"
	add_child(ring)
	ring.hide()


func exposed(unit: UnitBase) -> bool:
	return not unit.air and unit.carrier == null and not ops.grid.basalt(ops.grid.cell_at(unit.pos))


func danger(unit: UnitBase) -> bool:
	return warning > 0.0 and center.distance_to(unit.pos) <= RANGE and exposed(unit)


func vibrate(unit: UnitBase, strength: float) -> void:
	if warning > 0.0 or breach > 0.0 or not exposed(unit):
		return
	if not unit.faction.is_empty() and not ops.vision.sees(unit.pos):
		return
	if unit.faction.is_empty() and GameState.planets.active_tech(PlanetEvents.World.MERIDIAN):
		strength *= 0.75
	heat = minf(100.0, heat + strength)
	if heat >= 100.0:
		center = unit.pos
		warning = WARNING
		position = ops.game.ground(center) + Vector3.UP * 0.65
		visible = ops.vision.sees(center)
		ring.show()
		if visible:
			ops.alert("Tremor! Leave the red zone or reach basalt.")
			AudioSynth.play("danger")


func tick(delta: float) -> void:
	if warning > 0:
		warning = maxf(0.0, warning - delta)
		if warning == 0.0:
			ring.hide()
			heat = 0.0
			breach = BREACH
			visible = ops.vision.sees(center)
			if visible:
				if not ops.grid.basalt(ops.grid.cell_at(center)):
					ops.history.impact(center, 1.0, true)
				AudioSynth.play("breach")
			for unit: UnitBase in ops.units.duplicate():
				if exposed(unit) and center.distance_to(unit.pos) <= RANGE:
					ops.destroy(unit, "Lost to a Seismic Leviathan")
	if breach > 0:
		breach = maxf(0.0, breach - delta)
		beast.visible = breach > 0.0
		_pose(BREACH - breach)


func _pose(age: float) -> void:
	var angle: float = 0.14
	var height: float = -0.65
	if OrbitUI.motion:
		var rise: float = smoothstep(0.0, 0.28, age)
		var bite: float = smoothstep(0.34, 0.51, age)
		var settle: float = smoothstep(0.52, 0.81, age)
		var retreat: float = smoothstep(1.05, BREACH, age)
		height += 0.32 * (rise - bite) - 0.22 * (bite - settle) - 6.0 * (1.0 - rise + retreat)
		angle = -0.24 + 0.56 * bite - 0.14 * settle + 0.09 * retreat
	beast.position.y = height
	if beast._player:
		beast._player.active = OrbitUI.motion
	if angle == _angle:
		return
	_angle = angle
	for i: int in _rests.size():
		var hinge: Transform3D = _rests[i]
		hinge.basis = hinge.basis.rotated(hinge.basis.z, angle)
		_jaws.set_instance_transform(i, hinge)
