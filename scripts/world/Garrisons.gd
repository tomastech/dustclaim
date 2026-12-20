class_name Garrisons
extends RefCounted

# A standing order survives a change of crew. A particular assignment lasts only
# while the unit is still carrying out the order we gave it.
class Guard extends RefCounted:
	var bot: UnitBase
	var base: BuildingBase
	var point: Vector2
	var target: UnitBase
	var offset: Vector2

var _ops: FieldOperations
var _guards: Dictionary = {}


func _init(sim: FieldOperations) -> void:
	_ops = sim


func reset() -> void:
	_guards.clear()


func assigned(bot: UnitBase) -> bool:
	if _guards.is_empty() or not is_instance_valid(bot):
		return false
	var guard: Guard = _guards.get(bot.get_instance_id())
	return guard != null and _owns(guard)


func responding(bot: UnitBase) -> bool:
	return assigned(bot) and bot.state != "IDLE"


func count(base: BuildingBase, on_site: bool = false) -> int:
	var total: int = 0
	for guard: Guard in _guards.values():
		if guard.base == base and _owns(guard):
			if not on_site or guard.bot.pos.distance_to(base.world_pos) <= ForwardBases.CONTEST:
				total += 1
	return total


func arrived(base: BuildingBase) -> int:
	return count(base, true)


func _owns(guard: Guard) -> bool:
	if not is_instance_valid(guard.bot) or not _ops.advisor._available(guard.bot, true):
		return false
	var bot: UnitBase = guard.bot
	match bot.state:
		"IDLE":
			return bot.path.is_empty() and bot.face_on_arrival.is_zero_approx()
		"RETURN":
			return not bot.path.is_empty() and bot.path[-1].distance_to(guard.point) < 1.0
		"FOCUS":
			return bot.focus_target == guard.target and bot.focus_offset == guard.offset
	return false


func release(bot: UnitBase) -> void:
	if not is_instance_valid(bot):
		return
	if responding(bot):
		bot.stop()
	_guards.erase(bot.get_instance_id())


func release_all() -> void:
	for guard: Guard in _guards.values():
		if _owns(guard) and guard.bot.state != "IDLE":
			guard.bot.stop()
	reset()


func tick() -> void:
	var ai: FieldAdvisor = _ops.advisor
	if ai.paused or not ai.enabled.defense:
		release_all()
		return
	if _guards.is_empty() and ai.standing.guard_target() == 0:
		return
	var slots: Dictionary = {}
	for base: BuildingBase in _ops.grid.buildings:
		if (base.outpost or base.code == "CommandCore") and base.remaining <= 0.0 and base.hp > 0.0 and ai.standing.guards(base) > 0:
			slots[base] = PackedVector2Array()
	for id: int in _guards.keys():
		var guard: Guard = _guards[id]
		if not _owns(guard) or guard.bot not in _ops.units:
			_guards.erase(id)
			continue
		var base: BuildingBase = guard.base
		if not is_instance_valid(base) or base not in slots or slots[base].size() >= ai.standing.guards(base) or guard.bot.hp < guard.bot.maximum * 0.25:
			release(guard.bot)
			continue
		if guard.bot.state == "FOCUS" and (not is_instance_valid(guard.target) or not _local(guard.target, base)):
			guard.bot.stop()
		if guard.bot.state == "IDLE" and not _station(guard):
			release(guard.bot)
			continue
		slots[base].append(guard.point)
	for base: BuildingBase in slots:
		var taken: PackedVector2Array = slots[base]
		var needed: int = ai.standing.guards(base) - taken.size()
		if needed > 0:
			_recruit(base, taken, needed)


func _station(guard: Guard) -> bool:
	var bot: UnitBase = guard.bot
	if bot.pos.distance_to(guard.point) <= 2.0:
		return true
	if bot in _ops.squad.members or not bot.travel(guard.point, "RETURN"):
		return false
	if bot.path.is_empty() or bot.path[-1].distance_to(guard.base.world_pos) > ForwardBases.CONTEST:
		bot.stop()
		return false
	guard.point = bot.path[-1]
	return true


func _recruit(base: BuildingBase, taken: PackedVector2Array, needed: int) -> void:
	var candidates: Array[UnitBase] = []
	for bot: UnitBase in _ops.units:
		if _ops.advisor._idle(bot) and bot.hp >= bot.maximum * 0.45:
			candidates.append(bot)
	var center: Vector2 = base.world_pos
	candidates.sort_custom(func(a: UnitBase, b: UnitBase) -> bool: return a.pos.distance_squared_to(center) < b.pos.distance_squared_to(center))
	for bot: UnitBase in candidates:
		var point: Vector2 = _ops.forward._staging(bot, center, taken)
		if not point.is_finite():
			continue
		var guard: Guard = Guard.new()
		guard.bot = bot
		guard.base = base
		guard.point = point
		if not _station(guard):
			continue
		_guards[bot.get_instance_id()] = guard
		taken.append(guard.point)
		needed -= 1
		if needed == 0:
			return


func _local(enemy: UnitBase, base: BuildingBase) -> bool:
	var reach: float = FieldAdvisor.RESPONSE
	if enemy.code == "SpectreSaboteur":
		reach = ForwardBases.CONTEST + CombatUnitAI.STEALTH_RANGE - 1.0
	return enemy.enemy() and _ops.spotted(enemy) and enemy.pos.distance_to(base.world_pos) <= reach


func defend(contacts: Array[FieldAdvisor.Contact]) -> int:
	var active: int = 0
	for guard: Guard in _guards.values():
		if not _owns(guard) or not is_instance_valid(guard.base):
			continue
		var bot: UnitBase = guard.bot
		if bot.state == "FOCUS" and is_instance_valid(guard.target) and _local(guard.target, guard.base):
			active += 1
			continue
		# Enter the perimeter before engaging so a capturing force cannot
		# keep reinforcements outside the contest radius.
		if bot.pos.distance_to(guard.base.world_pos) > ForwardBases.CONTEST:
			continue
		for contact: FieldAdvisor.Contact in contacts:
			if not _local(contact.enemy, guard.base):
				continue
			var center: Vector2 = guard.base.world_pos
			var offset: Vector2 = contact.enemy.pos.direction_to(center) * maxf(5.0, contact.enemy.pos.distance_to(center) - ForwardBases.RADIUS)
			if _ops.battle.focus_fire(bot, contact.enemy, offset):
				guard.target = contact.enemy
				guard.offset = bot.focus_offset
				active += 1
				break
	return active
