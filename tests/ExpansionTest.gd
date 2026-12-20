class_name ExpansionTest
extends Node

@onready var game: RelayField = $TacticalWorld
@onready var ops: FieldOperations = game.ops
@onready var industry: RivalIndustry = ops.industry


func _start(seed_value: int) -> void:
	game.parser.submit("new 1 %d classic confirm" % seed_value)
	game.parser.submit("ai off")


func _run(seconds: int) -> void:
	for step: int in range(seconds * 20):
		game._process(0.05)


func _cross_epoch() -> bool:
	var planner: RivalSiting = industry._siting
	for generated: bool in [false, true]:
		assert(GameState.start_game("Kinetix Corp", 173, 192, 2, 1, generated, 0, [], [], not generated, 0))
		assert(KharosTerrain.randomized == generated and FieldOperations.kharos() != generated)
		planner._epoch -= 1
		assert(planner.for_save(industry.snapshot().sites) == planner and planner._epoch == KharosTerrain.epoch)
	assert(GameState.start_game("Kinetix Corp", 173, 192, 2, 1, true, 0, [], [], true, 0))
	assert(KharosTerrain.randomized and FieldOperations.kharos())
	for ip: String in [NetworkSim.EAST, NetworkSim.WEST]:
		var claim: Dictionary = planner.expansion(ip, Vector2.INF, -1, {})
		assert(not claim.is_empty())
		var point: Vector2 = claim.pos
		var guard: Vector2 = planner.guard(ip, point, claim.mine, Vector2.INF)
		assert(guard.is_finite())
		var captured := ip == NetworkSim.WEST
		industry._build(ip, "SilicaRefinery", 0.0, point, claim.mine, {"captured": captured})
		industry._build(ip, "PulseTurret", 0.0, guard, claim.mine, {"captured": captured, "anchor": [point.x, point.y]})
	var saved: Dictionary = JSON.parse_string(JSON.stringify(industry.snapshot()))
	assert(planner.for_save(saved.sites) == planner and industry.valid(saved))
	planner._epoch -= 1
	var check: RivalSiting = planner.for_save(saved.sites)
	assert(check != planner and check._access.size() == saved.sites.size() and industry.valid(saved))
	var sentry: Dictionary = saved.sites.back()
	assert(sentry.captured and sentry.code == "PulseTurret")
	sentry.anchor = [sentry.x, sentry.z]
	assert(not industry.valid(saved) and planner._epoch != KharosTerrain.epoch)
	planner.refresh()
	return true


func _ready() -> void:
	get_tree().quit(1)
	AudioSynth.muted = true
	var east: String = NetworkSim.EAST
	var west: String = NetworkSim.WEST
	_start(173)
	for candidates: Array in industry._siting._remote.values():
		for position: Vector2 in candidates:
			assert(industry._siting.valid_capture(position, "SilicaRefinery"))
	var layout: Dictionary = industry.snapshot()
	var former: Dictionary = layout.duplicate(true)
	for row: Dictionary in former.sites:
		var point: Vector2 = Vector2(28, -36) if row.ip == east else Vector2(-52, 42)
		row.x = point.x
		row.z = point.y
	assert(industry.valid(former))
	var historic: Dictionary = JSON.parse_string(JSON.stringify(ops.snapshot()))
	historic.industry = former
	historic.erase("expedition")
	historic.patches.resize(KharosTerrain.LEGACY_VEIN_COUNT)
	historic.patches[5] = 18.0
	assert(ops.valid(historic))
	ops.reset(historic)
	assert(ops.patches.size() == KharosTerrain.VEINS.size() and ops.patches[5] == 18.0)
	assert(ops.patches[-1] == FieldOperations.DEPOSIT)
	assert(industry._site(east, "SilicaRefinery").pos == Vector2(28, -36))
	assert(industry._site(west, "SilicaRefinery").pos == Vector2(-52, 42))
	_start(173)
	var legacy: Dictionary = layout.duplicate(true)
	for row: Dictionary in legacy.sites:
		for key: String in ["x", "z", "mine", "outpost"]:
			row.erase(key)
	for ip: String in CombatUnitAI.BASES:
		legacy.accounts[ip] = {"wait": 14.0, "worker": -1.0, "owed": 0}
	assert(industry.valid(legacy))
	industry.reset(legacy)
	assert(industry._site(west, "SilicaRefinery").pos == RivalIndustry.LEGACY_PADS[west][0])
	_start(1916)
	assert(industry.snapshot() != layout)
	_start(173)
	assert(industry.snapshot() == layout)
	var predicted: Vector2 = industry._siting.main(east, "GeothermalTap", Vector2.INF)
	var blocker: UnitBase = ops.spawn("VanguardRover", predicted)
	var alternate: Vector2 = industry._siting.main(east, "GeothermalTap", Vector2.INF)
	assert(alternate.is_finite() and alternate.distance_to(predicted) >= 5.0)
	ops.destroy(blocker, "")
	assert(industry._siting.main(east, "GeothermalTap", Vector2.INF) == predicted)
	var slab: Vector2i = ops.grid.cell_at(predicted) + Vector2i(1, -1)
	ops.grid.slabs[slab] = true
	assert(industry._siting.main(east, "GeothermalTap", Vector2.INF) != predicted)
	ops.grid.slabs.erase(slab)
	var richest: Dictionary = industry._siting.expansion(east, Vector2.INF, -1, {})
	ops.patches[richest.mine] = 2.0
	var next: Dictionary = industry._siting.expansion(east, Vector2.INF, -1, {})
	assert(not next.is_empty() and next.mine != richest.mine)
	ops.patches.fill(0.0)
	assert(industry._siting.expansion(east, Vector2.INF, -1, {}).is_empty())
	_start(173)
	_run(120)
	assert(industry.sites.size() == 12)
	for ip: String in CombatUnitAI.BASES:
		var remote: Dictionary = industry.outpost(ip)
		var turret: Dictionary = industry._site(ip, "PulseTurret", true)
		var crawler: UnitBase = industry._worker(ip, true)
		assert(not remote.is_empty() and remote.outpost and remote.mine >= 0)
		assert(remote.mine >= KharosTerrain.LEGACY_VEIN_COUNT)
		assert(remote.pos.distance_to(CombatUnitAI.BASES[ip]) >= 60.0)
		assert(remote.pos.distance_to(CombatUnitAI.BASES[ip]) <= 115.0)
		assert(remote.pos.distance_to(CombatUnitAI.HOME) >= 80.0)
		assert(remote.pos.distance_to(ops.vein(remote.mine)) <= ForwardBases.ORE_RANGE)
		assert(turret.remaining == 0.0 and turret.mine == remote.mine)
		assert(remote.pos.distance_to(turret.pos) <= RivalSiting.RANGE)
		assert(crawler and crawler.outpost_mine == remote.mine and crawler != industry._worker(ip))
		assert(ops.patches[remote.mine] < FieldOperations.DEPOSIT)
		assert(industry.reserve(ip) == 0)
	for building: Dictionary in industry.sites:
		assert(not ops.expedition.reserved(building.pos))
	assert(industry.outpost(east).mine != industry.outpost(west).mine)
	var saved: Dictionary = JSON.parse_string(JSON.stringify(ops.snapshot()))
	assert(ops.valid(saved))
	var blocked: Dictionary = saved.duplicate(true)
	var location: Vector2i = ops.grid.cell_at(industry.outpost(east).pos)
	blocked.grid.buildings.append({"code": "PulseTurret", "cell": [location.x, location.y],
		"remaining": 0.0, "hp": 1.0, "unstable": true})
	assert(ops.grid.valid(blocked.grid) and not ops.valid(blocked))
	var invalid: Dictionary = saved.industry.duplicate(true)
	invalid.sites[0].x = INF
	assert(not industry.valid(invalid))
	invalid = saved.industry.duplicate(true)
	invalid.sites[0].x = 0
	invalid.sites[0].z = 0
	assert(not industry.valid(invalid))
	invalid = saved.industry.duplicate(true)
	var owner_ip: String = invalid.sites[0].ip
	for row: Dictionary in invalid.sites:
		if row.ip == owner_ip and row.code == "GeothermalTap":
			row.x = invalid.sites[0].x
			row.z = invalid.sites[0].z
	assert(not industry.valid(invalid))
	ops.reset(saved)
	var plant: Dictionary = industry.outpost(east)
	var worker: UnitBase = industry._worker(east, true)
	var local: UnitBase = industry._worker(east)
	var rival: Dictionary = ops.battle.rivals[east]
	assert(worker.outpost_mine == plant.mine and worker != local)
	var player_cash: int = GameState.credits
	var treasury: int = rival.credits
	var carried: float = worker.cargo
	var ore: float = ops.patches[plant.mine]
	ops.hazard.warning = 0.0
	ops.hazard.heat = 0.0
	for step: int in range(600):
		industry._operate(east, true, 0.05)
		worker.advance(0.05)
		if rival.credits > treasury:
			break
	assert(rival.credits > treasury and GameState.credits == player_cash)
	assert(rival.credits - treasury == roundi((ore - ops.patches[plant.mine] + carried) * 3.0))
	rival.credits = 3000
	ops.destroy(worker, "")
	industry.tick(0.05)
	industry.tick(15.1)
	worker = industry._worker(east, true)
	assert(worker and worker.outpost_mine == plant.mine and industry._worker(east) == local)
	assert(rival.credits == 2550)
	var old_mine: int = plant.mine
	ops.patches[old_mine] = 0.0
	industry.tick(0.1)
	assert(industry.outpost(east).is_empty() and industry._site(east, "PulseTurret", true).is_empty())
	industry.tick(3.1)
	assert(industry.valid(industry.snapshot()))
	industry.tick(20.1)
	var replacement: Dictionary = industry.outpost(east)
	assert(not replacement.is_empty() and replacement.mine != old_mine)
	assert(worker.outpost_mine == replacement.mine)
	var tap: Dictionary = industry._site(west, "GeothermalTap")
	var prior: Vector2 = tap.pos
	ops.battle.rivals[west].credits = 1000
	industry.damage(tap, tap.maximum)
	industry.tick(6.1)
	assert(industry._site(west, "GeothermalTap").pos.distance_to(prior) >= 6.0)
	assert(industry.valid(industry.snapshot()))
	ops.reset(saved)
	var first: Vector2 = Vector2(-32, -38)
	var second: Vector2 = Vector2(-38, -38)
	assert(industry.can_take(first))
	industry.take_outpost(east, first, 730.0)
	assert(industry.can_take(second))
	industry.take_outpost(east, second, 905.0)
	var a: Dictionary = industry.outpost_at(first)
	var b: Dictionary = industry.outpost_at(second)
	assert(a.captured and b.captured and a.mine == b.mine and a.hp == 730.0 and b.hp == 905.0)
	assert(not industry.outpost(east).captured)
	var crew_a: UnitBase = industry._worker(east, true, a)
	var crew_b: UnitBase = industry._worker(east, true, b)
	assert(crew_a != crew_b and crew_b != industry._worker(east, true))
	rival = ops.battle.rivals[east]
	rival.credits = 3000
	industry.tick(0.05)
	industry.tick(8.1)
	industry.tick(8.1)
	assert(industry.guarding_site(a) and industry.guarding_site(b))
	assert(industry.guard_site(a).pos != industry.guard_site(b).pos and not industry.release_outpost(a))
	assert(industry._worker(east, true) != crew_a)
	ops.hazard.warning = 0.0
	ops.hazard.heat = 0.0
	treasury = rival.credits
	for step: int in range(750):
		industry._operate(east, true, 0.05, a)
		industry._operate(east, true, 0.05, b)
		crew_a.advance(0.05)
		crew_b.advance(0.05)
		if rival.credits >= treasury + 288:
			break
	assert(rival.credits >= treasury + 288)
	var shared: int = a.mine
	crew_a.cargo = 7.0
	crew_b.cargo = 11.0
	crew_a.mine = shared
	crew_b.mine = shared
	industry._worker(east, true).mine = -1
	industry._worker(east).mine = -1
	var multi: Dictionary = JSON.parse_string(JSON.stringify(ops.snapshot()))
	assert(ops.valid(multi))
	invalid = multi.industry.duplicate(true)
	for row: Dictionary in invalid.sites:
		if row.get("captured", false) and row.code == "SilicaRefinery":
			row.crew = 0
	assert(not industry.valid(invalid))
	invalid = multi.industry.duplicate(true)
	for row: Dictionary in invalid.sites:
		if row.get("captured", false) and row.code == "PulseTurret":
			row.code = "GeothermalTap"
			break
	assert(not industry.valid(invalid))
	invalid = multi.industry.duplicate(true)
	for row: Dictionary in invalid.sites:
		if row.get("captured", false) and row.code == "SilicaRefinery":
			row.z = 0.0
			row.x = 0.0
			break
	assert(not industry.valid(invalid))
	ops.reset(multi)
	a = industry.outpost_at(first)
	b = industry.outpost_at(second)
	crew_a = industry._assigned(a)
	crew_b = industry._assigned(b)
	assert(crew_a.cargo == 7.0 and crew_b.cargo == 11.0)
	rival = ops.battle.rivals[east]
	rival.credits = 700
	ore = ops.patches[shared]
	industry.offline(1)
	assert(ops.patches[shared] == ore - 78 and rival.credits == 988)
	industry.damage(industry.guard_site(a), 9999.0)
	assert(industry.release_outpost(a) and industry.outpost_at(first).is_empty())
	assert(industry.guarding_site(b) and industry._assigned(b) == crew_b and crew_a.state == "RETURN")
	industry.take_outpost(west, first, 730.0)
	assert(industry.outpost_at(first).ip == west and industry.outpost_at(second).ip == east)
	ops.patches[shared] = 0.0
	industry.tick(0.05)
	assert(industry.outpost_at(second).mine != shared and crew_b.outpost_mine == b.mine)
	assert(industry.guarding_site(b) and industry.valid(industry.snapshot()))
	assert(_cross_epoch())
	print("Seeded placement, mining, multiple captures, guards, relocation, migration and cross-epoch saves passed")
	get_tree().quit(0)
