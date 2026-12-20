class_name CeasefireTest
extends Node

@onready var game: RelayField = $TacticalWorld
@onready var ops: FieldOperations = game.ops
@onready var war: CombatUnitAI = ops.battle


func _ready() -> void:
	get_tree().quit(1)
	AudioSynth.muted = true
	game.parser.submit("new 1 173 classic confirm")
	var east: String = NetworkSim.EAST
	var west: String = NetworkSim.WEST
	war.rivals[west].looted = true
	war.reveal(east)
	war.raid(east)
	assert(game.rover.target == east and war._incoming(east, 1))
	var attacker: UnitBase = ops.units[-1]
	NetworkSim.connect_root(east, [])
	game.parser.submit("inject_bomb turret_disable")
	assert(war.rivals[east].bomb == "turret_disable")
	PactChange.set_truce(ops, east, "", true)
	assert(Commanders.truce(NetworkSim.home_ip, east) and not Commanders.allied(east, ""))
	assert(not war._secured() and not ops.allies.reinforce(east))
	assert(not ops.vision.sees(attacker.pos) and not ops.vision.sees(CombatUnitAI.BASES[east]))
	assert(attacker.state == "PATROL" and game.rover.target == "")
	assert(NetworkSim.current_ip == NetworkSim.home_ip and war.rivals[east].bomb == "")
	assert(not war._incoming(east, 1) and NetworkSim.home_ip not in war._opponents(east))
	var post: Vector2 = Vector2(18, 36)
	assert(ops.grid.establish_outpost(ops.grid.cell_at(post), 891.0))
	assert(not ops.forward.claimable(east, post) and ops.forward.claimable(west, post))
	var neutral: UnitBase = ops.spawn("VanguardRover", game.rover.pos + Vector2.UP, east)
	assert(not neutral.enemy() and not neutral.friendly() and not SquadOrders.available(neutral))
	assert(not war.focus_fire(game.rover, neutral) and war._target(neutral.pos, 3.0, east, true) == null)
	war.raid(east)
	assert(game.rover.target == "")
	assert(war._incoming(east, 1, null, west))
	PactChange.set_truce(ops, west, east, true)
	assert(war._opponents(east).is_empty() and not war._incoming(west, 1, null, east))
	assert(ops.valid(ops.snapshot()))
	PactChange.set_truce(ops, "", east, false)
	assert(neutral.enemy() and war.focus_fire(game.rover, neutral) and war._incoming(east, 1))
	assert(Commanders.truce(east, west) and PactChange.set_pair(ops, east, west, true))
	assert(Commanders.allied(east, west) and Commanders.truces.is_empty())
	print("Bilateral ceasefires, raid cancellation, fog, independent opponents and resumed combat passed")
	get_tree().quit(0)
