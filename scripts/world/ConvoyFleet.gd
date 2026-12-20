class_name ConvoyFleet
extends RefCounted

const INTERVAL: float = 90.0
const FREIGHT: int = 120
const MAX_SHIPS: int = 32

var ships: Array[FreightConvoy] = []
var routes: Array[Dictionary] = []
var selected: int = -1
var _ops: FieldOperations
var _serial: int = 0
var _jobs: Dictionary = {}
var _review: float = 0.0
var _steer: float = 0.0


func _init(ops: FieldOperations) -> void:
	_ops = ops


func clear() -> void:
	for ship: FreightConvoy in ships:
		ship.hide()
		ship.queue_free()
	ships.clear()
	_jobs.clear()
	routes.clear()


func route(ip: String, other: String = "") -> Dictionary:
	for line: Dictionary in routes:
		if (line.seller == ip and line.buyer == other) or (line.seller == other and line.buyer == ip):
			return line
	return {}


func partners(ip: String) -> int:
	var total: int = 0
	for line: Dictionary in routes:
		if ip == line.seller or ip == line.buyer:
			total += 1
	return total


func open_route(seller: String, buyer: String) -> void:
	if not route(seller, buyer).is_empty():
		return
	var line: Dictionary = {"seller": seller, "buyer": buyer, "wait": 0.0}
	routes.append(line)
	_ops.diplomacy._news("Route / " + Commanders.name_of(seller) + " to " + Commanders.name_of(buyer), "40 silica for 120 CR every 90s", "pact")
	_service(line)


func close_pair(a: String, b: String) -> void:
	var line: Dictionary = route(a, b)
	if not line.is_empty():
		routes.erase(line)


func cancel_route(ip: String, other: String = "") -> void:
	if route(ip, other).is_empty():
		return
	close_pair(ip, other)
	_ops.diplomacy._change(ip, other, -6)
	_ops.diplomacy._pause_trade(ip, other, 60)
	_ops.diplomacy._news(Commanders.name_of(other) + " ended trade with " + Diplomacy._name(ip), "Trust -6 / Dispatched cargo continues")


func _hold(line: Dictionary) -> String:
	var talks: Diplomacy = _ops.diplomacy
	if line.wait > 0.0:
		return "NEXT %ds" % ceili(line.wait)
	for ship: FreightConvoy in ships:
		if ship.sender == line.seller and ship.receiver == line.buyer and ship.cargo == "silica":
			return "IN TRANSIT"
	if not talks.refinery(line.buyer):
		return "NEED REFINERY"
	if talks.stock(line.seller) < Diplomacy.CARGO:
		return "LOADING %d/40" % talks.stock(line.seller)
	if talks._credits(line.buyer) < FREIGHT:
		return "NEED 120 CR"
	if line.buyer == "" and GameState.credits - FREIGHT < _ops.advisor.standing.reserve:
		return "CR RESERVE"
	return ""


func status(ip: String) -> String:
	var line: Dictionary = route(ip)
	if line.is_empty():
		return ""
	var reason: String = _hold(line)
	return reason if reason != "" else "READY"


func _service(line: Dictionary) -> void:
	if not _hold(line).is_empty():
		return
	if dispatch(line.seller, line.buyer, "silica", FREIGHT):
		line.wait = INTERVAL


func find_ship(id: int) -> FreightConvoy:
	for ship: FreightConvoy in ships:
		if ship.serial == id:
			return ship
	return null


func inbound(buyer: String, source: String) -> bool:
	for ship: FreightConvoy in ships:
		if ship.cargo == "tech" and ship.receiver == buyer and _ops.expedition.teams[ship.sender] == _ops.expedition.teams[source]:
			return true
	return false


func _base(ip: String) -> Vector2:
	return CombatUnitAI.HOME if ip.is_empty() else CombatUnitAI.BASES[ip]


func _dock(ip: String, toward: String) -> Vector2:
	var core: Vector2 = _base(ip)
	return _ops.game._nearest(core + core.direction_to(_base(toward)) * 10.0)


func _spawn(seller: String, buyer: String, goods: String, cost: int, id: int, start: Vector2, path: PackedVector2Array) -> FreightConvoy:
	var ship: FreightConvoy = FreightConvoy.new()
	ship.configure(_ops.game, id, seller, buyer, goods, cost, start)
	ship.path = path
	if not path.is_empty():
		var direction: Vector2 = start.direction_to(path[0])
		ship.heading = atan2(-direction.x, -direction.y)
	ship.visible = seller == "" or buyer == "" or _ops.vision.sees(start)
	_ops.add_child(ship)
	ships.append(ship)
	return ship


func dispatch(seller: String, buyer: String, goods: String, cost: int, swap: bool = false) -> bool:
	var talks: Diplomacy = _ops.diplomacy
	if seller == buyer or ships.size() + (2 if swap else 1) > MAX_SHIPS:
		return false
	if goods == "silica" and (talks.stock(seller) < Diplomacy.CARGO or not talks.refinery(buyer)):
		return false
	if talks._credits(buyer) < cost:
		return false
	var start: Vector2 = _dock(seller, buyer)
	var end: Vector2 = _dock(buyer, seller)
	var path: PackedVector2Array = _ops.game.find_route(start, end, false)
	if path.is_empty() or start.distance_to(_base(seller)) > 26 or end.distance_to(_base(buyer)) > 26:
		if "" in [seller, buyer]:
			_ops.game._message("Convoy blocked. Clear the roads near both cores.")
		return false
	# Reserve the price and the actual cargo together, after checking the whole road.
	talks._pay(buyer, -cost)
	if goods == "silica":
		talks.load_silica(seller)
	_serial += 1
	_spawn(seller, buyer, goods, cost, _serial, start, path)
	if swap:
		var reverse: PackedVector2Array = path.duplicate()
		reverse.reverse()
		reverse.remove_at(0)
		reverse.append(start)
		_serial += 1
		_spawn(buyer, seller, goods, cost, _serial, end, reverse)
	_review = 0.0
	var detail: String = "40 silica" if goods == "silica" else talks.license_name(seller)
	talks._news(Commanders.name_of(seller) + " dispatched to " + Diplomacy._name(buyer), "Two license convoys en route" if swap else "%s / %d CR held" % [detail, cost])
	return true


func reroute() -> void:
	for ship: FreightConvoy in ships:
		if _ops.game.navigation.is_point_solid(Vector2i(ship.pos.round())):
			ship.pos = _ops.game._nearest(ship.pos)
		ship.path = _ops.game.find_route(ship.pos, _dock(ship.receiver, ship.sender), false)


func can_escort(ship: FreightConvoy, side: String = "") -> bool:
	return Commanders.allied(side, ship.sender) or Commanders.allied(side, ship.receiver)


func can_raid(ship: FreightConvoy, side: String = "") -> bool:
	return not Commanders.peaceful(side, ship.sender) and not Commanders.peaceful(side, ship.receiver)


func track(ship: FreightConvoy) -> void:
	if not ship.visible:
		return
	_ops.game.follow = false
	_ops.game.focus = ship.pos
	_ops.cancel()


func assigned(bot: UnitBase) -> bool:
	return bot.state in ["ESCORT", "INTERCEPT"] and _jobs.has(bot)


func assignment(bot: UnitBase) -> Dictionary:
	return _jobs[bot].duplicate()


func escorts(ship: FreightConvoy) -> int:
	var count: int = 0
	for bot: UnitBase in _jobs:
		if bot.state == "ESCORT" and _jobs[bot].id == ship.serial:
			count += 1
	return count


func _assign(bot: UnitBase, ship: FreightConvoy, defend: bool, automatic: bool) -> void:
	if bot == _ops.game.rover:
		_ops.game.destination = -1
		_ops.opening.link_delay = 0
	bot.stop()
	bot.target = ""
	bot.holding = false
	bot.state = "ESCORT" if defend else "INTERCEPT"
	_jobs[bot] = {"id": ship.serial, "guard": defend, "auto": automatic}
	_steer = 0.0


func resume(bot: UnitBase, job: Dictionary) -> void:
	var ship: FreightConvoy = find_ship(int(job.id))
	if ship:
		_assign(bot, ship, job.guard, job.auto)


func order(ship: FreightConvoy) -> bool:
	if not ship.visible or ship not in ships:
		return false
	var guard: bool = can_escort(ship)
	if not guard and not can_raid(ship):
		_ops.game._message("Ceasefire protects this shipment.")
		return false
	var group: Array[UnitBase] = _ops.squad.fighters()
	if group.is_empty():
		_ops.game._message("Select fighters to escort or intercept a convoy.")
		return false
	for bot: UnitBase in group:
		_assign(bot, ship, guard, false)
	_ops.squad.armed = ""
	_ops.squad.orders = PackedVector2Array([ship.pos])
	_ops.squad.acknowledge(not guard)
	_ops.game._message("%s convoy %d / %d %s" % ["Escorting" if guard else "Intercepting", ship.serial, group.size(), "unit" if group.size() == 1 else "units"])
	return true


func forget(bot: UnitBase) -> void:
	_jobs.erase(bot)


func _release(bot: UnitBase, go_home: bool) -> void:
	var active: bool = assigned(bot)
	forget(bot)
	if not active:
		return
	bot.stop()
	if not bot.faction.is_empty():
		_ops.battle.patrol(bot)
	elif go_home:
		bot.travel(CombatUnitAI.RALLY, "RETURN")


func _remove(ship: FreightConvoy) -> void:
	for bot: UnitBase in _jobs.keys():
		if _jobs[bot].id == ship.serial:
			_release(bot, bot.state == "ESCORT")
	if selected == ship.serial:
		selected = -1
	ships.erase(ship)
	_ops.battle.release_freight(ship)
	ship.hide()
	ship.queue_free()


func protected_guard(bot: UnitBase, side: String) -> bool:
	if bot.state != "ESCORT" or not _jobs.has(bot):
		return false
	var ship: FreightConvoy = find_ship(_jobs[bot].id)
	return ship != null and can_escort(ship, side)


func fight(bot: UnitBase, delta: float) -> void:
	var ship: FreightConvoy = find_ship(_jobs[bot].id)
	if not ship or bot.cooldown > 0.0:
		return
	var side: String = bot.faction
	var guard: bool = bot.state == "ESCORT"
	var target: UnitBase
	var distance: float = float(bot.config.range_m)
	if guard:
		for enemy: UnitBase in _jobs:
			if enemy.state != "INTERCEPT" or _jobs[enemy].id != ship.serial or Commanders.peaceful(side, enemy.faction):
				continue
			var range_to: float = enemy.pos.distance_to(bot.pos)
			if range_to <= distance:
				target = enemy
				distance = range_to
		if not target:
			return
	elif not can_raid(ship, side) or bot.pos.distance_to(ship.pos) > distance:
		return
	var aim: Vector2 = target.pos if target else ship.pos
	if bot.path.is_empty() and not bot.face(aim - bot.pos, delta):
		return
	bot.cooldown = float(bot.config.get("cooldown_seconds", 1.5))
	var damage: float = float(bot.config.get("damage", 28.0))
	_ops.battle._strike(bot.rig, bot.pos, aim, Commanders.color(side), target if target else ship)
	if target:
		_ops.battle._hit(target, damage, side, bot.pos)
		return
	if ship.get_meta("raider", "-") != side:
		ship.set_meta("raider", side)
		_ops.diplomacy.piracy(ship, side, false)
	ship.hp -= damage
	_ops.record_hit(ship.pos, 1.3, 1.0 if ship.hp <= 0.0 else minf(1.0, damage / 90.0), ship.hp <= 0.0, null, ship)
	if ship.hp <= 0.0:
		_ops.diplomacy.piracy(ship, side, true)
		_remove(ship)


func _auto_guard() -> bool:
	return _ops.advisor.expand and _ops.advisor.enabled.defense and not _ops.advisor.paused


func _detail(ship: FreightConvoy, side: String, guard: bool) -> void:
	var best: UnitBase
	var radius: float = 44.0 if guard else 25.0
	var candidates: Array[UnitBase] = _ops.units if side == "" else _ops.battle._guards(side)
	for bot: UnitBase in _jobs:
		if bot.faction == side and _jobs[bot].id == ship.serial and assigned(bot):
			return
	if side == "" and not _auto_guard():
		return
	# Keep two home guards and one expedition slot when assigning an escort.
	if side != "" and guard and candidates.size() < 4:
		return
	for bot: UnitBase in candidates:
		if side == "" and (not _ops.advisor._idle(bot) or bot == _ops.game.rover):
			continue
		if bot.engaging or bot.hp < bot.maximum * 0.4 or not bot.config.has("damage"):
			continue
		var distance: float = bot.pos.distance_to(ship.pos)
		if distance < radius:
			best = bot
			radius = distance
	if best:
		_assign(best, ship, guard, true)


func _review_ship(ship: FreightConvoy) -> void:
	if ship.path.is_empty():
		ship.path = _ops.game.find_route(ship.pos, _dock(ship.receiver, ship.sender), false)
		return
	if ship.pos.distance_to(_base(ship.receiver)) >= 24.0:
		_detail(ship, ship.sender, true)
	_detail(ship, ship.receiver, true)
	if _ops.battle.peace_left() > 0.0:
		return
	for ip: String in _ops.battle.rivals:
		if not can_raid(ship, ip):
			continue
		var talks: Diplomacy = _ops.diplomacy
		if Commanders.strategy(ip) in ["Raider", "Hunter", "Siege"] or mini(talks.trust(ip, ship.sender), talks.trust(ip, ship.receiver)) < 36:
			_detail(ship, ip, false)


func _steer_unit(bot: UnitBase, slot: int) -> void:
	var job: Dictionary = _jobs[bot]
	var ship: FreightConvoy = find_ship(job.id)
	if not assigned(bot) or not ship or bot.flipped > 0 or bot.carrier or bot.holding:
		_release(bot, false)
		return
	if bot.faction.is_empty() and job.auto and not _auto_guard():
		_release(bot, false)
		return
	if job.guard:
		if not can_escort(ship, bot.faction) or (bot.faction == ship.sender and ship.pos.distance_to(_base(ship.receiver)) < 24):
			_release(bot, true)
			return
	elif not can_raid(ship, bot.faction) or (bot.faction.is_empty() and not ship.visible) or (job.auto and bot.pos.distance_to(ship.pos) > 40):
		_release(bot, false)
		return
	var direction: Vector2 = Vector2(-sin(ship.heading), -cos(ship.heading))
	var offset: float = (-1.0 if slot % 2 == 0 else 1.0) * (4.0 + slot % 4)
	var goal: Vector2 = ship.pos + direction * (4.0 if job.guard else 7.0) + direction.orthogonal() * offset
	var distance: float = bot.pos.distance_to(goal)
	if distance < 3.0 or (distance > 30.0 and not bot.path.is_empty() and bot.path[-1].distance_to(goal) < 18.0):
		return
	# Don't clear the active order on a temporarily impassable steering update.
	var path: PackedVector2Array = _ops.game.find_route(bot.pos, goal, false)
	if not path.is_empty():
		bot.path = path


func tick(delta: float) -> void:
	if ships.is_empty() and routes.is_empty():
		return
	_review -= delta
	for line: Dictionary in routes.duplicate():
		line.wait = maxf(0.0, line.wait - delta)
		if _review <= 0.0:
			if line.buyer != "" and _ops.diplomacy.trust(line.buyer, line.seller) < 32:
				cancel_route(line.seller, line.buyer)
			elif line.seller != "" and _ops.diplomacy.trust(line.seller, line.buyer) < 32:
				cancel_route(line.buyer, line.seller)
			else:
				_service(line)
	for ship: FreightConvoy in ships.duplicate():
		ship.advance(delta)
		ship.visible = ship.sender == "" or ship.receiver == "" or _ops.vision.sees(ship.pos)
		if ship.path.is_empty():
			if ship.pos.distance_to(_base(ship.receiver)) <= 26:
				_ops.diplomacy.delivered(ship)
				_remove(ship)
				continue
			var blocked: float = float(ship.get_meta("blocked", 0.0)) + delta
			ship.set_meta("blocked", blocked)
			if blocked > 30.0:
				_ops.diplomacy._pay(ship.receiver, ship.price)
				if ship.cargo == "silica":
					_ops.diplomacy.receive(ship.sender, ship.sender, ship.cargo)
				_ops.diplomacy._news("Convoy %d turned back" % ship.serial, "Route blocked / Payment refunded")
				_remove(ship)
				continue
		if _review <= 0.0:
			_review_ship(ship)
	if _review <= 0.0:
		_review = 1.0
	_steer -= delta
	if _steer <= 0.0:
		_steer = 0.8
		var slot: int = 0
		for bot: UnitBase in _jobs.keys():
			_steer_unit(bot, slot)
			slot += 1


func snapshot() -> Dictionary:
	var loads: Array[Dictionary] = []
	for ship: FreightConvoy in ships:
		loads.append({"id": ship.serial, "seller": ship.sender, "buyer": ship.receiver,
			"cargo": ship.cargo, "price": ship.price, "x": ship.pos.x, "z": ship.pos.y,
			"hp": ship.hp, "raider": ship.get_meta("raider", "-"), "blocked": ship.get_meta("blocked", 0.0)})
	return {"routes": routes.duplicate(true), "ships": loads, "serial": _serial}


func restore(data: Dictionary) -> void:
	if data.is_empty():
		return
	_serial = int(data.serial)
	routes.assign(data.routes.duplicate(true))
	for row: Dictionary in data.ships:
		var ship: FreightConvoy = _spawn(row.seller, row.buyer, row.cargo, int(row.price), int(row.id), Vector2(row.x, row.z), [])
		ship.hp = row.hp
		ship.set_meta("raider", row.raider)
		ship.set_meta("blocked", row.blocked)
	reroute()


func valid(data: Variant, units: Array) -> bool:
	if not data is Dictionary or not data.get("routes", []) is Array or not data.get("ships", []) is Array:
		return false
	var sides: Array = [""] + CombatUnitAI.BASES.keys()
	var ids: Array[int] = []
	var pairs: Array[String] = []
	if not data.is_empty():
		if not GameState._is_count(data.get("serial")) or not data.has("routes") or not data.has("ships") or data.ships.size() > MAX_SHIPS or data.routes.size() > 28:
			return false
		for row: Variant in data.routes + data.ships:
			if not row is Dictionary or row.get("buyer") not in sides or row.get("seller") not in sides or row.seller == row.buyer:
				return false
		for line: Dictionary in data.routes:
			var key: String = Diplomacy._pair(line.seller, line.buyer)
			if key in pairs or not _ops._number(line.get("wait"), 0, INTERVAL):
				return false
			pairs.append(key)
		for row: Dictionary in data.ships:
			if not GameState._is_count(row.get("id")) or row.id == 0 or row.id > data.serial or int(row.id) in ids:
				return false
			ids.append(int(row.id))
			if row.get("cargo") not in ["tech", "silica"] or not GameState._is_count(row.get("price")):
				return false
			if int(row.price) not in ([0, 100, 200, 300] if row.cargo == "tech" else [100, 120, 150]):
				return false
			if not _ops._number(row.get("hp"), 0.01, 200) or not _ops._number(row.get("blocked"), 0, 30) or row.get("raider") not in sides + ["-"]:
				return false
			for key: String in ["x", "z"]:
				if not _ops._number(row.get(key), -KharosTerrain.LIMIT, KharosTerrain.LIMIT):
					return false
	for bot: Variant in units:
		if not bot is Dictionary:
			return false
		if bot.has("freight"):
			var job: Variant = bot.freight
			if not job is Dictionary or not GameState._is_count(job.get("id")) or int(job.id) not in ids or not job.get("guard") is bool or not job.get("auto") is bool:
				return false
			if bot.get("code") not in UnitBase.FIGHTERS or bot.get("faction") not in sides or bot.get("target") != "" or bot.get("holding") != false:
				return false
	return true
