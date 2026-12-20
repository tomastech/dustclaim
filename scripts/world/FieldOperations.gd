class_name FieldOperations
extends Node3D

signal cargo_delivered(receipt: Dictionary)

const UNIT: PackedScene = preload("res://scenes/world/UnitBase.tscn")
const DEPOSIT: float = 900.0
const MIN_ORE: float = 0.01
# Ground loss intensity drives both the excavation and the breakup, independent of upgrades.
const WRECK_MASS: Dictionary = {
	"KestrelScout": 0.03, "SpectreSaboteur": 0.20, "VanguardRover": 0.40,
	"CrawlerHarvester": 0.71, "BastionTank": 1.0,
}
const LIMIT: int = 24
const QUEUE_LIMIT: int = 5
const LABELS: Dictionary = {
	"Outpost": "Forward outpost",
	"ConcreteSlab":"Single slab", "Foundation":"3×3 slab pad", "GeothermalTap":"Geothermal tap",
	"SilicaRefinery":"Silica refinery", "RadarArray":"Radar array", "BotFoundry":"Bot foundry",
	"PulseTurret":"Pulse turret", "CommandCore":"Command core", "CrawlerHarvester":"Crawler harvester",
	"KestrelScout":"Kestrel scout", "BastionTank":"Bastion tank",
	"VanguardRover":"Vanguard rover", "SkyCraneDrone":"SkyCrane drone", "SpectreSaboteur":"Spectre saboteur"
}

var game: RelayField
var grid: GridBuilder
var units: Array[UnitBase] = []
var squad: SquadOrders = SquadOrders.new()
var _last_pick: int = 0
var unit: UnitBase:
	get:
		return squad.members[0] if not squad.members.is_empty() else null
var structure: BuildingBase
var patches: Array[float] = []
var _dry_reports: Dictionary = {}
var docks: Dictionary = {}
var receipts: Array[Dictionary] = []
var dock_step: int = 0
var history: FieldHistory = FieldHistory.new()
var hazard: SeismicLeviathan
var battle: CombatUnitAI
var allies: AlliedOps
var diplomacy: Diplomacy
var convoys: ConvoyFleet
var industry: RivalIndustry = RivalIndustry.new()
var renderer: UnitRenderer = UnitRenderer.new()
var forward: ForwardBases = ForwardBases.new()
var advisor: FieldAdvisor = FieldAdvisor.new()
var signals: SignalDesk
var defense: SignalDefense
var expedition: Expedition = Expedition.new()
var events: PlanetEvents = PlanetEvents.new()
var opening: OpeningPlan = OpeningPlan.new()
var vision: FieldVision = FieldVision.new()
var build: String = ""
var orders: Array[Dictionary] = []
var respawn: float = 0.0
var refining: float = 0.0
var recovering: float = 0.0
var alerts: Array[String] = []
var rebuilding: bool = false
var speed: float = 1.0
var menu: String = ""
var ghost: RelayModels
var cursor: Vector2i
var pinned := false
var paused: bool = false
var shortage: bool = false


static func kharos() -> bool:
	return GameState.campaign and GameState.planets.biome == 0 and not GameState.planets.frontier


func configure(field: RelayField) -> void:
	game = field
	signals = SignalDesk.new(self)
	defense = SignalDefense.new(self)
	add_child(renderer)
	grid = GridBuilder.new()
	add_child(grid)
	grid.configure(game.terrain)
	grid.notify.connect(alert)
	grid.completed.connect(_completed)
	grid.destroyed.connect(demolish)
	grid.layout_changed.connect(_refresh)
	hazard = SeismicLeviathan.new()
	hazard.ops = self
	add_child(hazard)
	battle = CombatUnitAI.new()
	add_child(battle)
	battle.configure(self)
	battle.core_breach.connect(game.hud.report_core)
	add_child(industry)
	industry.configure(self)
	expedition.ops = self
	add_child(expedition)
	events.ops = self
	add_child(events)
	add_child(vision)
	vision.configure(self)
	forward.configure(self)
	advisor.configure(self)
	opening.configure(self)
	GameState.field = self


func _exit_tree() -> void:
	if GameState.field == self:
		AudioSynth.field_reset(false)
		GameState.field = null


func _refresh() -> void:
	if not rebuilding:
		game._rebuild_grid()


func alert(text: String) -> void:
	alerts.append(text)
	if alerts.size() > 8:
		alerts.pop_front()
	game._message(text)
	game.terminal._output("[FIELD] " + text, "dim")


func recovery_hint(report: FieldHUD.DamageReport) -> String:
	# Only friendly telemetry goes into a Locate report. No attacker or route lookup.
	if report.health == 0:
		if report.commander:
			return "Reserve in %d s" % ceili(respawn) if respawn > 0.0 else "Reserve deployed"
		if report.code == "SilicaRefinery":
			if closest_plant(report.point):
				return "Unload at next refinery"
			var site := grid.at(grid.cell_at(report.point))
			if site and site.code == report.code:
				return "Rebuild · %d s left" % ceili(site.remaining)
			return _replacement(report.code)
		if report.code == "CrawlerHarvester":
			if report.cargo > 0 and GameState.planets.remaining <= 0.0:
				return "Escort the final loads"
			if GameState.structures.get("BotFoundry", 0) == 0:
				return _replacement("SilicaRefinery", true)
		if report.code in GameState.units_buildings.units:
			for foundry: BuildingBase in grid.buildings:
				if foundry.code == "BotFoundry" and foundry.remaining <= 0.0:
					var reason := training_reason(report.code, foundry)
					return reason if reason else "Train · %d CR" % GameState.units_buildings.units[report.code].cost_credits
			return "Build a foundry to train"
		if report.code in GameState.units_buildings.buildings:
			return _replacement(report.code)
		return "Send defenders"
	if not is_instance_valid(report.victim):
		return ""
	if report.victim is BuildingBase:
		var site: BuildingBase = report.victim
		if site.remaining <= 0.0 and site.code in ["PulseTurret", "RadarArray"] and GameState.power_mw < 0:
			return "No power · Build tap"
		var cost := grid.repair_cost(site)
		if cost > 0:
			return "Fix · %d CR" % cost if cost <= GameState.credits else "Fix · need %d more CR" % (cost - GameState.credits)
		return ""
	var bot: UnitBase = report.victim
	if report.health == 100:
		return ""
	if bot.carrier:
		return "Airlift in progress"
	if bot.code == "CrawlerHarvester" and report.cargo > 0:
		if not closest_plant(bot.pos):
			return _replacement("SilicaRefinery")
		if bot.state in ["RETURN_TO_REFINERY", "UNLOADING"]:
			return "Escort · %d ore" % report.cargo
		return "Unload · %d ore" % report.cargo
	if not bot.air and bot.hp < bot.maximum * 0.5:
		for drone: UnitBase in units:
			if drone.air and drone.faction.is_empty() and SquadOrders.available(drone):
				return "SkyCrane · Rescue"
	return "Move away or Hold"


func _replacement(code: String, worker := false) -> String:
	var cost := grid.cost(code)
	var seconds: int = GameState.units_buildings.buildings[code].build_seconds
	var run := GameState.planets
	if code == "SilicaRefinery" and run.remaining <= 0 and not run.result and run.grace < seconds:
		return "%d s build · %.1f s left" % [seconds, floorf(run.grace * 10.0) / 10.0]
	if cost > GameState.credits:
		return "Build · need %d more CR" % (cost - GameState.credits)
	if worker:
		return "Refinery + crawler · %d CR" % cost
	return "Rebuild · %d CR · %d s" % [cost, seconds]


func reset(saved: Dictionary, progress: MatchSetup.Landing = null) -> void:
	if progress:
		await progress.checkpoint(0.68)
	rebuilding = true
	AudioSynth.field_reset(kharos())
	if convoys:
		convoys.clear()
	convoys = ConvoyFleet.new(self)
	allies = AlliedOps.new(self)
	diplomacy = Diplomacy.new(self)
	diplomacy.reset(saved.get("diplomacy", {}))
	forward.reset()
	cancel()
	speed = 1.0
	paused = false
	shortage = false
	structure = null
	orders.clear()
	alerts.clear()
	_dry_reports.clear()
	docks.clear()
	receipts.clear()
	dock_step = 0
	patches.clear()
	for p: Vector3 in KharosTerrain.VEINS:
		patches.append(DEPOSIT)
	for bot: UnitBase in units:
		if bot != game.rover:
			bot.queue_free()
	game.rover.configure(game, "VanguardRover", GameState.rover)
	units = [game.rover]
	squad = SquadOrders.new()
	_last_pick = 0
	squad.formation = int(saved.get("formation", 0))
	respawn = 0
	recovering = 0
	refining = 0
	hazard.heat = 0
	hazard.center = CombatUnitAI.HOME
	hazard.warning = 0
	hazard.breach = 0
	hazard.ring.hide()
	hazard.beast.hide()
	var rows: Array = []
	if saved.is_empty():
		grid.reset()
		spawn("VanguardRover", CombatUnitAI.HOME + Vector2(14, 4))
		spawn("SpectreSaboteur", CombatUnitAI.HOME + Vector2(10, -1))
	else:
		grid.restore(saved.grid)
		for i: int in saved.patches.size():
			patches[i] = saved.patches[i]
		hazard.heat = float(saved.heat)
		hazard.warning = float(saved.warning)
		hazard.center = Vector2(saved.x, saved.z)
		hazard.position = game.ground(hazard.center) + Vector3.UP * 0.65
		hazard.ring.visible = hazard.warning > 0
		rows = saved.units.filter(func(row: Dictionary) -> bool: return row.faction != "peer")
		for i: int in range(rows.size()):
			var row: Dictionary = rows[i]
			var bot: UnitBase = game.rover if i == 0 else spawn(row.code, Vector2(row.x, row.z), row.faction)
			bot.hp = float(row.hp)
			bot.cargo = float(row.cargo)
			bot.flipped = float(row.flipped)
			bot.cooldown = float(row.cooldown)
			bot.mine = int(row.mine)
			bot.outpost_mine = int(row.get("outpost_mine", -1))
			bot.patrol = int(row.get("patrol", -1))
			if row.has("tactic"):
				bot.tactic = row.tactic
				bot.objective = Vector2(row.objective[0], row.objective[1])
			bot.target = row.target
			bot.holding = row.holding
			if bot.hp <= 0.0:
				bot.hide()
				respawn = maxf(0.1, float(saved.respawn))
		orders.assign(saved.orders.duplicate(true))
	battle.reset(saved.get("battle", {}))
	signals.reset(saved.get("signals", {}))
	defense.reset(saved.get("defense", {}))
	expedition.reset(saved.get("expedition", {}))
	events.active = GameState.campaign
	events.reset(saved.get("events", {}))
	history.reset(self, saved.get("history", {}))
	await industry.reset(saved.get("industry", {}), progress)
	industry.offline(battle.offline)
	forward.restore(saved.get("territory", []))
	rebuilding = false
	if progress:
		await progress.checkpoint(0.85, true)
	await game._rebuild_grid(progress)
	if saved.is_empty():
		expedition.place_drop()
		expedition.chart_stars()
	convoys.restore(saved.get("convoys", {}))
	vision.reset(saved.get("vision", ""))
	history.tick(self, 0.0)
	for ship: FreightConvoy in convoys.ships:
		ship.visible = vision.sees(ship.pos)
	_contacts()
	advisor.reset(saved.get("advisor", {}), saved.is_empty())
	opening.reset(saved.get("opening", {}), saved.is_empty())
	squad.change([game.rover])
	if not saved.is_empty():
		var slot: int = 0
		for i: int in units.size():
			var bot: UnitBase = units[i]
			if bot.hp <= 0 or bot.holding:
				continue
			if rows[i].has("dock"):
				var intake: BuildingBase = grid.at(grid._cell(rows[i].dock))
				if not HarvesterAI.dispatch(self, bot, intake):
					continue
			if rows[i].has("haul"):
				if bot.faction.is_empty() or battle.offline == 0:
					HarvesterAI.resume_haul(self, bot, rows[i].haul)
				continue
			if rows[i].has("unload"):
				bot.state = "UNLOADING"
				bot.timer = float(rows[i].unload)
				if docks.has(bot):
					HarvesterAI.couple(bot, docks[bot])
			elif rows[i].has("freight"):
				convoys.resume(bot, rows[i].freight)
			elif rows[i].get("survey_link", false):
				_send_link()
			elif rows[i].has("claim"):
				forward.resume(bot, rows[i].claim)
			elif rows[i].has("support"):
				allies.restore(bot, rows[i].support)
			elif rows[i].has("circuit"):
				var route: PackedVector2Array = []
				for point: Array in rows[i].circuit:
					route.append(Vector2(point[0], point[1]))
				bot.patrol_leg(route, int(rows[i].waypoint))
			elif rows[i].has("assembly"):
				var p: Array = rows[i].assembly
				bot.travel(Vector2(p[0], p[1]), "ASSEMBLE")
			elif rows[i].has("scout"):
				var plan: Array = rows[i].scout
				bot.scout_origin = Vector2(plan[0], plan[1])
				bot.scout_goal = Vector2(plan[2], plan[3])
				bot.travel(Vector2(plan[4], plan[5]), "SCOUT")
				if rows[i].get("auto_scout", false):
					advisor.track_scout(bot)
			elif not bot.target.is_empty():
				bot.travel(battle.raid_point(bot.target, slot), "RAID")
				bot.auto_raid = rows[i].get("auto_raid", false)
				bot.timer = float(rows[i].get("raid_hits", 0))
				slot += 1
			elif rows[i].get("returning", false):
				var slot_data: Array = rows[i].get("rally", [CombatUnitAI.RALLY.x, CombatUnitAI.RALLY.y])
				bot.travel(Vector2(slot_data[0], slot_data[1]), "RETURN")
			elif bot.patrol >= 0 and bot.hostile():
				if rows[i].has("explore"):
					var marker: Array = rows[i].explore
					if bot.travel(Vector2(marker[0], marker[1]), "EXPLORE"):
						continue
				battle.patrol(bot)
			elif bot.faction in CombatUnitAI.BASES and bot.code == "VanguardRover" and bot.hostile():
				battle.resume_attack(bot)
				if rows[i].get("joint", false) and bot.tactic == CombatUnitAI.RIVAL_RAID:
					allies.coordinate(bot)
				bot.timer = float(rows[i].get("raid_hits", 0))
		for ip: String in advisor.standing.avoided:
			advisor.pilot.avoid(ip)
	game.presets.reset_selection(saved.get("switching", {}))


func _completed(b: BuildingBase) -> void:
	if rebuilding:
		return
	if kharos() and b.code == "GeothermalTap":
		# A restored grid announces its own transition in _industry.
		if not shortage or GameState.power_mw < 0:
			AudioSynth.play_at("power", b.world_pos)
	else:
		AudioSynth.play("ready")
	if b.code == "SilicaRefinery":
		var point: Vector2 = game._nearest(b.world_pos + Vector2(0, -6))
		var muster: Vector2 = game._nearest(CombatUnitAI.RALLY)
		for heading: Vector2 in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
			var dock: Vector2 = game._nearest(b.world_pos + heading * 6.0)
			if dock.distance_to(b.world_pos) > 8.5 or units.any(func(bot: UnitBase) -> bool: return not bot.air and bot.visible and bot.pos.distance_to(dock) < 3.8):
				continue
			if dock == muster or not game.find_route(dock, muster, false).is_empty():
				point = dock
				break
		spawn("CrawlerHarvester", point)
		alert("Refinery online. Crawler deployed.")


func spawn(code: String, point: Vector2, side: String = "") -> UnitBase:
	var bot: UnitBase = UNIT.instantiate()
	add_child(bot)
	bot.configure(game, code, point, side)
	if not side.is_empty():
		bot.rig.visible = vision.sees(point)
	units.append(bot)
	return bot


func demolish(point: Vector2, model: RelayModels) -> void:
	record_hit(point, model.contact_height(), 1.0, true, model)


func record_hit(point: Vector2, height: float, intensity: float, destroyed: bool, structure_model: RelayModels = null, victim: Node3D = null) -> void:
	if rebuilding or not vision.sees(point):
		return
	if height < 5 and (destroyed or intensity >= 0.35):
		history.impact(point, clampf(intensity, 0.0, 1.0), destroyed)
	battle.react(point, height, intensity, destroyed, -1.0, structure_model, victim)


func release_passenger(drone: UnitBase) -> UnitBase:
	var rider: UnitBase = drone.passenger
	drone.passenger = null
	rider.carrier = null
	# Construction can close the landing or isolate it from the pickup during flight.
	var start: Vector2i = Vector2i(game._nearest(drone.lift_origin))
	var landing: Vector2i = Vector2i(game._nearest(drone.pos))
	var path: Array[Vector2i] = game.navigation.get_id_path(start, landing, true)
	rider.pos = Vector2(path[-1] if path else start)
	rider.pickup_origin = Vector2.INF
	if rider.state == "AIRLIFT":
		rider.stop()
	rider.align()
	if rider == game.rover:
		GameState.rover = rider.pos
	return rider


func destroy(bot: UnitBase, cause: String) -> void:
	if bot.hp <= 0 and not bot.visible:
		return
	if not cause.is_empty():
		record_hit(bot.pos, bot.contact_height(), WRECK_MASS.get(bot.code, 0.7), true, null, bot)
	convoys.forget(bot)
	HarvesterAI._release(self, bot)
	if bot.carrier != null:
		bot.carrier.passenger = null
	if bot.passenger != null:
		release_passenger(bot)
	bot.carrier = null
	bot.hp = 0
	bot.hide()
	bot.stop()
	if bot.faction.is_empty():
		alert(cause + " / " + LABELS[bot.code])
	squad.members.erase(bot)
	if squad.members.is_empty():
		game.follow = false
	if bot == game.rover:
		game.stop()
		respawn = 18.0
		GameState.rover = game._nearest(GameState.START)
	else:
		units.erase(bot)
		bot.queue_free()


func select_unit(bot: UnitBase) -> void:
	select_group([bot])


func select_group(group: Array[UnitBase], additive: bool = false, toggle: bool = false) -> void:
	cancel()
	structure = null
	squad.change(group, additive, toggle)
	game.follow = false
	if not squad.members.is_empty():
		AudioSynth.play("select")


func select_building(b: BuildingBase) -> void:
	cancel()
	structure = b
	squad.change([])
	game.follow = false
	AudioSynth.play("select")


func cancel() -> void:
	advisor.plans.leave()
	squad.draft.clear()
	squad.armed = ""
	menu = ""
	build = ""
	pinned = false
	if is_instance_valid(ghost):
		ghost.queue_free()
		ghost = null


func blueprint(code: String) -> void:
	cancel()
	structure = null
	game.tape = ""
	build = code
	game.follow = false
	ghost = RelayModels.new()
	ghost.model_name = {"Foundation":"ConcreteSlab", "Outpost":"SilicaRefinery"}.get(code, code)
	ghost.team = CommandParser.FACTIONS.find(GameState.syndicate)
	if code == "Foundation":
		ghost.scale = Vector3(3, 1, 3)
	add_child(ghost)
	for child: Node in ghost.find_children("*", "MeshInstance3D", true, false):
		var part: MeshInstance3D = child
		part.transparency = 0.33
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if kharos() and game.hud.touch:
		ghost.hide()
	else:
		update_preview(game.get_viewport().get_mouse_position())


func update_preview(pixel: Vector2) -> void:
	if build.is_empty() or pinned:
		return
	cursor = grid.cell_at(game.project(pixel))
	ghost.visible = not game.hud.covers(pixel) and not game.minimap.has_point(pixel)
	ghost.position = game.ground(grid.center(cursor)) + Vector3.UP * 0.18


func reason(cell: Vector2i) -> String:
	if build == "Outpost":
		return forward.reason(cell)
	var p: Vector2 = grid.center(cell)
	if not vision.sees(p):
		return "Scout the site first."
	if events.reserved(p):
		return "Keep the expedition site clear."
	if expedition.reserved(p):
		return "Recover the cache before building here."
	var error: String = grid.reason(build, cell)
	if not error.is_empty():
		return error
	for site: Dictionary in industry.sites:
		if p.distance_to(site.pos) < grid.footprint(build) + 4.0:
			return "Scout the surrounding area." if kharos() and not vision.sees(site.pos) else "Occupied by a rival."
	for bot: UnitBase in units:
		if not bot.air and bot.visible and bot.pos.distance_to(p) < grid.footprint(build) + 1.4:
			return "Move the unit off the site."
	return ""


func pin_site(cell: Vector2i) -> void:
	pinned = true
	cursor = cell
	ghost.position = game.ground(grid.center(cell)) + Vector3.UP * 0.18
	ghost.show()


func _lane_seen(enter: Vector2, dock: Vector2) -> bool:
	for source: Vector3 in vision._sources:
		var sensor := Vector2(source.x, source.y)
		if maxf(sensor.distance_to(enter), sensor.distance_to(dock)) + 5.0 <= source.z:
			return true
	return false


func approach(point: Vector2) -> Vector2:
	var unseen := false
	for heading: Vector2 in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
		var enter := point + heading * 8
		var dock := point + heading * 5
		if not _lane_seen(enter, dock):
			unseen = true
			continue
		if not game.navigation.region.has_point(Vector2i(enter)) or game.navigation.is_point_solid(Vector2i(enter)) \
				or game.navigation.is_point_solid(Vector2i(dock)) or not game._clear(enter, dock):
			continue
		var free := true
		for unit: UnitBase in units:
			if unit.air or unit.carrier or unit.hp <= 0 or not spotted(unit):
				continue
			if unit.pos.distance_squared_to(Geometry2D.get_closest_point_to_segment(unit.pos, enter, dock)) < 3.8 * 3.8:
				free = false
				break
		if free:
			return heading
	return Vector2.INF if unseen else Vector2.ZERO


func place(cell: Vector2i, inspect := false) -> void:
	if not is_instance_valid(ghost) or build.is_empty():
		return
	if inspect and kharos():
		pin_site(cell)
		return
	var error: String = reason(cell)
	if not error.is_empty():
		if kharos() and game.hud.touch and is_instance_valid(ghost):
			pin_site(cell)
		game._message(error)
		return
	var placed: bool = forward.place(cell) if build == "Outpost" else grid.place(build, cell)
	if placed:
		AudioSynth.play("place")
		cancel()
		var b: BuildingBase = grid.at(cell)
		if is_instance_valid(b):
			if kharos() and b.code in opening.queue:
				opening._refresh()
			select_building(b)
		else:
			menu = "build"


func closest_plant(point: Vector2) -> BuildingBase:
	var result: BuildingBase
	for building: BuildingBase in grid.buildings:
		if building.code == "SilicaRefinery" and building.remaining <= 0.0 and (result == null or point.distance_to(building.world_pos) < point.distance_to(result.world_pos)):
			result = building
	return result


func vein(i: int) -> Vector2:
	var v: Vector3 = KharosTerrain.VEINS[i]
	return Vector2(v.x, v.z)


func known_ore(i: int) -> bool:
	if i < 0 or i >= patches.size() or (GameState.campaign and GameState.planets.remaining <= 0.0):
		return false
	var point: Vector2 = vein(i)
	if vision.sees(point):
		return patches[i] >= MIN_ORE
	# Only sensors can supersede the last surveyed cut. Rival extraction stays private.
	return vision.explored(point) and history.mines.get(point, 0.0) < 1.0


func report_dry(i: int, response: String) -> void:
	if i in _dry_reports or (GameState.campaign and GameState.planets.remaining <= 0.0):
		return
	_dry_reports[i] = true
	alert("Deposit dry / vein %02d. %s" % [i + 1, response])


func extract_ore(mine: int, requested: float) -> float:
	var amount: float = minf(patches[mine], maxf(requested, 0.0))
	var run: PlanetRun = GameState.planets
	if GameState.campaign:
		amount = minf(amount, run.remaining)
	history.removed[mine] = minf(DEPOSIT, history.removed[mine] + amount)
	if GameState.campaign:
		run.remaining -= amount
		if run.remaining <= 0.001:
			run.remaining = 0.0
			patches.fill(0.0)
			if amount > 0:
				alert("Last seam dry. Return all cargo within 60s.")
			return amount
	patches[mine] -= amount
	if not rebuilding and patches[mine] < MIN_ORE:
		history.observe_dry(self, mine)
	return amount


func seek(bot: UnitBase, specific: int = -1) -> bool:
	if kharos() and specific < 0 and bot.faction.is_empty():
		var plant: BuildingBase = closest_plant(bot.pos)
		if not plant:
			return false
		var plan: Dictionary = advisor._harvest_plan(bot.pos, plant.world_pos)
		if plan.is_empty():
			return false
		bot.path = plan.path
		bot.mine = plan.mine
		bot.holding = false
		bot.state = "SEEK_SILICA"
		return true
	var best: float = INF
	var choice: int = -1
	var route: PackedVector2Array = []
	for i: int in range(patches.size()):
		if specific >= 0 and specific != i:
			continue
		if not (known_ore(i) if bot.faction.is_empty() else patches[i] >= MIN_ORE):
			continue
		var point: Vector2 = vein(i)
		var distance: float = bot.pos.distance_to(point)
		if distance >= best:
			continue
		var approach: Vector2 = point + point.direction_to(bot.pos) * (KharosTerrain.VEINS[i].y + 2.2)
		var path: PackedVector2Array = game.find_route(bot.pos, approach, true)
		if (path.is_empty() and bot.pos.distance_to(point) > 5.0) or (not path.is_empty() and path[-1].distance_to(point) > 6.5):
			continue
		best = distance
		choice = i
		route = path
	if choice < 0:
		return false
	bot.path = route
	bot.mine = choice
	bot.holding = false
	bot.state = "SEEK_SILICA"
	return true


func dock_path(start: Vector2, home: Vector2) -> PackedVector2Array:
	if start.distance_to(home) <= 8.5:
		return []
	for side: Vector2 in [home.direction_to(start), Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
		var path: PackedVector2Array = game.find_route(start, home + side * 5.8, false)
		if not path.is_empty() and path[-1].distance_to(home) <= 8.5:
			return path
	return []


func return_to_base(bot: UnitBase) -> bool:
	if kharos() and bot.faction.is_empty():
		return HarvesterAI.dispatch(self, bot)
	var b: BuildingBase = closest_plant(bot.pos)
	if not is_instance_valid(b):
		return false
	var path: PackedVector2Array = dock_path(bot.pos, b.world_pos)
	if path.is_empty() and bot.pos.distance_to(b.world_pos) > 8.5:
		return false
	bot.holding = false
	bot.path = path
	bot.state = "RETURN_TO_REFINERY"
	return true


func owned_count() -> int:
	var count: int = 0
	for bot: UnitBase in units:
		if bot.faction.is_empty():
			count += 1
	return count


func turret_ready(site: BuildingBase) -> bool:
	return site.powered and GameState.power_mw >= 0 and not defense.offline("turrets")


func training_reason(code: String, plant: BuildingBase = null) -> String:
	if plant == null:
		plant = structure
	if not is_instance_valid(plant) or plant.code != "BotFoundry" or grid.at(plant.cell) != plant:
		return "Select a foundry"
	if plant.remaining > 0:
		return "Foundry under construction"
	if kharos() and defense.offline("foundry"):
		return "Foundry offline"
	if not UnitBase.unlocked(code):
		var rank: int = GameState.units_buildings.units.get(code, {}).get("campaign_level", 0)
		return "Requires level %d" % rank if rank > 0 else "Blueprint unavailable"
	if orders.size() >= QUEUE_LIMIT:
		return "Queue full"
	if owned_count() + orders.size() >= LIMIT:
		return "Unit cap reached"
	var shortfall: int = int(GameState.units_buildings.units[code].cost_credits) - GameState.credits
	return "Need %d more CR" % shortfall if shortfall > 0 else ""


func training_hold() -> String:
	if orders.is_empty():
		return ""
	if GameState.structures.get("BotFoundry", 0) <= 0:
		return "Build foundry"
	if defense.offline("foundry"):
		return "Outage %ds" % ceili(defense.outage)
	return ""


func training_eta() -> float:
	if orders.is_empty():
		return 0.0
	return orders[0].time / GameState.foundry_speed if training_hold().is_empty() else INF


func training_progress() -> float:
	if orders.is_empty():
		return 0.0
	var duration: float = GameState.units_buildings.units[orders[0].code].build_seconds
	return clampf(1.0 - orders[0].time / duration, 0.0, 1.0)


func cancel_training(order: Dictionary) -> bool:
	for i: int in orders.size():
		if not is_same(orders[i], order):
			continue
		var refund: int = GameState.units_buildings.units[order.code].cost_credits
		if not GameState._is_count(GameState.credits + refund):
			game._message("Spend credits before collecting this refund.")
			return false
		orders.remove_at(i)
		GameState.credits += refund
		game._message("%s cancelled. +%d CR" % [LABELS[order.code], refund])
		return true
	return false


func train(code: String, plant: BuildingBase = null) -> void:
	if plant == null:
		plant = structure
	var reason_text: String = training_reason(code, plant)
	if not reason_text.is_empty():
		game._message(reason_text + ".")
		return
	var spec: Dictionary = GameState.units_buildings.units[code]
	GameState.credits -= int(spec.cost_credits)
	orders.append({"code": code, "time": float(spec.build_seconds), "plant": [plant.cell.x, plant.cell.y]})
	AudioSynth.play("place")


func _industry(delta: float) -> void:
	var low: bool = GameState.power_mw < 0
	if low and not shortage:
		alert("Low power. Radar offline. Foundry at half speed.")
		AudioSynth.play("low_power")
	elif shortage and not low and kharos():
		AudioSynth.play("power")
	shortage = low
	if GameState.raw_silica > 0 and GameState.structures.get("SilicaRefinery", 0) > 0:
		refining += delta * 30
		var quantity: int = mini(GameState.raw_silica, floori(refining))
		GameState.credits += quantity * GameState.planets.ore_value
		GameState.raw_silica -= quantity
		refining -= quantity
	if GameState.credits < 600:
		recovering += delta
		if recovering >= 3.0:
			GameState.credits += 10
			recovering = 0.0
	if not orders.is_empty() and not defense.offline("foundry"):
		var cell: Array = orders[0].get("plant", [])
		var preferred: BuildingBase = null if cell.is_empty() else grid.at(Vector2i(cell[0], cell[1]))
		if preferred and (preferred.code != "BotFoundry" or preferred.remaining > 0):
			preferred = null
		for b: BuildingBase in grid.buildings:
			if b.code != "BotFoundry" or b.remaining > 0 or (preferred and preferred != b):
				continue
			orders[0].time -= delta * GameState.foundry_speed
			if orders[0].time <= 0:
				var code: String = orders.pop_front().code
				var point: Vector2 = b.world_pos
				var launch: float = 7.5 if code == "BastionTank" else 6.0
				for i: int in range(12):
					point = game._nearest(b.world_pos + Vector2(0, launch).rotated(i * PI / 6))
					if not units.any(func(other: UnitBase) -> bool: return other.visible and other.pos.distance_to(point) < (5.0 if code == "BastionTank" or other.code == "BastionTank" else 3.8)):
						break
				var bot: UnitBase = spawn(code, point)
				if bot.config.has("campaign_level"):
					var facing: Vector2 = point - b.world_pos
					bot.heading = atan2(-facing.x, -facing.y)
					bot.align()
				if b.rally.is_finite():
					var occupied: PackedVector2Array = []
					for other: UnitBase in units:
						if other == bot or other.air != bot.air or not spotted(other):
							continue
						occupied.append(other.path[-1] if other.state == "ASSEMBLE" and not other.path.is_empty() else other.pos)
					var slot: Vector2 = squad._open_slot(game.navigation, b.rally, occupied, bot.air)
					if slot.is_finite():
						bot.travel(slot, "ASSEMBLE")
				AudioSynth.play("ready")
				alert(LABELS[code] + " deployed.")
			break


func pause_assistance() -> void:
	advisor.set_paused(not advisor.paused)
	if advisor.paused and game.rover.state == "LINK":
		game.rover.brake()
	game._message("AEGIS paused. Manual orders available." if advisor.paused else "AEGIS resumed.")


func redeploy() -> void:
	squad.prune()
	if squad.members.is_empty():
		game._message("Select units to redeploy.")
		return
	cancel()
	var count: int = 0
	var action: String = ""
	for bot: UnitBase in squad.members:
		if not SquadOrders.available(bot):
			continue
		var job: String = advisor.redeploy(bot)
		if job.is_empty():
			continue
		if bot == game.rover:
			game.destination = -1
			opening.link_delay = 0.0
		count += 1
		action = job
	if count > 0:
		squad.acknowledge(true)
	game._message(("Redeployed / " + action) if count == 1 else ("%d units reassigned." % count if count else "No alternate assignment available."))


func _send_link() -> void:
	var site: Vector2 = RelayField.LOCATIONS[1]
	var approach: Vector2 = site + site.direction_to(game.rover.pos) * (RelayField.RADII[1] + 2.4)
	if game.rover.travel(approach, "LINK"):
		game._message("Vanguard to Sundial   /   X stop   N redeploy")


func _assistance(delta: float) -> void:
	var rover: UnitBase = game.rover
	var free: bool = game.goal == 1 and game.parser.job.is_empty() and NetworkSim.current_ip == NetworkSim.home_ip and game.parser.target.is_empty()
	if opening.link_delay > 0.0 and (rover.state != "IDLE" or rover.holding or not SquadOrders.available(rover) or not free):
		opening.link_delay = 0.0
	if advisor.paused:
		return
	if opening.link_delay > 0.0 and not game.terminal.visible and squad.armed.is_empty():
		opening.link_delay = maxf(0.0, opening.link_delay - delta)
		if opening.link_delay == 0.0:
			_send_link()
	if rover.state == "LINK" and rover.path.is_empty():
		rover.stop()
		if free and rover.pos.distance_to(RelayField.LOCATIONS[1]) <= 9.0:
			game.parser.submit("scan")
			game._message("Sundial located. Press F to open the timed link.")
	advisor.plans.tick(delta)
	if build.is_empty():
		opening.tick(delta)


func tick(delta: float) -> void:
	if kharos():
		HarvesterAI.advance_docks(self, delta)
	if respawn > 0.0:
		respawn = maxf(0, respawn - delta)
		if respawn == 0.0:
			game.rover.configure(game, "VanguardRover", game._nearest(GameState.START))
			GameState.rover = game.rover.pos
			alert("Reserve rover deployed.")
	signals.tick(delta)
	defense.tick(delta)
	grid.tick(delta)
	convoys.tick(delta)
	_industry(delta)
	industry.tick(delta)
	game.terrain.advance(delta)
	vision.tick(delta)
	_contacts()
	forward.tick(delta)
	expedition.tick(delta)
	var probe_seconds: float = events.advance_weather(delta)
	game.presets.tick(delta)
	_assistance(delta)
	advisor.tick(delta)
	allies.tick(delta)
	var reading: bool = not expedition.stars.is_empty() and not GameState.planets.result
	if not reading:
		diplomacy.tick(delta)
	battle.windups.clear()
	for bot: UnitBase in units.duplicate():
		if bot.hp <= 0 or bot.carrier != null:
			continue
		bot.cooldown = maxf(0.0, bot.cooldown - delta)
		if bot.flipped > 0 and bot.flipped <= delta and not bot.faction.is_empty():
			bot.holding = false
			if bot.state == "MOVE":
				bot.stop()
		bot.flipped = maxf(0.0, bot.flipped - delta)
		if bot != game.rover and not allies.rallying(bot):
			bot.advance(delta)
		if bot.state == "CIRCUIT" and bot.path.is_empty() and not bot.engaging and not bot.hostile():
			bot.patrol_leg(bot.circuit, bot.waypoint + 1)
		if bot.speed > 0.0:
			hazard.vibrate(bot, delta * (0.9 if bot.code == "CrawlerHarvester" else 0.36))
		if bot.code == "CrawlerHarvester":
			if bot.faction.is_empty():
				HarvesterAI.tick(self, bot, delta)
		elif bot.air:
			battle.airlift(bot, delta)
		elif bot.hp > 0:
			battle.combat(bot, delta)
	_spread(delta)
	events.survey(probe_seconds)
	expedition.resolve_pickups()
	hazard.tick(delta)
	battle.tick(delta)
	history.tick(self, delta)
	GameState.planets.tick(self, delta)
	if reading:
		diplomacy.tick(delta)
	squad.prune()


# Short-range steering is limited to moving fighters and the first seconds after arrival.
# At corners the waypoint wins, so a narrow path can still carry a column.
func _spread(delta: float) -> void:
	for bot: UnitBase in units:
		if bot.yield_time <= 0.0 or bot.holding or bot.carrier or bot.hp <= 0.0:
			continue
		bot.yield_time = maxf(0.0, bot.yield_time - delta)
		var push: Vector2 = Vector2.ZERO
		var moving: bool = not bot.path.is_empty() and not bot.engaging
		if moving and ((not bot.trailing and bot.queue_time <= 0.0) or bot.pos.distance_squared_to(bot.path[0]) < 1.0):
			continue
		var finish: bool = moving and bot.state in ["MOVE", "ASSEMBLE", "ATTACK_MOVE"] and bot.pos.distance_squared_to(bot.path[-1]) <= 20.25
		var occupied: bool = false
		for other: UnitBase in units:
			var gap: Vector2 = bot.pos - other.pos
			var d2: float = gap.length_squared()
			if d2 >= 16.0 or bot == other or other.air or other.carrier or other.hp <= 0.0 or not other.visible:
				continue
			if bot.faction.is_empty() != other.faction.is_empty() and not vision.sees(other.pos if bot.faction.is_empty() else bot.pos):
				continue
			if finish and other.pos.distance_squared_to(bot.path[-1]) < 14.44:
				if other.engaging or other.path.is_empty() or other.path[-1].distance_squared_to(bot.path[-1]) < 9.0:
					occupied = true
			var axis: Vector2 = gap.normalized() if d2 > 0 else Vector2.RIGHT
			var strength: float = 4.0 - sqrt(d2)
			if moving and bot.pos.direction_to(bot.path[0]).dot(axis) < -0.85:
				var turn: float = 1.0 if axis.cross(bot.pos.direction_to(bot.path[0])) < 0.1 else -1.0
				# Slide sideways before squeezing past a parked hull. The grid checks below keep the return lane open.
				if bot.queue_time > 0.5 and (other.path.is_empty() or other.engaging):
					axis = axis.orthogonal() * turn * 2.0
				else:
					axis += axis.orthogonal() * turn * 1.3
			push += axis * strength * (0.5 if other.yield_time > 0.0 else 1.0)
		if push.length_squared() < 0.0001:
			continue
		if occupied:
			bot.path.clear()
			bot.state = "IDLE"
			bot.brake()
			moving = false
		push = push.limit_length((maxf(0.72 * bot.speed, 3.0) if moving else 5.0) * delta)
		# Try sliding along a blocked edge. An engaged patrol can retrace this step.
		for offset: Vector2 in [push, Vector2(push.x, 0), Vector2(0, push.y)]:
			var nudged: Vector2 = bot.pos + offset
			if nudged == bot.pos or nudged != UnitBase.clamp_target(nudged) or game.navigation.is_point_solid(Vector2i(nudged.round())):
				continue
			if not bot.path.is_empty() and not game._clear(nudged, bot.path[0]):
				if not bot.engaging or bot.path[0].distance_squared_to(bot.pos) < 4.0:
					continue
				bot.path.insert(0, bot.pos)
			bot.pos = nudged
			bot.align()
			break


func spotted(bot: UnitBase) -> bool:
	return bot.visible and bot.hp > 0 and (not bot.hostile() or vision.sees(bot.pos))


func _contacts() -> void:
	hazard.visible = vision.sees(hazard.center)
	for bot: UnitBase in units:
		if not bot.faction.is_empty():
			bot.rig.visible = spotted(bot)
	for ip: String in CombatUnitAI.BASES:
		var live: bool = vision.sees(CombatUnitAI.BASES[ip])
		if live and ip not in battle.revealed:
			battle.reveal(ip)
			if not Commanders.allied("", ip):
				alert("Core mapped / " + NetworkSim.nodes[ip].name + " / " + ip)
		if ip in battle.rendered:
			battle.rendered[ip].visible = live
	for site: Dictionary in industry.sites:
		var live: bool = vision.sees(site.pos)
		site.model.visible = live
		if live and site.outpost and site.code == "SilicaRefinery":
			forward.intel[site.pos] = site.ip
		if live and not site.seen:
			site.seen = true
			if not Commanders.allied("", site.ip):
				alert("New contact / " + Commanders.name_of(site.ip) + " " + LABELS[site.code].to_lower())
	for point: Vector2 in forward.intel.keys():
		if vision.sees(point) and not industry.sites.any(func(s: Dictionary) -> bool: return s.pos == point and s.outpost and s.code == "SilicaRefinery"):
			forward.intel.erase(point)
	vision.update_control()


func snapshot() -> Dictionary:
	var bots: Array[Dictionary] = []
	for bot: UnitBase in units:
		if bot.faction == "peer":
			continue
		var row: Dictionary = bot.snapshot()
		if kharos() and HarvesterAI.assigned(self, bot) and (bot.cargo > 0.0 or bot.state == "RETURN_TO_REFINERY"):
			var intake: BuildingBase = docks[bot]
			row.dock = [intake.cell.x, intake.cell.y]
		if kharos() and bot.code == "CrawlerHarvester" and not bot.holding and not bot.carrier and bot.flipped <= 0.0:
			var digging: bool = bot.mine >= 0 and bot.state in ["SEEK_SILICA", "HARVESTING"]
			var inbound: bool = (row.has("dock") or (bot.cargo > 0.0 and not bot.faction.is_empty())) and bot.state == "RETURN_TO_REFINERY"
			var transferring: bool = not bot.faction.is_empty() and bot.state == "UNLOADING" and bot.cargo > 0.0
			if digging or inbound or transferring:
				var path: Array = []
				if bot.path.size() <= 128:
					for point: Vector2 in bot.path:
						path.append([point.x, point.y])
				row.haul = {"state": bot.state, "heading": wrapf(bot.heading, -PI, PI), "speed": bot.speed, "path": path}
				if transferring:
					row.haul.time = bot.timer
		if (GameState.planets.racing or row.has("dock")) and bot.state == "UNLOADING" and bot.cargo > 0.0:
			row.unload = bot.timer
		if bot.auto_raid and bot.state == "RAID" and not bot.target.is_empty():
			row.auto_raid = true
		if convoys.assigned(bot):
			row.freight = convoys.assignment(bot)
		if bot.state == "GUARD" and bot.faction in CombatUnitAI.BASES and bot.patrol < 0:
			row.support = [bot.objective.x, bot.objective.y, bot.timer]
		if bot.state == "EXPLORE" and bot.hostile() and bot.patrol >= 0 and not bot.path.is_empty():
			row.explore = [bot.path[-1].x, bot.path[-1].y]
		if bot == game.rover and bot.state == "LINK":
			row.survey_link = true
		if bot.state == "ATTACK" and bot.tactic != "" and bot.hostile() and bot.faction in CombatUnitAI.BASES:
			row.tactic = bot.tactic
			row.objective = [bot.objective.x, bot.objective.y]
			if bot.siege.get("joint", false):
				row.joint = true
		if bot.state == "CAPTURE" and not forward.target.is_empty() and bot.faction.is_empty():
			var slot: Vector2 = bot.pos if bot.path.is_empty() else bot.path[-1]
			var center: Vector2 = forward.target.pos
			row.claim = {"ip": forward.target.ip, "center": [center.x, center.y], "point": [slot.x, slot.y], "progress": forward.progress}
		elif bot.state == "CIRCUIT" and bot.circuit.size() >= 2:
			row.waypoint = bot.waypoint
			row.circuit = []
			for point: Vector2 in bot.circuit:
				row.circuit.append([point.x, point.y])
		elif bot.state == "ASSEMBLE" and not bot.path.is_empty():
			row.assembly = [bot.path[-1].x, bot.path[-1].y]
		elif bot.state == "SCOUT" and not bot.path.is_empty():
			row.scout = [bot.scout_origin.x, bot.scout_origin.y, bot.scout_goal.x, bot.scout_goal.y, bot.path[-1].x, bot.path[-1].y]
			if advisor.is_responding(bot):
				row.auto_scout = true
		elif not bot.target.is_empty() or bot.state == "ATTACK":
			row.raid_hits = bot.timer
		elif bot.state == "RETURN" and not bot.path.is_empty() and not advisor.garrisons.assigned(bot):
			row.returning = true
			row.rally = [bot.path[-1].x, bot.path[-1].y]
		bots.append(row)
	return {"history": history.snapshot(), "convoys": convoys.snapshot(), "expedition": expedition.snapshot(), "opening": opening.snapshot(), "territory": forward.snapshot(), "advisor": advisor.snapshot(), "units": bots, "formation": squad.formation, "orders": orders.duplicate(true), "patches": patches, "grid": grid.snapshot(),
		"respawn": respawn, "battle": battle.snapshot(), "diplomacy": diplomacy.snapshot(), "heat": hazard.heat,
		"vision": vision.snapshot(), "industry": industry.snapshot(), "switching": game.presets.snapshot(),
		"signals": signals.snapshot(), "defense": defense.snapshot(), "events": events.snapshot(),
		"warning": hazard.warning, "x": hazard.center.x, "z": hazard.center.y}


func _number(value: Variant, low: float, high: float) -> bool:
	return (value is float or value is int) and is_finite(value) and value >= low and value <= high


func _pair(point: Variant, low: int, high: int) -> bool:
	return point is Array and point.size() == 2 and _number(point[0], low, high) and _number(point[1], low, high)


func valid(data: Dictionary) -> bool:
	if not history.valid(data.get("history", {}), self):
		return false
	if not data.get("events", {}) is Dictionary or not events.valid(data.get("events", {})):
		return false
	if not signals.valid(data.get("signals", {})) or not defense.valid(data.get("defense", {})):
		return false
	if not game.presets.valid_state(data.get("switching", {})):
		return false
	if not Diplomacy.valid(data.get("diplomacy", {})):
		return false
	if not data.get("expedition", {}) is Dictionary or not expedition.valid(data.get("expedition", {})):
		return false
	if not data.get("opening", {}) is Dictionary or not opening.valid(data.get("opening", {})):
		return false
	if not forward.valid(data.get("territory", [])):
		return false
	if not data.get("advisor", {}) is Dictionary or not advisor.valid(data.get("advisor", {})):
		return false
	var form: Variant = data.get("formation", 0)
	if not _number(form, 0, SquadOrders.FORMATIONS.size() - 1) or form != int(form):
		return false
	if not data.get("grid") is Dictionary or not grid.valid(data.grid):
		return false
	if not data.get("battle") is Dictionary or not battle.valid(data.battle):
		return false
	if not vision.valid(data.get("vision", "")) or not data.get("industry", {}) is Dictionary or not industry.valid(data.get("industry", {})):
		return false
	for site: Dictionary in data.get("industry", {}).get("sites", []):
		var point: Vector2 = industry._position(site)
		for building: Dictionary in data.grid.buildings:
			var center: Vector2 = grid.center(grid._cell(building.cell))
			if site.get("captured", false) and site.code == "SilicaRefinery":
				var separation: Vector2 = (center - point).abs()
				if maxf(separation.x, separation.y) >= grid.footprint(building.code) + 3.0:
					continue
			if center.distance_to(point) < grid.footprint(building.code) + 4.0:
				return false
	if not data.get("patches") is Array or data.patches.size() not in [KharosTerrain.LEGACY_VEIN_COUNT, KharosTerrain.VEINS.size()]:
		return false
	for deposit: Variant in data.patches:
		if not _number(deposit, 0, DEPOSIT):
			return false
	for key: String in ["x", "z", "warning", "heat", "respawn"]:
		var bounds: Dictionary = {"x":KharosTerrain.EXTENT, "z":KharosTerrain.EXTENT, "warning":SeismicLeviathan.WARNING, "heat":100, "respawn":18}
		if not _number(data.get(key), -KharosTerrain.EXTENT if key in ["x", "z"] else 0, bounds[key]):
			return false
	if not data.get("orders") is Array or data.orders.size() > QUEUE_LIMIT:
		return false
	for order: Variant in data.orders:
		if not order is Dictionary or not UnitBase.unlocked(order.get("code")) or not _number(order.get("time"), 0, 60):
			return false
		if order.has("plant") and (not _pair(order.plant, GridBuilder.BOUNDS.position.x, GridBuilder.BOUNDS.end.x - 1) or int(order.plant[0]) != order.plant[0] or int(order.plant[1]) != order.plant[1]):
			return false
	if not data.get("units") is Array or data.units.is_empty() or data.units.size() > 128:
		return false
	if not convoys.valid(data.get("convoys", {}), data.units):
		return false
	var capture_ip: String = ""
	var capture_center: Vector2 = Vector2.INF
	var unloading: Array[Vector2i] = []
	for i: int in range(data.units.size()):
		var bot: Variant = data.units[i]
		if not bot is Dictionary or not UnitBase.unlocked(bot.get("code"), bot.get("faction")):
			return false
		if i == 0 and (bot.code != "VanguardRover" or bot.get("faction") != ""):
			return false
		if bot.get("faction") not in ["", "peer"] and bot.get("faction") not in CombatUnitAI.BASES:
			return false
		if bot.get("target") != "" and bot.get("target") not in CombatUnitAI.BASES:
			return false
		if bot.has("auto_raid") and (not bot.auto_raid is bool or bot.get("faction") != "" or bot.target == "" or bot.code not in UnitBase.FIGHTERS or not data.get("advisor", {}).get("autoplay", false)):
			return false
		var post: Variant = bot.get("patrol", -1)
		if not _number(post, -1, CombatUnitAI.POSTS - 1) or post != int(post):
			return false
		if post >= 0 and (bot.faction not in CombatUnitAI.BASES or bot.code != "VanguardRover"):
			return false
		if bot.has("explore") and (post < 0 or not _pair(bot.explore, -KharosTerrain.LIMIT, KharosTerrain.LIMIT)):
			return false
		var remote: Variant = bot.get("outpost_mine", -1)
		if not _number(remote, -1, data.patches.size() - 1) or remote != int(remote):
			return false
		if remote >= 0 and (bot.faction not in CombatUnitAI.BASES or bot.code != "CrawlerHarvester"):
			return false
		if bot.has("support"):
			if bot.faction not in CombatUnitAI.BASES or not Commanders.allied("", bot.faction) or bot.code != "VanguardRover" or post != -1 or bot.has("tactic"):
				return false
			if not bot.support is Array or bot.support.size() != 3 or not _number(bot.support[0], -KharosTerrain.LIMIT, KharosTerrain.LIMIT) or not _number(bot.support[1], -KharosTerrain.LIMIT, KharosTerrain.LIMIT) or not _number(bot.support[2], 0, 90):
				return false
		if bot.has("joint") and (not bot.joint is bool or bot.get("tactic") != CombatUnitAI.RIVAL_RAID):
			return false
		if bot.has("tactic") or bot.has("objective"):
			if bot.get("tactic") not in CombatUnitAI.TACTICS or bot.faction not in CombatUnitAI.BASES or bot.code != "VanguardRover" or post != -1:
				return false
			if not bot.get("objective") is Array or bot.objective.size() != 2 or not _number(bot.objective[0], -KharosTerrain.LIMIT, KharosTerrain.LIMIT) or not _number(bot.objective[1], -KharosTerrain.LIMIT, KharosTerrain.LIMIT):
				return false
			if bot.tactic == CombatUnitAI.RIVAL_RAID:
				var victim: Variant = CombatUnitAI.BASES.find_key(Vector2(bot.objective[0], bot.objective[1]))
				if victim == null or Commanders.allied(bot.faction, victim):
					return false
				if bot.get("joint", false) and (not Commanders.allied("", bot.faction) or Commanders.allied("", victim)):
					return false
			elif Commanders.allied("", bot.faction) and bot.tactic not in [CombatUnitAI.BREAK_GUARD, CombatUnitAI.BREAK_MINE]:
				return false
		if not bot.get("returning", false) is bool or not _number(bot.get("raid_hits", 0), 0, 2):
			return false
		if bot.has("survey_link") and (i != 0 or not bot.survey_link is bool or bot.holding or bot.target != ""):
			return false
		if bot.has("claim"):
			var claim: Variant = bot.claim
			if not claim is Dictionary or claim.get("ip") not in CombatUnitAI.BASES or not _pair(claim.get("point"), -KharosTerrain.LIMIT, KharosTerrain.LIMIT) or not _number(claim.get("progress"), 0, 1):
				return false
			if Commanders.allied("", claim.ip) or bot.faction != "" or bot.code not in UnitBase.FIGHTERS or (capture_ip != "" and capture_ip != claim.ip):
				return false
			if claim.has("center"):
				if not _pair(claim.center, -KharosTerrain.BUILD_LIMIT, KharosTerrain.BUILD_LIMIT):
					return false
				var center: Vector2 = Vector2(claim.center[0], claim.center[1])
				if capture_center.is_finite() and center != capture_center:
					return false
				capture_center = center
			capture_ip = claim.ip
		if bot.has("circuit") or bot.has("waypoint"):
			if bot.faction != "" or bot.code not in UnitBase.FIGHTERS or not bot.get("circuit") is Array:
				return false
			if bot.circuit.size() < 2 or bot.circuit.size() > SquadOrders.MAX_POINTS or not _number(bot.get("waypoint"), 0, bot.circuit.size() - 1) or bot.waypoint != int(bot.waypoint):
				return false
			for point: Variant in bot.circuit:
				if not _pair(point, -KharosTerrain.LIMIT, KharosTerrain.LIMIT):
					return false
		if bot.has("assembly") and (bot.faction != "" or not _pair(bot.assembly, -KharosTerrain.LIMIT, KharosTerrain.LIMIT)):
			return false
		if bot.has("auto_scout") and (not bot.auto_scout is bool or not bot.has("scout")):
			return false
		if bot.has("scout"):
			if not bot.scout is Array or bot.scout.size() != 6 or bot.faction != "" or bot.code not in UnitBase.FIGHTERS:
				return false
			for coordinate: Variant in bot.scout:
				if not _number(coordinate, -KharosTerrain.LIMIT, KharosTerrain.LIMIT):
					return false
		if bot.has("rally"):
			if not bot.rally is Array or bot.rally.size() != 2 or not _number(bot.rally[0], -KharosTerrain.LIMIT, KharosTerrain.LIMIT) or not _number(bot.rally[1], -KharosTerrain.LIMIT, KharosTerrain.LIMIT):
				return false
		if bot.target != "" and (bot.target not in data.battle.revealed or Commanders.allied("", bot.target)):
			return false
		if not bot.get("holding") is bool or not _number(bot.get("mine"), -1, data.patches.size() - 1) or bot.mine != int(bot.mine):
			return false
		var spec: Dictionary = GameState.units_buildings.units[bot.code]
		if not _number(bot.get("hp"), 0 if i == 0 else 0.0001, spec.max_hp) or not _number(bot.get("cargo"), 0, spec.get("cargo_capacity", 0)):
			return false
		if bot.has("dock") and (not kharos() or not HarvesterAI.valid_dock(bot, data.grid.buildings)):
			return false
		if bot.has("unload") and (not (GameState.planets.racing or bot.has("dock")) or bot.code != "CrawlerHarvester" or bot.holding or bot.cargo <= 0 or not _number(bot.unload, 0.0, HarvesterAI.UNLOAD_TIME)):
			return false
		if not _number(bot.get("flipped"), 0, 25) or not _number(bot.get("cooldown"), 0, 30):
			return false
		if bot.has("haul"):
			var haul: Variant = bot.haul
			if not kharos() or bot.code != "CrawlerHarvester" or bot.faction == "peer" or bot.holding or bot.flipped > 0 or bot.target != "" or bot.has("unload"):
				return false
			if not haul is Dictionary or haul.get("state") not in ["SEEK_SILICA", "HARVESTING", "RETURN_TO_REFINERY", "UNLOADING"]:
				return false
			if bot.has("dock") != (bot.faction == "" and haul.state == "RETURN_TO_REFINERY"):
				return false
			if haul.state == "UNLOADING" and (bot.faction == "" or not _number(haul.get("time"), 0.0, HarvesterAI.UNLOAD_TIME)):
				return false
			if haul.state in ["SEEK_SILICA", "HARVESTING"] and bot.mine < 0:
				return false
			if haul.state in ["RETURN_TO_REFINERY", "UNLOADING"] and bot.faction != "" and bot.cargo <= 0.0:
				return false
			if not _number(haul.get("heading"), -PI, PI) or not _number(haul.get("speed"), 0, spec.speed_mps * 2.0):
				return false
			if not haul.get("path") is Array or haul.path.size() > 128:
				return false
			for point: Variant in haul.path:
				if not _pair(point, -KharosTerrain.LIMIT, KharosTerrain.LIMIT):
					return false
		for k: String in ["x", "z"]:
			if not _number(bot.get(k), -KharosTerrain.LIMIT, KharosTerrain.LIMIT):
				return false
		if bot.has("dock") and bot.has("unload"):
			var berth: Vector2i = grid._cell(bot.dock)
			if berth in unloading or grid.center(berth).distance_to(Vector2(bot.x, bot.z)) > HarvesterAI.REACH:
				return false
			unloading.append(berth)
	return true


func hold() -> void:
	squad.prune()
	if squad.members.is_empty():
		return
	for bot: UnitBase in squad.members:
		HarvesterAI._release(self, bot)
		if bot == game.rover:
			opening.link_delay = 0.0
			game.stop()
		bot.stop()
		bot.target = ""
		bot.holding = true
	squad.armed = ""
	squad.flash = 0
	game.follow = false
	game._message("Orders cancelled.")


func map_order(point: Vector2, pixel: Vector2, right: bool) -> bool:
	if not squad.current(game):
		return true
	if right and squad.armed in ["PATROL", "CAPTURE", "RALLY", "HARVEST"]:
		cancel()
		return true
	if squad.armed == "HARVEST":
		if not unit or unit.cargo > 0:
			cancel()
			game._message("Cargo changed. Choose the order again.")
			return true
		for i: int in patches.size():
			if not known_ore(i) or not _ore_pick(i, point, pixel):
				continue
			if kharos():
				var reason: String = HarvesterAI.order(self, unit, i)
				if reason.is_empty():
					cancel()
				else:
					game._message(reason)
			elif seek(unit, i):
				cancel()
			else:
				game._message("Patch depleted or obstructed.")
			return true
		if kharos():
			for i: int in patches.size():
				if point.distance_to(vein(i)) < 2.6 and vision.explored(vein(i)):
					game._message("Vein %02d dry. Choose another deposit." % (i + 1))
					return true
		game._message("Choose a known deposit.")
		return true
	if squad.armed == "PATROL":
		squad.mark_patrol(game, point)
		return true
	if squad.armed == "CAPTURE":
		var site: Dictionary = site_at(point, pixel)
		if site.is_empty() or not site.outpost or site.code != "SilicaRefinery":
			game._message("Choose a visible outpost refinery.")
		elif forward.capture(site):
			squad.armed = ""
		return true
	if squad.armed == "RALLY" or (right and is_instance_valid(structure) and structure.code == "BotFoundry"):
		cancel()
		if is_instance_valid(structure) and structure.code == "BotFoundry":
			if grid.at(grid.cell_at(point)) == structure:
				structure.rally = Vector2.INF
				game._message("Rally cleared.")
			else:
				structure.rally = game._nearest(point)
				game._message("Rally set. New units assemble here.")
			AudioSynth.play("select")
		return true
	return false


func move_selected(point: Vector2, facing: Vector2 = Vector2.ZERO, attack: bool = false) -> void:
	squad.move(game, point, facing, attack)


func bot_pixel(bot: UnitBase) -> Vector2:
	return game.screen(bot.pos, bot.contact_height())


func under_cursor(pixel: Vector2, hostile: bool) -> UnitBase:
	var nearest: UnitBase
	var radius: float = clampf(2.2 * game.hud.size.y / game.camera.size, 20, 74)
	for bot: UnitBase in units:
		if not spotted(bot) or bot.carrier != null or bot.hostile() != hostile or (hostile and not bot.enemy()):
			continue
		var distance: float = bot_pixel(bot).distance_to(pixel)
		if distance < radius:
			nearest = bot
			radius = distance
	return nearest


func in_box(rect: Rect2, kind: String = "") -> Array[UnitBase]:
	var result: Array[UnitBase] = []
	for bot: UnitBase in units:
		if (kind.is_empty() or bot.code == kind) and SquadOrders.available(bot) and rect.has_point(bot_pixel(bot)):
			result.append(bot)
	return result


func select_army() -> void:
	var result: Array[UnitBase] = []
	for bot: UnitBase in units:
		if SquadOrders.fighter(bot):
			result.append(bot)
	select_group(result)


func attack_core(ip: String) -> void:
	if Commanders.peaceful("", ip):
		game._message("Ceasefire active. Open Diplomacy to end it." if Commanders.truce("", ip) else "Allied core. Orders held.")
		return
	var force: Array[UnitBase] = squad.fighters()
	if force.is_empty():
		game._message("Select fighters to raid.")
		return
	squad.armed = ""
	battle.raid(ip, force)


func site_at(point: Vector2, pixel: Vector2) -> Dictionary:
	for site: Dictionary in industry.sites:
		if not Commanders.peaceful("", site.ip) and vision.sees(site.pos) and (point.distance_to(site.pos) < 3.8 or game.screen(site.pos, site.model.contact_height()).distance_to(pixel) < 34):
			return site
	return {}


func attack_site(site: Dictionary) -> void:
	if Commanders.peaceful("", site.ip):
		if Commanders.truce("", site.ip):
			game._message("Ceasefire active. Open Diplomacy to end it.")
		return
	var force: Array[UnitBase] = squad.fighters()
	var sent: int = 0
	for i: int in range(force.size()):
		var bot: UnitBase = force[i]
		var bearing: Vector2 = site.pos.direction_to(bot.pos).rotated((i - (force.size() - 1) * 0.5) * 0.55)
		if bot.travel(site.pos + bearing * 7.0, "SIEGE"):
			bot.siege = site
			bot.target = ""
			bot.holding = false
			if bot == game.rover:
				game.destination = -1
			sent += 1
	if sent > 0:
		diplomacy.aggression("", site.ip, 2)
		squad.orders = PackedVector2Array([site.pos])
		squad.acknowledge(true)
		game._message("Target / " + LABELS[site.code])
	else:
		game._message("Select fighters in reach.")


func freight_click(pixel: Vector2, order: bool) -> bool:
	if convoys.ships.is_empty() or squad.armed not in ["", "ATTACK"]:
		return false
	var ship: FreightConvoy = game.hud.freight_at(pixel)
	if not ship:
		return false
	if order or squad.armed == "ATTACK":
		convoys.order(ship)
	else:
		game.hud.inspect_freight(ship)
	return true


func _ore_pick(i: int, point: Vector2, pixel: Vector2) -> bool:
	var seam: Vector2 = vein(i)
	if point.distance_to(seam) < 2.6:
		return true
	var height: float = game.terrain.ore_tips[i]
	var tip: Vector2 = game.screen(seam, height)
	if pixel.y >= tip.y - 1.0:
		var base: Vector2 = game.screen(seam)
		var near: Vector2 = base.lerp(tip, minf(1.0, 1.4 / maxf(height, 0.01)))
		if pixel.distance_to(near) < 22.0 or pixel.distance_to(Geometry2D.get_closest_point_to_segment(pixel, base, tip)) < 10.0:
			return true
	return point.distance_to(seam) < 6.0 * KharosTerrain.VEINS[i].y and game.terrain.pick_branch(i, game.camera, pixel)


func handle(point: Vector2, pixel: Vector2, order: bool, additive: bool = false, double_pick: bool = false) -> bool:
	var previous: int = _last_pick
	_last_pick = 0
	if not additive and freight_click(pixel, order):
		return true
	if squad.armed in ["MOVE", "SCOUT"]:
		move_selected(point)
		return true
	if not order and squad.armed == "":
		var friend: UnitBase = under_cursor(pixel, false)
		if friend != null:
			if double_pick and previous == friend.get_instance_id():
				select_group(in_box(Rect2(Vector2.ZERO, game.hud.size), friend.code), additive)
			else:
				_last_pick = friend.get_instance_id()
				select_group([friend], additive, true)
			return true
		if additive:
			return true
	if squad.armed.is_empty():
		for i: int in expedition.known:
			var goal: Vector2 = expedition.points[i]
			if point.distance_to(goal) < 2.4 or game.screen(goal, 2.8).distance_to(pixel) < 21:
				expedition.recover(goal)
				return true
	var enemy: UnitBase = under_cursor(pixel, true)
	if enemy != null:
		squad.focus_fire(game, enemy)
		return true
	var site: Dictionary = site_at(point, pixel)
	if not site.is_empty():
		attack_site(site)
		return true
	for ip: String in battle.revealed:
		if point.distance_to(CombatUnitAI.BASES[ip]) < 6.5 or game.screen(CombatUnitAI.BASES[ip], 3.8).distance_to(pixel) < 38:
			attack_core(ip)
			return true
	if squad.armed == "ATTACK":
		move_selected(point, Vector2.ZERO, true)
		return true
	for b: BuildingBase in grid.buildings:
		if grid.at(grid.cell_at(point)) == b or game.screen(b.world_pos, 2.8).distance_to(pixel) <= 35:
			if not order:
				select_building(b)
				return true
			var docked: bool = false
			if b.code == "SilicaRefinery" and b.remaining <= 0:
				for bot: UnitBase in squad.members:
					if bot.code == "CrawlerHarvester":
						if kharos():
							if not HarvesterAI.dispatch(self, bot, b):
								game._message("Intake blocked. Choose another refinery.")
							docked = true
							continue
						bot.holding = false
						bot.travel(b.world_pos + b.world_pos.direction_to(bot.pos) * 5.8, "RETURN_TO_REFINERY")
						docked = true
			if not docked:
				move_selected(point)
			return true
	for i: int in range(patches.size()):
		if not known_ore(i):
			continue
		if _ore_pick(i, point, pixel):
			var assigned: bool = false
			for bot: UnitBase in squad.members:
				if bot.code == "CrawlerHarvester":
					assigned = true
					if kharos():
						var reason: String = HarvesterAI.order(self, bot, i)
						if not reason.is_empty():
							game._message(reason)
					elif not seek(bot, i):
						game._message("Patch depleted or obstructed.")
			if not assigned:
				if order:
					move_selected(point)
				else:
					game._message("%s  /  %d remaining. Assign a crawler." % [PlanetRun.ORES[GameState.planets.terrain_id], ceili(patches[i])] if vision.sees(vein(i)) else "Mapped deposit / scout to inspect reserves.")
			return true
	if order or squad.members.size() > 1 or (unit != null and unit != game.rover):
		move_selected(point)
		return true
	return false
