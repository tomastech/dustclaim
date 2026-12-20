class_name OpeningPlan
extends RefCounted

const ORDER: Array[String] = ["SilicaRefinery", "GeothermalTap", "PulseTurret", "BotFoundry"]
const REASONS: Dictionary = {
	"SilicaRefinery": "Start mining with the free crawler.",
	"GeothermalTap": "Add 150 MW for the foundry and defenses.",
	"PulseTurret": "Guard the base within 16 m.",
	"BotFoundry": "Train guards and replacement crawlers.",
	"RadarArray": "Track incoming attacks on the tactical map."
}
const RESERVE: int = 300
const OUTPOST_BUFFER: Array[int] = [0, 600, RESERVE, 150]
const COUNTDOWN: float = 6.0
const NONE: Vector2i = Vector2i(-9999, -9999)
const EXITS: Array[Vector2] = [Vector2.RIGHT, Vector2.DOWN, Vector2.LEFT, Vector2.UP]

var queue: Array[String] = []
var next_action: String = "Assessing the base"
var link_delay: float = 0.0
var unfunded: Dictionary = {}
var _skipped: Array[String] = []
var _ops: FieldOperations
var _delay: float = 0.0
var _active: String = ""
var _cell: Vector2i = NONE
var _reason: String = ""
var _retry: float = 0.0
var _hint: Vector2 = Vector2.INF
var _hint_code: String = ""
var _hint_focus: Vector2 = Vector2.INF
var _hint_until: int = 0


func configure(sim: FieldOperations) -> void:
	_ops = sim


func valid(data: Dictionary) -> bool:
	if data.is_empty():
		return true
	if not data.get("queue") is Array or data.queue.size() > ORDER.size():
		return false
	var skipped: Variant = data.get("skipped", [])
	if not skipped is Array or skipped.size() > REASONS.size():
		return false
	for code: Variant in skipped:
		if code not in REASONS or skipped.count(code) != 1 or code in data.queue or code == data.get("active"):
			return false
	if not _ops._number(data.get("delay"), 0.0, COUNTDOWN) or not _ops._number(data.get("link_delay", 0), 0.0, 4.0):
		return false
	if data.get("active", "") != "" and data.get("active") not in REASONS:
		return false
	for code: Variant in data.queue:
		if code not in ORDER or data.queue.count(code) != 1 or code == data.get("active"):
			return false
	return true


func snapshot() -> Dictionary:
	return {"queue": queue.duplicate(), "skipped": _skipped.duplicate(), "delay": _delay, "active": _active, "link_delay": link_delay}


func reset(data: Dictionary, fresh: bool) -> void:
	_hint_until = 0
	queue.clear()
	_skipped.clear()
	next_action = "Assessing the base"
	_active = ""
	_delay = COUNTDOWN if fresh else 0.0
	link_delay = 4.0 if fresh else 0.0
	if fresh:
		queue.assign(ORDER)
	elif not data.is_empty() and valid(data):
		queue.assign(data.queue)
		_skipped.assign(data.get("skipped", []))
		_active = data.get("active", "")
		_delay = float(data.delay)
		link_delay = float(data.get("link_delay", 0.0))
	else:
		_ops.advisor.set_priority("expansion", 0)
	_refresh()


func rotate() -> void:
	if queue.size() >= 2:
		_ops.advisor.plans.drop("build")
		queue.append(queue.pop_front())
		_refresh()


func skip() -> void:
	if not queue.is_empty():
		_ops.advisor.plans.drop("build")
		cancel_site(queue.front())


func cancel_site(code: String) -> void:
	if code in REASONS and code not in _skipped:
		queue.erase(code)
		_skipped.append(code)
		_refresh()


func next_cell() -> Vector2i:
	if "build" in _ops.advisor.plans.pending:
		return _ops.advisor.plans.pending.build.cell
	return _cell


func status() -> String:
	var construction: BuildingBase = _building()
	if construction:
		return "%s / %ds left" % [FieldOperations.LABELS[_active], ceili(construction.remaining)]
	var pending: Dictionary = _ops.advisor.plans.pending.get("build", {})
	if not pending.is_empty() and _ops.advisor.standing.requires("build"):
		return "%s / Awaiting approval" % FieldOperations.LABELS[pending.code]
	if queue.is_empty():
		return "No builds queued"
	var label: String = FieldOperations.LABELS[pending.get("code", queue[0])]
	if not _reason.is_empty():
		return "%s / %s" % [label, _reason]
	return "%s in %ds" % [label, ceili(pending.get("seconds", _delay))]


func _building() -> BuildingBase:
	if not _active.is_empty():
		for b: BuildingBase in _ops.grid.buildings:
			if b.code == _active and b.remaining > 0.0:
				return b
	return null


func _clear(point: Vector2) -> bool:
	if not _ops.vision.sees(point) or _ops.expedition.reserved(point) or _ops.events.reserved(point):
		return false
	for index: int in KharosTerrain.ore_candidates(point):
		var vein: Vector3 = KharosTerrain.VEINS[index]
		if point.distance_to(Vector2(vein.x, vein.z)) < vein.y + 6.0:
			return false
	for i: int in range(1, RelayField.LOCATIONS.size()):
		if point.distance_to(RelayField.LOCATIONS[i]) < RelayField.RADII[i] + 5.0:
			return false
	for site: Dictionary in _ops.industry.sites:
		if point.distance_squared_to(site.pos) < 81.0:
			return false
	for bot: UnitBase in _ops.units:
		if bot.air or not bot.visible or bot.carrier or bot.hp <= 0.0:
			continue
		if point.distance_squared_to(bot.pos) < 42.25 or (not bot.path.is_empty() and point.distance_squared_to(bot.path[-1]) < 42.25):
			return false
	return true


func _paving(code: String, cell: Vector2i) -> int:
	var paved: int = 0
	for tile: Vector2i in _ops.grid._tiles(code, cell):
		if tile in _ops.grid.slabs:
			paved += 1
	return paved


func suggest(code: String, focus: Vector2) -> Vector2:
	var now: int = Time.get_ticks_msec()
	if code == _ops.build and _hint.is_finite() and not _ops.reason(_ops.grid.cell_at(_hint)).is_empty():
		_hint_until = 0
	if now >= _hint_until or code != _hint_code or focus.distance_squared_to(_hint_focus) > 36.0:
		var cell: Vector2i = _pad(code, null, focus)
		_hint = _ops.grid.center(cell) if cell != NONE else Vector2.INF
		_hint_code = code
		_hint_focus = focus
		_hint_until = now + 450
	return _hint


func _exits(point: Vector2, obstacle: Vector2 = Vector2.INF) -> int:
	var free: int = 0
	for direction: Vector2 in EXITS:
		var open: bool = true
		for step: int in range(6, 11):
			var spot: Vector2 = point + direction * step
			var delta: Vector2 = (spot - obstacle).abs()
			if maxf(delta.x, delta.y) <= 4.0 or not _ops.game.navigation.is_in_boundsv(Vector2i(spot)) or _ops.game.navigation.is_point_solid(Vector2i(spot)):
				open = false
				break
		if open:
			free += 1
	return free


func _unprotected() -> PackedVector2Array:
	var targets: PackedVector2Array = []
	var towers: PackedVector2Array = []
	for b: BuildingBase in _ops.grid.buildings:
		if b.code == "PulseTurret":
			towers.append(b.world_pos)
			continue
		targets.append(b.world_pos)
		if b.code in ["CommandCore", "SilicaRefinery", "BotFoundry"]:
			for offset: Vector2 in FieldAdvisor.SAMPLES:
				targets.append(b.world_pos + offset)
	for bot: UnitBase in _ops.units:
		if bot.enemy() and _ops.spotted(bot):
			targets.append(bot.pos)
	var reach: float = GameState.units_buildings.buildings.PulseTurret.range_m
	for tower: Vector2 in towers:
		for i: int in range(targets.size() - 1, -1, -1):
			if targets[i].distance_to(tower) <= reach:
				targets.remove_at(i)
	return targets


func _score(code: String, point: Vector2, targets: PackedVector2Array) -> float:
	var score: float = 0.0
	for b: BuildingBase in _ops.grid.buildings:
		var distance: Vector2 = (point - b.world_pos).abs()
		if maxf(distance.x, distance.y) > 14.0:
			continue
		var gap: float = maxf(distance.x, distance.y) - (8.0 if b.code == "CommandCore" else 6.0)
		if gap == 0.0:
			score += maxf(0.0, 6.0 - minf(distance.x, distance.y))
		if b.code in ["SilicaRefinery", "BotFoundry"] and _exits(b.world_pos, point) == 0 and _exits(b.world_pos) > 0:
			return -INF
	if code in ["SilicaRefinery", "BotFoundry"]:
		var exits: int = _exits(point)
		if exits == 0:
			return -INF
		score += exits * 2.0
	if code == "SilicaRefinery":
		var haul: float = 24.0
		for i: int in KharosTerrain.ore_candidates(point):
			var ore: Vector2 = _ops.vein(i)
			if _ops.known_ore(i):
				var toward: Vector2 = point.direction_to(ore)
				if _ops.game._clear(point + toward * 6.0, ore - toward * (KharosTerrain.VEINS[i].y + 2.2)):
					haul = minf(haul, point.distance_to(ore))
		score -= 2.0 * haul
	elif code == "PulseTurret":
		var reach: float = GameState.units_buildings.buildings.PulseTurret.range_m
		for target: Vector2 in targets:
			if point.distance_to(target) <= reach:
				score += 12.0
	return score


func _pad(code: String, anchor: BuildingBase = null, focus: Vector2 = Vector2.INF) -> Vector2i:
	var grid: GridBuilder = _ops.grid
	var candidates: Dictionary = {}
	for building: BuildingBase in grid.buildings:
		if not building.powered or (anchor and building != anchor):
			continue
		if focus.is_finite():
			if building.world_pos.distance_to(focus) > 46.0:
				continue
		elif not anchor and (building.outpost or building.world_pos.distance_to(CombatUnitAI.HOME) > 30.0):
			continue
		var span: int = (grid.footprint(building.code) >> 1) + 3
		for x: int in range(-span, span + 1):
			for y: int in range(-span, span + 1):
				if maxi(absi(x), absi(y)) >= span - 1:
					candidates[building.cell + Vector2i(x, y)] = true
	var pads: Dictionary = {}
	for cell: Vector2i in candidates:
		var point: Vector2 = grid.center(cell)
		if focus.is_finite() and point.distance_to(focus) > 32.0:
			continue
		var error: String = _ops.reason(cell) if focus.is_finite() and code == _ops.build else grid.reason(code, cell)
		if not error.is_empty() or not _clear(point) or not _ops.game.terrain.clear_ground(point, 4.0):
			continue
		var paved: int = _paving(code, cell)
		if paved == 0 or paved == 9:
			pads[cell] = paved
	var targets: PackedVector2Array = _unprotected() if code == "PulseTurret" else PackedVector2Array()
	var best: Vector2i = NONE
	var top: float = -INF
	for cell: Vector2i in pads:
		var point: Vector2 = grid.center(cell)
		var score: float = _score(code, point, targets)
		for x: int in range(-2, 3):
			for y: int in range(-2, 3):
				if pads.has(cell + Vector2i(x, y)):
					score -= 1.0
		if pads[cell] == 9:
			score += 180.0
		if focus.is_finite():
			score -= point.distance_to(focus) * 0.25
		elif not anchor and targets.has(CombatUnitAI.HOME) and point.distance_to(CombatUnitAI.HOME) > GameState.units_buildings.buildings.PulseTurret.range_m:
			score -= 48.0
		if score > top:
			best = cell
			top = score
	return best


func site_price(code: String, cell: Vector2i) -> int:
	var grid: GridBuilder = _ops.grid
	var price: int = grid.cost(code)
	if code == "Outpost" or cell in grid.slabs:
		return price
	var full: int = price + grid.cost("Foundation")
	# Relief income stops at 600 CR. A bare refinery can restart mining.
	if code == "SilicaRefinery" and _ops.advisor.expand and GameState.credits < full:
		if _stranded() or (_ops.advisor.standing.requires("build") and not GameState.structures.has(code)):
			return price
	return full


func buffer(code: String) -> int:
	if code == "Outpost":
		return OUTPOST_BUFFER[_ops.advisor.priorities.expansion]
	return 0 if code == "SilicaRefinery" else RESERVE


func _reserve(code: String) -> int:
	return _ops.advisor.standing.floor_for(buffer(code))


func _funded(code: String, price: int, minimum: int) -> bool:
	if GameState.credits >= price + _ops.advisor.standing.floor_for(minimum):
		return true
	unfunded = {"code": code, "price": price, "minimum": minimum}
	return false


func _needs_turret(base: BuildingBase) -> bool:
	if not base.outpost and base.code != "CommandCore" and not (_ops.advisor.priorities.defense == 3 and base.code in ["SilicaRefinery", "BotFoundry"]):
		return false
	var reach: float = GameState.units_buildings.buildings.PulseTurret.range_m
	return not _ops.grid.buildings.any(func(t: BuildingBase) -> bool: return t.code == "PulseTurret" and t.world_pos.distance_to(base.world_pos) <= reach)


func _needed(code: String) -> bool:
	var ai: FieldAdvisor = _ops.advisor
	var buildings: Array[BuildingBase] = _ops.grid.buildings
	var exists: bool = buildings.any(func(b: BuildingBase) -> bool: return b.code == code)
	if code in queue:
		return not exists
	if not ai.expand or code in _skipped or ai.plans.pending.get("build", {}).get("code") != code:
		return false
	if buildings.any(func(b: BuildingBase) -> bool: return b.code == code and b.remaining > 0.0):
		return false
	match code:
		"SilicaRefinery":
			return not exists or (_stranded() and not GameState.structures.has("BotFoundry"))
		"GeothermalTap":
			var need: int = 70 if not GameState.structures.has("BotFoundry") and "BotFoundry" not in _skipped else 50
			return GameState.power_mw < need
		"PulseTurret":
			return ai.enabled.defense and GameState.power_mw >= 15 and buildings.any(_needs_turret)
		"RadarArray": return not exists and GameState.power_mw >= 30
		"BotFoundry": return not exists and GameState.power_mw >= 70
	return false


func site_reason(code: String, cell: Vector2i) -> String:
	var grid: GridBuilder = _ops.grid
	var point: Vector2 = grid.center(cell)
	if not _ops.vision.sees(point):
		return "Scout the site first."
	if code == "Outpost":
		var ai: FieldAdvisor = _ops.advisor
		if not ai.expand or "SilicaRefinery" in _skipped:
			return "Outpost expansion is off."
		if GameState.power_mw < 40 or _ops.owned_count() + _ops.orders.size() >= FieldOperations.LIMIT:
			return "Need 40 MW and room for one crawler."
		if ai._unsafe(point, point, ai._dangers(true)):
			return "Clear the threat near this site."
		var reserve: int = _reserve(code)
		if GameState.credits < grid.cost(code) + reserve:
			return "Keep %d CR after the outpost." % reserve
		return _ops.forward.reason(cell)
	if _building() or not _needed(code):
		return "Building no longer needed."
	if code == "SilicaRefinery" and _ops.owned_count() + _ops.orders.size() >= FieldOperations.LIMIT:
		return "Make room for one crawler."
	var error: String = grid.reason(code, cell)
	if not error.is_empty():
		return error
	if not _clear(point) or not _ops.game.terrain.clear_ground(point, 4.0):
		return "Choose clear ground away from units."
	var paved: int = _paving(code, cell)
	if paved != 0 and paved != 9:
		return "Choose a full pad or bare basalt."
	var shortfall: int = site_price(code, cell) + _reserve(code) - GameState.credits
	return "Need %d CR more for this site." % shortfall if shortfall > 0 else ""


func commit_site(code: String, cell: Vector2i) -> bool:
	if not site_reason(code, cell).is_empty():
		return false
	if code == "Outpost":
		if not _ops.forward.place(cell):
			return false
		next_action = "Building a forward outpost"
		_ops.alert("AEGIS / " + next_action)
		return true
	var grid: GridBuilder = _ops.grid
	if site_price(code, cell) > grid.cost(code) and not grid.place("Foundation", cell):
		return false
	if not grid.place(code, cell):
		return false
	_active = code
	queue.erase(code)
	_cell = NONE
	_delay = 3.0
	AudioSynth.play("place")
	_ops.alert("Building " + FieldOperations.LABELS[code].to_lower() + ".")
	return true


func _refresh(commit: bool = false) -> void:
	unfunded.clear()
	_cell = NONE
	_reason = ""
	_retry = 0.5
	for b: BuildingBase in _ops.grid.buildings:
		queue.erase(b.code)
	var ai: FieldAdvisor = _ops.advisor
	var plans: AegisPlans = ai.plans
	if "build" in plans.pending:
		var build: Dictionary = plans.pending.build
		if build.code in queue and not _building():
			if not ai.standing.requires("build"):
				if build.manual or plans.reviewing == "build" or site_reason(build.code, build.cell).is_empty():
					return
				_delay = build.seconds
				plans.drop("build")
		elif not _needed(build.code):
			plans.drop("build")
	if _building():
		next_action = "Building " + FieldOperations.LABELS[_active].to_lower()
		return
	_active = ""
	if not _ops.build.is_empty():
		_reason = "Manual placement"
		return
	# A held site occupies only the construction slot. Training and outposts can proceed.
	if commit and ai.expand and (queue.is_empty() or "build" in plans.pending or _stranded()):
		_retry = 5.0 - ai.priorities.expansion
		_expand()
		return
	if queue.is_empty() or "build" in plans.pending:
		return
	var grid: GridBuilder = _ops.grid
	for code: String in queue:
		var budget: int = grid.cost(code) + buffer(code)
		var cell: Vector2i = _pad(code) if GameState.credits >= budget else NONE
		var paving: bool = cell == NONE or cell not in grid.slabs
		var price: int = grid.cost(code) + (grid.cost("Foundation") if paving else 0)
		var shortfall: int = price + _reserve(code) - GameState.credits
		if code == queue[0]:
			_cell = cell
			if shortfall > 0:
				_reason = "Need %d CR" % shortfall
				if cell != NONE:
					unfunded = {"code": code, "price": price, "minimum": buffer(code)}
			elif cell == NONE:
				_reason = "No clear pad"
		if shortfall > 0 or cell == NONE:
			if not commit or _delay > 0.0:
				return
			continue
		if _delay <= 0.0:
			_delay = 3.0
		_reason = ""
		unfunded.clear()
		plans.propose("build", "", code, cell, REASONS[code], _delay)
		return


func _stranded() -> bool:
	if not GameState.structures.has("SilicaRefinery"):
		if "SilicaRefinery" in queue:
			return _delay <= 0.0 and queue[0] == "SilicaRefinery" and GameState.credits < _ops.grid.cost("SilicaRefinery") + _ops.grid.cost("Foundation")
		return "SilicaRefinery" not in _skipped
	if not _ops.orders.is_empty() and GameState.structures.has("BotFoundry"):
		return false
	return not _ops.units.any(func(bot: UnitBase) -> bool: return bot.faction.is_empty() and bot.code == "CrawlerHarvester")


func _build(code: String, anchor: BuildingBase = null, emergency: bool = false) -> bool:
	var ai: FieldAdvisor = _ops.advisor
	if code in _skipped or "build" in ai.plans.pending:
		return false
	var grid: GridBuilder = _ops.grid
	var cell: Vector2i = _pad(code, anchor)
	if cell == NONE:
		return false
	var label: String = FieldOperations.LABELS[code].to_lower()
	var price: int = site_price(code, cell)
	if not _funded(code, price, 0 if emergency else RESERVE):
		next_action = "Saving for " + label
		return true
	if ai.standing.requires("build"):
		next_action = "Awaiting approval for " + label
		return ai.plans.propose("build", "", code, cell, REASONS[code], COUNTDOWN)
	if price > grid.cost(code) and not grid.place("Foundation", cell):
		return false
	if not grid.place(code, cell):
		return false
	next_action = "Building " + label
	_ops.alert("AEGIS / " + next_action)
	return true


func _plan_outpost() -> bool:
	var grid: GridBuilder = _ops.grid
	var ai: FieldAdvisor = _ops.advisor
	if "outpost" in ai.plans.pending:
		return ai.plans.reviewing != "outpost" and not ai.standing.requires("outpost")
	if ai.plans.blocked("outpost"):
		return false
	var danger: Array[Vector3] = ai._dangers(true)
	var deposits: PackedVector2Array = []
	for i: int in _ops.patches.size():
		var point: Vector2 = _ops.vein(i)
		if not _ops.vision.sees(point) or _ops.patches[i] < 300.0 or ai._unsafe(point, point, danger):
			continue
		var plant: BuildingBase = _ops.closest_plant(point)
		if plant != null and point.distance_to(plant.world_pos) > ForwardBases.ORE_RANGE:
			deposits.append(Vector2(point.distance_to(CombatUnitAI.HOME), i))
	deposits.sort()
	for deposit: Vector2 in deposits:
		var point: Vector2 = _ops.vein(int(deposit.y))
		var haul: float = point.distance_to(_ops.closest_plant(point).world_pos)
		for distance: float in [12.0, 16.0, 20.0]:
			for step: int in 16:
				var cell: Vector2i = grid.cell_at(point + Vector2.from_angle(PI * step / 8.0) * distance)
				var pad: Vector2 = grid.center(cell)
				if not _ops.vision.sees(pad) or ai._unsafe(point, pad, danger):
					continue
				if not _ops.forward.reason(cell).is_empty() or _ops.closest_plant(pad).world_pos.distance_to(pad) < 22.0:
					continue
				next_action = "Saving for an outpost"
				if _funded("Outpost", grid.cost("Outpost"), buffer("Outpost")):
					var why: String = "Cut the ore haul from %d m to %d m." % [roundi(haul), roundi(point.distance_to(pad))]
					next_action = "Planning a forward outpost"
					ai.plans.propose("outpost", "", "Outpost", cell, why, 10.0)
				return true
	return false


func _produce(plant: BuildingBase, code: String, emergency: bool = false) -> void:
	var cost: int = GameState.units_buildings.units[code].cost_credits
	if not _funded(code, cost, 0 if emergency else RESERVE):
		next_action = "Saving for " + FieldOperations.LABELS[code].to_lower()
		return
	_ops.train(code, plant)
	next_action = "Training " + FieldOperations.LABELS[code].to_lower()


func _expand() -> void:
	var ai: FieldAdvisor = _ops.advisor
	var grid: GridBuilder = _ops.grid
	var foundry: BuildingBase
	var posts: int = 0
	for b: BuildingBase in grid.buildings:
		if b.remaining > 0.0:
			next_action = "Building " + FieldOperations.LABELS[b.code].to_lower()
			return
		if b.code == "BotFoundry":
			foundry = b
		if b.outpost:
			posts += 1
	# Orders survive a destroyed foundry. Rebuild it before waiting on its queue.
	if foundry and not _ops.orders.is_empty():
		next_action = "Training " + FieldOperations.LABELS[_ops.orders[0].code].to_lower()
		return
	var stock: Dictionary = GameState.structures
	var expansion: int = ai.priorities.expansion
	var defense: int = ai.priorities.defense
	var aggression: int = ai.priorities.aggression if ai.autoplay and not GameState.planets.protected else 0
	var room: bool = _ops.owned_count() + _ops.orders.size() < FieldOperations.LIMIT
	if not stock.has("SilicaRefinery") or _stranded():
		next_action = "Waiting for a refinery"
		if foundry and stock.has("SilicaRefinery") and room:
			_produce(foundry, "CrawlerHarvester", true)
		elif room:
			_build("SilicaRefinery", null, true)
		return
	var need_power: int = 70 if not foundry and "BotFoundry" not in _skipped else 50
	if GameState.power_mw < need_power and _build("GeothermalTap"):
		return
	if not foundry and GameState.power_mw >= 70 and _build("BotFoundry"):
		return
	var counts: Dictionary = {}
	for bot: UnitBase in _ops.units:
		if bot.faction.is_empty() and bot.hp > 0.0:
			counts[bot.code] = int(counts.get(bot.code, 0)) + 1
	var guards: int = 0 if not ai.enabled.defense else (3 if defense == 3 else 2)
	var ready: int = guards
	var miners: int = 3 if GameState.planets.chart.get("path") == Frontier.Path.RUSH and expansion > 0 else 2
	if GameState.planets.protected and foundry and room and counts.get("CrawlerHarvester", 0) < miners:
		_produce(foundry, "CrawlerHarvester")
		return
	if aggression and Commanders.enemy_count() > 0 and _ops.battle.peace_left() < 140:
		# A crawler at every new outpost uses a fleet slot. Staff the field force first.
		ready = mini(12, guards + aggression + 1 + mini(posts * defense, aggression * 2))
	ready = mini(FieldOperations.LIMIT, ready + maxi(0, ai.standing.guard_target() - guards))
	var line: int = counts.get("VanguardRover", 0) + counts.get("BastionTank", 0)
	var heavy: bool = UnitBase.unlocked("BastionTank") and not counts.has("BastionTank")
	if room and foundry and line < ready:
		_produce(foundry, "BastionTank" if heavy else "VanguardRover")
		return
	if room and foundry and ai.scout_capacity() > 0 and UnitBase.unlocked("KestrelScout") and not counts.has("KestrelScout"):
		_produce(foundry, "KestrelScout")
		return
	if not stock.has("RadarArray") and GameState.power_mw >= 30 and _build("RadarArray"):
		return
	if ai.enabled.defense and GameState.power_mw >= 15:
		for b: BuildingBase in grid.buildings:
			if _needs_turret(b) and _build("PulseTurret", b):
				return
	var frontier: bool = posts == 0 or ai.tier == 3 or (expansion == 3 and posts < 2)
	if frontier and room and GameState.power_mw >= 40 and "SilicaRefinery" not in _skipped and _plan_outpost():
		return
	if ai.tier < 3:
		next_action = "Saving for AEGIS " + ("II" if ai.tier == 1 else "III")
		if _funded("AEGIS", ai.cost(), RESERVE) and ai.upgrade():
			for key: String in FieldAdvisor.LEVEL:
				if FieldAdvisor.LEVEL[key] == ai.tier:
					ai.enabled[key] = true
		return
	next_action = "Watching the frontier"
	if not foundry or not room:
		return
	if counts.get("SkyCraneDrone", 0) < 1:
		_produce(foundry, "SkyCraneDrone")
	elif counts.get("CrawlerHarvester", 0) < maxi(2, 1 + posts):
		_produce(foundry, "CrawlerHarvester")
	elif line < mini(12, maxi(ready, guards * 2 + mini(6, posts * defense) + aggression)):
		_produce(foundry, "BastionTank" if heavy else "VanguardRover")
	elif ai.enabled.scout and counts.get("SpectreSaboteur", 0) < 2:
		_produce(foundry, "SpectreSaboteur")


func tick(delta: float) -> void:
	if delta <= 0.0 or (queue.is_empty() and _active.is_empty() and not _ops.advisor.expand):
		return
	var busy: bool = _building() != null
	var before: float = _delay
	if "build" in _ops.advisor.plans.pending:
		_delay = minf(COUNTDOWN, _ops.advisor.plans.pending.build.seconds)
	elif not busy:
		_delay = 0.0 if _delay <= delta + 0.000001 else _delay - delta
	_retry -= delta
	if _retry <= 0.0 or (not busy and not _active.is_empty()) or (before > 0.0 and _delay == 0.0):
		_refresh(true)
