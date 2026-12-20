class_name OrdersTest
extends Node

@onready var game: RelayField = $TacticalWorld


func _ready() -> void:
	get_tree().quit(1)
	AudioSynth.muted = true
	game.parser.submit("new 1 173 classic confirm")
	game.parser.submit("ai off")
	var ops: FieldOperations = game.ops
	var war: CombatUnitAI = ops.battle
	var rover: UnitBase = game.rover
	var ip: String = NetworkSim.EAST
	var chosen: UnitBase = ops.spawn("VanguardRover", Vector2(17, 7), ip)
	var close: UnitBase = ops.spawn("VanguardRover", Vector2(2, 6), ip)
	var scout: UnitBase = ops.spawn("VanguardRover", Vector2(0, 0))
	var worker: UnitBase = ops.spawn("CrawlerHarvester", Vector2(1, 0))
	assert(not war.focus_fire(chosen, rover))
	assert(not war.focus_fire(rover, scout))
	assert(not war.focus_fire(worker, chosen))
	assert(not war.focus_fire(rover, null))
	assert(not war.focus_fire(null, chosen))
	chosen.hp = 0.0
	assert(not war.focus_fire(rover, chosen))
	chosen.hp = chosen.maximum
	rover.target = ip
	assert(war.focus_fire(rover, chosen, Vector2(0, 4)))
	assert(rover.state == "FOCUS" and rover.target.is_empty())
	var first: Vector2 = rover.path[-1]
	assert(first.distance_to(chosen.pos + Vector2(0, 4)) < 1.5)
	chosen.pos += Vector2(0, 6)
	war.combat(rover, 0.05)
	assert(not rover.path.is_empty() and rover.path[-1] != first)
	for frame: int in 220:
		rover.advance(0.05)
		war.combat(rover, 0.05)
		if chosen.hp < chosen.maximum:
			break
	assert(chosen.hp < chosen.maximum and close.hp == close.maximum)
	assert(rover.path.is_empty() and rover.pos.distance_to(chosen.pos) <= rover.config.range_m)
	assert(rover.focus_target == chosen)
	ops.vision.refresh()
	chosen.pos += Vector2(6, 0)
	war.combat(rover, 0.05)
	assert(not rover.path.is_empty())
	chosen.flipped = 4.0
	war.combat(rover, 0.05)
	assert(rover.focus_target == null and rover.path.is_empty() and rover.state == "IDLE")
	chosen.flipped = 0.0
	assert(war.focus_fire(rover, chosen))
	var last_seen: Vector2 = chosen.pos
	chosen.pos = Vector2(54, 54)
	war.combat(rover, 0.05)
	assert(rover.focus_target == null and not war.focus_fire(rover, chosen))
	chosen.pos = last_seen
	assert(war.focus_fire(rover, chosen))
	ops.destroy(chosen, "")
	chosen.free()
	war.combat(rover, 0.05)
	assert(rover.focus_target == null and rover.path.is_empty())

	rover.pos = Vector2(-2, 6)
	rover.cooldown = 0.0
	var stealth: UnitBase = ops.spawn("SpectreSaboteur", Vector2(6, 5), ip)
	assert(war.focus_fire(rover, stealth))
	war.combat(rover, 0.05)
	assert(stealth.hp == stealth.maximum and close.hp < close.maximum)
	assert(rover.focus_target == stealth and not rover.path.is_empty())
	stealth.pos = Vector2(1, 5)
	rover.cooldown = 0.0
	war.combat(rover, 0.05)
	assert(stealth.hp < stealth.maximum and rover.path.is_empty())
	stealth.hp = 0.1
	rover.cooldown = 0.0
	war.combat(rover, 0.05)
	assert(rover.focus_target == null and stealth not in ops.units)
	assert(war.focus_fire(rover, close))
	rover.stop()
	assert(rover.focus_target == null)
	assert(war.focus_fire(rover, close))
	var destination: Vector2 = Vector2(-2, 16)
	assert(rover.travel(destination, "MOVE"))
	assert(rover.focus_target == null)
	rover.cooldown = 0.0
	var before: float = close.hp
	war.combat(rover, 0.05)
	assert(close.hp < before and rover.state == "MOVE" and not rover.path.is_empty() and not rover.engaging)

	rover.cooldown = 0.0
	assert(rover.travel(destination, "ATTACK_MOVE"))
	rover.face_on_arrival = Vector2.RIGHT
	war.combat(rover, 0.05)
	assert(rover.engaging and not rover.path.is_empty())
	var here: Vector2 = rover.pos
	for frame: int in 20:
		rover.advance(0.05)
		war.combat(rover, 0.05)
	assert(rover.pos == here)
	ops.destroy(close, "")
	for frame: int in 150:
		game._process(0.05)
	assert(rover.path.is_empty() and rover.state == "IDLE" and rover.pos.distance_to(destination) < 1.5)
	assert(rover.face_on_arrival == Vector2.ZERO and absf(angle_difference(rover.heading, -PI / 2)) < 0.01)

	war.reveal(ip)
	var selected: UnitBase = ops.unit
	game.follow = false
	game.destination = 1
	assert(rover.travel(Vector2(-8, 17), "MOVE"))
	var route: PackedVector2Array = rover.path.duplicate()
	war.raid(ip, [scout, worker])
	assert(scout.state == "RAID" and scout.target == ip)
	assert(worker.target.is_empty() and rover.target.is_empty() and rover.path == route)
	assert(ops.unit == selected and not game.follow and game.destination == 1)
	war.raid(ip, [rover])
	assert(rover.target == ip and game.destination == -1 and not game.follow)
	war.raid(ip)
	assert(rover.state == "RAID" and rover.target == ip and game.follow)
	rover.pos = war.raid_point(ip, 0)
	scout.pos = war.raid_point(ip, 1)
	war._loot(ip)
	assert(rover.state == "RETURN" and scout.state == "RETURN")
	assert(rover.path[-1].distance_to(scout.path[-1]) >= 4.0)
	assert(_converge())
	for speed: int in [1, 4]:
		assert(_passing(speed, false) and _passing(speed, true))
	print("Pursuit, direct fire, attack move, facing, selected raids and passing at 1x and 4x passed")
	get_tree().quit(0)


func _converge() -> bool:
	game.parser.submit("new 1 173 classic confirm")
	game.parser.submit("ai off")
	var left: UnitBase = game.ops.spawn("VanguardRover", Vector2(2, 31))
	var right: UnitBase = game.ops.spawn("VanguardRover", Vector2(30, 31), NetworkSim.EAST)
	var shared: Vector2 = Vector2(16, 31)
	for bot: UnitBase in [left, right]:
		assert(bot.travel(shared, "MOVE"))
	for frame: int in 360:
		game._process(1.0 / 30.0)
		if frame >= 78:
			assert(left.pos.distance_to(right.pos) >= 3.5)
	assert(left.state == "IDLE" and left.pos.distance_to(shared) < 4.1)
	assert(right.state == "PATROL" and right.pos.distance_to(shared) < 4.1)
	return true


func _passing(speed: int, hold: bool) -> bool:
	game.parser.submit("new 1 173 classic confirm")
	game.parser.submit("ai off")
	game.ops.speed = speed
	var start: Vector2 = Vector2(34, 39)
	var end: Vector2 = Vector2(48, 45)
	var middle: Vector2 = start.lerp(end, 0.5)
	var rover: UnitBase = game.ops.spawn("VanguardRover", start)
	var other: UnitBase = game.ops.spawn("VanguardRover", middle if hold else end)
	assert(rover.travel(end, "MOVE"))
	if hold:
		game.ops.select_unit(other)
		game.ops.hold()
	else:
		assert(other.travel(start, "MOVE"))
	for frame: int in range(0, 600, speed):
		game._process(1.0 / 30.0)
		assert(rover.pos.distance_to(other.pos) > 2.0)
		if hold:
			assert(other.holding and other.pos == middle)
		if rover.path.is_empty() and other.path.is_empty():
			break
	assert(rover.state == "IDLE" and rover.pos.distance_to(end) < 1.0)
	assert(other.state == "IDLE" and other.pos.distance_to(middle if hold else start) < 1.0)
	return true
