class_name AlliedOps
extends RefCounted

var requests: Dictionary = {}
var _ops: FieldOperations
var _answered: Dictionary = {}
var _elapsed: float = 0.0
var _scan: float = 1.0
var _early_guard: bool = false


func _init(ops: FieldOperations) -> void:
	_ops = ops


func _ally(ip: String) -> bool:
	return ip in _ops.battle.rivals and Commanders.allied("", ip)


func _common(ip: String, enemy: String) -> bool:
	return _ally(ip) and enemy in _ops.battle.rivals and not Commanders.peaceful("", enemy) and not Commanders.peaceful(ip, enemy)


func _guard(ip: String) -> UnitBase:
	for bot: UnitBase in _ops.units:
		if bot.faction == ip and bot.state == "GUARD":
			return bot
	return null


func status(ip: String) -> String:
	if not _ally(ip):
		return ""
	if ip in requests:
		return "Needs help"
	var guard: UnitBase = _guard(ip)
	if guard:
		return "Defending" if guard.path.is_empty() else "En route"
	for bot: UnitBase in _ops.units:
		if bot.faction == ip and bot.tactic == CombatUnitAI.RIVAL_RAID:
			return "Raiding " + Commanders.name_of(bot.siege.get("ip", ""))
	return "Ready" if _ops.battle._guard_count(ip) > 0 or _ops.battle.rivals[ip].units > 0 else "Regrouping"


func _volunteer(ip: String, point: Vector2) -> UnitBase:
	var nearest: UnitBase
	for bot: UnitBase in _ops.battle._guards(ip):
		if not bot.engaging and (not nearest or bot.pos.distance_squared_to(point) < nearest.pos.distance_squared_to(point)):
			nearest = bot
	if nearest:
		return nearest
	var account: Dictionary = _ops.battle.rivals[ip]
	if account.units <= 0 or _ops.units.size() >= CombatUnitAI.AI_CAP:
		return null
	account.units -= 1
	return _ops.spawn("VanguardRover", _ops.industry.depot(ip), ip)


func _support(bot: UnitBase, point: Vector2, seconds: float) -> bool:
	bot.stop()
	bot.patrol = -1
	if not bot.travel(point, "GUARD"):
		_ops.battle.patrol(bot)
		return false
	bot.objective = point
	bot.timer = seconds
	return true


func restore(bot: UnitBase, data: Array) -> void:
	_support(bot, Vector2(data[0], data[1]), data[2])


func _send(ip: String, point: Vector2) -> bool:
	var bot: UnitBase = _volunteer(ip, point)
	if not bot or not _support(bot, point, 90.0):
		return false
	_ops.diplomacy.aid(ip, "")
	_ops.alert("%s sending a rover to defend you." % Commanders.name_of(ip))
	AudioSynth.play("message")
	return true


func reinforce(ip: String) -> bool:
	if not _ally(ip):
		return false
	if _guard(ip):
		_ops.game._message("Reinforcements already committed.")
		return false
	if _send(ip, _post(CombatUnitAI.BASES[ip], CombatUnitAI.HOME)):
		return true
	_ops.game._message("No spare rovers. Try again after production.")
	return false


func respond(ip: String, accept: bool) -> bool:
	if not _ally(ip) or (not accept and ip not in requests):
		return false
	var point: Vector2 = requests.get(ip, CombatUnitAI.BASES[ip])
	if accept:
		if _ops.squad.fighters().is_empty():
			_ops.game._message("Select fighters to send.")
			return false
		_ops.squad.armed = ""
		_ops.move_selected(point + point.direction_to(_ops.squad.center()) * 9.0, Vector2.ZERO, true)
		if _ops.squad.orders.is_empty():
			return false
		_ops.diplomacy.aid("", ip)
	if ip in requests:
		_answered[ip] = point
		requests.erase(ip)
	_ops.alert("Reinforcing %s." % Commanders.name_of(ip) if accept else "Support request declined.")
	if accept:
		AudioSynth.play("message")
	return true


func _join(ip: String, target: String) -> UnitBase:
	var point: Vector2 = CombatUnitAI.BASES[target]
	var bot: UnitBase = _volunteer(ip, point)
	if not bot or not _ops.battle._raid_rival(bot, point, 0):
		return null
	coordinate(bot)
	return bot


func coordinate(bot: UnitBase) -> void:
	# Wait outside turret range for the player column, with a limit for blocked routes.
	bot.siege.joint = true
	bot.siege.wait_until = _elapsed + 110.0


func _joint_launch(ip: String, target: String) -> void:
	_ops.diplomacy.aggression(ip, target, 2)
	_ops.diplomacy.aid(ip, "")
	_ops.diplomacy.aid("", ip)


func _joint(target: String) -> bool:
	for bot: UnitBase in _ops.units:
		if bot.siege.get("joint", false) and bot.siege.ip == target:
			return true
	return false


func strike(ip: String, target: String) -> bool:
	if not _common(ip, target) or target not in _ops.battle.revealed:
		_ops.game._message("Choose a mapped common enemy.")
		return false
	if _ops.battle.rivals[target].cooldown > 0 or _joint(target):
		_ops.game._message("Vault sealed or joint strike underway.")
		return false
	var force: Array[UnitBase] = _ops.squad.fighters()
	if force.is_empty():
		_ops.game._message("Select fighters for the joint raid.")
		return false
	var escort: UnitBase = _join(ip, target)
	if not escort:
		_ops.game._message("No allied rovers available.")
		return false
	_ops.attack_core(target)
	if not force.any(func(bot: UnitBase) -> bool: return bot.target == target):
		_ops.battle.patrol(escort)
		return false
	_joint_launch(ip, target)
	_ops.alert("Joint raid with %s on %s." % [Commanders.name_of(ip), Commanders.name_of(target)])
	AudioSynth.play("message")
	return true


func _partners(enemy: String, point: Vector2) -> Array[String]:
	var options: Array[String] = []
	for ip: String in CombatUnitAI.BASES:
		if _common(ip, enemy) and ip not in requests:
			options.append(ip)
	options.sort_custom(func(a: String, b: String) -> bool: return CombatUnitAI.BASES[a].distance_squared_to(point) < CombatUnitAI.BASES[b].distance_squared_to(point))
	return options


func join_raid(target: String) -> void:
	if target not in CombatUnitAI.BASES or _joint(target):
		return
	for ip: String in _partners(target, CombatUnitAI.BASES[target]):
		if _join(ip, target):
			_joint_launch(ip, target)
			_ops.alert("%s joins your raid on %s." % [Commanders.name_of(ip), Commanders.name_of(target)])
			AudioSynth.play("message")
			return


func rallying(bot: UnitBase) -> bool:
	if bot.tactic != CombatUnitAI.RIVAL_RAID or not bot.siege.has("wait_until") or bot.pos.distance_to(bot.objective) > 31.0:
		return false
	var wait: bool = false
	for player: UnitBase in _ops.units:
		if player.target == bot.siege.ip:
			if player.pos.distance_to(bot.objective) <= 35.0:
				wait = false
				break
			wait = true
	if wait and _elapsed < bot.siege.wait_until:
		return true
	bot.siege.erase("wait_until")
	return false


func reconcile() -> void:
	for bot: UnitBase in _ops.units:
		if (bot.state == "GUARD" and bot.faction in CombatUnitAI.BASES and not _ally(bot.faction)) or (bot.siege.get("joint", false) and not _common(bot.faction, bot.siege.ip)):
			_ops.battle.patrol(bot)
	tick(0.0)


func _post(approach: Vector2, point: Vector2) -> Vector2:
	return _ops.game._nearest(point.move_toward(approach, 12.0))


func _cover(enemy: String, point: Vector2, early: bool = false) -> bool:
	var partners: Array[String] = _partners(enemy, point)
	for ip: String in partners:
		var guard: UnitBase = _guard(ip)
		if guard:
			guard.timer = maxf(guard.timer, 15.0)
			if guard.objective.distance_to(point) > 5.0 and not guard.engaging:
				_support(guard, point, 90.0)
			return true
	for ip: String in partners:
		if early and _ops.battle._guard_count(ip) < 2:
			continue
		if _send(ip, point):
			return true
	return false


func tick(delta: float) -> void:
	_elapsed += delta
	_scan += delta
	if delta > 0.0 and _scan < 1.0:
		return
	var step: float = _scan if delta > 0.0 else 0.0
	_scan = 0.0
	if Commanders.enemy_count() == _ops.battle.rivals.size():
		requests.clear()
		_answered.clear()
		return
	var danger: Dictionary = {}
	var attacker: String = ""
	var nearest: float = INF
	var post: Vector2 = CombatUnitAI.HOME
	for bot: UnitBase in _ops.units:
		if bot.state == "GUARD" and bot.faction in CombatUnitAI.BASES and bot.path.is_empty() and not bot.engaging:
			bot.timer -= step
			if bot.timer <= 0.0:
				_ops.battle.patrol(bot)
		if bot.state != "ATTACK" or not bot.enemy() or bot.faction not in CombatUnitAI.BASES:
			continue
		var owner: String = bot.siege.get("ip", "")
		if owner.is_empty():
			var goal: Vector2 = bot.objective if not bot.tactic.is_empty() else CombatUnitAI.HOME
			if bot.pos.distance_squared_to(goal) >= nearest:
				continue
			attacker = bot.faction
			nearest = bot.pos.distance_squared_to(goal)
			post = _post(bot.pos, goal)
		elif _common(owner, bot.faction):
			danger[owner] = bot.objective
	for ip: String in danger:
		if requests.get(ip, Vector2.INF) != danger[ip] and _answered.get(ip, Vector2.INF) != danger[ip]:
			_ops.alert("%s under attack / Reinforcements requested." % Commanders.name_of(ip))
			AudioSynth.play("message")
	for ip: String in _answered.keys():
		if _answered[ip] == danger.get(ip, Vector2.INF):
			danger.erase(ip)
		else:
			_answered.erase(ip)
	requests = danger
	if not attacker.is_empty():
		_cover(attacker, post)
	elif not _early_guard and _ops.battle._opening <= 85.0 and _ops.battle._opening > 0.0:
		# On Titan a cross-map guard can need more than a minute to reach HQ.
		for enemy: String in CombatUnitAI.BASES:
			if _cover(enemy, _post(CombatUnitAI.BASES[enemy], post), true):
				_early_guard = true
				break
