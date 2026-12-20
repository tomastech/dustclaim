class_name PlanetRun
extends RefCounted

const PROFILE: String = "user://dustclaim.json"
const RANK_STEP: int = 150
const LOG_LIMIT: int = 8
const OUTCOMES: Array[String] = ["Cores secured", "Seams depleted", "Rival claim", "Charter fulfilled", "Window closed"]
const WORLDS: Array[String] = ["Kharos IV", "Ember Reach", "Nacre", "Old Meridian", "Vesper Rift", "Glasswater"]
const LIGHT: Array[Color] = [Color("ffdeb5"), Color("ffae84"), Color("dce6ff"), Color("ffe99e"), Color("ffc5dd"), Color("bef4ec")]
const ATLAS: Array[Color] = [Color("efbb77"), Color("f49b5c"), Color("d5d6e4"), Color("fed880"), Color("e6adac"), Color("aacfc3")]

const ORES: Array[String] = ["Aether silica", "Cinder opal", "Frost glass", "Sunstone", "Rift quartz", "Tidal salt"]
const PRICE: Array[int] = [3, 4, 3, 3, 5, 2]
const YIELD_RATE: Array[int] = [100, 80, 115, 95, 70, 135]
const RESERVES: Array[int] = [2700, 2300, 3100, 2450, 2600, 3000]
const RESEARCH: Array[String] = ["Kestrel scout", "Resonant drills", "Bastion tank", "Core capacitors", "Rapid assembly"]
const BENEFITS: Array[String] = ["34 m sight  /  Foundry  ·  400 CR", "Harvesters mine 15% faster", "17 m gun  /  Foundry  ·  700 CR", "Command core supplies 25 extra MW", "Foundries train units 20% faster"]
const TECH_NAMES: Array[String] = ["Parallax lens", "Kiln casting", "Rime armor", "Pulse dampers", "Phase drives", "Brine augers"]
const TECH_EFFECTS: Array[String] = ["+4 m unit sight", "+10% foundry speed", "−8% combat damage taken", "−25% ground vibrations", "+10% fighter speed", "+10% mining speed"]

var chart: Dictionary = {}
var cruise: bool = true
var frontier: bool:
	get: return not chart.is_empty()
var next_sector: int:
	get: return maxi(crossed, chart.get("sector", 0)) + 1
var voyage: Array[Dictionary] = []
var crossed: int = 0
var seals: int = 0
var chain: int = 0
var best_chain: int = 0
var elapsed: float = 0.0
var tape: int = -1
var _career_shift: int = 0
var choices: int = 0
var replies: Array[Dictionary] = [{}, {}]
var freight: int = 0
var crew: int = -1
var uplink: float = 0.0
var secured: bool = false
var firebird: int = -1
var clock_left: float:
	get: return maxf(0, chart.minutes * 60 - elapsed) if frontier else 0.0
var holding_grid: bool:
	get: return chart.get("path") in [Frontier.Path.WATCH, Frontier.Path.SIEGE]
var effective_left: float:
	get: return minf(clock_left, grace) if remaining <= 0.0 else clock_left
var completed: int = 0
var visited: int = 0
var discoveries: int = 0
var last: int = -1
var rank: int = 0
var biome: int = 0
var planned: int = -1
var legacy: bool = false
var xp: int = 0
var number: int = 0
var open_conflict: bool = false
var remaining: float = 0.0
var delivered: Array[int] = []
var racing: bool:
	get: return result.is_empty() and chart.get("path") == Frontier.Path.RUSH
var _arrivals: Array[Vector3i] = []
var shares: Array[int] = []
var pooling: int = 25
var grace: float = 60.0
var award: int = 0
var result: String = ""
var saved: bool = true
var profile_ok: bool = true
var protected: bool:
	get: return number > 0 and not open_conflict
var level: int:
	get: return 1 + xp / RANK_STEP
var grant: int:
	get: return mini(level - 1, 8) * 100
var limit: int:
	get: return chart.stock if frontier else capacity(biome, GameState.bot_count)
var terrain_id: int:
	get: return 0 if legacy else biome
var ore_value: int:
	get: return chart.price if frontier else (PRICE[terrain_id] if terrain_id > 0 else int(GameState.units_buildings.buildings.SilicaRefinery.credits_per_silica))
var title: String:
	get: return chart.name if frontier else WORLDS[biome]


func destination_name(id: int) -> String:
	return Frontier.chart(id, next_sector, GameState.bot_count).name if id >= Frontier.FIRST else WORLDS[id]


func suggested() -> int:
	for step: int in WORLDS.size():
		var id: int = (last + 1 + step) % WORLDS.size()
		if not (visited & (1 << id)):
			return id
	return (last + 1) % WORLDS.size()


static func capacity(id: int, bots: int) -> int:
	return (bots + 1) * RESERVES[id]


func drill_rate(player: bool) -> float:
	var rate: float = (chart.rate if frontier else YIELD_RATE[terrain_id]) * 0.01 * (1.15 if player and rank >= 3 else 1.0)
	return rate * 1.1 if player and active_tech(PlanetEvents.World.GLASSWATER) else rate


func has_tech(id: int) -> bool:
	return (discoveries & (1 << id)) != 0


func active_tech(id: int) -> bool:
	return number > 0 and has_tech(id)


func discover_tech() -> bool:
	if number == 0 or result != "" or has_tech(terrain_id):
		return false
	discoveries |= 1 << terrain_id
	_save_profile()
	return true


func _save_profile() -> void:
	var data: Dictionary = {"worlds": completed, "xp": xp, "last": last, "visited": visited, "discoveries": discoveries,
		"crossed": crossed, "seals": seals, "chain": chain, "best": best_chain, "deck_shift": _career_shift, "voyage": voyage}
	saved = profile_ok and GameState.write_local(PROFILE, JSON.stringify(data))


func read_profile() -> void:
	if not FileAccess.file_exists(PROFILE):
		return
	var file: FileAccess = FileAccess.open(PROFILE, FileAccess.READ)
	profile_ok = false
	if not file or file.get_length() > 8192:
		return
	var data: Variant = JSON.parse_string(file.get_as_text())
	if not data is Dictionary or not GameState._is_count(data.get("worlds")) or not GameState._is_count(data.get("xp")):
		return
	if data.xp > 300 * data.worlds:
		return
	var history: Variant = data.get("visited", (1 << mini(int(data.worlds), WORLDS.size())) - 1)
	var recent: Variant = data.get("last", (int(data.worlds) - 1) % WORLDS.size())
	var tech: Variant = data.get("discoveries", 0)
	if not GameState._is_count(tech) or tech >= (1 << WORLDS.size()):
		return
	if not GameState._is_count(history) or history >= (1 << WORLDS.size()):
		return
	for key: String in ["crossed", "seals", "chain", "best", "deck_shift"]:
		if not GameState._is_count(data.get(key, 0)):
			return
	var only_frontier: bool = recent == -1 and history == 0 and data.get("crossed", 0) > 0
	if data.worlds > 0 and not only_frontier and (not GameState._is_count(recent) or recent >= WORLDS.size() or not (int(history) & (1 << int(recent)))):
		return
	if data.get("seals", 0) >= 64 or data.get("best", 0) > data.worlds or data.get("chain", 0) > data.get("best", 0):
		return
	if data.get("deck_shift", 0) >= FrontierDispatch.TAPES.size():
		return
	var records: Variant = data.get("voyage", [])
	if not records is Array or records.size() > LOG_LIMIT:
		return
	var previous: int = 0
	for entry: Variant in records:
		if not entry is Dictionary or not _valid_flight(entry, data, previous):
			return
		previous = int(entry.number)
	voyage.assign(records)
	_career_shift = int(data.get("deck_shift", 0))
	crossed = int(data.get("crossed", 0))
	seals = int(data.get("seals", 0))
	chain = int(data.get("chain", 0))
	best_chain = int(data.get("best", 0))
	visited = int(history) if data.worlds else 0
	discoveries = int(tech)
	last = int(recent) if data.worlds else -1
	completed = int(data.worlds)
	xp = int(data.xp)
	profile_ok = true


func _deck_shift() -> int:
	# Rotate the entire deck to match a pre-deck checkpoint, preserving its next draw.
	# Replaying an older sector must not change the current career's shuffle.
	if frontier and chart.sector >= crossed:
		return posmod(tape - FrontierDispatch.deal(chart.sector), FrontierDispatch.TAPES.size())
	return _career_shift


func start(enabled: bool, destination: int = 0, sector: int = 0) -> void:
	number = completed + 1 if enabled else 0
	rank = level if enabled else 0
	legacy = false
	planned = -1
	biome = destination % Frontier.FIRST if enabled else 0
	var shift: int = _deck_shift()
	chart = Frontier.chart(destination, sector if sector > 0 else next_sector, GameState.bot_count) if enabled and destination >= Frontier.FIRST else {}
	tape = (FrontierDispatch.deal(chart.sector) + shift) % FrontierDispatch.TAPES.size() if frontier else -1
	cruise = true
	elapsed = 0
	choices = 0
	replies = [{}, {}]
	freight = 0
	crew = -1
	uplink = 0
	secured = false
	firebird = -1
	remaining = limit
	open_conflict = frontier and chart.path == Frontier.Path.SIEGE
	pooling = 25
	grace = 60.0
	award = 0
	result = ""
	saved = true
	_arrivals.clear()
	delivered.resize(GameState.bot_count + 1)
	delivered.fill(0)
	shares = delivered.duplicate()


func hold_target() -> int:
	return 120 if chart.get("path") == Frontier.Path.SIEGE else 90


func load_goal(ip: String, capacity: float) -> float:
	if not racing:
		return capacity
	return clampf(chart.quota - delivered[Commanders.index(ip)], 1.0, capacity)


func deliver(ip: String, units: int, within_step: float = -1.0) -> void:
	if number == 0 or result != "" or units <= 0:
		return
	var slot: int = Commanders.index(ip)
	if racing and within_step >= 0.0:
		# Rivals update first. Sort by unload time in microseconds, then count every load at the winning instant.
		_arrivals.append(Vector3i(roundi(within_step * 1000000.0), slot, units))
		return
	_credit(slot, units)


func _credit(slot: int, units: int) -> void:
	delivered[slot] += units
	shares[slot] += units
	if pooling == 0 or (slot != 0 and not Commanders.allied("", Commanders.IPS[slot - 1])):
		return
	var partners: Array[int] = [0]
	for i: int in GameState.bot_count:
		if Commanders.allied("", Commanders.IPS[i]):
			partners.append(i + 1)
	var portion: int = units * pooling / (100 * partners.size())
	for i: int in partners:
		shares[i] += portion
	shares[slot] -= portion * partners.size()


func _score_arrivals(delta: float) -> float:
	var cutoff: int = roundi(effective_left * 1000000.0)
	_arrivals.sort()
	for load: Vector3i in _arrivals:
		if load.x > cutoff:
			break
		_credit(load.y, load.z)
		if delivered[load.y] >= chart.quota:
			cutoff = load.x
			delta = minf(delta, load.x / 1000000.0)
	_arrivals.clear()
	return delta


func placement(slot: int = 0) -> int:
	var ahead: int = 0
	for output: int in shares:
		if output > shares[slot]:
			ahead += 1
	return 1 + ahead


func finish(ops: FieldOperations, reason: String) -> void:
	if number == 0 or result != "":
		return
	result = reason
	firebird = -1
	var finds: int = ops.expedition.owners.count("")
	award = 45 + 15 * ops.events.completed + mini(30, 5 * finds) + mini(50, shares[0] / 50)
	if placement() == 1 and shares[0] > 0:
		award += 45
	if frontier:
		secured = reason in ["Charter fulfilled", "Cores secured"]
		if reason == "Charter fulfilled" and ops.expedition.constellation():
			firebird = Expedition.STAR_NAMES.size() - ops.expedition.star_count(true)
		award = award + 50 + mini(25, int(clock_left / 30)) if secured else mini(55, award / 2)
	if number <= completed:
		award = 0
	else:
		completed = number
		xp = mini(2147483647, xp + award)
		if frontier:
			voyage.append(flight_report(ops))
			if voyage.size() > LOG_LIMIT:
				voyage.pop_front()
			_career_shift = _deck_shift()
			crossed = maxi(crossed, chart.sector)
			chain = chain + 1 if secured else 0
			best_chain = maxi(best_chain, chain)
			if secured:
				seals |= 1 << int(chart.path)
		else:
			last = biome
			visited |= 1 << biome
		_save_profile()
	ops.alert("%s / +%d XP / Press 7 for standings" % [result, award] if saved else "Career save failed. Check local storage. [7]")
	AudioSynth.play("ready")


func tick(ops: FieldOperations, delta: float) -> void:
	if number == 0 or result != "":
		return
	if frontier:
		if holding_grid:
			delta = minf(delta, effective_left)
		elif racing and remaining <= 0.0:
			delta = minf(delta, grace)
		if not _arrivals.is_empty():
			delta = _score_arrivals(delta)
		elapsed = minf(chart.minutes * 60, elapsed + delta)
		if _achieved(ops, delta):
			finish(ops, "Charter fulfilled")
			return
		if chart.path == Frontier.Path.RUSH and delivered.max() >= chart.quota:
			finish(ops, "Rival claim")
			return
	if open_conflict and Commanders.enemy_count() > 0 and ops.battle._secured() and ops.game.terminal.stage == 3:
		finish(ops, "Cores secured")
	elif frontier and clock_left == 0:
		finish(ops, "Window closed")
	elif remaining <= 0.0:
		grace = maxf(0.0, grace - delta)
		if grace == 0.0:
			finish(ops, "Seams depleted")


func _achieved(ops: FieldOperations, delta: float) -> bool:
	match chart.path:
		Frontier.Path.RUSH:
			return delivered[0] >= chart.quota
		Frontier.Path.RELICS:
			return ops.game.terminal.stage == 3 and ops.events.completed >= 3 and delivered[0] >= 600
		Frontier.Path.OBSERVATORY:
			return ops.battle.radar() and ops.events.completed >= 2 and (ops.expedition.owners.count("") >= 5 or ops.expedition.constellation())
		Frontier.Path.PACT:
			return (GameState.bot_count > 0 and freight >= 2 and delivered[0] >= 600) or delivered[0] >= chart.pact_target
		Frontier.Path.SIEGE, Frontier.Path.WATCH:
			var siege: bool = chart.path == Frontier.Path.SIEGE
			var target: int = hold_target()
			uplink = clampf(uplink + delta * (1 if Frontier.power_ready(ops, siege) else -0.5), 0.0, target)
			# Count exact deadline ties despite frame subdivision and floating-point subtraction.
			if target - uplink < 0.0000001:
				uplink = target
				return true
	return false


func progress(ops: FieldOperations) -> String:
	if not frontier:
		return ""
	if result:
		return "%s   /   +%d XP" % [result, award]
	return _objectives(ops)


func flight_report(ops: FieldOperations) -> Dictionary:
	return {"number": number, "sector": chart.sector, "biome": biome, "bots": GameState.bot_count,
		"result": result, "award": award, "elapsed": floori(elapsed), "progress": _objectives(ops),
		"crew": crew, "price": ore_value, "tape": tape, "choices": choices, "replies": replies.duplicate(true)}


func leading_rival() -> int:
	var slot: int = -1
	for i: int in range(1, delivered.size()):
		if slot < 0 or delivered[i] > delivered[slot]:
			slot = i
	return slot


func _objectives(ops: FieldOperations) -> String:
	if result and award > 0 and voyage and voyage[-1].number == number:
		return voyage[-1].progress
	match chart.path:
		Frontier.Path.RUSH:
			var cargo: String = "%d / %d ore" % [delivered[0], chart.quota]
			if delivered.size() == 1:
				return cargo
			var rival: int = leading_rival()
			if result in ["Rival claim", "Charter fulfilled"]:
				var winners: int = 0
				for ore: int in delivered:
					if ore >= chart.quota:
						winners += 1
				if result == "Rival claim" and winners > 1:
					return cargo + " · %d rivals tied for first" % winners
				if winners > 2:
					return cargo + " · %d-way shared finish" % winners
			if result == "Rival claim":
				cargo += " · %s first" % Commanders.NAMES[rival]
			elif result == "Charter fulfilled" and delivered[rival] >= chart.quota:
				return cargo + " · Shared finish with " + Commanders.NAMES[rival]
			var gap: int = delivered[0] - delivered[rival]
			if gap == 0:
				return cargo + " · tied"
			return cargo + " · %d %s" % [absi(gap), "ahead" if gap > 0 else "behind"]
		Frontier.Path.RELICS:
			return "Vault %d/3 · Jobs %d/3 · %d/600 ore" % [ops.game.terminal.stage, ops.events.completed, mini(600, delivered[0])]
		Frontier.Path.OBSERVATORY:
			if ops.expedition.stars:
				var found: Expedition = ops.expedition
				var radar: String = "Online" if ops.battle.radar() else "Offline"
				var route: String = "%d/5 or %d/3 stars" % [mini(5, found.owners.count("")), found.star_count()]
				if firebird >= 0 or (not result and found.constellation()):
					route = "3/3 stars · %d shared" % (firebird if result else 3 - found.star_count(true))
				return "%s · Tasks %d/2 · %s" % [radar, mini(2, ops.events.completed), route]
			return "%s · Finds %d/5 · Tasks %d/2" % ["Online" if ops.battle.radar() else "No radar", mini(5, ops.expedition.owners.count("")), mini(2, ops.events.completed)]
		Frontier.Path.PACT:
			return "Exports %d/2 · Ore %d/%d" % [freight, delivered[0], 600 if freight >= 2 else chart.pact_target] if GameState.bot_count else "Ore %d/%d" % [delivered[0], chart.pact_target]
		_:
			var siege: bool = chart.path == Frontier.Path.SIEGE
			return "%s · %d/%d s" % [Frontier.hold_status(ops, siege), int(uplink), hold_target()]


func snapshot() -> Dictionary:
	if number == 0:
		return {}
	var state: Dictionary = {"number": number, "biome": biome, "rank": rank, "legacy": legacy, "planned": planned, "open": open_conflict, "remaining": remaining, "pool": pooling,
		"loads": delivered.duplicate(), "shares": shares.duplicate(), "grace": grace, "result": result, "award": award}
	state["cruise"] = cruise
	if frontier:
		state["frontier"] = {"sector": chart.sector, "tape": tape, "elapsed": elapsed, "choices": choices, "freight": freight, "uplink": uplink, "crew": crew, "replies": replies.duplicate(true)}
		if firebird >= 0:
			state.frontier["shared_stars"] = firebird
	return state


func _valid_flight(entry: Dictionary, profile: Dictionary, previous: int) -> bool:
	for key: String in ["number", "sector", "biome", "bots", "award", "elapsed", "price", "tape"]:
		if not GameState._is_count(entry.get(key)):
			return false
	if entry.number <= previous or entry.number > profile.worlds or entry.sector < 1 or entry.sector > profile.get("crossed", 0):
		return false
	if entry.biome >= Frontier.FIRST or entry.bots > Commanders.IPS.size() or entry.get("result") not in OUTCOMES:
		return false
	if entry.award > 290 or entry.elapsed > 960 or entry.price < 1 or entry.price > 6:
		return false
	if not entry.get("progress") is String or entry.progress.length() > 60 or "\n" in entry.progress or "\r" in entry.progress:
		return false
	return entry.size() == 13 and entry.has_all(["crew", "replies"]) and _valid_radio(entry, int(profile.get("seals", 0)))


func _valid_radio(state: Dictionary, unlocked: int) -> bool:
	if not GameState._is_count(state.get("tape", 0)) or state.get("tape", 0) >= FrontierDispatch.TAPES.size():
		return false
	if not GameState._is_count(state.get("choices")) or int(state.choices) not in [0, 1, 2, 5, 6, 9, 10]:
		return false
	var support: Variant = state.get("crew", -1)
	if support != -1 and (not GameState._is_count(support) or support >= Frontier.FIRST or not (unlocked & (1 << int(support)))):
		return false
	if state.choices > 0 and state.elapsed < 40 or state.choices > 2 and state.elapsed < 145:
		return false
	var history: Variant = state.get("replies", [{}, {}])
	if not history is Array or history.size() != 2:
		return false
	for i: int in 2:
		var log: Variant = history[i]
		if not log is Dictionary:
			return false
		if log.is_empty():
			continue
		if not (int(state.choices) & (3 << (2 * i))) or log.size() != 3 or not log.get("auto") is bool:
			return false
		if not GameState._is_count(log.get("at")) or log.at < FrontierDispatch.TIMES[i] or log.at > state.elapsed:
			return false
		if not GameState._is_count(log.get("marked")) or log.marked > 3:
			return false
	return true


func valid(data: Variant, bots: int) -> bool:
	if not data is Dictionary or data.is_empty():
		return data is Dictionary
	if not GameState._is_count(data.get("number")) or data.number < 1 or data.number > completed + 1:
		return false
	if not data.get("cruise", true) is bool:
		return false
	if not data.get("open") is bool or not GameState._is_count(data.get("pool")) or int(data.pool) not in [0, 25, 50, 100]:
		return false
	var destination: Variant = data.get("biome", (int(data.number) - 1) % WORLDS.size())
	if not GameState._is_count(destination) or destination >= WORLDS.size() or not data.get("legacy", true) is bool:
		return false
	if data.has("biome") and (not GameState._is_count(data.get("rank")) or data.rank < 1 or data.rank > level):
		return false
	if data.has("planned") and data.planned != -1 and (not GameState._is_count(data.planned) or data.planned >= Frontier.END):
		return false
	var cap: int = capacity(int(destination), bots)
	var frontier_data: bool = data.has("frontier")
	if frontier_data:
		var state: Variant = data.frontier
		if not data.has("biome") or data.get("legacy", true) or not state is Dictionary or not GameState._is_count(state.get("sector")) or state.sector < 1:
			return false
		var info: Dictionary = Frontier.chart(int(destination) + Frontier.FIRST, int(state.sector), bots)
		cap = info.stock
		if state.has("shared_stars"):
			if info.path != Frontier.Path.OBSERVATORY or data.get("result") != "Charter fulfilled" or not GameState._is_count(state.shared_stars) or state.shared_stars > 2:
				return false
		if not GameState._is_count(state.get("freight")) or state.freight > (2 if bots > 0 else 0):
			return false
		for key: String in ["elapsed", "uplink"]:
			var t: Variant = state.get(key)
			if not (t is float or t is int) or not is_finite(t) or t < 0 or t > (info.minutes * 60 if key == "elapsed" else 120):
				return false
		if not _valid_radio(state, seals):
			return false
		if info.path == Frontier.Path.SIEGE and not data.open:
			return false
		if data.get("result") == "Window closed" and state.elapsed < info.minutes * 60:
			return false
	for key: String in ["remaining", "grace"]:
		var value: Variant = data.get(key)
		if not (value is int or value is float) or not is_finite(value) or value < 0 or value > (cap if key == "remaining" else 60):
			return false
	var standard: bool = data.get("result") in ["", "Cores secured", "Seams depleted"]
	if not standard and (not frontier_data or data.get("result") not in OUTCOMES):
		return false
	if not GameState._is_count(data.get("award")) or data.award > (290 if frontier_data else 215):
		return false
	if data.result == "" and data.award != 0 or data.result == "Seams depleted" and (data.remaining > 0 or data.grace > 0):
		return false
	if data.result == "Cores secured" and not data.open:
		return false
	var balance: int = 0
	for key: String in ["loads", "shares"]:
		if not data.get(key) is Array or data[key].size() != bots + 1:
			return false
		for amount: Variant in data[key]:
			if not GameState._is_count(amount) or amount > cap + 500:
				return false
			balance += int(amount) if key == "loads" else -int(amount)
		if key == "loads" and balance > cap - data.remaining + 500:
			return false
	return balance == 0


func restore(data: Dictionary) -> void:
	var state: Dictionary = data.get("frontier", {})
	start(not data.is_empty(), int(data.get("biome", 0)) + (Frontier.FIRST if state else 0), int(state.get("sector", 0)))
	if number == 0:
		return
	number = int(data.number)
	legacy = data.get("legacy", not data.has("biome"))
	planned = int(data.get("planned", -1))
	biome = int(data.get("biome", (number - 1) % WORLDS.size()))
	rank = int(data.rank) if data.has("biome") else 1
	cruise = data.get("cruise", true)
	open_conflict = data.open
	remaining = data.remaining
	pooling = int(data.pool)
	delivered.assign(data.loads)
	shares.assign(data.shares)
	grace = data.grace
	result = data.result
	award = int(data.award)
	if frontier:
		tape = int(state.get("tape", int(chart.seed) % FrontierDispatch.TAPES.size()))
		elapsed = state.elapsed
		choices = int(state.choices)
		replies.assign(state.get("replies", [{}, {}]))
		crew = int(state.get("crew", -1))
		freight = int(state.freight)
		uplink = state.uplink
		firebird = int(state.get("shared_stars", -1))
		secured = result in ["Charter fulfilled", "Cores secured"]
