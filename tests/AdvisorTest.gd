class_name AdvisorTest
extends Node

const WEST: Vector2i = Vector2i(22, 32)
const SOUTH: Vector2i = Vector2i(27, 37)
@onready var game: RelayField = $TacticalWorld
@onready var ops: FieldOperations = game.ops
@onready var ai: FieldAdvisor = ops.advisor


func _run(seconds: float) -> void:
	for i: int in range(roundi(seconds * 20)):
		game._process(0.05)


func _new() -> bool:
	game.parser.submit("new 1 173 classic confirm")
	ops.opening.reset({}, false)
	GameState.credits = 6000
	return ai.tier == 1 and ai.enabled.defense and ai.enabled.values().count(true) == 1 and not ai.paused


func _tiers() -> bool:
	assert(_new())
	for key: String in FieldAdvisor.LEVEL:
		ai.toggle(key)
		assert(not ai.enabled[key])
		var result: Dictionary = ai.advice(key)
		assert(result.text.length() < 36 and result.point.is_finite() and result.route is PackedVector2Array)
	var site: Vector2 = ai.advice("harvest").point
	assert(site == ops.grid.center(ops.opening._pad("SilicaRefinery")))
	assert(ops.grid.reason("SilicaRefinery", ops.grid.cell_at(site)).is_empty())
	assert(ops.opening._exits(site) > 0)
	assert(ai.advice("scout").route.size() >= 2)
	GameState.credits = 399
	assert(not ai.upgrade() and GameState.credits == 399)
	GameState.credits = 1200
	assert(ai.cost() == 400 and ai.upgrade() and GameState.credits == 800)
	ai.toggle("scout")
	ai.toggle("repair")
	assert(not ai.enabled.scout and not ai.enabled.repair)
	ai.toggle("defense")
	assert(ai.cost() == 750 and ai.upgrade() and GameState.credits == 50)
	ai.toggle("scout")
	assert(ai.cost() == 0 and not ai.upgrade() and GameState.credits == 50)
	ai.set_paused(true)
	var state: Dictionary = JSON.parse_string(JSON.stringify(ops.snapshot()))
	assert(ops.valid(state))
	ops.reset(state)
	assert(ai.tier == 3 and ai.paused and ai.enabled.defense and ai.enabled.scout and not ai.enabled.harvest)
	state.advisor.paused = "true"
	assert(not ops.valid(state))
	state.advisor.erase("paused")
	assert(ops.valid(state))
	ops.reset(state)
	assert(not ai.paused and ai.tier == 3 and ai.enabled.defense)
	state.advisor.tier = 2
	assert(not ops.valid(state))
	state.advisor.tier = 2.5
	assert(not ops.valid(state))
	state.advisor.tier = 3
	state.advisor.enabled.scout = 1
	assert(not ops.valid(state))
	state.erase("advisor")
	assert(ops.valid(state))
	ops.reset(state)
	assert(ai.tier == 1 and not ai.enabled.values().has(true))
	return true


func _harvest() -> bool:
	assert(_new())
	assert(ops.grid.place("Foundation", SOUTH))
	assert(ops.grid.place("SilicaRefinery", SOUTH))
	ops.grid.tick(21.0)
	ops.vision.refresh()
	var first: UnitBase = ops.units.back()
	var second: UnitBase = ops.spawn("CrawlerHarvester", first.pos)
	assert(first.code == "CrawlerHarvester" and not ai.assign_harvest(first))
	assert(ai.upgrade())
	ai.toggle("harvest")
	var tip: Dictionary = ai.advice("harvest")
	assert(tip.route.size() >= 2 and ops.vision.explored(tip.point))
	ops.select_unit(first)
	assert(not ai.assign_harvest(first))
	ops.select_unit(game.rover)
	first.holding = true
	assert(not ai.assign_harvest(first))
	first.holding = false
	HarvesterAI.tick(ops, first, 0.05)
	HarvesterAI.tick(ops, second, 0.05)
	assert(first.state == "SEEK_SILICA" and second.state == "SEEK_SILICA")
	assert(first.mine != second.mine and ops.vein(first.mine) == tip.point)
	var before: int = GameState.credits
	_run(40)
	assert(GameState.credits > before)
	first.stop()
	second.stop()
	first.cargo = 0.0
	var danger: Vector2 = first.pos
	ops.hazard.warning = 4.0
	ops.hazard.center = danger
	assert(not ai.assign_harvest(first))
	assert(first.state == "IDLE")
	ops.hazard.warning = 0.0
	ai.toggle("harvest")
	HarvesterAI.tick(ops, first, 0.05)
	assert(first.state == "SEEK_SILICA")
	return true


func _evacuation(speed: int, full: bool, override: bool = false) -> bool:
	assert(GameState.start_game("Kinetix Corp", 173, 192, 2, 1, false))
	ops.opening.reset({}, false)
	ai.set_paused(true)
	assert(ops.grid.place("Foundation", SOUTH) and ops.grid.place("SilicaRefinery", SOUTH))
	ops.grid.tick(20.0)
	var crawler: UnitBase = ops.units.back()
	game.rover.pos = ops.vein(5) + Vector2(7, 7)
	ops.vision.refresh()
	assert(ops.seek(crawler, 5))
	ops.speed = 4
	for frame: int in 900:
		game._process(1.0 / 60.0)
		if crawler.cargo >= 24.95:
			break
	assert(crawler.state == "HARVESTING" and crawler.cargo >= 24.95)
	ops.speed = speed
	ops.select_unit(crawler)
	ops.hazard.vibrate(crawler, 100.0)
	assert(ops.hazard.danger(crawler) and not ai.can_shelter(crawler))
	ai.tick(1.0)
	assert(crawler.state == "HARVESTING")
	ai.set_paused(false)
	ai.set_autoplay(full)
	ai.set_priority("expansion", 2)
	assert(ai.can_shelter(crawler))
	if override:
		ops.hold()
		_run(0.7)
		assert(not ai.can_shelter(crawler) and crawler.holding and crawler.path.is_empty())
		ops.move_selected(CombatUnitAI.HOME)
		var goal: Vector2 = crawler.path[-1]
		_run(0.7)
		return not ai.can_shelter(crawler) and crawler.state == "MOVE" and crawler.path[-1] == goal
	var load: float = crawler.cargo
	var escaped: bool = false
	for frame: int in range(0, 35 * 60, speed):
		game._process(1.0 / 60.0)
		assert(crawler in ops.units and crawler.hp > 0.0)
		if ops.hazard.warning > 0.0 and not ops.hazard.danger(crawler):
			escaped = true
		if crawler.cargo == 0.0:
			return escaped and crawler in ops.squad.members and GameState.raw_silica >= roundi(load)
	return false


func _defense() -> bool:
	assert(_new())
	ai.toggle("defense")
	assert(ai.upgrade())
	var fighter: UnitBase = ops.units[1]
	var held: UnitBase = ops.units[2]
	held.holding = true
	var intruder: UnitBase = ops.spawn("VanguardRover", game._nearest(Vector2(-12, 16)), "peer")
	intruder.tactic = "Cut power"
	ops.vision.refresh()
	assert(ops.spotted(intruder) and ai.advice("defense").point == intruder.pos)
	ai.tick(1.0)
	assert(fighter.state == "IDLE")
	ai.toggle("defense")
	var start: Vector2 = fighter.pos
	ai.tick(1.0)
	assert(fighter.focus_target == intruder and fighter.state == "FOCUS")
	assert(game.rover.state == "IDLE" and held.holding and held.state == "IDLE")
	for i: int in range(60):
		fighter.advance(0.05)
	assert(fighter.pos.distance_to(start) > 1.0)
	intruder.pos = Vector2(57, -56)
	ops.vision.refresh()
	assert(not ops.spotted(intruder))
	ai.tick(1.0)
	assert(fighter.state == "RETURN" and fighter.path[-1].distance_to(start) < 1.0)
	intruder.pos = game._nearest(Vector2(-12, 16))
	ops.vision.refresh()
	assert(fighter.travel(Vector2(15, 5), "ASSEMBLE"))
	ai.tick(1.0)
	assert(fighter.state == "ASSEMBLE")
	assert(fighter.patrol_leg(PackedVector2Array([Vector2(7, 5), Vector2(9, -6)]), 0))
	ai.tick(1.0)
	assert(fighter.state == "CIRCUIT")
	fighter.stop()
	ai.tick(1.0)
	assert(fighter.state == "FOCUS")
	ops.select_unit(fighter)
	ops.hold()
	ai.tick(1.0)
	assert(fighter.state == "IDLE" and fighter.holding)
	return true


func _support() -> bool:
	assert(_new())
	assert(ai.upgrade() and ai.upgrade())
	ai.toggle("repair")
	assert(ops.grid.place("GeothermalTap", WEST))
	ops.grid.tick(11.0)
	var tap: BuildingBase = ops.grid.at(WEST)
	assert(tap.unstable and ai.advice("repair").point == tap.world_pos)
	var price: int = ops.grid.repair_cost(tap)
	GameState.credits = FieldAdvisor.RESERVE + price - 1
	ai.tick(1.0)
	assert(tap.unstable)
	GameState.credits += 1
	ops.select_building(tap)
	ai.tick(1.0)
	assert(tap.unstable)
	ops.select_unit(game.rover)
	ai.tick(1.0)
	assert(not tap.unstable and tap.hp == tap.max_hp and GameState.credits == FieldAdvisor.RESERVE)
	ops.expedition.known.clear()
	ai.toggle("scout")
	ops.vision.refresh()
	var mapped: int = ops.vision.surveyed_cells()
	var scout: UnitBase = ops.units[2]
	var start: Vector2 = scout.pos
	ai.tick(0.05)
	assert(scout.state == "SCOUT" and game.rover.state == "IDLE")
	_run(17.0)
	assert(ops.vision.surveyed_cells() > mapped and scout.pos.distance_to(start) <= 1.5)
	return true


func _occupier(point: Vector2) -> UnitBase:
	var intruder: UnitBase = ops.spawn("VanguardRover", game._nearest(point + Vector2.LEFT * 7.0), NetworkSim.EAST)
	intruder.state = "ATTACK"
	intruder.tactic = CombatUnitAI.BREAK_MINE
	intruder.objective = point
	ops.vision.refresh()
	ops.forward.tick(0.1)
	return intruder


func _coordination() -> bool:
	assert(_new() and ai.upgrade() and ai.upgrade())
	ai.toggle("defense")
	var point: Vector2 = Vector2(18, 36)
	assert(ops.grid.establish_outpost(ops.grid.cell_at(point), 1200.0))
	var runner: UnitBase = ops.spawn("VanguardRover", game._nearest(point + Vector2.LEFT * 17.0))
	var reserve: UnitBase = ops.units[2]
	var secondary: UnitBase = ops.units[1]
	secondary.holding = true
	var captor: UnitBase = _occupier(point)
	assert(ops.forward.threat_at(point) == NetworkSim.EAST)
	assert(ai.advice("defense").point == point and ai.advice("defense").text.contains("capture"))
	ai.tick(1.0)
	assert(runner.state == "IDLE")
	ai.toggle("defense")
	ai.tick(1.0)
	assert(reserve.state == "IDLE" and secondary.holding and game.rover.state == "IDLE")
	assert(runner.state == "MOVE" and runner.path[-1].distance_to(point) <= ForwardBases.CONTEST)
	var home: UnitBase = ops.spawn("VanguardRover", game._nearest(Vector2(-12, 16)), "peer")
	ops.vision.refresh()
	ai.tick(1.0)
	assert(reserve.focus_target == home and runner.state == "MOVE")
	for step: int in range(90):
		runner.advance(0.05)
		ops.forward.tick(0.05)
		ai.tick(0.05)
		if runner.focus_target == captor:
			break
	assert(runner.focus_target == captor and reserve.focus_target == home)
	assert(ops.forward.holds[point].contested and ops.forward.holds[point].progress == 0.0)
	assert(runner.travel(Vector2(5, 6), "ASSEMBLE"))
	ai.tick(1.0)
	assert(runner.state == "ASSEMBLE" and runner.focus_target == null)
	ops.select_unit(reserve)
	ops.hold()
	ai.tick(1.0)
	assert(reserve.holding and reserve.state == "IDLE")
	return true


func _counter() -> bool:
	assert(_new() and ai.upgrade() and ai.upgrade())
	var point: Vector2 = Vector2(18, 36)
	assert(ops.grid.establish_outpost(ops.grid.cell_at(point), 1200.0))
	var intruder: UnitBase = _occupier(point)
	ops.forward.tick(ForwardBases.HOLD)
	assert(ops.forward.lost(point, "") and not ops.industry.outpost_at(point).is_empty())
	ops.destroy(intruder, "")
	for bot: UnitBase in ops.units.duplicate():
		if bot.faction.is_empty() and bot.pos.distance_to(point) <= 23.0:
			ops.destroy(bot, "")
	ops.vision.refresh()
	assert(not ops.vision.sees(point) and ai.advice("defense").point != point)
	var observer: UnitBase = ops.spawn("VanguardRover", game._nearest(point + Vector2.LEFT * 16.0))
	ops.vision.refresh()
	ops._contacts()
	ai.tick(1.0)
	var tip: Dictionary = ai.advice("defense")
	assert(tip.point == point and tip.text.contains("retake") and tip.text.length() < 36)
	ops.menu = "advisor"
	game.hud.guides = [ai.advice("harvest"), tip]
	game.hud._choose(FieldHUD.AIDES.find("defense"))
	assert(game.focus == point and game.hud.guidance.point == point)
	assert(observer.state == "IDLE" and ops.forward.target.is_empty() and ops.squad.members == [game.rover])
	ops.destroy(observer, "")
	ops.vision.refresh()
	assert(ai.advice("defense").point != point)
	return true


func _local() -> bool:
	assert(_new())
	var enemy: UnitBase = ops.spawn("VanguardRover", game._nearest(Vector2(-12, 16)), "peer")
	ops.vision.refresh()
	ai.tick(1.0)
	assert(ops.units[1].state == "IDLE" and ops.units[2].state == "IDLE")
	enemy.pos = game._nearest(Vector2(-9, 11))
	ai.tick(1.0)
	var guard: UnitBase = ops.units[1] if ai.is_responding(ops.units[1]) else ops.units[2]
	assert(guard.focus_target == enemy and ai.is_responding(guard))
	assert(ai.is_responding(ops.units[1]) != ai.is_responding(ops.units[2]))
	ai.set_paused(true)
	assert(guard.state == "IDLE" and not ai.is_responding(guard) and ai.enabled.defense)
	ai.tick(2.0)
	assert(guard.state == "IDLE")
	ai.set_paused(false)
	ai.tick(1.0)
	assert(ai.is_responding(guard))
	ops.select_unit(guard)
	ai.tick(1.0)
	assert(ai.is_responding(guard))
	assert(guard.travel(Vector2(15, 5), "MOVE"))
	ai.set_paused(true)
	assert(guard.state == "MOVE" and not guard.path.is_empty())
	guard.holding = true
	assert(ai.redeploy(guard) == "Intercept hostile")
	assert(guard.state == "FOCUS" and guard.focus_target == enemy and not guard.holding)
	assert(not ai.is_responding(guard))
	ai.set_paused(false)
	ai.tick(1.0)
	ai.set_paused(true)
	assert(guard.state == "FOCUS" and guard.focus_target == enemy)
	return true


func _selected_defense() -> bool:
	assert(_new())
	var held: UnitBase = ops.spawn("VanguardRover", game._nearest(Vector2(3, -5)))
	held.holding = true
	var ordered: UnitBase = ops.spawn("VanguardRover", game._nearest(Vector2(6, 8)))
	assert(ordered.travel(Vector2(20, 10), "MOVE"))
	for i: int in 3:
		var defender: UnitBase = ops.units[i]
		defender.pos = game._nearest(CombatUnitAI.HOME + Vector2(18, i * 4))
		defender.align()
	ops.select_army()
	assert(ops.squad.members.size() == 5)
	for i: int in 3:
		var raider: UnitBase = ops.spawn("VanguardRover", game._nearest(CombatUnitAI.HOME + Vector2(-14, i * 3)), NetworkSim.EAST)
		raider.state = "ATTACK"
		raider.tactic = "Raid core"
		raider.objective = CombatUnitAI.HOME
	ops.vision.refresh()
	ai.tick(0.5)
	for i: int in 3:
		var guard: UnitBase = ops.units[i]
		assert(ai.is_responding(guard) and guard.focus_target != null and not guard.path.is_empty())
		assert(guard.pos.distance_to(guard.focus_target.pos) > 28.0)
	assert(held.holding and held.state == "IDLE" and ordered.state == "MOVE")
	ai.set_paused(true)
	assert(held.holding and ordered.state == "MOVE" and game.rover.state == "IDLE")
	ai.set_paused(false)
	ai.tick(0.5)
	assert(ai.is_responding(game.rover))
	assert(game.rover.travel(Vector2(14, 14), "MOVE"))
	ai.tick(0.5)
	assert(game.rover.state == "MOVE" and not ai.is_responding(game.rover))
	return true


func _pause_jobs() -> bool:
	assert(_new() and ai.upgrade() and ai.upgrade())
	ai.toggle("scout")
	ai.toggle("repair")
	ai.tick(1.0)
	var scout: UnitBase = ops.units[2]
	assert(scout.state == "SCOUT" and ai.is_responding(scout))
	ai.set_paused(true)
	assert(scout.state == "IDLE" and not ai.is_responding(scout))
	assert(ops.grid.place("SilicaRefinery", SOUTH))
	ops.grid.tick(21.0)
	ops.vision.refresh()
	var plant: BuildingBase = ops.grid.at(SOUTH)
	var crawler: UnitBase = ops.units.back()
	_run(2)
	assert(crawler.state == "IDLE" and scout.state == "IDLE" and plant.unstable)
	ai.toggle("harvest")
	assert(not ai.assign_harvest(crawler))
	ops.select_unit(crawler)
	assert(ai.redeploy(crawler).begins_with("Harvest"))
	var first: int = crawler.mine
	assert(ai.redeploy(crawler).begins_with("Harvest") and crawler.mine != first)
	_run(45)
	assert(crawler.state == "IDLE" and crawler.cargo == 0.0 and plant.unstable)
	ai.set_paused(false)
	ops.select_unit(game.rover)
	_run(3)
	assert(not plant.unstable and crawler.state in ["SEEK_SILICA", "HARVESTING"])
	return true


func _redeploy() -> bool:
	assert(_new())
	ops.expedition.known.clear()
	ai.set_paused(true)
	var bot: UnitBase = game.rover
	assert(bot.patrol_leg(PackedVector2Array([Vector2(7, 5), Vector2(9, -6)]), 0))
	bot.target = NetworkSim.EAST
	bot.holding = true
	assert(ai.redeploy(bot) == "Scout frontier")
	assert(bot.state == "SCOUT" and bot.target == "" and not bot.holding and bot.circuit.is_empty())
	var goal: Vector2 = bot.scout_goal
	assert(ai.redeploy(bot) == "Scout frontier" and bot.scout_goal != goal)
	assert(not ai.is_responding(bot))
	ops.select_group([])
	ai.set_paused(false)
	ai.tick(1.0)
	ai.set_paused(true)
	assert(bot.state == "SCOUT" and not bot.path.is_empty())
	var drone: UnitBase = ops.spawn("SkyCraneDrone", Vector2(3, 5))
	drone.holding = true
	ops.select_unit(drone)
	assert(not ai.redeploy(drone).is_empty() and drone.state == "MOVE" and not drone.holding)
	var enemy: UnitBase = ops.spawn("VanguardRover", Vector2(16, 5), NetworkSim.EAST)
	assert(ai.redeploy(enemy).is_empty())
	return true


func _expedition() -> bool:
	assert(_new())
	var cache: Vector2 = ops.expedition.nearest_known(game.rover.pos)
	var tip: Dictionary = ai.advice("scout")
	assert(cache.is_finite() and tip.point == cache and tip.text.contains("cache"))
	assert(tip.route[-1].distance_to(cache) <= Expedition.RADIUS)
	assert(ai.redeploy(game.rover) == "Recover cache" and game.rover.scout_goal == cache)
	assert(ai.redeploy(game.rover) == "Scout frontier" and game.rover.scout_goal != cache)
	game.rover.stop()
	var scout: UnitBase = ops.units[2]
	var guard: UnitBase = ops.spawn("VanguardRover", cache, NetworkSim.EAST)
	var spotter: UnitBase = ops.spawn("VanguardRover", game._nearest(cache + Vector2.UP * 14))
	ops.vision.refresh()
	ai.tick(1.0)
	assert(ops.spotted(guard) and ai.advice("scout").point != cache)
	ops.destroy(guard, "")
	ops.destroy(spotter, "")
	ops.vision.refresh()
	assert(ai.upgrade() and ai.upgrade())
	ai.toggle("scout")
	ai.tick(1.0)
	assert(ai.is_responding(scout) and scout.scout_goal == cache)
	_run(12.0)
	assert(ops.expedition.owners[0].is_empty())
	assert(_new())
	scout = ops.units[2]
	scout.pos = game._nearest(Vector2(130, 116))
	ops.vision.refresh()
	tip = ai.advice("scout")
	assert(tip.point.is_finite() and tip.point.x > 90 and tip.point.y > 80)
	assert(tip.route[0] == scout.pos and tip.route[-1] == tip.point)
	assert(ops.vision.explored(tip.point) and ai.redeploy(scout) == "Scout frontier")
	return true


func _ready() -> void:
	get_tree().quit(1)
	AudioSynth.muted = true
	assert(_tiers())
	assert(_harvest())
	assert(_defense())
	assert(_support())
	assert(_coordination())
	assert(_counter())
	assert(_local())
	assert(_selected_defense())
	assert(_pause_jobs())
	assert(_redeploy())
	assert(_expedition())
	for speed: int in [1, 4]:
		assert(_evacuation(speed, false) and _evacuation(speed, true))
	assert(_evacuation(1, true, true))
	print("AEGIS defense, pause, redeploy, upgrades, saves, hauling, crawler evacuation, patrol safety, repair, scouting, reinforcement and counters passed")
	get_tree().quit(0)
