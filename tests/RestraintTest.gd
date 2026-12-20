class_name RestraintTest
extends Node

@onready var game: RelayField = $TacticalWorld
@onready var ops: FieldOperations = game.ops
@onready var ai: FieldAdvisor = ops.advisor


func _terminal() -> void:
	GameState.vaulted_blueprints.append("skycrane_t3.bp")
	NetworkSim.nodes[NetworkSim.home_ip].files["cracker_v2.bin"] = NetworkSim.nodes[NetworkSim.SUNDIAL].files["cracker_v2.bin"]
	NetworkSim.known.append(NetworkSim.EAST)
	NetworkSim.known.append(NetworkSim.WEST)
	game.terminal._refresh()
	game.field_view()
	ai.standing.set_avoid(NetworkSim.EAST, true)
	ai.standing.set_avoid(NetworkSim.WEST, true)
	ai.pilot._network(3)
	assert(game.parser.job.is_empty())
	ai.standing.set_avoid(NetworkSim.WEST, false)
	ai.pilot._network(3)
	assert(game.parser.job == "crack" and game.parser.argument == NetworkSim.WEST)
	ai.standing.set_avoid(NetworkSim.WEST, true)
	assert(game.parser.job.is_empty() and ai.pilot._link.is_empty())
	assert(ops.battle.revealed.is_empty())
	ai.standing.set_avoid(NetworkSim.WEST, false)
	game.parser.submit("crack " + NetworkSim.EAST)
	ai.standing.set_avoid(NetworkSim.EAST, false)
	ai.standing.set_avoid(NetworkSim.EAST, true)
	assert(game.parser.job == "crack" and game.parser.argument == NetworkSim.EAST)
	game.parser.submit("disconnect")


func _reserves() -> void:
	ops.battle.reveal(NetworkSim.EAST)
	ops.battle.reveal(NetworkSim.WEST)
	for i: int in 4:
		ops.spawn("VanguardRover", CombatUnitAI.RALLY + Vector2(3, i * 4), "")
	var home: BuildingBase = ops.grid.buildings[0]
	var available: int = ops.units.filter(func(bot: UnitBase) -> bool: return ai._idle(bot)).size()
	var squad: Array[UnitBase] = []
	ai.set_priority("defense", 3)
	ai.standing.set_guards(home, 2)
	assert(ai.garrisons.count(home) == 2)
	assert(ai.pilot.raid_reason(NetworkSim.WEST, squad).is_empty())
	assert(squad.size() == available - 2)
	assert(not squad.any(func(bot: UnitBase) -> bool: return ai.garrisons.assigned(bot)))
	ai.set_priority("defense", 1)
	ai.garrisons.release_all()
	squad.clear()
	assert(ai.pilot.raid_reason(NetworkSim.WEST, squad).is_empty())
	assert(squad.size() == available - 2)
	ai.standing.set_guards(home, 0)


func _raids() -> void:
	ai.pilot._attack()
	assert(ai.plans.pending.raid.ip == NetworkSim.WEST)
	assert(not ai.plans.redirect("raid", NetworkSim.EAST).is_empty())
	ai.standing.set_avoid(NetworkSim.WEST, true)
	assert("raid" not in ai.plans.pending)
	ai.pilot._attack()
	assert("raid" not in ai.plans.pending and "Standing orders" in ai.pilot.status)
	ai.plans.propose("raid", NetworkSim.EAST, "", Vector2i.ZERO, "Restored raid")
	assert(not ai.plans.approve("raid") and not ai.pilot.commit_raid(NetworkSim.EAST))
	ai.plans.drop("raid")
	ops.battle.raid(NetworkSim.EAST, [game.rover], true)
	assert(game.rover.target.is_empty())
	ai.standing.set_avoid(NetworkSim.WEST, false)
	ai.pilot._attack()
	assert(ai.plans.approve("raid"))
	var force: Array[UnitBase] = ops.units.filter(func(bot: UnitBase) -> bool: return bot.auto_raid)
	assert(force.size() >= 3)
	ops.battle.raid(NetworkSim.WEST, [force[0]])
	ai.standing.set_avoid(NetworkSim.WEST, true)
	assert(not Commanders.peaceful("", NetworkSim.WEST))
	assert(not force[0].auto_raid and force[0].target == NetworkSim.WEST)
	assert(not force[1].auto_raid and force[1].target.is_empty() and force[1].state == "RETURN")
	ops.battle.raid(NetworkSim.EAST, [game.rover])
	assert(game.rover.target == NetworkSim.EAST and not game.rover.auto_raid)
	assert(ai.autoplay and not ai.paused and ai.priorities.aggression == 3)


func _defense() -> void:
	ops.spawn("VanguardRover", game._nearest(CombatUnitAI.HOME + Vector2(10, 4)))
	var enemy: UnitBase = ops.spawn("VanguardRover", game._nearest(CombatUnitAI.HOME + Vector2(-12, 0)), NetworkSim.EAST)
	enemy.state = "ATTACK"
	enemy.objective = CombatUnitAI.HOME
	ops.vision.refresh()
	ai.tick(1.0)
	assert(ops.units.any(func(bot: UnitBase) -> bool: return bot.focus_target == enemy))
	assert(game.rover.target == NetworkSim.EAST)


func _ready() -> void:
	get_tree().quit(1)
	AudioSynth.muted = true
	assert(GameState.start_game("Kinetix Corp", 173, 192, 2, 1))
	ai.set_priority("trade", 0)
	ai.set_priority("aggression", 3)
	ai.set_autoplay(true)
	ops.battle._opening = 0
	_terminal()
	_reserves()
	_raids()
	_defense()
	print("AEGIS faction exclusions, garrison reserves, terminal ownership, selective recall and manual raids passed")
	get_tree().quit(0)
