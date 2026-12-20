class_name Diplomacy
extends RefCounted

const ACCEPT: int = 55
const PROPOSE: int = 62
const LEAVE: int = 40
const PACT_LOSS: int = 28
const LIMITS: Dictionary = {"trust": 100, "hurt": 180, "harm": 3, "help": 90, "wait": 240}
const DURATIONS: Dictionary = {"truce": 120, "intel": 120, "demand": 90}
const PRICED: Array[String] = ["sell", "buy", "demand", "import", "export"]
const REVERSE: Dictionary = {"buy": "sell", "sell": "buy", "import": "export", "export": "import", "demand": "demand"}
const CARGO: int = 40
const TECH: Dictionary = {"Kinetix Corp": 1, "Cipher-Vane Collective": 2, "Aether-Dynamics": 4}
const LABELS: Dictionary = {1: "Armor +5%", 2: "Speed +5%", 4: "Mining +5%"}

var offer: String = ""
var kind: String = "alliance"
var price: int = 0
var pitch: String = ""
var expires: int = 0
var history: Array = []
var _ops: FieldOperations
var _ties: Dictionary = {}
var _deals: Dictionary = {}
var _licenses: Dictionary = {}
var _round: int = 0
var _review: int = 60
var _second: float = 0.0


func _init(ops: FieldOperations) -> void:
	_ops = ops


func reset(saved: Dictionary) -> void:
	Commanders.truces.clear()
	if not saved.is_empty():
		_ties = saved.ties.duplicate(true)
		_deals = saved.get("deals", {}).duplicate(true)
		for deal: Dictionary in _deals.values():
			Commanders.mark_truce(deal.a, deal.b, true)
		_licenses = saved.get("licenses", {}).duplicate()
		_round = int(saved.get("round", 0))
		offer = saved.offer
		kind = saved.get("kind", "alliance")
		price = int(saved.get("price", 0))
		pitch = saved.pitch
		expires = int(saved.expires)
		history = saved.history.duplicate(true)
		_review = int(saved.review)
		_second = float(saved.fraction)
		return
	var sides: Array = [""] + CombatUnitAI.BASES.keys()
	for a: String in sides:
		_ties[a] = {}
		for b: String in sides:
			if a == b:
				continue
			var pact: bool = Commanders.allied(a, b)
			_ties[a][b] = {"trust": 66 if pact else 50, "hurt": 0, "harm": 0, "help": 0, "wait": 180 if pact else 0}


func snapshot() -> Dictionary:
	return {"ties": _ties.duplicate(true), "offer": offer, "pitch": pitch, "expires": expires,
		"deals": _deals.duplicate(true), "licenses": _licenses.duplicate(), "round": _round,
		"kind": kind, "price": price,
		"history": history.duplicate(true), "review": _review, "fraction": _second}


static func _pair(a: String, b: String) -> String:
	return a + "/" + b if a < b else b + "/" + a


static func prices(action: String) -> Array[int]:
	if action in ["import", "export"]:
		return [100, 120, 150]
	return [100, 200, 300]


static func _valid_terms(action: Variant, cost: Variant) -> bool:
	if not action is String or not GameState._is_count(cost):
		return false
	if action in ["route", "supply"]:
		return cost == 120
	return int(cost) in prices(action) if action in PRICED else (action in ["truce", "intel", "swap"] and cost == 0)


static func valid(data: Variant) -> bool:
	if not data is Dictionary:
		return false
	if data.is_empty():
		return true
	var sides: Array = [""] + CombatUnitAI.BASES.keys()
	if not data.get("ties") is Dictionary or data.ties.size() != sides.size():
		return false
	for a: String in sides:
		var group: Variant = data.ties.get(a)
		if not group is Dictionary or group.size() != sides.size() - 1:
			return false
		for b: String in sides:
			if a == b:
				continue
			var tie: Variant = group.get(b)
			if not tie is Dictionary or tie.size() != LIMITS.size() + int(tie.has("trade")):
				return false
			if not GameState._is_count(tie.get("trade", 0)) or tie.get("trade", 0) > 180:
				return false
			for key: String in LIMITS:
				if not GameState._is_count(tie.get(key)) or tie[key] > LIMITS[key]:
					return false
	if data.get("offer") not in sides or not GameState._is_count(data.get("expires")) or data.expires > 80:
		return false
	if (data.offer == "") != (data.expires == 0) or not GameState._is_count(data.get("round", 0)):
		return false
	var deals: Variant = data.get("deals", {})
	var licenses: Variant = data.get("licenses", {})
	if not deals is Dictionary or not licenses is Dictionary:
		return false
	for holder: Variant in licenses:
		if holder not in sides or not GameState._is_count(licenses[holder]) or licenses[holder] > 7:
			return false
	for key: Variant in deals:
		var deal: Variant = deals[key]
		if not deal is Dictionary or deal.get("a") not in sides or deal.get("b") not in sides:
			return false
		if key != _pair(deal.a, deal.b) or Commanders.allied(deal.a, deal.b) or deal.get("kind") not in DURATIONS:
			return false
		if not GameState._is_count(deal.get("left")) or deal.left < 1 or deal.left > DURATIONS[deal.kind]:
			return false
	var action: Variant = data.get("kind", "alliance")
	var cost: Variant = data.get("price", 0)
	if action == "alliance":
		if not GameState._is_count(cost) or cost != 0 or (data.offer != "" and Commanders.allied("", data.offer)):
			return false
	elif not _valid_terms(action, cost) or data.offer == "":
		return false
	elif action in DURATIONS and (Commanders.allied("", data.offer) or deals.has(_pair("", data.offer))):
		return false
	if not data.get("pitch") is String or data.pitch.length() > 44 or data.pitch.contains("\n") or (data.offer == "") != (data.pitch == ""):
		return false
	if not GameState._is_count(data.get("review")) or data.review > 60 or not (data.get("fraction") is float or data.get("fraction") is int) or not (data.fraction >= 0 and data.fraction <= 1):
		return false
	if not data.get("history") is Array or data.history.size() > 5:
		return false
	for item: Variant in data.history:
		if not item is Array or item.size() != 2:
			return false
		for line: Variant in item:
			if not line is String or line.length() > 44 or line.contains("\n"):
				return false
	return true


func trust(observer: String, other: String = "") -> int:
	return int(_ties[observer][other].trust)


func cooldown(ip: String) -> int:
	return int(_ties[ip][""].wait)


func stance(ip: String) -> String:
	var memory: Dictionary = _ties[ip][""]
	if memory.hurt > 0:
		return "Remembers your recent attack"
	if memory.help > 0:
		return "Grateful for your military support"
	if memory.wait > 0:
		return "Talks reopen in %d seconds." % memory.wait
	return "Negotiate terms or propose an alliance."


func _change(a: String, b: String, points: int) -> void:
	_ties[a][b].trust = clampi(trust(a, b) + points, 0, 100)


func _delay(a: String, b: String, seconds: int) -> void:
	_ties[a][b].wait = seconds
	_ties[b][a].wait = seconds


func aggression(attacker: String, victim: String, severity: int = 1) -> void:
	if attacker == NetworkSim.home_ip:
		attacker = ""
	if victim == NetworkSim.home_ip:
		victim = ""
	if attacker not in _ties or victim not in _ties or Commanders.peaceful(attacker, victim):
		return
	if offer != "" and ((attacker == offer and victim == "") or (victim == offer and attacker == "")):
		_withdraw("Hostilities resumed")
	# A volley and the eventual loss of a base count as one escalating incident.
	var memory: Dictionary = _ties[victim][attacker]
	var previous: int = int(memory.harm) if memory.hurt > 135 else 0
	memory.hurt = 180
	if previous >= severity:
		return
	memory.harm = severity
	var loss: int = (severity - previous) * 11
	_change(victim, attacker, -loss)
	for witness: String in _ops.battle.rivals:
		if witness == attacker or witness == victim:
			continue
		if Commanders.allied(witness, victim):
			_change(witness, attacker, -8 * (severity - previous))
		elif _ties[witness][victim].hurt > 0:
			_change(witness, attacker, 3 * (severity - previous))


func aid(helper: String, recipient: String) -> void:
	if helper == NetworkSim.home_ip:
		helper = ""
	if recipient == NetworkSim.home_ip:
		recipient = ""
	if helper == recipient or helper not in _ties or recipient not in _ties or not Commanders.allied(helper, recipient):
		return
	var memory: Dictionary = _ties[recipient][helper]
	if memory.help <= 0:
		_change(recipient, helper, 12)
		memory.help = 90


func exposed_spy(ip: String) -> String:
	if ip not in _ops.battle.rivals:
		return "Unknown commander."
	if _ops.advisor.plans.pending.get("trade", {}).get("ip") == ip:
		_ops.advisor.plans.drop("trade")
	var ally: bool = Commanders.allied("", ip)
	var outcome: String = "Trade suspended"
	if seconds(ip) > 0:
		_end(_deals[_pair("", ip)], "", "Spy caught / Trust -35 / Talks delayed 180s")
		outcome = "Ceasefire broken"
	elif ally and GameState.mode != Commanders.Mode.TEAMS and trust(ip) - PACT_LOSS < LEAVE:
		_apply_pact("", ip, false, "Spy caught / Trust -%d / Talks delayed 180s" % PACT_LOSS)
		_pause_trade("", ip, 120)
		outcome = "Alliance broken"
	else:
		if offer == ip:
			_clear_offer()
		_change(ip, "", -PACT_LOSS if ally else -16)
		_delay("", ip, 180)
		_pause_trade("", ip, 120)
		_ops.convoys.close_pair("", ip)
		if ally:
			outcome = "Pact holds, trade suspended"
		_news(_name(ip) + " caught your spy", "%s / Trust %d" % [outcome, trust(ip)], "danger")
	return "%s / Trust %d" % [outcome, trust(ip)]


func _force(ip: String) -> int:
	if ip == "":
		var count: int = 0
		for unit: UnitBase in _ops.units:
			if SquadOrders.fighter(unit):
				count += 1
		return count
	return _ops.battle._guard_count(ip) + int(_ops.battle.rivals[ip].units)


func _interest(bot: String, other: String) -> Dictionary:
	var bond: Dictionary = _ties[bot][other]
	var allied: bool = Commanders.allied(bot, other)
	if bond.hurt > 90:
		return {"score": 0, "why": "Recent attack by " + _name(other)}
	if _ties[other][bot].hurt > 90:
		return {"score": 0, "why": "Still fighting " + _name(other)}
	var score: int = trust(bot, other)
	var common: int = 0
	var danger: String = ""
	var divided: String = ""
	var partners: int = 0
	for third: String in _ties:
		if third == bot or third == other:
			continue
		if Commanders.allied(bot, third):
			partners += 1
			if _ties[third][other].hurt > 0:
				score -= 14
				divided = _name(third)
		elif not Commanders.allied(other, third):
			common += 1
			if _ties[bot][third].hurt > 0 or _ties[other][third].hurt > 0:
				danger = _name(third)
		elif _ties[bot][third].hurt > 0:
			score -= 17
			divided = _name(third)
	var strength: int = _force(bot)
	var partner: int = _force(other)
	var rich: bool = (GameState.credits if other == "" else _ops.battle.rivals[other].credits) > _ops.battle.rivals[bot].credits
	var far: bool = CombatUnitAI.BASES[bot].distance_to(CombatUnitAI.HOME if other == "" else CombatUnitAI.BASES[other]) > KharosTerrain.EXTENT * 1.4
	var reason: String
	var baseline: int = score
	match Commanders.strategy(bot):
		"Warden":
			score += 9 if not far else 6
			reason = "Wants a defensive partner"
		"Raider":
			score -= 9 if rich else 4
			reason = "Prefers rich raiding targets" if rich else "Wants freedom to raid"
		"Prospector":
			score += 6 if rich else -3
			reason = "Values a wealthy partner" if rich else "Competing for ore"
		"Flanker":
			score += 7 if far else -4
			reason = "Wants a second front" if far else "Needs a more distant partner"
		"Siege":
			score -= 10
			reason = "Prefers to keep up the offensive"
		"Hunter":
			score += 5 if partner > strength else -8
			reason = "Respects a stronger force" if partner > strength else "Sees a vulnerable rival"
		_:
			score += 6 if far else -4
			reason = "Wants distant supply routes" if far else "Competing for expansion sites"
	var objection: String = reason if score < baseline else ""
	score += mini(common, 2) * 4
	if GameState.bot_count == 1 and partner >= strength + 3:
		score += 22
		reason = "Outnumbered and seeking peace"
	elif strength <= 1 and partner >= 2:
		score += 6
		reason = "Needs reinforcements"
	if not allied:
		score -= 7 * partners
		if partners >= 2:
			reason = "Already committed to other allies"
	if danger != "":
		score += 15
		reason = "Shared threat from " + danger
	if divided != "":
		reason = "Conflicting ties with " + divided
	if int(bond.trust) < 36:
		reason = "Low trust after earlier hostilities"
		score = mini(score, 35)
	elif score < ACCEPT and divided == "":
		if partners >= 2:
			reason = "Already committed to other allies"
		elif int(bond.trust) < 50:
			reason = "Trust has not recovered"
		elif common == 0:
			reason = "No common opponent"
		elif not objection.is_empty():
			reason = objection
		else:
			reason = "Too little benefit for the risk"
	elif score >= ACCEPT and danger == "" and divided == "":
		if bond.help > 0:
			reason = "Values recent military support"
		elif bond.trust >= 60:
			reason = "Trust built through cooperation"
		elif common > 0 and (score - mini(common, 2) * 4 < ACCEPT or reason == objection):
			reason = "Common enemies make a pact useful"
	return {"score": score, "why": reason}


static func _name(ip: String) -> String:
	return "you" if ip.is_empty() else Commanders.name_of(ip)


func _news(event: String, why: String, cue: String = "message") -> void:
	history.push_front([event, why])
	if history.size() > 5:
		history.pop_back()
	_ops.alert(event + " / " + why)
	AudioSynth.play(cue)


func _apply_pact(a: String, b: String, alliance: bool, why: String) -> bool:
	if not PactChange.set_pair(_ops, a, b, alliance):
		return false
	_deals.erase(_pair(a, b))
	if offer != "" and offer in [a, b] and (a == "" or b == ""):
		_clear_offer()
	_delay(a, b, 120 if alliance else 180)
	if alliance:
		_change(a, b, 5)
		_change(b, a, 5)
	else:
		_change(b, a, -PACT_LOSS)
		_ops.convoys.close_pair(a, b)
	_ops.game.hud._foes = Commanders.enemy_count()
	var parties: String = Commanders.name_of(a) + (" allied with " if alliance else " broke with ") + _name(b)
	_news(parties, why, "pact" if alliance else "break")
	return true


func _reject(a: String, b: String, why: String) -> void:
	_change(a, b, -4)
	_delay(a, b, 180 if b == "" else 90)
	_news(Commanders.name_of(b) + " declined " + ("your offer" if a == "" else _name(a) + "'s offer"), why)


func _withdraw(why: String) -> void:
	if kind == "alliance":
		_delay(offer, "", 90)
	else:
		_pause_trade(offer, "", 45)
	_news(Commanders.name_of(offer) + " withdrew offer", why)
	_clear_offer()


func _clear_offer() -> void:
	if kind == "route" and _ops.advisor.plans.pending.get("trade", {}).get("ip") == offer:
		_ops.advisor.plans.drop("trade")
	offer = ""
	pitch = ""
	expires = 0
	kind = "alliance"
	price = 0


func propose(ip: String) -> bool:
	if ip not in _ops.battle.rivals or Commanders.allied("", ip) or offer == ip or cooldown(ip) > 0:
		return false
	var opinion: Dictionary = _interest(ip, "")
	if opinion.score < ACCEPT:
		_reject("", ip, opinion.why)
		return false
	return _apply_pact("", ip, true, opinion.why)


func answer(ip: String, accept: bool) -> bool:
	if ip == "" or ip != offer:
		return false
	if kind != "alliance":
		if accept:
			return _settle(ip, "", kind, price)
		_decline(ip, "", kind, "You declined the terms")
		return true
	_clear_offer()
	if not accept:
		_reject(ip, "", "You passed on the offer")
		return true
	return _apply_pact(ip, "", true, "You accepted the offer")


func leave(ip: String) -> bool:
	return _apply_pact("", ip, false, "You ended the pact") if ip in _ops.battle.rivals and Commanders.allied("", ip) else false


func intel_limit(delta: float) -> float:
	if _second >= 1.0:
		tick(0.0)
	if _second + delta < 1.0 or _deals.is_empty():
		return delta
	for deal: Dictionary in _deals.values():
		if deal.left == 1 and deal.kind == "intel" and (deal.a == "" or deal.b == ""):
			return 1.0 - _second
	return delta


func seconds(ip: String) -> int:
	return int(_deals.get(_pair("", ip), {}).get("left", 0))


func sharing(ip: String, other: String = "") -> bool:
	return not _deals.is_empty() and _deals.get(_pair(other, ip), {}).get("kind") == "intel"


func delay(ip: String) -> int:
	return int(_ties[ip][""].get("trade", 0))


func _pause_trade(a: String, b: String, duration: int) -> void:
	_ties[a][b].trade = duration
	_ties[b][a].trade = duration


func _tech(ip: String) -> int:
	return TECH[_ops.expedition.teams[ip]]


func license_name(ip: String) -> String:
	return LABELS[_tech(ip)]


func licensed(ip: String, tech: int) -> bool:
	return (int(_licenses.get(ip, 0)) & tech) != 0


func has_license(holder: String, source: String) -> bool:
	return _tech(holder) == _tech(source) or licensed(holder, _tech(source))


func _credits(ip: String) -> int:
	return GameState.credits if ip.is_empty() else int(_ops.battle.rivals[ip].credits)


func _pay(ip: String, amount: int) -> void:
	if ip.is_empty():
		GameState.credits += amount
	else:
		_ops.battle.rivals[ip].credits += amount


func stock(ip: String) -> int:
	var total: int = GameState.raw_silica if ip == "" else 0
	for bot: UnitBase in _ops.units:
		if bot.faction == ip and bot.code == "CrawlerHarvester" and bot.hp > 0.0:
			total += floori(bot.cargo)
	return total


func refinery(ip: String) -> bool:
	if ip == "":
		return GameState.structures.get("SilicaRefinery", 0) > 0
	for site: Dictionary in _ops.industry.sites:
		if site.ip == ip and site.code == "SilicaRefinery" and site.remaining <= 0.0 and site.hp > 0.0:
			return true
	return false


func load_silica(seller: String) -> void:
	var remaining: int = CARGO
	if seller == "":
		var raw: int = mini(GameState.raw_silica, remaining)
		GameState.raw_silica -= raw
		remaining -= raw
	for bot: UnitBase in _ops.units:
		if remaining == 0:
			break
		if bot.faction == seller and bot.code == "CrawlerHarvester" and bot.hp > 0.0:
			var load_size: int = mini(floori(bot.cargo), remaining)
			bot.cargo -= load_size
			remaining -= load_size


func receive(buyer: String, seller: String, cargo: String) -> void:
	if cargo == "tech":
		if not has_license(buyer, seller):
			_licenses[buyer] = int(_licenses.get(buyer, 0)) | _tech(seller)
	elif buyer == "":
		GameState.raw_silica += CARGO
	else:
		_ops.industry.sell_ore(buyer, CARGO)


func delivered(ship: FreightConvoy) -> void:
	var run: PlanetRun = GameState.planets
	if run.frontier and run.result.is_empty() and ship.sender == "" and ship.receiver != "":
		run.freight = mini(2, run.freight + 1)
	receive(ship.receiver, ship.sender, ship.cargo)
	_pay(ship.sender, ship.price)
	var gain: int = 5 if ship.cargo == "silica" else (7 if ship.price > 0 else 4)
	_change(ship.sender, ship.receiver, gain)
	_change(ship.receiver, ship.sender, gain)
	var item: String = "40 silica" if ship.cargo == "silica" else license_name(ship.sender)
	_news("%s delivered to %s" % [Commanders.name_of(ship.sender), _name(ship.receiver)], "%s / %d CR / Trust +%d" % [item, ship.price, gain], "deposit")


func piracy(ship: FreightConvoy, attacker: String, captured: bool) -> void:
	for side: String in [ship.sender, ship.receiver]:
		aggression(attacker, side, 3 if captured else 2)
		_ops.convoys.close_pair(attacker, side)
		_pause_trade(attacker, side, 120)
		_delay(attacker, side, 180)
	var detail: String = "%s and %s suspend talks" % [Commanders.name_of(ship.sender), Commanders.name_of(ship.receiver)]
	if captured:
		receive(attacker, ship.sender, ship.cargo)
		_pay(ship.receiver, ship.price)
		detail = "40 silica seized" if ship.cargo == "silica" else "Seized " + license_name(ship.sender)
	_news("%s %s convoy %d" % [Commanders.name_of(attacker), "captured" if captured else "attacked", ship.serial], detail, "danger")


func _possible(a: String, b: String, action: String, cost: int) -> bool:
	if a == b or a not in _ties or b not in _ties or not _valid_terms(action, cost):
		return false
	if action in DURATIONS and Commanders.peaceful(a, b):
		if action != "intel" or _ops.expedition.stars.is_empty() or Commanders.allied(a, b) or Commanders.truce(a, b):
			return false
	if action in ["route", "supply"]:
		return _ops.convoys.route(a, b).is_empty()
	if action in ["buy", "swap"] and (has_license(a, b) or _ops.convoys.inbound(a, b)):
		return false
	if action in ["sell", "swap"] and (has_license(b, a) or _ops.convoys.inbound(b, a)):
		return false
	if cost == 0:
		return true
	var payer: String = a if action in ["buy", "import"] else b
	var payee: String = b if payer == a else a
	if action in ["import", "export"] and (not refinery(payer) or stock(payee) < CARGO):
		return false
	return _credits(payer) >= cost and _credits(payee) + cost <= (2147483647 if payee == "" else 100000)


func can_accept() -> bool:
	return offer != "" and (kind == "alliance" or _possible(offer, "", kind, price))


func available(ip: String, action: String, cost: int = 0) -> bool:
	if ip not in _ops.battle.rivals or delay(ip) > 0:
		return false
	if ip == offer:
		if cost == price or action != REVERSE.get(kind, ""):
			return false
		if action == "demand":
			return cost < price and _possible(ip, "", action, cost)
	return _possible("", ip, action, cost)


func _settle(a: String, b: String, action: String, cost: int) -> bool:
	# Both economies can change while an offer is on screen. Check both legs before moving anything.
	if not _possible(a, b, action, cost):
		return false
	if action in ["import", "export", "buy", "sell", "swap"]:
		var buyer: String = a if action in ["buy", "import", "swap"] else b
		var seller: String = b if buyer == a else a
		var goods: String = "silica" if action in ["import", "export"] else "tech"
		if not _ops.convoys.dispatch(seller, buyer, goods, cost, action == "swap"):
			return false
		if goods == "silica":
			_pause_trade(a, b, 60)
	elif action == "route":
		_ops.convoys.open_route(b, a)
	elif action == "supply":
		_ops.convoys.open_route(a, b)
	if action in ["route", "supply"] and "" in [a, b] and _ops.advisor.plans.pending.get("trade", {}).get("ip") in [a, b]:
		_ops.advisor.plans.drop("trade")
	if offer != "" and offer in [a, b] and "" in [a, b]:
		_clear_offer()
	if action in DURATIONS:
		_deals[_pair(a, b)] = {"a": a, "b": b, "kind": action, "left": DURATIONS[action]}
		PactChange.set_truce(_ops, a, b, true)
		var detail: String = "Ceasefire for 120s"
		if action == "intel":
			detail = "Live scouting and ceasefire for 120s"
		elif action == "demand":
			_pay(a, cost)
			_pay(b, -cost)
			detail = "%s paid %d CR for 90s of peace" % [Commanders.name_of(b), cost]
			_change(b, a, -6)
		_news(Commanders.name_of(a) + " + " + Commanders.name_of(b), detail, "pact")
	return true


func _end(deal: Dictionary, breaker: String = "-", reason: String = "Trust -35 / Talks delayed 180s") -> void:
	var a: String = deal.a
	var b: String = deal.b
	_deals.erase(_pair(a, b))
	PactChange.set_truce(_ops, a, b, false)
	if breaker == "-":
		_change(a, b, 12)
		_change(b, a, 12)
		_pause_trade(a, b, 30)
		_news(Commanders.name_of(a) + " + " + Commanders.name_of(b) + " kept the peace", "Ceasefire expired / Trust +12")
		return
	var victim: String = b if breaker == a else a
	_change(victim, breaker, -35)
	_ops.convoys.close_pair(a, b)
	_ties[victim][breaker].hurt = 180
	_ties[victim][breaker].harm = 0
	_delay(a, b, 180)
	_pause_trade(a, b, 120)
	if offer != "" and offer in [a, b] and "" in [a, b]:
		_clear_offer()
	_news(Commanders.name_of(breaker) + " broke peace with " + _name(victim), reason, "break")


func breach(ip: String) -> bool:
	if seconds(ip) == 0:
		return false
	_end(_deals[_pair("", ip)], "")
	return true


func _decline(a: String, b: String, action: String, reason: String) -> void:
	if offer != "" and offer in [a, b] and "" in [a, b]:
		_clear_offer()
	_pause_trade(a, b, 45)
	if action == "demand":
		_change(b, a, -8)
		_change(a, b, -4)
	var subject: String = {"buy": "bid", "sell": "price", "import": "ore bid", "export": "ore price", "intel": "intel pact"}.get(action, action)
	_news(Commanders.name_of(b) + " refused " + ("your " if a == "" else _name(a) + "'s ") + subject, reason)


func _invite(ip: String, action: String, cost: int, counter: bool = false) -> void:
	offer = ip
	kind = action
	price = cost
	expires = 80
	match action:
		"truce": pitch = "Both sides hold fire for 120s."
		"intel": pitch = "Share sensors and hold fire for 120s."
		"demand": pitch = "Pay %d CR for a 90s ceasefire." % cost
		"buy": pitch = "Sell %s for %d CR." % [license_name(""), cost]
		"sell": pitch = "Buy %s for %d CR." % [license_name(ip), cost]
		"import": pitch = "Sell 40 silica for %d CR." % cost
		"export": pitch = "Buy 40 silica for %d CR." % cost
		"route": pitch = "Ship 40 silica for 120 CR every 90s."
		"supply": pitch = "Buy 40 silica for 120 CR every 90s."
		"swap": pitch = "Give %s for %s." % [license_name(""), license_name(ip)]
	_news(_name(ip) + (" counters" if counter else (" demands tribute" if action == "demand" else " proposes terms")), pitch)


func _objection(bot: String, other: String, action: String, cost: int) -> String:
	var confidence: int = trust(bot, other)
	var lead: int = _force(bot) - _force(other)
	var aggressive: bool = Commanders.strategy(bot) in ["Raider", "Siege", "Hunter"]
	var spare: int = _credits(bot) - _ops.industry.reserve(bot)
	match action:
		"demand":
			if -lead < int(cost / 100) + int(aggressive):
				return "Your forces do not pose enough danger"
			if cost > spare:
				return "Needs those credits to rebuild"
		"truce":
			if confidence < 22 or (aggressive and lead > 0 and confidence < 55):
				return "Prefers to press the attack"
		"intel":
			if confidence < (60 if aggressive else 48) or _ties[bot][other].hurt > 0:
				return "Too risky to disclose scouting routes"
		"route", "supply":
			if confidence < 46 or _ties[bot][other].hurt > 0:
				return "Too little trust for a standing route"
		"import", "export":
			if confidence < 30:
				return "Supply routes are unsafe"
			if action == "export" and (cost > 120 or spare < cost):
				return "Refining won't cover that price"
			if action == "import" and cost < 120 and spare >= 150:
				return "Will refine it unless you pay more"
		_:
			if confidence < 38 or _ties[bot][other].hurt > 90:
				return "Will not arm a recent aggressor"
			if action == "sell" and spare < cost:
				return "Reserving credits for construction"
			if action == "buy" and cost < (300 if aggressive and confidence < 55 else 200):
				return "Wants a higher license fee"
			if action == "sell" and cost > (200 if spare >= 400 else 100):
				return "The license costs too much"
			if action == "swap" and aggressive and confidence < 55:
				return "Prefers a cash payment"
	return ""


func negotiate(ip: String, action: String, cost: int = 0) -> bool:
	if not available(ip, action, cost):
		return false
	var counter: bool = offer == ip
	if counter and action == "demand":
		if cost >= price - 100 and _force(ip) - _force("") <= 3:
			return _settle(ip, "", action, cost)
		_decline("", ip, "counteroffer", "Insists on the original tribute")
		return false
	var objection: String = _objection(ip, "", action, cost)
	if objection.is_empty():
		return _settle("", ip, action, cost)
	if offer == "" and action in ["buy", "sell", "import", "export"]:
		var rates: Array[int] = prices(action)
		rates.remove_at(0 if action in ["buy", "import"] else 2)
		if action in ["sell", "export"]:
			rates.reverse()
		for rate: int in rates:
			if _possible("", ip, action, rate) and _objection(ip, "", action, rate).is_empty():
				_invite(ip, REVERSE[action], rate, true)
				return false
	_decline("", ip, action, objection)
	return false


func _free_to_negotiate(ip: String) -> bool:
	if _ops.forward.target.get("ip") == ip or NetworkSim.current_ip == ip or ip in NetworkSim.route:
		return false
	var parser: CommandParser = _ops.game.parser
	if ip in parser.hops or parser.target == ip or (parser.job == "crack" and parser.argument == ip):
		return false
	for bot: UnitBase in _ops.units:
		if bot.faction != "":
			continue
		if bot.target == ip or bot.siege.get("ip") == ip or (is_instance_valid(bot.focus_target) and bot.focus_target.faction == ip):
			return false
	return true


func _can_make_peace(ip: String, aggression_level: int) -> bool:
	if GameState.planets.protected:
		return true
	if aggression_level == 0 or _ops.battle.rivals[ip].looted:
		return true
	for other: String in _ops.battle.rivals:
		if other != ip and not Commanders.peaceful("", other) and not _ops.battle.rivals[other].looted:
			return true
	return false


func route_reason(ip: String) -> String:
	var ai: FieldAdvisor = _ops.advisor
	if ip not in _ops.battle.rivals:
		return "Choose a trade partner"
	if not ai.autoplay or ai.priorities.trade < 2:
		return "Full Auto needs Normal or High trade"
	if ai.plans.blocked("trade", ip) or not _free_to_negotiate(ip):
		return "Conflicting orders or route on hold"
	if delay(ip) > 0 or _ties[""][ip].hurt > 0 or _ties[ip][""].hurt > 0:
		return "Trade suspended with this commander"
	if mini(trust("", ip), trust(ip)) < 46:
		return "Both sides need at least 46 trust"
	if _ops.convoys.partners("") >= ai.priorities.trade - 1:
		return "Trade priority limits route partners"
	if not refinery("") or not refinery(ip):
		return "Both sides need a working refinery"
	if not _ops.convoys.route(ip).is_empty():
		return "Route already active"
	if offer == ip and (kind != "route" or not can_accept()):
		return "Resolve the current offer first"
	return ""


func commit_route(ip: String) -> bool:
	if _ops.menu == "diplomacy" or not route_reason(ip).is_empty():
		return false
	return answer(ip, true) if offer == ip else negotiate(ip, "supply", ConvoyFleet.FREIGHT)


func decline_route(ip: String) -> void:
	if offer == ip and kind == "route":
		answer(ip, false)


func _plan_route(ip: String) -> bool:
	if "trade" in _ops.advisor.plans.pending or not route_reason(ip).is_empty():
		return false
	var why: String = "Trust %d / 40 silica for 120 CR every 90s" % mini(trust("", ip), trust(ip))
	return _ops.advisor.plans.propose("trade", ip, "", Vector2i.ZERO, why)


func _auto_answer(trade: int, aggression_level: int, spare: int) -> void:
	var ip: String = offer
	var confidence: int = mini(trust("", ip), trust(ip))
	var free: bool = _free_to_negotiate(ip)
	var partner: bool = Commanders.allied("", ip) or (trade > 1 and confidence >= (60 if aggression_level == 3 else 50))
	var accept: bool = false
	var counter: int = 0
	if kind == "truce":
		accept = free and aggression_level < 3 and _can_make_peace(ip, aggression_level)
	elif free and confidence >= 46 and _ties[""][ip].hurt == 0 and _ties[ip][""].hurt == 0:
		match kind:
			"alliance", "intel":
				accept = confidence >= (60 if aggression_level == 3 else 50) and _can_make_peace(ip, aggression_level)
			"swap":
				accept = partner
			"route":
				if partner and trade > 1 and _plan_route(ip):
					return
			"buy", "import":
				var floor_price: int = 200 if kind == "buy" else 120
				if partner or kind == "import":
					accept = price >= floor_price
					counter = floor_price
			"sell", "export":
				var ceiling: int = 200 if kind == "sell" else 120
				if trade > 1:
					accept = price <= mini(ceiling, spare)
					if price > ceiling and spare >= ceiling:
						counter = ceiling
	if accept and can_accept() and answer(ip, true):
		return
	if not accept and counter > 0 and available(ip, REVERSE[kind], counter):
		negotiate(ip, REVERSE[kind], counter)
	if offer == ip:
		answer(ip, false)


func auto_negotiate(trade: int, aggression_level: int) -> String:
	if trade <= 0 or _ops.menu == "diplomacy" or _ops.battle.won:
		return ""
	var spare: int = GameState.credits - _ops.advisor.standing.floor_for(OpeningPlan.RESERVE)
	if not _ops.opening.queue.is_empty():
		spare -= _ops.grid.cost(_ops.opening.queue.front()) + _ops.grid.cost("Foundation")
	var planned: String = _ops.advisor.plans.pending.get("trade", {}).get("ip", "")
	if offer != "":
		if planned == offer or (kind == "route" and planned != ""):
			return ""
		_auto_answer(trade, aggression_level, spare)
		if kind == "route" and offer != "":
			return "Review export to " + _name(offer)
		return history[0][0]
	if trade == 1:
		return ""
	var finds: Expedition = _ops.expedition
	if finds.stars and finds.owners.count("") < 5 and finds.star_count(true) > 0 and not GameState.planets.result:
		for id: int in finds.stars:
			var partner: String = finds.owners[id]
			if partner == "-" or partner == planned or finds.reading(id) or not available(partner, "intel"):
				continue
			if _free_to_negotiate(partner) and _can_make_peace(partner, aggression_level) and trust("", partner) >= 50 and _ties[""][partner].hurt == 0:
				if _objection(partner, "", "intel", 0).is_empty() and negotiate(partner, "intel"):
					return "%s shared the %s star" % [_name(partner), Expedition.STAR_NAMES[finds.stars.find(id)]]
	for ip: String in _ops.battle.rivals:
		if ip == planned or delay(ip) > 0 or not _free_to_negotiate(ip):
			continue
		var confidence: int = mini(trust("", ip), trust(ip))
		var ally: bool = Commanders.allied("", ip)
		var can_pact: bool = not ally and not Commanders.truce("", ip) and _can_make_peace(ip, aggression_level)
		if _ties[""][ip].hurt > 0 or _ties[ip][""].hurt > 0:
			if can_pact and aggression_level < 2 and available(ip, "truce"):
				negotiate(ip, "truce")
				return history[0][0]
			continue
		if confidence < 46:
			continue
		if can_pact and cooldown(ip) == 0 and (confidence >= 60 or (aggression_level < 3 and Commanders.strategy(ip) == "Warden")):
			propose(ip)
			return history[0][0]
		if not ally and confidence < (50 if trade == 3 else 55):
			continue
		var cash_only: bool = trust(ip) < 55 and Commanders.strategy(ip) in ["Raider", "Siege", "Hunter"]
		var bid: int = 300 if cash_only else 200
		var previous: Array = history[0] if not history.is_empty() else []
		if _plan_route(ip):
			return "Review export to " + _name(ip)
		elif not cash_only and (ally or aggression_level < 3) and available(ip, "swap"):
			negotiate(ip, "swap")
		elif spare >= bid and available(ip, "buy", bid):
			negotiate(ip, "buy", bid)
		else:
			continue
		if not history.is_empty() and not is_same(history[0], previous):
			return history[0][0]
	return ""


func _review_deals() -> void:
	for deal: Dictionary in _deals.values():
		for side: String in [deal.a, deal.b]:
			if side == "" or deal.left > 80:
				continue
			var other: String = deal.b if side == deal.a else deal.a
			if trust(side, other) < 25 or (trust(side, other) < 50 and Commanders.strategy(side) in ["Raider", "Siege", "Hunter"] and _force(side) >= _force(other) + 3):
				_end(deal, side)
				return
	var bots: Array = _ops.battle.rivals.keys()
	var sides: Array = [""] + bots
	# Rotate the first speaker and contact so the same rich commander cannot monopolize talks.
	var turn: int = _round / 2
	for index: int in bots.size():
		var a: String = bots[(turn + index) % bots.size()]
		for offset: int in sides.size():
			var b: String = sides[(turn * 2 + turn / bots.size() + offset) % sides.size()]
			if a == b or (b == "" and offer != "") or _ties[a][b].get("trade", 0) > 0:
				continue
			var role: String = Commanders.strategy(a)
			var lead: int = _force(a) - _force(b)
			var action: String = ""
			var cost: int = 0
			if not Commanders.peaceful(a, b):
				if lead >= 2 and role in ["Raider", "Hunter", "Siege"] and trust(a, b) <= 55:
					action = "demand"
					cost = 300 if lead >= 4 else 200
				elif lead < -1 or (_ties[a][b].hurt > 0 and lead < 1):
					action = "truce"
				elif role in ["Warden", "Flanker", "Pioneer"] and trust(a, b) >= 48:
					action = "intel"
			if action == "" and trust(a, b) >= 40 and _ties[a][b].hurt == 0:
				if trust(a, b) >= 50 and _ops.convoys.route(a, b).is_empty() and _ops.convoys.partners(a) < 2 and refinery(a) and refinery(b) and (role in ["Prospector", "Pioneer"] or Commanders.allied(a, b)):
					action = "supply" if stock(a) > stock(b) else "route"
					cost = 120
				elif stock(a) >= CARGO and refinery(b) and (_credits(a) < 500 or role == "Prospector"):
					action = "export"
					cost = 100 if _credits(a) < 500 else 120
				elif role in ["Warden", "Pioneer"] and _possible(a, b, "swap", 0):
					action = "swap"
				elif _possible(a, b, "sell", 200) and (role in ["Raider", "Prospector", "Siege"] or has_license(a, b)):
					action = "sell"
					cost = 200
				elif _credits(a) >= _ops.industry.reserve(a) + 200:
					action = "buy"
					cost = 200
			if not _possible(a, b, action, cost) and action in ["sell", "buy"] and _possible(a, b, "import", 120):
				action = "import"
				cost = 120
			if not _possible(a, b, action, cost):
				continue
			if b == "":
				_invite(a, action, cost)
				return
			var objection: String = _objection(b, a, action, cost)
			if objection.is_empty():
				_settle(a, b, action, cost)
			else:
				_decline(a, b, action, objection)
			return


func _review_pacts(allow_offer: bool = true) -> bool:
	var sponsor: String = ""
	var partner: String = ""
	var best: int = PROPOSE - 1
	var reason: String = ""
	for ip: String in _ops.battle.rivals:
		for other: String in _ties:
			if other == ip or _ties[ip][other].wait > 0 or Commanders.truce(ip, other):
				continue
			var opinion: Dictionary = _interest(ip, other)
			if Commanders.allied(ip, other):
				if opinion.score < LEAVE:
					_apply_pact(ip, other, false, opinion.why)
					return true
			elif not allow_offer or ip == offer or (other == "" and offer != ""):
				continue
			elif opinion.score > best:
				best = opinion.score
				sponsor = ip
				partner = other
				reason = opinion.why
	if sponsor == "":
		return false
	if partner == "":
		offer = sponsor
		pitch = reason
		expires = 80
		_news(_name(offer) + " offers a pact", reason)
		return true
	var response: Dictionary = _interest(partner, sponsor)
	if response.score >= ACCEPT:
		_apply_pact(sponsor, partner, true, reason)
	else:
		_reject(sponsor, partner, response.why)
	return true


func tick(delta: float) -> void:
	if _ties.size() < 2:
		return
	_second += delta
	var steps: int = floori(_second + 0.0000001)
	if steps == 0:
		return
	_second = maxf(0.0, _second - steps)
	for row: Dictionary in _ties.values():
		for bond: Dictionary in row.values():
			for key: String in ["wait", "hurt", "help"]:
				bond[key] = maxi(0, int(bond[key]) - steps)
			if bond.has("trade"):
				bond.trade = maxi(0, int(bond.trade) - steps)
	for deal: Dictionary in _deals.values():
		deal.left = int(deal.left) - steps
		if deal.left <= 0:
			_end(deal)
	var had_offer: bool = offer != ""
	if offer != "":
		expires -= steps
		if expires <= 0:
			_withdraw("Offer expired")
		elif kind in ["sell", "buy", "swap"] and not can_accept() and ((kind != "buy" and has_license("", offer)) or (kind != "sell" and has_license(offer, ""))):
			_withdraw("Technology already acquired")
	_review -= steps
	if _review <= 0:
		_review = 40
		for a: String in _ties:
			for b: String in _ties[a]:
				if _ties[a][b].hurt == 0 and trust(a, b) < 50:
					_change(a, b, 3)
		if not _review_pacts(_round % 2 == 0) and _round > 0 and (not had_offer or offer != ""):
			_review_deals()
		_round = (_round + 1) % 112
