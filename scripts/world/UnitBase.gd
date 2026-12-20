class_name UnitBase
extends Node3D

const FIGHTERS: Array[String] = ["VanguardRover", "SpectreSaboteur", "KestrelScout", "BastionTank"]
# Half track and axle positions in local metres, then suspension response per second.
const AXLES := {
	"KestrelScout": Vector4(1.22, -1.19, 1.19, 15.0),
	"VanguardRover": Vector4(1.21, -0.96, 1.71, 11.0),
	"CrawlerHarvester": Vector4(1.23, -0.91, 1.23, 9.0),
	"BastionTank": Vector4(1.57, -1.40, 1.96, 6.5),
}

var code: String
var faction: String
var pos: Vector2
var pickup_origin: Vector2 = Vector2.INF
var hp: float
var maximum: float
var config: Dictionary
var rig: RelayModels
var game: RelayField
var path: PackedVector2Array = []
var yield_time: float = 0.0
var queue_time: float = 0.0
var heading: float = -0.85
var speed: float = 0.0
var state: String = "IDLE"
var cargo: float = 0.0
var mine: int = -1
var outpost_mine: int = -1
var timer: float = 0.0
var cooldown: float = 0.0
var flipped: float = 0.0
var target: String = ""
var auto_raid: bool = false
var focus_target: UnitBase
var siege: Dictionary = {}
var scout_origin: Vector2
var scout_goal: Vector2
var patrol: int = -1
var circuit: PackedVector2Array = []
var waypoint: int = 0
var tactic: String = ""
var objective: Vector2 = Vector2.ZERO
var focus_offset: Vector2
var focus_position: Vector2
var engaging: bool = false
var face_on_arrival: Vector2 = Vector2.ZERO
var carrier: UnitBase
var passenger: UnitBase
var lift_origin: Vector2
var air: bool
var holding: bool = false
var trail_age: float = 0.0
var trailing: bool = false
var trail: Array[Transform3D] = []
var wheel_phase: Vector2 = Vector2.ZERO
var _next_print: float = 0.0
var wear_seed: float = -1.0
var _drive: Vector2
var _rolling := false
var _ground_speed := 0.0
var _lift_time := 0.0
var _last_ground := Vector2.INF
var _travel := 0.0
var _turn := 0.0
var _momentum := 0.0
var _spring := Vector3.ZERO
var _ride := Transform3D.IDENTITY
var _seat := Transform3D.IDENTITY
var _contact_dirty := true
var _suspended := false
var impact_loss: float = 0.0
var _hurt: float = 0.0
var _impact_axis: Vector3
var _impact_origin: Vector2
var _impact_power: float
var _impact_peak: float


static func unlocked(model: Variant, side: Variant = "") -> bool:
	if not model is String or not GameState.units_buildings.units.has(model):
		return false
	var level: int = GameState.units_buildings.units[model].get("campaign_level", 0)
	return level == 0 or (side is String and side == "" and GameState.planets.rank >= level)


func configure(field: RelayField, model: String, point: Vector2, side: String = "") -> void:
	game = field
	code = model
	pos = point
	pickup_origin = Vector2.INF
	faction = side
	config = GameState.units_buildings.units[code]
	air = code == "SkyCraneDrone"
	maximum = float(config.max_hp)
	hp = maximum
	if is_instance_valid(rig):
		rig.free()
	var variant: String = "HostileRover" if not side.is_empty() and code == "VanguardRover" else code
	var battery := FieldOperations.kharos() and code in ["VanguardRover", "BastionTank"] and not ResourceLoader.exists("res://assets/models/%s.glb" % variant)
	rig = preload("res://assets/models/kharos/Battery.gd").new() if battery else RelayModels.new()
	_hurt = 0.0
	impact_loss = 0.0
	rig.instanced = not air
	_rolling = FieldOperations.kharos() and code in AXLES
	_reset_ride()
	_next_print = 0.0
	_drive = RelayModels.DRIVES.get(code, Vector2.ZERO)
	wear_seed = -1.0
	outpost_mine = -1
	patrol = -1
	rig.team = CommandParser.FACTIONS.find(GameState.syndicate) if side.is_empty() else Commanders.model(side)
	rig.model_name = code if battery else variant
	add_child(rig)
	heading = -0.85
	cargo = 0.0
	flipped = 0.0
	mine = -1
	cooldown = 0.0
	carrier = null
	passenger = null
	target = ""
	holding = false
	show()
	stop()
	align()


func hostile() -> bool:
	return (not faction.is_empty()) != (flipped > 0.0)


func enemy() -> bool:
	return hostile() and (faction.is_empty() or not Commanders.peaceful("", faction))


func contact_height() -> float:
	return game.terrain.air_contact(pos) if air else 1.3


func cargo_ratio() -> float:
	var capacity: float = config.get("cargo_capacity", 0.0)
	if not faction.is_empty():
		capacity = minf(capacity, RivalIndustry.LOAD_SIZE)
	return clampf(cargo / capacity, 0.0, 1.0) if capacity > 0.0 else 0.0


static func stronger_hit(strength: float, source: Vector2, previous: float, origin: Vector2) -> bool:
	return strength > previous or (strength == previous and source < origin)


func impact(source: Vector2, intensity: float, loss: float) -> void:
	var force: Vector2 = source.direction_to(pos) if source.is_finite() else Vector2.ZERO
	# Work in chassis-local coordinates, leaving steering and terrain alignment untouched.
	var local: Vector3 = basis.inverse() * Vector3(force.x, 0, force.y)
	var axis: Vector3 = Vector3.UP.cross(local).normalized() if not force.is_zero_approx() else Vector3.RIGHT
	var power: float = (0.32 + intensity * 0.68) * (0.6 if code == "BastionTank" else 1.0)
	if _hurt < CombatUnitAI.HIT_TIME or stronger_hit(power, source, _impact_power, _impact_origin):
		_impact_origin = source
		_impact_axis = axis
		_impact_power = power
	_impact_peak = minf(1.0 - hp / maximum, impact_loss + loss / maximum)
	_hurt = CombatUnitAI.HIT_TIME
	advance_impact(0.0)


func advance_impact(delta: float) -> bool:
	_hurt = maxf(0.0, _hurt - delta)
	var left: float = _hurt / CombatUnitAI.HIT_TIME
	impact_loss = _impact_peak * minf(1.0, left * 2.0)
	if _hurt <= 0.0 or not OrbitUI.motion:
		rig.transform = _ride
		return _hurt > 0.0
	var spring: float = sin((1.0 - left) * 9.0 + 0.32) * left * _impact_power
	var tilt := spring * (0.29 if air else 0.18)
	if FieldOperations.kharos():
		# Compress the near suspension first. An unseen source only dips the hull.
		tilt = -tilt if _impact_origin.is_finite() and game.ops.vision.sees(_impact_origin) else 0.0
	rig.transform = _ride * Transform3D(Basis(_impact_axis, tilt), Vector3.DOWN * spring * (0.36 if air else 0.19))
	return true


func friendly() -> bool:
	return not hostile() or (not faction.is_empty() and Commanders.allied("", faction))


func stop() -> void:
	yield_time = 0.0
	auto_raid = false
	circuit = []
	focus_target = null
	tactic = ""
	objective = Vector2.ZERO
	siege = {}
	face_on_arrival = Vector2.ZERO
	engaging = false
	path.clear()
	timer = 0.0
	state = "IDLE"
	brake()


func brake() -> void:
	speed = 0.0
	if rig:
		rig.activity(air)
		if not air:
			rig.animate("Idle")
	trailing = false


static func clamp_target(point: Vector2) -> Vector2:
	var limit: Vector2 = Vector2.ONE * KharosTerrain.LIMIT
	return point.clamp(-limit, limit)


func travel(point: Vector2, mode: String) -> bool:
	if _rolling and mode in ["MOVE", "ASSEMBLE", "ATTACK_MOVE"]:
		_forget_travel()
	queue_time = 0.0
	auto_raid = false
	if mode != "CIRCUIT":
		circuit = []
	if mode != "FOCUS":
		focus_target = null
	siege = {}
	face_on_arrival = Vector2.ZERO
	engaging = false
	var destination: Vector2 = clamp_target(point)
	if air:
		path = PackedVector2Array([destination])
	else:
		path = game.find_route(pos, destination, self != game.rover)
	if path.is_empty():
		stop()
		if pos.distance_to(destination) > 2.0:
			return false
		if mode in ["MOVE", "ATTACK_MOVE", "ASSEMBLE"]:
			return true
	timer = 0.0
	state = mode
	return true


func align() -> void:
	if _rolling:
		_contact_dirty = true
		if _suspended != (carrier != null) or (not carrier and _last_ground != pos):
			_reset_ride()
	rig.activity(air or speed > 0)
	var normal: Vector3 = Vector3.UP
	var lift: float = 0.08
	if air:
		lift = contact_height() - 0.8
	elif carrier != null:
		lift = game.terrain.air_contact(pos) - 3.5
	else:
		normal = game.ground_normal(pos)
	var facing: Vector3 = Vector3(sin(heading), 0.0, cos(heading))
	basis = Basis(normal.cross(facing).normalized(), normal, facing.slide(normal).normalized())
	position = game.ground(pos) + normal * lift


func face(direction: Vector2, delta: float) -> bool:
	if direction.is_zero_approx():
		return true
	var desired: float = atan2(-direction.x, -direction.y)
	if is_zero_approx(angle_difference(heading, desired)):
		return true
	var previous: float = heading
	heading = rotate_toward(previous, desired, 4.2 * delta)
	_roll(0.0, previous)
	align()
	return is_zero_approx(angle_difference(heading, desired))


# Only integrate authored ground steps. Aligning after a lift, load or grid edit is not travel.
func _roll(distance: float, previous: float) -> void:
	if _rolling:
		_last_ground = pos
	if _drive.x == 0.0 or carrier or not OrbitUI.motion:
		return
	var turn: float = _drive.y * angle_difference(previous, heading)
	if _rolling:
		_travel += distance
		_turn += angle_difference(previous, heading)
		if distance > 0.0:
			# Contact travel on a grade includes the measured rise since the last aligned step.
			var rise: float = game.ground(pos).y - (position.y - basis.y.y * 0.08)
			distance = Vector2(distance, rise).length()
	var circumference: float = TAU * _drive.x
	wheel_phase.x = fposmod(wheel_phase.x + (distance - turn) / circumference, 1.0)
	wheel_phase.y = fposmod(wheel_phase.y + (distance + turn) / circumference, 1.0)


func _forget_travel() -> void:
	_travel = 0.0
	_turn = 0.0
	trail.clear()
	trail_age = 0.0


func _reset_ride() -> void:
	_forget_travel()
	wheel_phase = Vector2.ZERO
	_last_ground = pos
	_suspended = carrier != null
	_lift_time = 0.0
	_ground_speed = 0.0
	_contact_dirty = true
	_spring = Vector3.ZERO
	_momentum = 0.0
	_ride = Transform3D.IDENTITY
	advance_impact(0.0)


func _road_plane(axles: Vector4) -> Transform3D:
	# Fit the grade under both tracks instead of pitching through a hole at the hull centre.
	var back := Vector2(sin(heading), cos(heading))
	var rail := Vector2(back.y, -back.x) * axles.x
	var front := pos + back * axles.y
	var rear := pos + back * axles.z
	var fl: float = game.ground(front - rail).y
	var fr: float = game.ground(front + rail).y
	var rl: float = game.ground(rear - rail).y
	var rr: float = game.ground(rear + rail).y
	var along := (rl + rr - fl - fr) * 0.5 / (axles.z - axles.y)
	var side := (fr + rr - fl - rl) * 0.25 / axles.x
	var grade := Basis(Vector3.UP, heading)
	var normal := grade * Vector3(-side, 1.0, -along).normalized()
	var facing := (grade * Vector3(0, along, 1)).normalized()
	var rest := (fl + fr) * 0.5 - along * axles.y
	var uneven := absf(fl + rr - fr - rl) * 0.25
	return Transform3D(Basis(normal.cross(facing), normal, facing), Vector3(pos.x, rest + 0.028 + uneven * 0.65, pos.y))


func _sling_offset() -> float:
	if not OrbitUI.motion or carrier.path.is_empty() or carrier.pos != pos:
		return 0.0
	var berth := carrier.path[-1]
	var sling := smoothstep(0.0, 0.62, _lift_time)
	if not game.navigation.is_point_solid(Vector2i(berth.round())):
		sling = minf(sling, smoothstep(0.0, 3.8, pos.distance_to(berth)))
	if sling >= 1.0:
		return 0.0
	# Start near the ground even when the crane has already climbed for a ridge.
	# Restore full clearance before the leading wheel reaches the rock.
	for peak: Vector4 in game.terrain._summits.get(KharosTerrain._sector(pos), []):
		var edge := pos.distance_to(Vector2(peak.x, peak.y)) - peak.z
		sling = maxf(sling, 1.0 - smoothstep(1.9, 4.1, edge))
	return -(position.y - game.ground(pos).y - 0.05) * (1.0 - sling)


func _settle(delta: float, detail: float) -> void:
	if _suspended != (carrier != null):
		_reset_ride()
	var next := Transform3D.IDENTITY
	if carrier:
		next.origin.y = _sling_offset()
	elif OrbitUI.motion:
		var axles: Vector4 = AXLES[code]
		var load_ratio: float = cargo_ratio()
		if delta > 0.0:
			var response: float = axles.w / (1.0 + 0.38 * load_ratio)
			var amount: float = 1.0 - exp(-delta * response)
			_ground_speed = _travel / delta
			var acceleration: float = clampf((_ground_speed - _momentum) * response / 11.0, -1, 1)
			_momentum = lerpf(_momentum, _ground_speed, amount)
			var roll: float = clampf(_turn / delta / 4.2, -1, 1)
			if path.size() > 1 and _ground_speed > 0.0:
				var lead := 1.0 - smoothstep(0.0, 0.28 * _ground_speed, pos.distance_to(path[0]))
				var bend := pos.direction_to(path[0]).angle_to(path[1] - path[0])
				roll = clampf(roll - bend * lead * 0.5, -1.0, 1.0)
			var weight: float = clampf(response / 11.0, 0.48, 1.3)
			var pitch := 0.022 * load_ratio + acceleration * 0.043 * weight
			var lean := -roll * weight * (0.014 + minf(_momentum, 6.0) * 0.008)
			var compression := 0.031 * load_ratio + 0.018 * absf(acceleration)
			_spring = _spring.lerp(Vector3(pitch, lean, compression), amount)
			_travel = 0.0
			_turn = 0.0
		if _contact_dirty:
			_seat = _road_plane(axles)
			_contact_dirty = false
		var seat := _seat
		seat.basis *= Basis(Vector3.RIGHT, _spring.x * detail) * Basis(Vector3.BACK, _spring.y * detail)
		seat.basis.y *= 1.0 - _spring.z * detail
		next = transform.affine_inverse() * seat
	else:
		_spring = Vector3.ZERO
		_momentum = 0.0
		_turn = 0.0
		_travel = 0.0
	if _ride != next:
		_ride = next
		advance_impact(0.0)


# Meter the next step so a follower waits for a gap instead of taking the same corner.
func _traffic(limit: float, delta: float) -> float:
	var ahead: Vector2 = pos.direction_to(path[0])
	var gap: float = INF
	var leader: UnitBase
	for other: UnitBase in game.ops.units:
		var offset: Vector2 = other.pos - pos
		var d2: float = offset.length_squared()
		if d2 >= 25.0 or ahead.dot(offset) <= 0.0 or absf(ahead.cross(offset)) >= 2.85:
			continue
		# Precision routes must still reach a patrol marker or a relay beside a parked ally.
		if other.faction == faction and other.path.is_empty() and (other.holding or state not in ["MOVE", "ASSEMBLE", "ATTACK_MOVE"]):
			continue
		if other.air or other.carrier or other.hp <= 0.0 or not other.visible:
			continue
		if faction.is_empty() != other.faction.is_empty() and not game.ops.vision.sees(other.pos if faction.is_empty() else pos):
			continue
		if d2 < gap * gap:
			gap = sqrt(d2)
			leader = other
	if not leader:
		queue_time = 0.0
		return limit
	# Two parked allies can push a passing vehicle back out to the full 4 m spacing radius.
	var parked: bool = leader.faction == faction and leader.path.is_empty() and not leader.engaging
	var wait_gap: float = 4.0 if parked and leader.cooldown <= 0.0 and cooldown <= 0.0 else 3.55
	queue_time = queue_time + delta if gap < wait_gap else 0.0
	# Loosen the gap gradually if a narrow passage offers no way around.
	var clearance: float = maxf(0.0, 3.5 - maxf(0.0, queue_time - 2.0) * 0.4)
	# A moving queue can keep its gap. The rear vehicle should never overtake through the leader.
	if leader.faction == faction and not leader.path.is_empty() and not leader.engaging:
		if (leader.speed > 0.0 or leader.queue_time > 0.0) and leader.pos.direction_to(leader.path[0]).dot(ahead) > 0.5:
			clearance = maxf(clearance, 2.8)
	speed = minf(speed, maxf(0.0, gap - clearance) * 6.0)
	return minf(limit, sqrt(22.0 * maxf(0.0, gap - clearance)))


func digging() -> bool:
	if state != "HARVESTING" or holding or carrier or mine < 0 or mine >= game.ops.patches.size():
		return false
	var seam: Vector2 = game.ops.vein(mine)
	return game.ops.patches[mine] > 0.0 and game.ops.vision.sees(seam) \
		and absf(Vector2(-sin(heading), -cos(heading)).angle_to(seam - pos)) < 0.05


func advance(delta: float) -> void:
	if carrier != null or engaging:
		return
	if path.is_empty():
		if state == "HARVESTING" and not holding and mine >= 0 and mine < game.ops.patches.size():
			if face(game.ops.vein(mine) - pos, delta) and OrbitUI.motion:
				rig.animate("Harvest")
		elif face_on_arrival != Vector2.ZERO and face(face_on_arrival, delta):
			face_on_arrival = Vector2.ZERO
		return
	var offset: Vector2 = path[0] - pos
	var desired: float = atan2(-offset.x, -offset.y)
	var origin: Vector2 = pos
	var previous: float = heading
	heading = rotate_toward(heading, desired, 4.2 * delta)
	var aligned: bool = absf(angle_difference(heading, desired)) < 0.4
	var top: float = float(config.speed_mps) * game.ops.expedition.mobility(self)
	if air and faction.is_empty() and "skycrane_t3.bp" in GameState.vaulted_blueprints:
		top *= 1.35
	var limit: float = minf(top, sqrt(20 * offset.length())) if path.size() == 1 else top
	if aligned and code in FIGHTERS:
		limit = _traffic(limit, delta)
	speed = move_toward(speed, limit if aligned else 0.0, delta * 11.0)
	trailing = speed > 1.0 and aligned and not air
	if aligned:
		pos = pos.move_toward(path[0], speed * delta)
		if code in FIGHTERS:
			pickup_origin = origin
			yield_time = 3.0
	var distance: float = origin.distance_to(pos)
	if code == "CrawlerHarvester" and distance > 0.0:
		if state == "RETURN_TO_REFINERY" and cargo > 0.0:
			var direction: Vector2 = origin.direction_to(pos)
			while _next_print < distance:
				game.ops.history.track(game.ops, self, origin + direction * _next_print, direction)
				_next_print += 0.5
			_next_print -= distance
		else:
			_next_print = 0.0
	_roll(distance, previous)
	align()
	if passenger != null:
		passenger.pos = pos
		passenger.align()
		if passenger._rolling:
			passenger._lift_time += delta
	if pos.is_equal_approx(path[0]):
		path.remove_at(0)
		if path.is_empty():
			rig.activity(air)
			if state in ["MOVE", "RETURN", "ATTACK_MOVE", "ASSEMBLE"]:
				state = "IDLE"
			speed = 0.0
			trailing = false


func patrol_leg(points: PackedVector2Array, index: int) -> bool:
	for i: int in points.size():
		var cursor: int = (index + i) % points.size()
		if pos.distance_squared_to(points[cursor]) < 0.25:
			continue
		if travel(points[cursor], "CIRCUIT") and not path.is_empty():
			circuit = points
			waypoint = cursor
			return true
	stop()
	return false


func snapshot() -> Dictionary:
	return {"code": code, "faction": faction, "x": pos.x, "z": pos.y, "hp": hp, "cargo": cargo,
		"outpost_mine": outpost_mine,
		"flipped": flipped, "target": target, "holding": holding, "mine": mine, "cooldown": cooldown, "patrol": patrol}
