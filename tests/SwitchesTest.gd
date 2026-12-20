class_name SwitchesTest
extends Node

@onready var game: RelayField = $TacticalWorld
@onready var ops: FieldOperations = game.ops
@onready var ai: FieldAdvisor = ops.advisor
@onready var presets: AegisPresets = game.presets


func _advance(seconds: float = 0.5) -> void:
	for step: int in roundi(seconds * 4):
		presets.tick(0.25)


func _configure() -> void:
	game.parser.submit("new 1 173 classic confirm")
	assert(presets.rule("base") == AegisPresets.OFF)
	assert(presets.set_rule("base", AegisPresets.DEFEND).is_empty() and presets.reload())
	ai.standing.reserve = 600
	ai.standing.set_required("trade", true)
	ai.set_priority("trade", 3)
	var enemy: UnitBase = ops.spawn("VanguardRover", game._nearest(CombatUnitAI.HOME + Vector2.UP * 8.0), NetworkSim.EAST)
	ops.vision.refresh()
	enemy.state = "ATTACK"
	enemy.tactic = CombatUnitAI.RIVAL_RAID
	_advance()
	assert(presets.active_rule.is_empty())
	enemy.tactic = "Raid core"
	enemy.objective = CombatUnitAI.HOME
	_advance()
	assert(presets.active_slot() == AegisPresets.DEFEND and ai.priorities.defense == 3)
	assert(not ai.expand and ai.priorities.aggression == 0 and ai.priorities.trade == 3)
	assert(ai.standing.reserve == 600 and ai.standing.requires("trade"))
	enemy.stop()
	_advance(6.0)
	RaidPlan.new(ops, enemy.faction).order(enemy, 0)
	_advance()
	assert(presets.clearing == 0.0)
	enemy.stop()
	_advance(7.5)
	assert(not ai.expand and presets.active_rule == "base")
	_advance()
	assert(ai.expand and ai.priorities.defense == 2 and ai.standing.requires("trade"))
	game.parser.submit("new 1 173 classic confirm")
	ai.set_priority("defense", 3)
	ai.set_priority("expansion", 0)
	assert(presets.save(0, "Defend").is_empty())
	assert(presets.apply(AegisPresets.STANDARD))
	ai.standing.reserve = 700
	assert(presets.save(1, "Conserve").is_empty())
	assert(not presets.set_rule("unknown", 0).is_empty())
	assert(not presets.set_rule("base", 5).is_empty())
	assert(not presets.set_threshold(0).is_empty() and presets.threshold == AegisPresets.DEFAULT_THRESHOLD)
	assert(presets.set_threshold(1200).is_empty())
	assert(presets.set_rule("base", 0).is_empty())
	assert(presets.set_rule("outpost", AegisPresets.STANDARD).is_empty())
	assert(presets.set_rule("power", 0).is_empty())
	assert(presets.set_rule("credits", 1).is_empty())
	assert(presets.reload() and presets.threshold == 1200 and presets.rule("base") == 0)


func _defend() -> void:
	game.parser.submit("new 1 173 classic confirm")
	ai.set_priority("expansion", 3)
	ai.set_priority("defense", 0)
	ai.standing.reserve = 400
	ai.standing.set_required("raid", true)
	ops.hold()
	var original: Dictionary = presets.current()
	var post: Vector2 = Vector2(18, 36)
	assert(ops.grid.establish_outpost(ops.grid.cell_at(post), 891.0))
	var occupier: UnitBase = ops.spawn("VanguardRover", game._nearest(post + Vector2.UP * 7.0), NetworkSim.EAST)
	assert(ops.battle._advance_front(occupier, post))
	ops.vision.refresh()
	ops.forward.tick(2.0)
	assert(ops.forward.threat_at(post) == NetworkSim.EAST)
	_advance()
	assert(presets.active_rule == "outpost" and ai.priorities == FieldAdvisor.DEFAULTS)
	var enemy: UnitBase = ops.spawn("VanguardRover", game._nearest(CombatUnitAI.HOME + Vector2.LEFT * 8.0), NetworkSim.EAST)
	ops.battle._attack_home(enemy)
	ops.vision.refresh()
	game._process(0.25)
	game._process(0.25)
	assert(presets.active_rule == "base" and ai.priorities.defense == 3 and not ai.expand)
	assert(game.rover.holding and not ai.autoplay)
	ops.destroy(occupier, "")
	ops.destroy(enemy, "")
	_advance(7.0)
	assert(presets.active_rule == "base")
	GameState.credits = 1100
	_advance(2.0)
	assert(presets.active_rule == "credits" and ai.standing.reserve == 700)
	GameState.credits = 2000
	_advance(7.0)
	assert(not presets.active_rule.is_empty())
	_advance(2.0)
	assert(presets.active_rule.is_empty() and presets.current() == original and game.rover.holding)


func _override() -> void:
	game.parser.submit("new 1 173 classic confirm")
	GameState.credits = 1200
	_advance()
	assert(presets.active_rule.is_empty())
	GameState.credits -= 1
	ops.paused = true
	_advance()
	assert(presets.active_rule.is_empty())
	ops.paused = false
	ai.set_paused(true)
	_advance()
	assert(presets.active_rule.is_empty())
	ai.set_paused(false)
	_advance()
	assert(presets.active_rule == "credits")
	assert(GameState.save_game().begins_with("Saved"))
	presets.restore_now()
	_advance()
	assert(presets.hold and ai.standing.reserve == 0 and not ai.paused)
	assert(GameState.load_game().begins_with("Loaded"))
	assert(not presets.hold and presets.active_rule == "credits")
	GameState.structures.RadarArray = 2
	_advance()
	assert(presets.active_rule == "power" and ai.priorities.defense == 3)
	GameState.structures.erase("RadarArray")
	GameState.credits = 2000
	_advance(9.0)
	assert(presets.active_slot() == AegisPresets.STANDARD)
	GameState.credits = 500
	_advance()
	assert(presets.apply(0))
	_advance()
	assert(presets.hold and not ai.expand)
	presets.set_hold(false)
	_advance()
	assert(presets.active_rule == "credits")
	ai.set_priority("trade", 0)
	_advance()
	assert(presets.hold and ai.priorities.trade == 0)
	presets.set_hold(false)
	_advance()
	ai.standing.reserve = 200
	_advance()
	assert(presets.hold and ai.standing.reserve == 200)
	assert(GameState.save_game().begins_with("Saved") and GameState.load_game().begins_with("Loaded"))
	_advance()
	assert(presets.hold and ai.standing.reserve == 200)


func _rebind() -> void:
	game.parser.submit("new 1 173 classic confirm")
	assert(presets.save(2, "Expand").is_empty())
	GameState.credits = 500
	_advance()
	assert(presets.active_slot() == 1 and GameState.save_game().begins_with("Saved"))
	assert(presets.set_rule("credits", 0).is_empty())
	assert(GameState.load_game().begins_with("Loaded"))
	_advance()
	assert(presets.active_slot() == 0 and presets.previous_title() == "Expand")
	GameState.credits = 1500
	_advance(8.5)
	assert(presets.active_slot() == 2 and ai.expand)
	GameState.credits = 500
	_advance()
	presets.set_hold(true)
	assert(presets.set_rule("credits", 1).is_empty())
	_advance()
	assert(presets.hold and not ai.expand and presets.active_slot() == 0)
	presets.set_hold(false)
	_advance()
	assert(presets.active_slot() == 1)
	var broken: Dictionary = ops.snapshot()
	broken.switching.previous.priorities.defense = 99
	assert(not ops.valid(broken))
	broken.erase("switching")
	assert(ops.valid(broken))


func _storage() -> void:
	game.parser.submit("new 1 173 classic confirm")
	assert(not presets.hold and presets.remove(0).is_empty() and presets.reload())
	assert(presets.rule("base") == AegisPresets.OFF and presets.rule("power") == AegisPresets.OFF and presets.rule("credits") == 1)
	var document: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(AegisPresets.PATH))
	document.rules.base = 0
	assert(GameState.write_local(AegisPresets.PATH, JSON.stringify(document)))
	assert(not presets.reload() and not presets.set_threshold(900).is_empty())
	assert(presets.threshold == 1200 and presets.rule("base") == AegisPresets.OFF)


func _ready() -> void:
	get_tree().quit(1)
	for path: String in [AegisPresets.PATH, GameState.SAVE_PATH]:
		if FileAccess.file_exists(path) or FileAccess.file_exists(path + ".tmp"):
			push_error("Presets or checkpoint exist. Use an empty test directory.")
			return
	AudioSynth.muted = true
	_configure()
	_defend()
	_override()
	_rebind()
	_storage()
	print("AEGIS conditional presets, threat priority, recovery, overrides and checkpoints passed")
	get_tree().quit(0)
