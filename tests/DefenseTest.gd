class_name DefenseTest
extends Node

@onready var game: RelayField = $TacticalWorld
@onready var ops: FieldOperations = game.ops
@onready var war: CombatUnitAI = ops.battle
@onready var defense: SignalDefense = ops.defense


func _new() -> void:
	game.parser.submit("new 1 173 classic confirm")
	GameState.credits = 5000


func _build(code: String) -> BuildingBase:
	var pad: Vector2i = Vector2i(22, 32)
	ops.grid.place("Foundation", pad)
	ops.grid.place(code, pad)
	ops.grid.tick(30.0)
	return ops.grid.at(pad)


func _raid(ip: String) -> void:
	war._decision(ip, {"target_ip": NetworkSim.home_ip, "action": "hack_and_scrub"})


func _standing() -> void:
	_new()
	_build("RadarArray")
	war._opening = 0.0
	var orders: AegisStandingOrders = ops.advisor.standing
	orders.set_cyber("counter")
	orders.reserve = 400
	GameState.credits = 520
	_raid(NetworkSim.EAST)
	assert(defense.response() == "decoy")
	defense.tick(SignalDefense.WARNING - 5.0)
	assert(GameState.credits == 400 and NetworkSim.EAST in war.revealed and defense.source.is_empty())
	defense.tick(SignalDefense.COOLDOWN)
	GameState.credits = 519
	assert(defense.response() == "guard")
	GameState.credits = 520
	orders.set_avoid(defense.source, true)
	assert(defense.response() == "guard")
	orders.set_avoid(defense.source, false)
	ops.advisor.set_priority("aggression", 0)
	assert(defense.response() == "guard")
	GameState.credits = 449
	ops.advisor.warnings.refresh()
	assert(defense.response().is_empty() and ops.advisor.warnings.key == 6)
	defense.tick(SignalDefense.WARNING)
	assert(defense.outage > 0 and GameState.credits == 449)
	GameState.credits = 490
	orders.set_cyber("off")
	defense.tick(1.0)
	assert(defense.outage > 0 and GameState.credits == 490)
	orders.set_cyber("guard")
	defense.tick(1.0)
	assert(defense.outage == 0 and GameState.credits == 400)


func _ready() -> void:
	get_tree().quit(1)
	AudioSynth.muted = true
	_new()
	var east: String = NetworkSim.EAST
	var other: String = NetworkSim.WEST
	assert(defense.valid({}) and not defense.valid([]))
	assert(not defense.auto_guard and defense.cooldown > 0.0)
	_raid(east)
	defense.tick(1.0)
	assert(defense.source == "")
	war._opening = 0.0
	defense.tick(1.0)
	assert(defense.source == "")
	var array: BuildingBase = _build("RadarArray")
	assert(array.code == "RadarArray" and war.radar())
	defense.tick(defense.cooldown)
	assert(defense.kind == "radar" and defense.warning == SignalDefense.WARNING)
	var origin: String = defense.source
	assert(origin in NetworkSim.trace())
	_raid(other if origin == east else east)
	assert(defense.source == origin and war.radar())
	var saved: Dictionary = JSON.parse_string(JSON.stringify(ops.snapshot()))
	assert(ops.valid(saved))
	saved.defense.outage = 1.0
	assert(not ops.valid(saved))
	saved.defense.outage = 0.0
	ops.reset(saved)
	assert(defense.source == origin and defense.warning == SignalDefense.WARNING)
	var credits: int = GameState.credits
	game.parser.submit("repair")
	assert(GameState.credits == credits and defense.warning > 0.0)
	ops.paused = true
	defense.tick(SignalDefense.WARNING)
	assert(defense.warning == SignalDefense.WARNING)
	ops.paused = false
	defense.tick(SignalDefense.WARNING)
	assert(defense.offline("radar") and not war.radar())
	assert(defense.outage == SignalDefense.DURATION)
	game.parser.submit("guard")
	assert(GameState.credits == credits and defense.outage > 0.0)
	game.parser.submit("repair")
	assert(war.radar() and GameState.credits == credits - SignalDefense.REPAIR_COST)
	_raid(east)
	defense.tick(SignalDefense.COOLDOWN - 1.0)
	assert(defense.source == "")
	defense.tick(1.0)
	assert(defense.source == east)
	GameState.credits = SignalDefense.DECOY_COST - 1
	game.parser.submit("decoy")
	assert(defense.source == east and GameState.credits == SignalDefense.DECOY_COST - 1)
	GameState.credits = 2000
	var wave: float = war.rivals[east].wave
	game.parser.submit("decoy")
	assert(east in war.revealed and east in NetworkSim.known)
	assert(war.rivals[east].wave == wave + SignalDefense.DELAY)
	assert(GameState.credits == 2000 - SignalDefense.DECOY_COST)
	game.parser.submit("decoy")
	assert(GameState.credits == 2000 - SignalDefense.DECOY_COST)
	defense.tick(SignalDefense.COOLDOWN)
	PactChange.set_truce(ops, "", defense.source, true)
	assert(defense.source == "" and defense.cooldown == SignalDefense.COOLDOWN)
	defense.tick(SignalDefense.COOLDOWN)
	assert(defense.source != "" and not Commanders.peaceful("", defense.source))
	assert(PactChange.set_ally(ops, defense.source, true))
	assert(defense.source == "")
	defense.tick(SignalDefense.COOLDOWN)
	assert(defense.source == "")

	_new()
	var turret: BuildingBase = _build("PulseTurret")
	assert(turret.code == "PulseTurret" and turret.powered)
	war._opening = 0.0
	_raid(east)
	assert(defense.source == east and defense.kind == "turrets")
	defense.tick(SignalDefense.WARNING)
	var foe: UnitBase = ops.spawn("VanguardRover", turret.world_pos + Vector2.RIGHT * 5.0, east)
	var hp: float = foe.hp
	ops.vision.refresh()
	war._defenses(0.1)
	assert(foe.hp == hp)
	defense.tick(SignalDefense.DURATION)
	war._defenses(0.1)
	assert(foe.hp < hp)

	_new()
	var plant: BuildingBase = _build("BotFoundry")
	assert(plant.code == "BotFoundry")
	ops.train("VanguardRover", plant)
	war._opening = 0.0
	defense.tick(0.1)
	defense.tick(SignalDefense.WARNING)
	assert(defense.offline("foundry") and not ops.orders.is_empty())
	assert(is_inf(ops.training_eta()) and not ops.training_hold().is_empty())
	var seconds: float = ops.orders.front().time
	ops._industry(1.0)
	assert(ops.orders.front().time == seconds and ops.training_progress() == 0.0)
	defense.tick(SignalDefense.DURATION)
	assert(ops.training_hold().is_empty() and ops.training_eta() == seconds / GameState.foundry_speed)
	ops._industry(1.0)
	assert(ops.orders.front().time < seconds)
	ops.advisor.set_autoplay(true)
	assert(defense.auto_guard)
	defense.tick(SignalDefense.COOLDOWN)
	credits = GameState.credits
	ops.advisor.set_paused(true)
	defense.tick(SignalDefense.WARNING - 5.0)
	assert(defense.warning == 5.0 and GameState.credits == credits)
	ops.advisor.set_paused(false)
	GameState.credits = ops.advisor.standing.reserve + SignalDefense.GUARD_COST - 1
	defense.tick(1.0)
	assert(defense.warning == 4.0)
	GameState.credits += 1
	defense.tick(1.0)
	assert(defense.source == "" and GameState.credits == ops.advisor.standing.reserve)
	game.parser.submit("watch")
	assert(not defense.auto_guard)
	var prefs: Dictionary = JSON.parse_string(JSON.stringify(defense.snapshot()))
	assert(defense.valid(prefs))
	defense.reset(prefs)
	ops.advisor.set_autoplay(false)
	ops.advisor.set_autoplay(true)
	assert(not defense.auto_guard)
	game.parser.submit("watch")
	ops.advisor.set_autoplay(false)
	assert(defense.auto_guard)
	_standing()
	print("Signal defense integration passed")
	get_tree().quit(0)
