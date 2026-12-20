class_name SquadTest
extends Node

@onready var game: RelayField = $Main
@onready var ops: FieldOperations = game.ops


func _drag(button: MouseButton, start: Vector2, end: Vector2, additive: bool = false, double_click: bool = false) -> void:
	var press: InputEventMouseButton = InputEventMouseButton.new()
	press.position = start
	press.pressed = true
	press.shift_pressed = additive
	press.double_click = double_click
	press.button_index = button
	game._unhandled_input(press)
	var motion: InputEventMouseMotion = InputEventMouseMotion.new()
	motion.position = end
	motion.relative = end - start
	game._input(motion)
	press.position = end
	press.pressed = false
	game._input(press)


func _ready() -> void:
	get_tree().quit(1)
	AudioSynth.muted = true
	var squad: SquadOrders = ops.squad
	assert(squad.members.size() == 1 and ops.owned_count() == 3)
	var saboteur: UnitBase = ops.units[2]
	var escort: UnitBase = ops.units[1]
	var origin: Vector2 = game.focus
	var rect: Rect2 = Rect2(ops.bot_pixel(saboteur), Vector2.ZERO)
	for bot: UnitBase in ops.units:
		rect = rect.expand(ops.bot_pixel(bot))
	rect = rect.grow(12)
	var rival: UnitBase = ops.spawn("VanguardRover", Vector2(1, 2), NetworkSim.EAST)
	var far_rover: UnitBase = ops.spawn("VanguardRover", Vector2(-105, -112))
	game.hud.portraits[FieldHUD.BOTS.find(escort.code)].pressed.emit()
	assert(squad.members.size() == 3 and far_rover in squad.members and rival not in squad.members)
	game.hud.portraits[FieldHUD.BOTS.find(saboteur.code)].pressed.emit()
	assert(squad.members == [saboteur])
	var click: InputEventMouseButton = InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.shift_pressed = true
	click.pressed = true
	var portrait: BaseButton = game.hud.portraits[FieldHUD.BOTS.find(escort.code)]
	portrait.gui_input.emit(click)
	portrait.pressed.emit()
	assert(squad.members.size() == 4 and saboteur in squad.members and rival not in squad.members)
	var pixel: Vector2 = ops.bot_pixel(escort)
	_drag(MOUSE_BUTTON_LEFT, pixel, pixel)
	_drag(MOUSE_BUTTON_LEFT, pixel, pixel, false, true)
	assert(squad.members.size() == 2 and game.rover in squad.members and escort in squad.members)
	ops.select_unit(saboteur)
	_drag(MOUSE_BUTTON_LEFT, pixel, pixel, true)
	_drag(MOUSE_BUTTON_LEFT, pixel, pixel, true, true)
	assert(squad.members.size() == 3 and saboteur in squad.members and rival not in squad.members and far_rover not in squad.members)
	ops.destroy(far_rover, "")
	_drag(MOUSE_BUTTON_LEFT, rect.end, rect.position)
	assert(game.focus == origin and squad.members.size() == 3 and rival not in squad.members)
	game._click(ops.bot_pixel(escort), false, true)
	assert(squad.members.size() == 2 and escort not in squad.members)
	var at: Vector2 = ops.bot_pixel(escort)
	_drag(MOUSE_BUTTON_LEFT, at - Vector2(16, 16), at + Vector2(16, 16), true)
	assert(squad.members.size() == 3)
	game._click(ops.bot_pixel(rival), true)
	for bot: UnitBase in squad.members:
		assert(bot.focus_target == rival)
	ops.destroy(rival, "")
	ops.hold()
	for bot: UnitBase in squad.members:
		assert(bot.focus_target == null and bot.path.is_empty())
	var dest: Vector2 = Vector2(8, -16)
	for index: int in range(3):
		assert(squad.formation == index)
		var pattern: PackedVector2Array = squad.offsets(3, Vector2.UP)
		if index == 0:
			assert(pattern[0].y == pattern[2].y and pattern[2].x > pattern[0].x)
		elif index == 1:
			assert(pattern[0].y < pattern[1].y and pattern[1].x < pattern[2].x)
		else:
			assert(pattern[0].x == pattern[2].x and pattern[2].y > pattern[0].y)
		var crowded: PackedVector2Array = squad.destinations(game, Vector2(-10, 0), Vector2.UP, squad.members)
		_check_spacing(crowded)
		game.hud.cycle_formation()
	var front: Vector2 = Vector2.RIGHT
	_drag(MOUSE_BUTTON_RIGHT, game.screen(dest), game.screen(dest + front * 5))
	assert(squad.orders.size() == 3)
	_check_spacing(squad.orders)
	for frame: int in range(240):
		game._process(0.05)
	for i: int in range(3):
		var member: UnitBase = squad.members[i]
		assert(member.pos.distance_to(squad.orders[i]) < 1 and member.path.is_empty())
		assert(absf(angle_difference(member.heading, -PI / 2)) < 0.02)
	game.hud.arm("ATTACK")
	game._click(game.screen(Vector2(5, 6)), false)
	for member: UnitBase in squad.members:
		assert(member.state == "ATTACK_MOVE")
	ops.destroy(escort, "Lost")
	assert(squad.members.size() == 2 and escort not in squad.members)
	ops.hold()
	ops.battle.reveal(NetworkSim.EAST)
	game._click(game.hud._map(CombatUnitAI.BASES[NetworkSim.EAST]), true)
	assert(game.rover.target == NetworkSim.EAST and saboteur.target == NetworkSim.EAST)
	ops.battle._loot(NetworkSim.EAST)
	assert(game.rover.path[-1].distance_to(saboteur.path[-1]) >= 4)
	game.hud.cycle_formation()
	var data: Dictionary = JSON.parse_string(JSON.stringify(ops.snapshot()))
	assert(ops.valid(data))
	ops.reset(data)
	assert(ops.squad.formation == 1 and ops.owned_count() == 2)
	assert(game.rover.path[-1].distance_to(ops.units[1].path[-1]) >= 4)
	data.formation = -1
	assert(not ops.valid(data))
	data.erase("formation")
	assert(ops.valid(data))
	_drag(MOUSE_BUTTON_MIDDLE, Vector2(400, 310), Vector2(485, 330))
	assert(game.focus != origin)
	ops.select_building(ops.grid.at(GridBuilder.HQ))
	assert(not game.selected and ops.unit == null)
	assert(_expedition())
	assert(_separate_orders())
	assert(_touch_orders())
	print("Squad selection, touch facing, canceled orders, formations, camera and restore passed")
	get_tree().quit(0)


func _touch_orders() -> bool:
	game.parser.submit("new 1 173 classic confirm")
	ops.paused = true
	game.hud.touch = true
	game.follow = false
	game.yaw = 1.07
	game.focus = Vector2(41, 42)
	game._camera(0)
	var a: UnitBase = ops.spawn("VanguardRover", Vector2(34, 39))
	var b: UnitBase = ops.spawn("VanguardRover", Vector2(48, 45))
	var squad: SquadOrders = ops.squad
	var finger: InputEventScreenTouch = InputEventScreenTouch.new()
	var drag: InputEventScreenDrag = InputEventScreenDrag.new()
	var start: Vector2 = game.screen(game.focus)
	var finish: Vector2 = start + Vector2(80, 60)
	var anchor: Vector2 = game.project(start)
	var facing: Vector2 = anchor.direction_to(game.project(finish))
	for command: String in ["MOVE", "ATTACK"]:
		ops.select_group([a,b])
		game.hud.arm(command)
		assert("Drag" in game.notice and not "Right" in game.notice)
		var slots: PackedVector2Array = squad.destinations(game, anchor, facing, squad.members)
		for cancel: bool in [true, false]:
			finger.pressed = true
			finger.canceled = false
			finger.position = start
			game._input(finger)
			drag.position = finish
			game._input(drag)
			assert(game.orienting() and squad.armed == command and squad.members == [a,b])
			finger.position = finish
			finger.pressed = false
			finger.canceled = cancel
			game._input(finger)
			assert(not game.orienting() and squad.members == [a,b] and ops.paused)
			if cancel:
				assert(squad.armed == command and a.path.is_empty() and b.path.is_empty())
		assert(squad.orders == slots and squad.armed.is_empty() and squad.attacking == (command == "ATTACK"))
		for member: UnitBase in squad.members:
			assert(member.state == ("MOVE" if command == "MOVE" else "ATTACK_MOVE"))
			assert(member.face_on_arrival.dot(facing) > 0.999)
		for frame: int in 140:
			a.advance(0.05)
			b.advance(0.05)
		for member: UnitBase in squad.members:
			assert(member.path.is_empty() and Vector2(-sin(member.heading), -cos(member.heading)).dot(facing) > 0.999)
		start += Vector2(-114, 110)
		finish = start + Vector2(-46, 80)
		anchor = game.project(start)
		facing = anchor.direction_to(game.project(finish))
	ops.select_unit(a)
	game.hud.arm("MOVE")
	finger.pressed = true
	finger.position = start
	game._input(finger)
	finger.pressed = false
	finger.position += Vector2(6, 6)
	game._input(finger)
	assert(a.state == "MOVE" and a.face_on_arrival == Vector2.ZERO)
	game.hud.arm("PATROL")
	assert("Start" in game.notice)
	squad.mark_patrol(game, a.pos)
	squad.mark_patrol(game, b.pos)
	assert("Start" in game.notice and not "Enter" in game.notice)
	return true


func _expedition() -> bool:
	var squad: SquadOrders = ops.squad
	squad.change([game.rover, ops.units[1]])
	squad.armed = "SCOUT"
	squad.move(game, Vector2(220, 220))
	assert(squad.orders.size() == 2)
	_check_spacing(squad.orders)
	for bot: UnitBase in squad.members:
		assert(bot.state == "SCOUT" and bot.scout_goal == Vector2(190, 190))
		assert(bot.path[-1].x > 170 and bot.path[-1].y > 170)
		assert(bot.path[-1].x <= 190 and bot.path[-1].y <= 190)
	squad.mark_patrol(game, Vector2(-172, -172))
	squad.mark_patrol(game, Vector2(-148, -156))
	squad.start_patrol(game)
	for bot: UnitBase in squad.members:
		assert(bot.state == "CIRCUIT" and bot.circuit.size() == 2)
		for point: Vector2 in bot.circuit:
			assert(point.x < -120 and point.y < -120)
	var drone: UnitBase = ops.spawn("SkyCraneDrone", Vector2.ZERO)
	ops.expedition.scores[""][1] = 2
	assert(drone.travel(Vector2(-230, 150), "MOVE"))
	assert(drone.path[-1] == Vector2(-190, 150))
	for frame: int in 60:
		drone.advance(0.05)
	assert(is_equal_approx(drone.speed, float(drone.config.speed_mps) * 1.08))
	return true


func _separate_orders() -> bool:
	var target: Vector2 = Vector2(41, 42)
	var enemy: UnitBase = ops.spawn("VanguardRover", target, NetworkSim.EAST)
	var left: UnitBase = ops.spawn("VanguardRover", Vector2(34, 39))
	var right: UnitBase = ops.spawn("VanguardRover", Vector2(48, 45))
	ops.select_unit(left)
	ops.move_selected(target)
	assert(left.path[-1] == target)
	ops.destroy(enemy, "")
	ops.select_unit(right)
	ops.move_selected(target)
	var reserved: Vector2 = right.path[-1]
	assert(left.path[-1] == target and target.distance_squared_to(reserved) >= 17.0)
	assert(reserved.x > target.x and not game.navigation.is_point_solid(Vector2i(reserved)))
	for frame: int in 100:
		left.advance(0.05)
		right.advance(0.05)
	assert(left.pos == target and right.pos == reserved)
	ops.select_unit(left)
	ops.hold()
	ops.select_unit(right)
	ops.move_selected(target)
	assert(left.holding and right.path.is_empty() and right.pos == reserved)
	var drone: UnitBase = ops.spawn("SkyCraneDrone", Vector2(44, 37))
	ops.select_unit(drone)
	ops.move_selected(target)
	return drone.path[-1] == target and left.holding


func _check_spacing(slots: PackedVector2Array) -> void:
	for i: int in range(slots.size()):
		assert(slots[i].is_finite() and not game.navigation.is_point_solid(Vector2i(slots[i])))
		for j: int in range(i):
			assert(slots[i].distance_to(slots[j]) >= 4)
