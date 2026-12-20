class_name StewardTest
extends Node

@onready var game: RelayField = $TacticalWorld
@onready var ops: FieldOperations = game.ops
@onready var ai: FieldAdvisor = ops.advisor


func _run(seconds: int) -> void:
	for step: int in seconds * 4:
		game._process(0.25)


func _ready() -> void:
	get_tree().quit(1)
	if FileAccess.file_exists(GameState.SAVE_PATH) or FileAccess.file_exists(GameState.SAVE_PATH + ".tmp"):
		push_error("Checkpoint exists. Use an empty test directory.")
		return
	AudioSynth.muted = true
	assert(GameState.start_game("Kinetix Corp", 173, 192, 0, 1))
	assert(ai.expand and not ai.paused)
	var initial: int = ops.vision.surveyed_cells()
	_run(760)
	var posts: int = 0
	var radar: BuildingBase
	for b: BuildingBase in ops.grid.buildings:
		assert(not b.unstable)
		if b.outpost and b.powered:
			posts += 1
		if b.code == "RadarArray":
			radar = b
	assert(posts >= 2 and radar and radar.powered and GameState.power_mw >= 0)
	assert(ops.owned_count() >= 7 and ops.owned_count() <= FieldOperations.LIMIT)
	assert(ops.vision.surveyed_cells() > initial and ai.tier == 3 and not ai.enabled.values().has(false))
	assert(ops.valid(ops.snapshot()))
	ops.pause_assistance()
	ai.toggle_expand()
	ai.toggle("scout")
	ops.select_unit(game.rover)
	ops.hold()
	ops.grid.damage(radar, radar.max_hp)
	assert(GameState.save_game().begins_with("Saved") and GameState.load_game().begins_with("Loaded"))
	assert(not ai.expand and ai.paused and not ai.enabled.scout and game.rover.holding)
	var home: BuildingBase = ops.grid.at(GridBuilder.HQ)
	ops.select_building(home)
	ops.pause_assistance()
	_run(25)
	assert(not GameState.structures.has("RadarArray"))
	ai.toggle_expand()
	_run(90)
	assert(GameState.radar_online and game.rover.holding and ops.structure == home)
	assert(ai.expand and not ai.enabled.scout)
	for building: BuildingBase in ops.grid.buildings:
		if building.code == "BotFoundry":
			ops.select_building(building)
			ops.train("VanguardRover")
			assert(not ops.orders.is_empty())
			ops.grid.damage(building, building.max_hp)
			break
	assert(not GameState.structures.has("BotFoundry"))
	var drained: bool = false
	for second: int in 75:
		_run(1)
		if GameState.structures.has("BotFoundry") and ops.orders.is_empty():
			drained = true
	assert(drained and GameState.structures.has("BotFoundry"))
	var data: Dictionary = ops.snapshot()
	data.advisor.expand = 1
	assert(not ops.valid(data))
	data.advisor.erase("expand")
	assert(ops.valid(data))
	assert(GameState.start_game("Kinetix Corp", 173, 192, 0, 1))
	ops.opening.rotate()
	ops.opening.rotate()
	assert(ops.opening.queue.front() == "PulseTurret")
	ops.opening.skip()
	assert(GameState.save_game().begins_with("Saved") and GameState.load_game().begins_with("Loaded"))
	_run(300)
	assert(ops.opening.queue.is_empty() and not GameState.structures.has("PulseTurret"))
	assert(GameState.structures.has("BotFoundry") and ai.expand)
	assert(GameState.start_game("Kinetix Corp", 173, 192, 0, 1))
	GameState.credits = ops.grid.cost("SilicaRefinery")
	_run(7)
	assert(ops.grid.buildings.size() == 2 and ops.grid.buildings[1].unstable and GameState.credits == 0)
	_run(24)
	assert(ops.owned_count() >= 2 and GameState.structures.has("SilicaRefinery"))
	assert(DirAccess.remove_absolute(GameState.SAVE_PATH) == OK)
	print("Continuous AEGIS expansion, mining, scouting, production, player overrides, rebuilding and saves passed")
	get_tree().quit(0)
