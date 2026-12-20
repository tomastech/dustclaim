class_name ExpeditionTest
extends Node

@onready var game: RelayField = $TacticalWorld
@onready var ops: FieldOperations = game.ops
@onready var finds: Expedition = ops.expedition


func _new(seed_value: int) -> void:
	game.parser.submit("new 1 %d classic confirm" % seed_value)


func _run(seconds: float) -> void:
	for frame: int in roundi(seconds * 20.0):
		game._process(0.05)


func _ready() -> void:
	get_tree().quit(1)
	AudioSynth.muted = true
	_new(173)
	var sites: PackedVector2Array = finds.points.duplicate()
	assert(sites.size() == Expedition.COUNT and finds.known == [0])
	assert(finds.teams.values().count(GameState.syndicate) == 1)
	assert(finds.teams[NetworkSim.EAST] != finds.teams[NetworkSim.WEST])
	assert(finds.armor(game.rover) == 0.9 and finds.sensor(game.rover) == 0.0)
	for i: int in sites.size():
		assert(finds.reserved(sites[i]) and game._nearest(sites[i]) == sites[i])
		assert(finds.kinds.count(i % 3) == 8)
	_new(174)
	assert(finds.points != sites)
	_new(173)
	assert(finds.points == sites and ops.vision.coverage() < 4)
	game.hud.toggle_chart()
	game._click(game.hud._map(sites[0]), false)
	assert(not game.hud.expanded and not game.route.is_empty())
	_run(15)
	assert(finds.owners[0] == "" and not finds.reserved(sites[0]) and 0 not in finds.known)
	var credit: int = finds.kinds.find(0, 3)
	var point: Vector2 = sites[credit]
	var rival: UnitBase = ops.spawn("VanguardRover", point, NetworkSim.EAST)
	game.rover.pos = point + Vector2(2, 0)
	var treasury: int = ops.battle.rivals[NetworkSim.EAST].credits
	var cash: int = GameState.credits
	finds.tick(0.25)
	finds.resolve_pickups()
	assert(finds.owners[credit] == NetworkSim.EAST)
	assert(ops.battle.rivals[NetworkSim.EAST].credits == treasury + Expedition.PAYOUT and GameState.credits == cash)
	ops.destroy(rival, "")
	finds.tick(0.25)
	finds.resolve_pickups()
	assert(GameState.credits == cash and finds.owners[credit] == NetworkSim.EAST)
	for kind: int in [0, 1, 2]:
		var other: int = finds.kinds.find(kind, 10)
		game.rover.pos = sites[other]
		finds.tick(0.25)
		finds.resolve_pickups()
		assert(finds.owners[other] == "")
	assert(GameState.credits == cash + Expedition.PAYOUT and finds.mobility(game.rover) > 1.0 and finds.sensor(game.rover) >= 2.0)
	assert(not finds.known.is_empty())
	GameState.rover = game.rover.pos
	var saved: Dictionary = JSON.parse_string(JSON.stringify(ops.snapshot()))
	assert(ops.valid(saved))
	var invalid: Dictionary = saved.duplicate(true)
	invalid.expedition.owners[credit] = "unknown"
	assert(not ops.valid(invalid))
	invalid = saved.duplicate(true)
	invalid.expedition.known.append(credit)
	assert(not ops.valid(invalid))
	ops.reset(saved)
	finds.tick(0.25)
	finds.resolve_pickups()
	assert(finds.points == sites and finds.owners == saved.expedition.owners)
	assert(finds.mobility(game.rover) > 1.0 and finds.sensor(game.rover) >= 2.0)
	assert(GameState.credits == cash + Expedition.PAYOUT)
	_new(173)
	_run(162)
	assert(ops.battle.peace_left() > 190 and ops.battle.revealed.is_empty())
	for ip: String in CombatUnitAI.BASES:
		assert(finds.owners.count(ip) >= 1)
		assert(CombatUnitAI.BASES[ip].distance_to(CombatUnitAI.HOME) > 180)
	assert(ops.valid(ops.snapshot()))
	print("Seeded exploration, cache orders, rival competition, exclusive awards, perks and save recovery passed")
	get_tree().quit(0)
