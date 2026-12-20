class_name CampaignPilot
extends RefCounted

var status: String = "Assessing the field"
var _ops: FieldOperations
var _review: float = 0.0
var _talk: float = 0.0
var _raid: float = 0.0
var _link: String = ""


func _init(ops: FieldOperations) -> void:
	_ops = ops


func valid(data: Variant) -> bool:
	return data is Dictionary and (data.is_empty() or (data.size() == 2 and _ops._number(data.get("talk"), 0, 60) and _ops._number(data.get("raid"), 0, 180)))


func snapshot() -> Dictionary:
	return {"talk": _talk, "raid": _raid}


func reset(data: Dictionary) -> void:
	_talk = float(data.get("talk", 8.0))
	_raid = float(data.get("raid", 0.0))
	_review = 5.0
	_link = ""
	status = "Assessing the field"


func release_terminal() -> void:
	if _link.is_empty():
		return
	var parser: CommandParser = _ops.game.parser
	if NetworkSim.current_ip == _link or (parser.job == "crack" and parser.argument == _link):
		if parser.job.is_empty():
			parser.submit("scrub_log")
		parser.submit("disconnect")
	_link = ""


func relinquish(recall: bool) -> void:
	release_terminal()
	cancel_attacks(recall)
	_review = 0.0
	status = "Reviewing orders"


func avoid(ip: String) -> void:
	cancel_attacks(true, ip)
	_review = 0.0


func cancel_attacks(recall: bool = true, only: String = "") -> void:
	_ops.signals.pilot.stop(only)
	if _link in _ops.battle.rivals and (only.is_empty() or _link == only):
		release_terminal()
	for bot: UnitBase in _ops.units:
		if not bot.auto_raid or bot.state != "RAID" or bot.faction != "":
			continue
		if not only.is_empty() and bot.target != only:
			continue
		bot.target = ""
		bot.stop()
		if recall and not bot.holding and not bot.carrier:
			bot.travel(CombatUnitAI.RALLY, "RETURN")


func _connect(ip: String) -> void:
	var parser: CommandParser = _ops.game.parser
	parser.submit("crack " + ip)
	if parser.job == "crack":
		_link = ip
		status = "Linking / " + NetworkSim.nodes[ip].name


func _trail() -> void:
	var game: RelayField = _ops.game
	var parser: CommandParser = game.parser
	if _link.is_empty():
		if NetworkSim.SUNDIAL not in NetworkSim.known:
			parser.submit("scan")
		_connect(game.ips[game.goal])
		return
	if _link != game.ips[game.goal]:
		release_terminal()
		return
	if game.goal == 4:
		status = "Recovering the vault blueprint"
		parser.submit("download skycrane_t3.bp")
		return
	parser.submit("scan")
	parser.submit("cat ghost.log")
	var tape: String = NetworkSim.nodes[_link].files.get("ghost.log", "")
	var address: String
	if game.goal == 1:
		game.decoded = ""
		parser.submit("base64 " + tape.get_slice("base64 ", 1).get_slice("\n", 0))
		address = game.decoded
	else:
		var carrier: int = tape.get_slice("carrier (", 1).get_slice(" ", 0).to_int()
		var drift: int = tape.get_slice("drift (", 1).get_slice(" ", 0).to_int()
		address = "203.0.113.%d" % (carrier - drift)
	if address.is_valid_ip_address():
		parser.submit("decode " + address)
	if address in NetworkSim.known:
		status = "Decoding / " + NetworkSim.nodes[_link].name
		parser.submit("download cracker_v%d.bin" % int(NetworkSim.nodes[address].required_tier))
	if parser.job.is_empty():
		release_terminal()


func _network(attack: int) -> void:
	var game: RelayField = _ops.game
	var parser: CommandParser = game.parser
	if game.terminal.visible or not parser.job.is_empty() or not parser.target.is_empty() or not game.tape.is_empty():
		return
	if NetworkSim.current_ip != _link:
		_link = ""
		if NetworkSim.current_ip != NetworkSim.home_ip:
			return
	if game.goal != 0:
		_trail()
		return
	if not _link.is_empty():
		if _link in _ops.battle.rivals and attack > 0 and not Commanders.peaceful("", _link) and not _ops.advisor.standing.avoids(_link):
			parser.submit("triangulate")
			status = "Mapped " + Commanders.name_of(_link) + " core"
		elif _link in [NetworkSim.SUNDIAL, NetworkSim.MESA]:
			parser.submit("scan")
		release_terminal()
		return
	if attack == 0 or _ops.battle.peace_left() > 0.0:
		return
	var unknown: bool = false
	for ip: String in _ops.battle.rivals:
		if Commanders.peaceful("", ip) or ip in _ops.battle.revealed or _ops.advisor.standing.avoids(ip):
			continue
		if ip in NetworkSim.known:
			_connect(ip)
			return
		unknown = true
	if unknown:
		for relay: String in [NetworkSim.home_ip, NetworkSim.SUNDIAL, NetworkSim.MESA]:
			for ip: String in NetworkSim.nodes[relay].links:
				if ip not in NetworkSim.known and relay in NetworkSim.known:
					if relay == NetworkSim.home_ip:
						parser.submit("scan")
					else:
						_connect(relay)
					return


func _target_reason(ip: String) -> String:
	var war: CombatUnitAI = _ops.battle
	if ip not in war.rivals or ip not in war.revealed:
		return "Choose a mapped hostile core"
	if Commanders.peaceful("", ip):
		return "Protected by a pact or ceasefire"
	if _ops.advisor.standing.avoids(ip):
		return "Avoiding " + Commanders.name_of(ip) + " by standing order"
	if war.rivals[ip].looted or war.rivals[ip].cooldown > 0.0:
		return "Core already looted or sealed"
	if _ops.advisor.plans.blocked("raid", ip):
		return "Target deferred or trading"
	return ""


func _objective() -> String:
	var result: String = ""
	var best: float = INF
	for ip: String in _ops.battle.revealed:
		if not _target_reason(ip).is_empty():
			continue
		var distance: float = CombatUnitAI.HOME.distance_to(CombatUnitAI.BASES[ip])
		var score: float = distance + 6.0 * _ops.diplomacy.trust("", ip) - _ops.signals.pilot.raid_bonus(ip)
		if not _ops.convoys.route(ip).is_empty():
			score += 500.0
		if score < best:
			best = score
			result = ip
	return result


func _all_excluded() -> bool:
	var excluded: bool = false
	for ip: String in _ops.battle.rivals:
		if _ops.battle.rivals[ip].looted or Commanders.peaceful("", ip):
			continue
		if not _ops.advisor.standing.avoids(ip):
			return false
		excluded = true
	return excluded


func raid_reason(ip: String, force: Array[UnitBase] = [], shortage: Dictionary = {}) -> String:
	shortage.clear()
	var ai: FieldAdvisor = _ops.advisor
	var attack: int = ai.priorities.aggression
	var defense: int = ai.priorities.defense
	if not ai.autoplay or ai.paused or attack == 0 or _ops.battle.won:
		return "Automatic attacks inactive"
	if _ops.battle.peace_left() > 0.0:
		return "Next raid window in %ds" % ceili(_ops.battle.peace_left())
	var assigned: int = 0
	for bot: UnitBase in _ops.units:
		if not bot.faction.is_empty():
			continue
		if bot.target != "":
			return "Raiding " + Commanders.name_of(bot.target)
		if ai.garrisons.assigned(bot):
			assigned += 1
			continue
		if ai._idle(bot) and bot.hp >= bot.maximum * 0.45:
			force.append(bot)
	if ip.is_empty() and _all_excluded():
		return "Standing orders exclude all remaining foes"
	if _raid > 0.0:
		return "Regrouping / %ds" % ceili(_raid)
	if ip.is_empty():
		return "Surveying for hostile cores"
	var reason: String = _target_reason(ip)
	if not reason.is_empty():
		return reason
	if defense > 0 and not ai._contacts(FieldAdvisor.LOCAL).is_empty():
		return "Defending before next raid"
	var reserve: int = maxi(0, maxi(ai.standing.guard_target(), defense - 1) - assigned)
	var minimum: int = 2 if attack == 1 else 3
	var size: int = mini(force.size() - reserve, 2 * attack)
	if size < minimum:
		shortage.minimum = minimum
		shortage.assigned = assigned
		return "Mustering / %d of %d ready" % [force.size(), minimum + reserve]
	var target: Vector2 = CombatUnitAI.BASES[ip]
	force.sort_custom(func(a: UnitBase, b: UnitBase) -> bool: return a.pos.distance_squared_to(target) < b.pos.distance_squared_to(target))
	force.resize(size)
	return ""


func raid_why(ip: String) -> String:
	if ip in _ops.signals.pilot.intel:
		return _ops.signals.pilot.brief(ip)
	var distance: float = CombatUnitAI.HOME.distance_to(CombatUnitAI.BASES[ip])
	var goal: String = "Untaken core" if _ops.convoys.route(ip).is_empty() else "Trade partner"
	return "%s / %d m / trust %d" % [goal, roundi(distance), _ops.diplomacy.trust("", ip)]


func _attack() -> void:
	var plans: AegisPlans = _ops.advisor.plans
	if "raid" not in plans.pending:
		var ip: String = _objective()
		status = raid_reason(ip)
		if not status.is_empty():
			return
		plans.propose("raid", ip, "", Vector2i.ZERO, raid_why(ip))
	if "raid" in plans.pending:
		status = "Planning raid on " + Commanders.name_of(plans.pending.raid.ip)


func commit_raid(ip: String) -> bool:
	var force: Array[UnitBase] = []
	if _ops.advisor.plans.pending.get("raid", {}).get("ip") != ip or not raid_reason(ip, force).is_empty():
		return false
	_ops.battle.raid(ip, force, true)
	if not force.any(func(bot: UnitBase) -> bool: return bot.auto_raid):
		return false
	_raid = [0.0, 160.0, 95.0, 48.0][_ops.advisor.priorities.aggression]
	status = "Raiding %s / %d fighters" % [Commanders.name_of(ip), force.size()]
	return true


func tick(delta: float) -> void:
	_review -= delta
	_talk = maxf(0.0, _talk - delta)
	_raid = maxf(0.0, _raid - delta)
	if _review > 0.0:
		return
	_review = 1.0
	if _ops.battle.won:
		release_terminal()
		return
	var settings: Dictionary = _ops.advisor.priorities
	_network(settings.aggression)
	if _talk <= 0.0 and settings.trade > 0 and _ops.menu != "diplomacy":
		_talk = [0.0, 20.0, 14.0, 8.0][settings.trade]
		var news: String = _ops.diplomacy.auto_negotiate(settings.trade, settings.aggression)
		if not news.is_empty():
			status = news
			return
	if _link.is_empty() and _ops.game.goal == 0:
		if GameState.planets.protected:
			status = "Settling / %d delivered / %d caches" % [GameState.planets.delivered[0], _ops.expedition.owners.count("")]
		elif settings.aggression > 0:
			_attack()
		else:
			status = "Holding fire / " + _ops.advisor.expansion_status()
