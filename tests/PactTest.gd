class_name PactTest
extends Node

@onready var game: RelayField = $TacticalWorld
@onready var ops: FieldOperations = game.ops
@onready var war: CombatUnitAI = ops.battle


func _bot_truce(east: String, west: String) -> bool:
	game.parser.submit("new 1 173 classic confirm")
	assert(not PactChange.set_pair(ops, east, east, true))
	assert(not PactChange.set_pair(ops, east, Commanders.IPS[4], true))
	war.blind_source = east
	war.blind = 7.0
	assert(PactChange.set_pair(ops, east, "", true))
	assert(war.blind_source.is_empty() and war.blind == 0.0)
	war.reveal(west)
	ops.select_army()
	assert(ops.allies.strike(east, west) and ops.allies._joint(west))
	assert(war._incoming(west, 1, null, east))
	var attacker: UnitBase = ops.units[-1]
	var point: Vector2 = Vector2(18, 36)
	ops.industry.take_outpost(west, point, 900.0)
	var occupier: UnitBase = ops.spawn("VanguardRover", game._nearest(point + Vector2.UP * 7.0), east)
	assert(war._advance_front(occupier, point))
	ops.forward.tick(2.0)
	ops.allies.tick(1.0)
	assert(ops.forward.threat_at(point) == east and east in ops.allies.requests)
	var source: Dictionary = war.rivals[west]
	var victim: Dictionary = war.rivals[east]
	source.last = east
	source.priority = NetworkSim.home_ip
	source.bomb = "turret_disable"
	victim.priority = west
	victim.active = "radar_blind"
	victim.effect_source = west
	victim.effect = 7.0
	assert(PactChange.set_pair(ops, west, east, true))
	assert(not ops.allies._joint(west) and ops.allies.requests.is_empty())
	assert(attacker.state == "PATROL" and occupier.state == "PATROL" and ops.forward.threat_at(point) == "")
	assert(source.last == "" and victim.priority == "" and victim.active == "" and not victim.has("effect_source"))
	assert(game.rover.target == west and source.priority == NetworkSim.home_ip and source.bomb == "turret_disable")
	assert(not war._incoming(east, 1, null, west))
	assert(GameState.save_game().begins_with("Saved") and GameState.load_game().begins_with("Loaded"))
	assert(Commanders.allied(east, west) and Commanders.allied("", east) and not Commanders.allied("", west))
	assert(PactChange.set_pair(ops, east, west, false))
	return not Commanders.allied(west, east) and Commanders.allied("", east) and ops.valid(ops.snapshot())


func _ready() -> void:
	get_tree().quit(1)
	if FileAccess.file_exists(GameState.SAVE_PATH) or FileAccess.file_exists(GameState.SAVE_PATH + ".tmp"):
		push_error("Checkpoint exists. Use an empty test directory.")
		return
	AudioSynth.muted = true
	var east: String = NetworkSim.EAST
	var west: String = NetworkSim.WEST
	game.parser.submit("new 1 173 classic confirm")
	assert(not PactChange.set_ally(ops, NetworkSim.SUNDIAL, true))
	assert(not PactChange.set_ally(ops, east, false) and GameState.mode == Commanders.Mode.FREE)
	NetworkSim.connect_root(east, [])
	game.parser.submit("proxy")
	game.parser.submit("triangulate")
	game.parser.submit("inject_bomb turret_disable")
	game.parser.submit("raid " + east)
	assert(game.rover.target == east)
	var rival: Dictionary = war.rivals[east]
	rival.last = NetworkSim.home_ip
	rival.priority = NetworkSim.home_ip
	war.retaliate[east] = 3.0
	assert(war._incoming(east, 1))
	var attacker: UnitBase = ops.units[-1]
	var post: Vector2 = Vector2(18, 36)
	assert(ops.grid.establish_outpost(ops.grid.cell_at(post), 891.0))
	var occupier: UnitBase = ops.spawn("VanguardRover", game._nearest(post + Vector2.UP * 7.0), east)
	assert(war._advance_front(occupier, post))
	ops.forward.tick(2.0)
	assert(ops.forward.threat_at(post) == east)
	var third_party: UnitBase = ops.spawn("VanguardRover", CombatUnitAI.BASES[east] + Vector2(7, 0), east)
	assert(war._raid_rival(third_party, CombatUnitAI.BASES[west], 0))
	ops.spawn("VanguardRover", ops.expedition.points[3], east)
	assert(PactChange.set_ally(ops, east, true))
	assert(NetworkSim.current_ip == NetworkSim.home_ip and NetworkSim.nodes[east].running_daemons.is_empty())
	assert(rival.bomb == "" and rival.last == "" and rival.priority == "" and east not in war.retaliate)
	assert(game.rover.target == "" and game.rover.state == "IDLE" and attacker.state == "PATROL")
	assert(ops.forward.threat_at(post) == "" and occupier.state == "PATROL")
	assert(third_party.tactic == CombatUnitAI.RIVAL_RAID and third_party.state == "ATTACK")
	assert(ops.vision.sees(CombatUnitAI.BASES[east]) and ops.expedition._models[3].visible)
	assert(ops.expedition.owners[3] == "-")
	assert(GameState.save_game().begins_with("Saved"))
	assert(PactChange.set_ally(ops, east, false))
	assert(not ops.vision.sees(CombatUnitAI.BASES[east]) and not ops.expedition._models[3].visible)
	assert(GameState.load_game().begins_with("Loaded"))
	assert(not GameState.generated and CombatUnitAI.HOME == CombatUnitAI.DEFAULT_HOME and Commanders.allied("", east))

	assert(GameState.start_game("Kinetix Corp", 173, 192, 4, 1, true, Commanders.Mode.TEAMS, [1, 2, 1, 2, 1]))
	war.rivals[east].looted = true
	assert(PactChange.set_ally(ops, east, true))
	war.rivals[Commanders.IPS[2]].looted = true
	assert(war._secured())
	war.won = true
	assert(PactChange.set_ally(ops, west, false))
	assert(not war.won and not war._secured())
	assert(GameState.save_game().begins_with("Saved") and GameState.load_game().begins_with("Loaded"))
	assert(GameState.mode == Commanders.Mode.ALLIANCES and war.rivals[east].looted)
	assert(Commanders.allied("", east) and not Commanders.allied("", west))
	assert(Commanders.allied(west, Commanders.IPS[3]) and Commanders.allied(east, Commanders.IPS[2]))
	assert(not Commanders.allied("", Commanders.IPS[2]) and Commanders.allied("", Commanders.IPS[3]))
	assert(_bot_truce(east, west))
	assert(DirAccess.remove_absolute(GameState.SAVE_PATH) == OK)
	print("Live pacts, bilateral ceasefire, shared vision, team pairs and both checkpoint layouts passed")
	get_tree().quit(0)
