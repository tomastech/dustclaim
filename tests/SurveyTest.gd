class_name SurveyTest
extends Node

@onready var game: RelayField = $TacticalWorld
@onready var ops: FieldOperations = game.ops
@onready var ai: FieldAdvisor = ops.advisor


func _advance(seconds: int) -> void:
	for step: int in seconds * 4:
		game.parser._process(0.25)
		game._process(0.25)


func _dispatch() -> void:
	assert(GameState.start_game("Kinetix Corp", 173, 192, 2, 1))
	ai.set_autoplay(true)
	assert(ai.scout_capacity() == 1)
	ai.set_priority("expansion", 0)
	assert(ai.scout_capacity() == 0)
	ai.set_priority("expansion", 2)
	assert(ai.upgrade() and ai.scout_capacity() == 2)
	assert(ai.upgrade() and ai.scout_capacity() == 3)
	ai.toggle("scout")
	assert(ai.scout_capacity() == 0)
	ai.toggle("scout")
	var hq: BuildingBase = ops.grid.buildings[0]
	ai.standing.set_guards(hq, 1)
	var held: UnitBase = ops.spawn("VanguardRover", CombatUnitAI.RALLY)
	held.holding = true
	for i: int in 2:
		ops.spawn("VanguardRover", game._nearest(CombatUnitAI.RALLY + Vector2(3.0, i * 4.0)))
	_advance(3)
	var targets: PackedVector2Array = []
	for bot: UnitBase in ops.units:
		if bot.state == "SCOUT" and ai.is_responding(bot):
			assert(bot.scout_goal not in targets)
			targets.append(bot.scout_goal)
	assert(targets.size() >= 2 and ops.expedition.points[0] in targets)
	assert(held.holding and held.state == "IDLE" and ai.garrisons.count(hq) == 1)
	var data: Dictionary = JSON.parse_string(JSON.stringify(ops.snapshot()))
	assert(ops.valid(data))
	ops.reset(data)
	var dispatched: Array[UnitBase] = ops.units.filter(func(bot: UnitBase) -> bool: return bot.state == "SCOUT" and ai.is_responding(bot))
	assert(dispatched.size() == targets.size())
	ai.set_paused(true)
	for scout: UnitBase in dispatched:
		assert(scout.state == "IDLE")
	data.units[0].auto_scout = true
	assert(not ops.valid(data))


func _ready() -> void:
	get_tree().quit(1)
	if FileAccess.file_exists(PlanetRun.PROFILE) or FileAccess.file_exists(PlanetRun.PROFILE + ".tmp"):
		push_error("Use an empty test directory.")
		return
	AudioSynth.muted = true
	assert(GameState.start_game("Kinetix Corp", 173, 192, 2, 1))
	ai.set_priority("trade", 0)
	ai.set_priority("aggression", 0)
	ai.set_autoplay(true)
	var before: int = ops.vision.coverage()
	_advance(60)
	var finds: int = ops.expedition.owners.count("")
	var gain: int = ops.vision.coverage() - before
	assert(finds >= 2 and gain >= 5)
	_dispatch()
	assert(GameState.start_game("Kinetix Corp", 173, 192, 2, 1, true, Commanders.Mode.FREE, [], [], true))
	ai.set_autoplay(true)
	_advance(120)
	assert(ops.events.completed > 0 and "" in ops.expedition.owners)
	print("Full Auto survey passed / first minute: ", finds, " caches, +", gain, "% terrain / missions: ", ops.events.completed)
	get_tree().quit(0)
