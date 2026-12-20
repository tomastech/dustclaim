class_name PresetsTest
extends Node

const PRIORITIES: Dictionary = {"expansion": 1, "defense": 3, "trade": 0, "aggression": 1}

@onready var game: RelayField = $TacticalWorld
@onready var ops: FieldOperations = game.ops
@onready var ai: FieldAdvisor = ops.advisor
@onready var orders: AegisStandingOrders = ai.standing
@onready var presets: AegisPresets = game.presets


func _switch() -> void:
	game.parser.submit("new 1 173 classic confirm")
	var cell: Vector2i = ops.grid.cell_at(Vector2(18, 36))
	assert(ops.grid.establish_outpost(cell, 891.0))
	var post: BuildingBase = ops.grid.at(cell)
	for key: String in PRIORITIES:
		ai.set_priority(key, PRIORITIES[key])
	orders.reserve = 1000
	orders.set_guards(ops.grid.at(GridBuilder.HQ), 1)
	orders.set_guards(null, 2)
	orders.set_guards(post, 0)
	orders.set_avoid(NetworkSim.EAST, true)
	orders.set_avoid(NetworkSim.WEST, true)
	orders.set_required("build", true)
	orders.set_required("trade", true)
	assert(presets.save(0, "FORTIFY").is_empty())
	assert(FileAccess.file_exists(AegisPresets.PATH) and not FileAccess.file_exists(GameState.SAVE_PATH))
	assert(GameState.save_game().begins_with("Saved"))
	var checkpoint: String = FileAccess.get_sha256(GameState.SAVE_PATH)
	assert(presets.apply(-1) and ai.priorities == FieldAdvisor.DEFAULTS)
	assert(orders.guard_target() == 0 and orders.reserve == 0 and orders.approvals.is_empty() and orders.avoided.is_empty())
	ai.set_priority("defense", 0)
	ai.set_priority("aggression", 3)
	assert(presets.save(5, "PUSH").is_empty() and presets.reload())
	assert(presets.title(0) == "FORTIFY" and presets.title(5) == "PUSH")
	assert(ai.upgrade())
	ai.toggle("harvest")
	ai.set_autoplay(true)
	ai.set_paused(true)
	ops.select_unit(game.rover)
	ops.hold()
	assert(ai.plans.propose("raid", NetworkSim.EAST, "", Vector2i.ZERO, "Raid"))
	var credits: int = GameState.credits
	assert(presets.apply(0) and ai.priorities == PRIORITIES)
	assert(ai.enabled.defense and orders.guards(post) == 0 and orders.guards(null) == 2)
	assert(presets.active_slot() == 0)
	assert(orders.guards(ops.grid.at(GridBuilder.HQ)) == 1 and orders.reserve == 1000)
	assert(orders.requires("trade") and orders.requires("build") and orders.avoids(NetworkSim.WEST))
	assert("raid" not in ai.plans.pending and game.rover.holding)
	assert(ai.autoplay and ai.paused and ai.tier == 2 and ai.enabled.harvest and GameState.credits == credits)
	assert(presets.apply(5) and not ai.enabled.defense and ai.priorities.aggression == 3)
	assert(ai.autoplay and ai.paused and game.rover.holding and orders.guards(post) == 0)
	assert(FileAccess.get_sha256(GameState.SAVE_PATH) == checkpoint)


func _setup() -> void:
	game.open_setup()
	game.setup._choose(1, 1)
	game.setup.seed_value = 173
	game.setup.preset_prev.pressed.emit()
	assert(game.setup.preset_slot == 5)
	game.setup.preset_prev.pressed.emit()
	assert(game.setup.preset_slot == 0)
	game.setup.start.pressed.emit()
	assert(not game.setup.visible and GameState.generated and GameState.bot_count == 1)
	assert(ai.priorities == PRIORITIES and not ai.paused and not ai.autoplay and ai.tier == 1)
	assert(orders.reserve == 1000 and orders.guards(ops.grid.at(GridBuilder.HQ)) == 1 and orders.guards(null) == 2)
	assert(orders.avoids(NetworkSim.EAST) and not orders.avoids(NetworkSim.WEST))
	assert(presets.active_slot() == 0)
	for i: int in 32:
		game._process(0.25)
	assert(ai.plans.pending.build.seconds == OpeningPlan.COUNTDOWN and GameState.credits == GameState.STARTING_CREDITS)
	assert(presets.apply(5) and not orders.requires("build"))
	for i: int in 32:
		game._process(0.25)
	assert(GameState.credits < GameState.STARTING_CREDITS and ops.grid.buildings.size() > 1)
	game.open_setup(true)
	game.setup.preset_slot = 5
	game.setup.load_key.pressed.emit()
	assert(not game.setup.visible and not GameState.generated and ai.priorities == PRIORITIES)
	assert(orders.avoids(NetworkSim.WEST) and orders.requires("build") and orders.reserve == 1000)
	game.parser.submit("new 1 174 classic confirm")
	var cell: Vector2i = ops.grid.cell_at(Vector2(18, 36))
	assert(ops.grid.establish_outpost(cell, 891.0))
	assert(presets.apply(0) and orders.guards(ops.grid.at(cell)) == 2)


func _storage() -> void:
	assert(not presets.save(-1, "STANDARD").is_empty() and not presets.remove(-1).is_empty())
	assert(not presets.save(AegisPresets.SLOTS, "EXTRA").is_empty())
	assert(not presets.apply(1) and ai.priorities == PRIORITIES and orders.reserve == 1000)
	orders.reserve = 800
	assert(presets.save(5, "REVISED").is_empty() and presets.reload())
	assert(presets.title(5) == "REVISED" and presets.profile(5).reserve == 800 and presets.profile(0).reserve == 1000)
	assert(presets.remove(5).is_empty() and presets.reload())
	assert(not presets.filled(5) and presets.filled(0) and orders.reserve == 800)
	var file: FileAccess = FileAccess.open(AegisPresets.PATH, FileAccess.WRITE)
	assert(file != null)
	file.store_string('{"slots":false}')
	file.close()
	assert(not presets.reload() and presets.title(0) == "FORTIFY")
	assert(not presets.save(0, "FAILED").is_empty())
	assert(FileAccess.get_file_as_string(AegisPresets.PATH) == '{"slots":false}')


func _ready() -> void:
	get_tree().quit(1)
	for path: String in [AegisPresets.PATH, GameState.SAVE_PATH]:
		if FileAccess.file_exists(path) or FileAccess.file_exists(path + ".tmp"):
			push_error("Presets or checkpoint exist. Use an empty test directory.")
			return
	AudioSynth.muted = true
	_switch()
	_setup()
	_storage()
	print("AEGIS presets, live switching, pre-match approval, portable orders and storage protection passed")
	get_tree().quit(0)
