class_name CyberOrdersTest
extends Node

@onready var game: RelayField = $TacticalWorld
@onready var ops: FieldOperations = game.ops
@onready var orders: AegisStandingOrders = ops.advisor.standing
@onready var presets: AegisPresets = game.presets


func _controls() -> void:
	assert(orders.espionage == "support" and orders.cyber == "auto" and not ops.defense.auto_guard)
	var panel: StandingPanel = game.hud.standing
	panel.toggle()
	panel.spy.pressed.emit()
	panel.cyber.pressed.emit()
	assert(orders.espionage == "ask" and orders.cyber == "guard" and ops.defense.auto_guard)
	ops.defense.command("watch")
	assert(not ops.defense.auto_guard and GameState.save_game().begins_with("Saved"))
	panel.spy.pressed.emit()
	panel.cyber.pressed.emit()
	assert(orders.espionage == "off" and orders.cyber == "counter" and ops.defense.auto_guard)
	assert(GameState.load_game().begins_with("Loaded"))
	assert(orders.espionage == "ask" and orders.cyber == "guard" and not ops.defense.auto_guard)
	assert(presets.save(0, "Review").is_empty() and presets.reload())
	assert(presets.apply(AegisPresets.STANDARD) and presets.active_slot() == AegisPresets.STANDARD)
	assert(orders.espionage == "support" and orders.cyber == "auto")
	assert(presets.apply(0) and presets.active_slot() == 0)
	assert(orders.espionage == "ask" and orders.cyber == "guard" and ops.defense.auto_guard)


func _switches() -> void:
	orders.set_espionage("intel")
	orders.set_cyber("off")
	assert(presets.active_slot() == AegisPresets.CUSTOM)
	assert(presets.set_rule("credits", 0).is_empty())
	GameState.credits = presets.threshold - 1
	presets.tick(0.25)
	assert(orders.espionage == "ask" and orders.cyber == "guard" and ops.defense.auto_guard)
	GameState.credits += 1
	presets.tick(AegisPresets.CLEAR_TIME)
	assert(orders.espionage == "intel" and orders.cyber == "off" and not ops.defense.auto_guard)
	GameState.credits -= 1
	presets.tick(0.25)
	orders.set_espionage("support")
	assert(presets.hold and presets.active_rule.is_empty())
	presets.tick(1.0)
	assert(orders.espionage == "support" and orders.cyber == "guard")


func _compatibility() -> void:
	var saved: Dictionary = orders.snapshot()
	for bad: Dictionary in [{"cyber": 1}, {"espionage": []}, {"cyber": "bad"}, {"espionage": "bad"}, {"extra": true}]:
		assert(not orders.valid(saved.merged(bad, true)))
	saved.erase("espionage")
	assert(not orders.valid(saved))
	saved.erase("cyber")
	assert(orders.valid(saved))
	orders.reset(saved)
	assert(orders.espionage == "support" and orders.cyber == "auto")
	var legacy: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(AegisPresets.PATH))
	legacy.slots[0].erase("espionage")
	legacy.slots[0].erase("cyber")
	assert(GameState.write_local(AegisPresets.PATH, JSON.stringify(legacy)) and presets.reload())
	assert(presets.profile(0).espionage == "support" and presets.profile(0).cyber == "auto")
	legacy.slots[0].espionage = "invalid"
	legacy.slots[0].cyber = "guard"
	assert(GameState.write_local(AegisPresets.PATH, JSON.stringify(legacy)) and not presets.reload())
	assert(not presets.save(0, "Replacement").is_empty())


func _ready() -> void:
	get_tree().quit(1)
	for path: String in [AegisPresets.PATH, GameState.SAVE_PATH]:
		if FileAccess.file_exists(path) or FileAccess.file_exists(path + ".tmp"):
			push_error("Presets or checkpoint exist. Use an empty test directory.")
			return
	AudioSynth.muted = true
	assert(GameState.start_game("Kinetix Corp", 173, 192, 2, 1))
	_controls()
	_switches()
	_compatibility()
	print("Cyber standing orders, Watch overrides, conditional presets and legacy saves passed")
	get_tree().quit(0)
