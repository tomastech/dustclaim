class_name AllianceTest
extends Node

@onready var game: RelayField = $TacticalWorld
@onready var ops: FieldOperations = game.ops
@onready var setup: MatchSetup = game.setup


func _ready() -> void:
	get_tree().quit(1)
	if FileAccess.file_exists(GameState.SAVE_PATH) or FileAccess.file_exists(GameState.SAVE_PATH + ".tmp"):
		push_error("Checkpoint exists. Use an empty test directory.")
		return
	AudioSynth.muted = true
	game.open_setup()
	setup.paths[1].pressed.emit()
	setup.settings[1][7].pressed.emit()
	assert(setup.rules[0] == 3)
	setup.settings[0][4].pressed.emit()
	setup.seed_value = 173
	setup.start.pressed.emit()
	assert(CombatUnitAI.BASES.size() == 7 and GameState.map_size == 336)
	assert(Commanders.enemy_count() == 7 and GameState.mode == Commanders.Mode.FREE)
	assert(ops.patches.size() == 97 and ops.expedition.points.size() == 51)
	var paints: Array[Color] = []
	var personalities: Array[String] = []
	var styles: Array[String] = []
	for ip: String in Commanders.IPS:
		assert(ip in NetworkSim.nodes and Commanders.name_of(ip) in NetworkSim.nodes[ip].name)
		assert(Commanders.color(ip) not in paints and Commanders.personality(ip) not in personalities)
		assert(Commanders.strategy(ip) not in styles)
		paints.append(Commanders.color(ip))
		personalities.append(Commanders.personality(ip))
		styles.append(Commanders.strategy(ip))
		for other: String in Commanders.IPS:
			if other != ip:
				assert(not Commanders.allied(ip, other))
				assert(CombatUnitAI.BASES[ip].distance_to(CombatUnitAI.BASES[other]) > 120)
	game.open_setup()
	setup.formats[1].pressed.emit()
	assert(setup.roster and setup.groups == [1, 2, 1, 2, 1, 2, 1, 2])
	setup.links[7].pressed.emit()
	setup.start.pressed.emit()
	assert(GameState.mode == Commanders.Mode.TEAMS and Commanders.team(Commanders.IPS[6]) == 3)
	assert(Commanders.allied("", NetworkSim.WEST) and not Commanders.allied("", NetworkSim.EAST))
	assert(Commanders.enemy_count() == 4 and ops.vision.sees(CombatUnitAI.BASES[NetworkSim.WEST]))
	assert(not ops.battle._incoming(NetworkSim.WEST, 1))
	assert(not ops.battle._incoming(NetworkSim.EAST, 1, null, Commanders.IPS[2]))
	assert(GameState.save_game().begins_with("Saved"))
	game.open_setup()
	setup.formats[2].pressed.emit()
	setup.links[1].pressed.emit()
	setup.links[2].pressed.emit()
	setup.members[1].pressed.emit()
	setup.links[7].pressed.emit()
	setup.start.pressed.emit()
	assert(GameState.mode == Commanders.Mode.ALLIANCES and Commanders.enemy_count() == 5)
	assert(Commanders.allied("", NetworkSim.EAST) and Commanders.allied(NetworkSim.WEST, ""))
	assert(Commanders.allied(Commanders.IPS[6], NetworkSim.EAST) and not Commanders.allied(Commanders.IPS[6], ""))
	assert(not Commanders.allied(NetworkSim.WEST, NetworkSim.EAST))
	assert(ops.battle._incoming(NetworkSim.WEST, 1, null, NetworkSim.EAST))
	assert(ops.valid(JSON.parse_string(JSON.stringify(ops.snapshot()))))
	var ally: UnitBase = ops.spawn("VanguardRover", game._nearest(CombatUnitAI.HOME + Vector2(9, 0)), NetworkSim.EAST)
	assert(not ally.enemy() and not ops.battle.focus_fire(game.rover, ally))
	var health: float = ally.hp
	ops.battle._hit(ally, 20.0, "")
	assert(health == ally.hp and ops.advisor._contacts().is_empty())
	game.parser.submit("scan")
	game.parser.submit("crack " + NetworkSim.EAST)
	assert(game.parser.job.is_empty())
	assert(GameState.load_game().begins_with("Loaded"))
	assert(GameState.mode == Commanders.Mode.TEAMS and GameState.teams[7] == 3)
	game.parser.submit("new 2 89 confirm")
	assert(GameState.teams[7] == 3 and Commanders.allied("", NetworkSim.WEST))
	for ip: String in ops.battle.rivals:
		ops.battle.rivals[ip].looted = not Commanders.allied("", ip)
	assert(ops.battle._secured())
	assert(not GameState.start_game("Kinetix Corp", 22, 144, 7, 1))
	assert(not GameState.start_game("Kinetix Corp", 22, 192, 2, 1, true, 2, [], [2,0,0]))
	assert(GameState.bot_count == 7 and GameState.world_seed == 89)
	assert(DirAccess.remove_absolute(GameState.SAVE_PATH) == OK)
	print("Seven commanders, expanded resources, FFA, team editing, pacts, friendly fire and saves passed")
	get_tree().quit(0)
