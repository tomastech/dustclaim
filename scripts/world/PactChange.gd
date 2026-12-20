class_name PactChange
extends RefCounted


static func set_ally(ops: FieldOperations, ip: String, allied: bool) -> bool:
	return set_pair(ops, "", ip, allied)


static func set_pair(ops: FieldOperations, a: String, b: String, allied: bool) -> bool:
	if (a != "" and a not in ops.battle.rivals) or (b != "" and b not in ops.battle.rivals):
		return false
	if a == b or Commanders.allied(a, b) == allied:
		return false
	# Freeze every existing team pair before changing just one relationship.
	if GameState.mode == Commanders.Mode.TEAMS:
		for i: int in GameState.teams.size():
			for j: int in i:
				if GameState.teams[i] == GameState.teams[j]:
					GameState.pacts[i] |= 1 << j
					GameState.pacts[j] |= 1 << i
	GameState.mode = Commanders.Mode.ALLIANCES
	var first: int = Commanders.index(a)
	var second: int = Commanders.index(b)
	GameState.pacts[first] ^= 1 << second
	GameState.pacts[second] ^= 1 << first
	Commanders.mark_truce(a, b, false)
	if not allied and (a.is_empty() or b.is_empty()) and not ops.battle._secured():
		ops.battle.won = false
	_reconcile(ops, a, b, allied)
	return true


static func set_truce(ops: FieldOperations, a: String, b: String, active: bool) -> void:
	if Commanders.allied(a, b) or (a != "" and a not in ops.battle.rivals) or (b != "" and b not in ops.battle.rivals):
		return
	Commanders.mark_truce(a, b, active)
	_reconcile(ops, a, b, active)


static func _reconcile(ops: FieldOperations, a: String, b: String, stand_down: bool) -> void:
	if stand_down:
		_cease_fire(ops, a, b)
		_cease_fire(ops, b, a)
	if a.is_empty() or b.is_empty():
		if not stand_down and ops.events.partner == (b if a.is_empty() else a):
			ops.events.solo()
		ops.squad.prune()
		ops.vision.refresh()
		ops._contacts()
		ops.expedition.refresh_visibility()
		ops.advisor._cache.clear()
		ops.advisor._recall()
	ops.allies.reconcile()


static func _cease_fire(ops: FieldOperations, ip: String, partner: String) -> void:
	if ip.is_empty():
		_stand_down_player(ops, partner)
		return
	var rival: Dictionary = ops.battle.rivals[ip]
	var destination: String = NetworkSim.home_ip if partner.is_empty() else partner
	for key: String in ["last", "priority"]:
		if rival[key] == destination:
			rival[key] = ""
	if rival.get("effect_source", "") == partner:
		rival.effect = 0.0
		rival.active = ""
		rival.erase("effect_source")
	for point: Vector2 in ops.forward.holds.keys():
		if ops.forward.threat_at(point) == ip and not ops.forward.claimable(ip, point):
			ops.forward.holds.erase(point)
	for bot: UnitBase in ops.units:
		if bot.faction != ip:
			continue
		if partner.is_empty() and bot.flipped > 0.0:
			bot.flipped = 0.0
			bot.holding = false
			bot.target = ""
		elif bot.state != "ATTACK" or bot.siege.get("ip", "") != partner:
			continue
		bot.stop()
		ops.battle.patrol(bot)


static func _stand_down_player(ops: FieldOperations, ip: String) -> void:
	ops.defense.cancel(ip)
	ops.signals.stand_down(ip)
	ops.battle.retaliate.erase(ip)
	if ops.battle.blind_source == ip:
		ops.battle.blind_source = ""
		ops.battle.blind = 0.0
	ops.battle.rivals[ip].bomb = ""
	NetworkSim.nodes[ip].running_daemons.erase("proxy")
	var parser: CommandParser = ops.game.parser
	if NetworkSim.current_ip == ip or ip in NetworkSim.route or ip in parser.hops or parser.target == ip or (parser.job == "crack" and parser.argument == ip):
		parser.submit("disconnect")
	if ops.forward.target.get("ip") == ip:
		ops.forward.reset()
	for bot: UnitBase in ops.units:
		if bot.target == ip or (bot.state == "SIEGE" and bot.siege.get("ip") == ip) or (is_instance_valid(bot.focus_target) and bot.focus_target.faction == ip):
			bot.target = ""
			bot.stop()
