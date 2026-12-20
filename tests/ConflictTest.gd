class_name ConflictTest
extends Node

@onready var game: RelayField = $Main
@onready var ops: FieldOperations = game.ops
@onready var war: CombatUnitAI = ops.battle


func _raider(ip: String) -> UnitBase:
	for bot: UnitBase in ops.units:
		if bot.faction == ip and war._contesting(bot):
			return bot
	return null


func _approach(bot: UnitBase) -> void:
	for step: int in range(300):
		bot.cooldown = maxf(0.0, bot.cooldown - 0.1)
		bot.advance(0.1)
		war.combat(bot, 0.1)
		if war.occupying(bot) or bot.state != "ATTACK":
			return


func _ready() -> void:
	get_tree().quit(1)
	AudioSynth.muted = true
	var east: String = NetworkSim.EAST
	var west: String = NetworkSim.WEST
	var point: Vector2 = Vector2(26, 34)
	var guard: UnitBase = ops.spawn("VanguardRover", point, east)
	guard.patrol = 1
	var ally: UnitBase = ops.spawn("CrawlerHarvester", point + Vector2.RIGHT, east)
	var rival: UnitBase = ops.spawn("CrawlerHarvester", point + Vector2(5, 0), west)
	war.combat(guard, 0.05)
	assert(ally.hp == ally.maximum and rival.hp < rival.maximum and war.shots.is_empty())
	guard.flipped = 4.0
	guard.cooldown = 0.0
	war.combat(guard, 0.05)
	assert(ally.hp < ally.maximum)
	guard.flipped = 0.0
	var player: UnitBase = ops.spawn("VanguardRover", point - Vector2(4, 0))
	ops.vision.refresh()
	var route: PackedVector2Array = [point + Vector2(12, 0)]
	player.path = route.duplicate()
	for order: String in ["CIRCUIT", "GUARD", "OCCUPY", "CAPTURE"]:
		player.state = order
		player.cooldown = 0.0
		war.combat(player, 0.05)
		assert(player.engaging and player.state == order and player.path == route)
	assert(not war.shots.is_empty() and guard.hp < guard.maximum)
	for bot: UnitBase in [guard, ally, rival]:
		ops.destroy(bot, "")
	war.combat(player, 0.05)
	assert(not player.engaging and player.path == route)
	var intruder: UnitBase = ops.spawn("VanguardRover", CombatUnitAI.BASES[west] + Vector2(8, 0), east)
	war._defenses(0.05)
	assert(intruder.hp < intruder.maximum and west not in war.revealed)
	assert(war._field_route(intruder, CombatUnitAI.CIRCUITS[east][0], "PATROL"))
	var previous: Vector2 = intruder.pos
	for waypoint: Vector2 in intruder.path:
		var closest: Vector2 = Geometry2D.get_closest_point_to_segment(CombatUnitAI.HOME, previous, waypoint)
		assert(closest.distance_to(CombatUnitAI.HOME) > 33.0)
		previous = waypoint
	war.reveal(west)
	assert(war.rendered[west].get_node("RivalCore").team == 4)

	game.parser.submit("new 1 173 classic confirm")
	ops.advisor.set_paused(true)
	for frame: int in range(145 * 20):
		game._process(0.05)
		if not ops.industry.outpost(west).is_empty() and not ops.industry.outpost(east).is_empty() and ops.industry.guarding_site(ops.industry.outpost(west)) and war._guard_count(east) >= 3:
			break
	assert(not _raider(east) and not _raider(west))
	assert(not ops.industry.outpost(west).is_empty() and not ops.industry.outpost(east).is_empty())
	war.tick(war.peace_left() - 0.25)
	assert(not war._expedition(east) and not _raider(east))
	war.tick(0.5)
	var raider: UnitBase = _raider(east)
	assert(raider and raider.siege.ip == west and war._guard_count(east) >= 2)
	var saved: Dictionary = JSON.parse_string(JSON.stringify(ops.snapshot()))
	assert(ops.valid(saved))
	var destination: Vector2 = raider.objective
	ops.reset(saved)
	game._rebuild_grid()
	war._replan(true)
	raider = _raider(east)
	assert(raider and raider.objective == destination and not raider.path.is_empty())
	saved.battle.rivals[east].expedition = -1
	assert(not ops.valid(saved))
	var mine: Dictionary = ops.industry.outpost_at(destination)
	var tower: Dictionary = ops.industry.guard_site(mine)
	assert(tower.code == "PulseTurret" and raider.siege.pos == tower.pos and not war.occupying(raider))
	raider.pos = game._nearest(tower.pos + Vector2(0, 7))
	war._defenses(2.0)
	assert(raider.hp < raider.maximum)
	for shot: int in range(10):
		raider.cooldown = 0.0
		war.combat(raider, 1.0)
		if tower.hp <= 0.0:
			break
	assert(tower.hp == 0.0 and raider.tactic == CombatUnitAI.BREAK_MINE)
	war.resume_attack(raider)
	_approach(raider)
	assert(war.occupying(raider) and war.claim_point(raider) == destination and mine.hp == mine.maximum)
	ops.industry.damage(mine, mine.hp)
	assert(ops.industry.outpost_at(destination).is_empty() and raider.state == "PATROL" and not war.occupying(raider))
	var hauler: UnitBase = ops.industry._worker(west)
	var treasury: int = war.rivals[east].credits
	var credits: int = GameState.credits
	raider.pos = hauler.pos + Vector2(0.1, 0)
	raider.cooldown = 0.0
	hauler.hp = 1.0
	hauler.cargo = 17.0
	war.combat(raider, 0.05)
	assert(hauler not in ops.units and war.rivals[east].credits == treasury + 51 and GameState.credits == credits)

	game.parser.submit("new 1 173 classic confirm")
	war.rivals[east].units = 0
	war.tick(war.peace_left())
	point = Vector2(18, 36)
	var pad: Vector2i = ops.grid.cell_at(point)
	var flank: Vector2i = pad + Vector2i(3, 0)
	assert(ops.grid.place("GeothermalTap", Vector2i(22, 32)) and ops.grid.establish_outpost(pad))
	assert(ops.forward.objective(east).is_empty())
	ops.grid.tick(21.0)
	assert(ops.grid.place("Foundation", flank) and ops.grid.place("PulseTurret", flank))
	ops.grid.tick(9.0)
	assert(ops.forward.guard(east, point) == ops.grid.center(flank))
	var nearer: Vector2 = Vector2(34, -6)
	ops.industry.take_outpost(west, nearer, 1200.0)
	assert(ops.forward.objective(east).pos == nearer)
	ops.forward._record(point, east, "")
	assert(ops.forward.lost(point, east) and ops.forward.objective(east).pos == point)
	for i: int in range(3):
		guard = ops.spawn("VanguardRover", game._nearest(point + Vector2(15 + i * 4, -4)), east)
		guard.patrol = i
		guard.state = "PATROL"
		if i == 1:
			assert(not war._expedition(east))
	assert(war._expedition(east))
	raider = _raider(east)
	assert(raider and raider.tactic == CombatUnitAI.BREAK_GUARD and war.claim_point(raider) == point)
	_approach(raider)
	assert(ops.grid.at(flank) == null and war.occupying(raider))
	var plant: BuildingBase = ops.grid.at(pad)
	var defender: UnitBase = ops.spawn("VanguardRover", raider.pos + Vector2.RIGHT)
	raider.cooldown = 0.0
	war.combat(raider, 0.05)
	ops.forward.tick(ForwardBases.HOLD)
	assert(defender.hp < defender.maximum and plant.hp == plant.max_hp and ops.forward.holds[point].contested)
	ops.destroy(defender, "")
	ops.forward.tick(ForwardBases.HOLD)
	assert(ops.industry.outpost_at(point).ip == east and raider.state == "PATROL")
	assert(not ops.forward.lost(point, east) and war.claim_point(raider) == Vector2.INF and not war.occupying(raider))
	print("Rival teams, patrols, fog, conversion, funded expeditions, cargo, defense and outpost capture passed")
	get_tree().quit(0)
