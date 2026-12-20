class_name WarningsTest
extends Node

@onready var game: RelayField = $TacticalWorld
@onready var ops: FieldOperations = game.ops
@onready var ai: FieldAdvisor = ops.advisor
@onready var alerts: AegisWarnings = ai.warnings


func _expect(key: int = -1, phrase: String = "") -> void:
	alerts.refresh()
	assert(alerts.key == key and (phrase.is_empty() or alerts.message.contains(phrase)), alerts.message + " / expected " + phrase)
	assert(alerts.message.is_empty() == (key == -1) and alerts.detail.is_empty() == (key == -1))
	assert(alerts.message.length() <= 39 and alerts.detail.length() <= 46)


func _budget() -> void:
	assert(GameState.start_game("Kinetix Corp", 173, 192, 2, 1))
	_expect()
	ai.standing.reserve = 1300
	_expect(3, "reserve for silica refinery")
	assert(alerts.detail.contains("1200 CR") and alerts.detail.contains("80 CR"))
	ops.opening._refresh()
	assert(ai.plans.pending.is_empty())
	_expect(3, "reserve")
	assert(GameState.save_game().begins_with("Saved") and GameState.load_game().begins_with("Loaded"))
	_expect(3, "reserve")
	ai.standing.reserve = 1200
	_expect()
	ops.opening._refresh()
	ai.standing.set_required("build", true)
	_expect(2, "silica refinery")
	ai.set_paused(true)
	_expect()
	ai.set_paused(false)
	_expect(2, "silica refinery")
	ai.standing.reserve = 1400
	_expect(3, "reserve")
	ai.standing.set_required("build", false)
	GameState.credits = 200
	_expect()
	assert(ai.plans.pending.build.seconds == OpeningPlan.COUNTDOWN)


func _purchases() -> void:
	assert(GameState.start_game("Kinetix Corp", 173, 192, 2, 1))
	ops.opening.reset({}, false)
	ai.set_priority("expansion", 2)
	ai.standing.reserve = GameState.credits
	assert(ops.opening._build("RadarArray"))
	_expect(3, "radar array")
	ai.standing.reserve = 0
	_expect()
	ops.opening.reset({}, false)
	ai.standing.reserve = GameState.credits
	ai.tier = 3
	ai.enabled.repair = true
	var home: BuildingBase = ops.grid.at(GridBuilder.HQ)
	home.hp = home.max_hp * 0.6
	_expect(3, "base repairs")
	ops.select_building(home)
	_expect()
	GameState.structures.SilicaRefinery = 1
	var seller: UnitBase = ops.spawn("CrawlerHarvester", CombatUnitAI.BASES[NetworkSim.WEST], NetworkSim.WEST)
	seller.cargo = Diplomacy.CARGO
	ops.convoys.open_route(NetworkSim.WEST, "")
	_expect(3, "silica imports")
	ai.standing.reserve = GameState.credits - ConvoyFleet.FREIGHT
	_expect()
	assert(ops.convoys.ships.is_empty() and GameState.credits == 2000)


func _forces() -> void:
	assert(GameState.start_game("Kinetix Corp", 173, 192, 2, 1))
	var home: BuildingBase = ops.grid.at(GridBuilder.HQ)
	ai.standing.set_guards(home, 6)
	_expect(3, "reduce guards")
	ai.set_priority("defense", 0)
	_expect(KEY_I, "Enable Defense")
	ai.standing.set_guards(home, 0)
	ai.set_priority("defense", 2)
	ai.set_autoplay(true)
	ai.set_priority("aggression", 0)
	game.goal = 0
	_expect()
	ops.battle._opening = 0
	_expect(KEY_I, "Aggression")
	ai.set_priority("aggression", 3)
	ai.standing.set_avoid(NetworkSim.WEST, true)
	_expect()
	ai.standing.set_avoid(NetworkSim.EAST, true)
	_expect(3, "raid target")
	ai.standing.set_avoid(NetworkSim.WEST, false)
	ops.battle.reveal(NetworkSim.WEST)
	for i: int in 2:
		ops.spawn("VanguardRover", CombatUnitAI.RALLY + Vector2(3, i * 4))
	ai.standing.set_guards(home, 2)
	_expect(3, "guards for raids")
	ai.standing.set_guards(home, 1)
	_expect()
	ai.set_priority("defense", 3)
	_expect(KEY_I, "Lower Defense")
	ai.set_priority("defense", 2)
	ai.standing.set_required("raid", true)
	ai.pilot._attack()
	_expect(2, "raid request")
	ops.battle.won = true
	_expect()


func _ready() -> void:
	get_tree().quit(1)
	if FileAccess.file_exists(GameState.SAVE_PATH) or FileAccess.file_exists(GameState.SAVE_PATH + ".tmp"):
		push_error("Checkpoint exists. Use an empty test directory.")
		return
	AudioSynth.muted = true
	_budget()
	_purchases()
	_forces()
	print("AEGIS reserve, approval, defense, raid and exclusion warnings with live recovery passed")
	get_tree().quit(0)
