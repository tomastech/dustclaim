class_name IndustryTest
extends Node

@onready var game: RelayField = $TacticalWorld


func _run(seconds: int) -> void:
	for frame: int in range(seconds * 20):
		game._process(0.05)


func _ready() -> void:
	get_tree().quit(1)
	AudioSynth.muted = true
	game.parser.submit("new 1 173 classic confirm")
	game.parser.submit("ai off")
	var ops: FieldOperations = game.ops
	var industry: RivalIndustry = ops.industry
	var east: String = NetworkSim.EAST
	var west: String = NetworkSim.WEST
	assert(industry.valid({}) and industry.valid(industry.snapshot()))
	assert(industry.sites.size() == 2)
	for site: Dictionary in industry.sites:
		assert(site.model.scale.is_equal_approx(Vector3.ONE) and site.model.construction_stage == 1)
		assert(site.model.contact_height() > 0.0 and site.model.contact_height() < 2.4)
	var invalid: Dictionary = industry.snapshot()
	invalid.sites.append(invalid.sites[0])
	assert(not industry.valid(invalid))
	invalid = industry.snapshot()
	invalid.accounts[east].owed = -5
	assert(not industry.valid(invalid))
	invalid = industry.snapshot()
	invalid.sites[0].remaining = INF
	assert(not industry.valid(invalid))
	_run(12)
	for ip: String in CombatUnitAI.BASES:
		assert(not industry.has(ip, "SilicaRefinery") and industry._worker(ip) == null)
		assert(industry._site(ip, "SilicaRefinery").model.construction_stage == 3)
		assert(ops.battle.rivals[ip].credits == 1800)
	_run(9)
	for ip: String in CombatUnitAI.BASES:
		var worker: UnitBase = industry._worker(ip)
		assert(industry.has(ip, "SilicaRefinery") and not industry.has(ip, "GeothermalTap"))
		assert(industry._site(ip, "SilicaRefinery").model.construction_stage == 4)
		assert(industry._site(ip, "GeothermalTap").model.construction_stage == 2)
		assert(ops.battle.rivals[ip].credits == 1500)
		assert(worker and worker.rig.model_name == "CrawlerHarvester" and worker.rig.team == (4 if ip == NetworkSim.WEST else 3))
		assert(worker.state == "HARVESTING" and worker.cargo > 0.0 and worker.mine >= 0)
		assert(worker.mine >= KharosTerrain.LEGACY_VEIN_COUNT and ops.vein(worker.mine).distance_to(CombatUnitAI.BASES[ip]) < 30.0)
		assert(is_equal_approx(ops.patches[worker.mine] + worker.cargo, FieldOperations.DEPOSIT))
		var seam: Vector2 = ops.vein(worker.mine)
		var heading: float = atan2(worker.pos.x - seam.x, worker.pos.y - seam.y)
		worker.heading = heading + PI
		for step: int in 16:
			worker.advance(0.05)
		assert(absf(angle_difference(worker.heading, heading)) < 0.001)
		var before: float = worker.cargo
		industry._operate(ip, false, 0.05)
		assert(is_equal_approx(worker.cargo - before, 0.05 * float(worker.config.silica_per_second) * ops.expedition.extraction(worker)))
		assert(is_equal_approx(ops.patches[worker.mine] + worker.cargo, FieldOperations.DEPOSIT))
	var plant: Dictionary = industry._site(east, "SilicaRefinery")
	plant.seen = true
	var in_sight: bool = plant.model.visible
	industry.damage(plant, 70.0)
	assert(plant.model.visible == in_sight and plant.model._wear != null)
	assert(industry._site(NetworkSim.WEST, "SilicaRefinery").model._wear == null)
	industry.damage(plant.duplicate(), 10000.0)
	assert(plant.hp == plant.maximum - 70.0 and industry.sites.size() == 4)
	var saved: Dictionary = JSON.parse_string(JSON.stringify(ops.snapshot()))
	var hauled: float = industry._worker(east).cargo
	assert(ops.valid(saved))
	ops.reset(saved)
	assert(is_equal_approx(industry._worker(east).cargo, hauled))
	assert(industry._site(east, "GeothermalTap").model.construction_stage == 2)
	plant = industry._site(east, "SilicaRefinery")
	assert(plant.seen and plant.hp == plant.maximum - 70.0 and plant.model._wear != null)
	_run(15)
	for ip: String in CombatUnitAI.BASES:
		assert(industry.has(ip, "GeothermalTap") and not industry.has(ip, "BotFoundry"))
		assert(ops.battle.rivals[ip].credits == 1800 - 300 - 800 + 48 * 3)
	_run(21)
	assert(industry.sites.size() == 8)
	for site: Dictionary in industry.sites:
		assert(industry.has(site.ip, site.code))
		assert(site.model.construction_stage == 4 and is_equal_approx(site.model.contact_height(), 2.4))
		assert(site.model.team == (4 if site.ip == NetworkSim.WEST else 3) and site.model.scale.is_equal_approx(Vector3.ONE))
		assert(game.terrain.is_basalt(site.pos))
		assert(site.pos.distance_to(CombatUnitAI.BASES[site.ip]) > 12.5)
		assert(game.navigation.is_point_solid(Vector2i(site.pos)))
		for other: Dictionary in industry.sites:
			if not is_same(site, other):
				assert(site.pos.distance_to(other.pos) > 8.0)
	for ip: String in CombatUnitAI.BASES:
		var point: Vector2 = industry.depot(ip)
		assert(not game.navigation.is_point_solid(Vector2i(point)))
		assert(point.distance_to(industry._site(ip, "BotFoundry").pos) < 7.0)

	var worker: UnitBase = industry._worker(east)
	for step: int in range(360):
		if ops.hazard.exposed(worker):
			break
		industry._operate(east, false, 0.05)
		worker.advance(0.05)
	assert(ops.hazard.exposed(worker))
	ops.hazard.center = worker.pos
	ops.hazard.warning = SeismicLeviathan.WARNING
	industry.tick(0.05)
	assert(worker.state == "EVACUATE")
	_run(10)
	assert(industry._worker(east) == worker and not ops.hazard.danger(worker))
	ops.destroy(worker, "")
	var owner: Dictionary = ops.battle.rivals[east]
	owner.credits = 100
	industry.tick(0.05)
	assert(owner.credits == 0 and industry.snapshot().accounts[east].owed == 350)
	industry.tick(14.5)
	assert(industry._worker(east) == null)
	industry.tick(0.6)
	worker = industry._worker(east)
	assert(worker and worker.mine >= 0)
	var reserve: float = ops.patches[worker.mine]
	industry.offline(12)
	assert(ops.patches[worker.mine] == reserve - 48 * 8)
	assert(owner.credits == 48 * 8 * 3 - 350 and industry.snapshot().accounts[east].owed == 0)
	ops.patches[worker.mine] = 4.0
	var cash: int = owner.credits
	industry.offline(3)
	assert(ops.patches[worker.mine] == 0.0 and owner.credits == cash + 12)

	owner.credits = 0
	industry.damage(plant, plant.maximum)
	industry.damage(plant, 10.0)
	assert(not industry.has(east, "SilicaRefinery") and industry.has(west, "SilicaRefinery"))
	industry.tick(6.1)
	assert(industry.snapshot().accounts[east].owed == 600 and owner.credits == 0)
	industry.tick(20.1)
	assert(industry.has(east, "SilicaRefinery") and industry._worker(east) == worker)
	var tap: Dictionary = industry._site(west, "GeothermalTap")
	industry.damage(tap, tap.maximum)
	ops.battle.rivals[west].credits = 299
	industry._expand(west, 24.1)
	assert(industry._site(west, "GeothermalTap").is_empty() and ops.battle.rivals[west].credits == 299)
	ops.battle.rivals[west].credits = 300
	industry._expand(west, 0.05)
	assert(ops.battle.rivals[west].credits == 0)
	industry._expand(west, 10.1)
	assert(industry.has(west, "GeothermalTap") and industry.valid(industry.snapshot()))
	print("Rival construction, mining, evacuation, recovery and offline deliveries passed")
	get_tree().quit(0)
