class_name CombatTest
extends Node

@onready var game: RelayField = $TacticalWorld
var _reports: Array[Vector2i] = []


func _ready() -> void:
	get_tree().quit(1)
	AudioSynth.muted = true
	var parser: CommandParser = game.parser
	parser.submit("new 1 173 classic confirm")
	game.ops.opening.reset({}, false)
	parser.submit("ai off")
	var ops: FieldOperations = game.ops
	ops.advisor.set_paused(true)
	var war: CombatUnitAI = ops.battle
	war.core_breach.connect(func(cash: int, raw: int) -> void: _reports.append(Vector2i(cash, raw)))
	var ip: String = NetworkSim.EAST
	var rival: Dictionary = war.rivals[ip]
	parser.submit("scan")
	parser.submit("triangulate")
	parser.submit("inject_bomb turret_disable")
	parser.submit("crack " + ip)
	parser.submit("raid " + ip)
	assert(game.rover.path.is_empty() and war.revealed.is_empty())
	assert(rival.bomb.is_empty() and parser.job.is_empty())
	parser.submit("crack " + NetworkSim.SUNDIAL)
	parser._process(parser.duration)
	parser.submit("download cracker_v2.bin")
	parser._process(parser.duration)
	parser.submit("scrub_log")
	parser.submit("disconnect")
	parser.submit("crack " + ip)
	parser._process(parser.duration)
	assert(NetworkSim.current_ip == ip)
	parser.submit("triangulate")
	assert(ip in war.revealed and war.rendered.has(ip))
	assert(ops.grid.center(NetworkSim.coordinates(ip)) == CombatUnitAI.BASES[ip])
	parser.submit("inject_bomb turret_disable")
	parser.submit("scrub_log")
	parser.submit("disconnect")
	assert(war.retaliate.is_empty() and rival.bomb == "turret_disable" and rival.active.is_empty())

	var credits: int = GameState.credits
	var treasury: int = rival.credits
	parser.submit("raid " + ip)
	assert(game.rover.target == ip and not game.rover.path.is_empty())
	game._process(0.25)
	assert(_restore_snapshot())
	rival = war.rivals[ip]
	assert(game.rover.state == "RAID" and not game.rover.path.is_empty())
	var restored_hit: bool = false
	for frame: int in 1500:
		game.rover.advance(0.05)
		GameState.rover = game.rover.pos
		game.rover.cooldown = maxf(0.0, game.rover.cooldown - 0.05)
		war.combat(game.rover, 0.05)
		war._defenses(0.05)
		if not restored_hit and game.rover.timer == 1.0:
			assert(_restore_snapshot() and game.rover.timer == 1.0)
			rival = war.rivals[ip]
			restored_hit = true
		if rival.looted:
			break
	assert(restored_hit and rival.looted and rival.cooldown > 0 and game.rover.state == "RETURN")
	assert(rival.bomb.is_empty() and rival.active == "turret_disable" and rival.effect > 0)
	assert(game.rover.hp == game.rover.maximum)
	assert(game.rover.pos.distance_to(CombatUnitAI.BASES[ip]) < 11.5)
	assert(GameState.credits == credits + 600 and rival.credits == treasury - 600)
	var rally: Vector2 = game.rover.path[-1]
	assert(rally.distance_to(CombatUnitAI.RALLY) < 7)
	assert(_restore_snapshot())
	rival = war.rivals[ip]
	assert(game.rover.state == "RETURN" and not game.rover.path.is_empty())
	parser.submit("raid " + ip)
	assert(game.rover.target.is_empty())
	for frame: int in 1500:
		game.rover.advance(0.05)
		GameState.rover = game.rover.pos
		if game.rover.path.is_empty():
			break
	assert(game.rover.path.is_empty() and game.rover.pos.distance_to(rally) < 1)

	var pad: Vector2i = Vector2i(22, 32)
	assert(ops.grid.place("Foundation", pad) and ops.grid.place("PulseTurret", pad))
	ops.grid.tick(15.0)
	var turret: BuildingBase = ops.grid.at(pad)
	var enemy: UnitBase = ops.spawn("VanguardRover", turret.world_pos + Vector2(-7, 0), ip)
	war.tick(0.05)
	var damage: float = GameState.units_buildings.buildings.PulseTurret.damage
	assert(turret.powered and is_equal_approx(enemy.hp, enemy.maximum - damage * ops.expedition.armor(enemy)))
	assert(not war.shots.is_empty() and war.shots[-1].a == turret.world_pos)
	var spectre: UnitBase = ops.spawn("SpectreSaboteur", enemy.pos + Vector2(0, 4))
	war.combat(spectre)
	assert(not enemy.hostile() and enemy.flipped == spectre.config.scramble_seconds)
	ops.select_unit(enemy)
	ops.hold()
	assert(enemy.holding)
	ops.tick(enemy.flipped)
	assert(enemy.hostile() and not enemy.holding and enemy not in ops.squad.members)
	ops.destroy(enemy, "")

	var blueprints: Array[String] = ["skycrane_t3.bp", "lift.bp", "shell.bp"]
	for blueprint: String in blueprints:
		assert(GameState.secure_blueprint(blueprint))
	assert(not GameState.secure_blueprint("extra.bp"))
	GameState.credits = 101
	GameState.raw_silica = 19
	var raider: UnitBase = ops.spawn("VanguardRover", CombatUnitAI.HOME + Vector2(0, -9), ip)
	var wing: UnitBase = ops.spawn("VanguardRover", CombatUnitAI.HOME + Vector2(0, -8), ip)
	for bot: UnitBase in [raider, wing]:
		RaidPlan.new(ops, bot.faction).order(bot, 0)
	for shot: int in range(3):
		raider.cooldown = 0
		war.combat(raider)
	assert(raider.state == "PATROL" and GameState.credits == 26 and GameState.raw_silica == 5)
	assert(_reports == [Vector2i(75, 14)] and game.notice.contains("−75 CR · −14 silica"))
	var invalid: Dictionary = war.snapshot()
	invalid.lost_silica = -1
	assert(not war.valid(invalid))
	war.combat(ops.units.back())
	assert(ops.units.back().timer == 1.0)
	assert(_restore_snapshot())
	rival = war.rivals[ip]
	var partner: UnitBase = ops.units.back()
	assert(partner.hostile() and partner.timer == 1.0)
	for shot: int in range(2):
		partner.cooldown = 0
		war.combat(partner)
	assert(partner.state == "PATROL" and GameState.credits == 26 and GameState.raw_silica == 5)
	assert(_reports == [Vector2i(75, 14)] and war.snapshot().lost_silica == 14)
	assert(GameState.vaulted_blueprints == blueprints)
	var units: int = rival.units
	var balance: int = rival.credits
	assert(not ops.industry.has(ip, "BotFoundry"))
	war.tick(CombatUnitAI.PERIOD - war.clock + 0.1)
	assert(war.turn == 1 and rival.units == units and rival.active.is_empty())
	assert(rival.train == 0 and rival.credits == balance)
	assert(war.credit_floor == 0 and war.silica_floor == 0)
	for rate: int in [1, 4]:
		_core_waves(rate)
	print("Combat integration, defended core and per-wave loss totals at both speeds passed")
	get_tree().quit(0)


func _core_waves(rate: int) -> void:
	assert(GameState.start_game("Kinetix Corp", 173, 192, 2, 1, false))
	var ops: FieldOperations = game.ops
	ops.opening.reset({}, false)
	ops.advisor.set_paused(true)
	ops.speed = rate
	for bot: UnitBase in ops.units:
		bot.pos = CombatUnitAI.HOME + Vector2(25, 24)
		bot.align()
	var stocks: Array[Vector2i] = [Vector2i(101, 19), Vector2i(1, 19), Vector2i(1, 1), Vector2i(501, 61), Vector2i(401, 0)]
	var losses: Array[Vector2i] = [Vector2i(75, 14), Vector2i(0, 14), Vector2i.ZERO, Vector2i(320, 40), Vector2i(160, 0)]
	for i: int in stocks.size():
		_reports.clear()
		ops.recovering = 0.0
		GameState.credits = stocks[i].x
		GameState.raw_silica = stocks[i].y
		var attackers: Array[UnitBase] = []
		for slot: int in (2 if i in [0, 3] else 1):
			var bot: UnitBase = ops.spawn("VanguardRover", CombatUnitAI.HOME + Vector2(slot * 8 - 4, -8), NetworkSim.EAST)
			RaidPlan.new(ops, bot.faction).order(bot, slot)
			attackers.append(bot)
		for frame: int in 144 / rate:
			game._process(1.0 / 60.0)
		assert(_reports.size() == (2 if i == 3 else 1) and _reports.back() == losses[i])
		assert(Vector2i(GameState.credits, GameState.raw_silica) == stocks[i] - losses[i])
		assert(game.notice.contains(CombatUnitAI.core_loss(losses[i].x, losses[i].y)) and "−0" not in game.notice)
		assert(not ops.battle.snapshot().has("lost_credits") and ops.history.scars.is_empty())
		for bot: UnitBase in attackers:
			ops.destroy(bot, "")
	_reports.clear()
	var blocked: UnitBase = ops.spawn("VanguardRover", CombatUnitAI.HOME + Vector2.UP * 8, NetworkSim.EAST)
	RaidPlan.new(ops, blocked.faction).order(blocked, 0)
	ops.battle.combat(blocked, 0.05)
	assert(blocked.timer == 1.0 and _reports.is_empty())
	ops.destroy(blocked, "")
	ops.battle.tick(0.05)
	assert(_reports == [Vector2i.ZERO] and game.notice == "Core defended / No resources lost.")


func _restore_snapshot() -> bool:
	var data: Dictionary = JSON.parse_string(JSON.stringify(game.ops.snapshot()))
	if not game.ops.valid(data):
		return false
	game.ops.reset(data)
	return true
