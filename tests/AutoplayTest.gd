class_name AutoplayTest
extends Node

@onready var game: RelayField = $TacticalWorld
@onready var ops: FieldOperations = game.ops
@onready var ai: FieldAdvisor = ops.advisor


func _advance(seconds: int) -> void:
	for step: int in seconds * 4:
		game.parser._process(0.25)
		game._process(0.25)


func _control() -> void:
	assert(GameState.start_game("Kinetix Corp", 173, 192, 2, 1))
	assert(not ai.autoplay)
	ai.set_priority("expansion", 0)
	ai.set_priority("defense", 0)
	ai.set_priority("aggression", 0)
	ai.set_priority("trade", 0)
	assert(not ai.expand and not ai.enabled.defense)
	ai.set_paused(true)
	ai.set_autoplay(true)
	assert(not ai.paused and ai.autoplay)
	ops.battle._opening = 0
	ops.battle.reveal(NetworkSim.EAST)
	ops.diplomacy._invite(NetworkSim.EAST, "sell", 100)
	_advance(12)
	assert(ops.diplomacy.offer == NetworkSim.EAST)
	assert(not ops.units.any(func(bot: UnitBase) -> bool: return bot.auto_raid))
	ai.set_paused(true)
	assert(NetworkSim.current_ip == NetworkSim.home_ip and game.parser.job.is_empty())
	ai.set_paused(false)
	_advance(1)
	assert(not game.parser.job.is_empty())
	game.terminal_view()
	assert(NetworkSim.current_ip == NetworkSim.home_ip and game.parser.job.is_empty())
	game.parser.submit("crack " + NetworkSim.SUNDIAL)
	_advance(6)
	ai.set_paused(true)
	assert(NetworkSim.current_ip == NetworkSim.SUNDIAL)
	game.parser.submit("disconnect")
	game.field_view()
	var old: Dictionary = ai.snapshot()
	for key: String in ["autoplay", "orders", "priorities"]:
		old.erase(key)
	ai.reset(old)
	assert(not ai.autoplay and not ai.expand and not ai.enabled.defense)
	var invalid: Dictionary = ai.snapshot()
	invalid.priorities.trade = 1.5
	assert(not ai.valid(invalid))
	invalid = ai.snapshot()
	invalid.orders.raid = -1
	assert(not ai.valid(invalid))
	ai.set_priority("defense", 1)
	ai.set_priority("expansion", 3)
	ai.set_priority("aggression", 3)
	ai.set_priority("trade", 0)
	ai.set_autoplay(true)
	ops.select_unit(game.rover)
	ops.hold()
	for i: int in 4:
		ops.spawn("VanguardRover", CombatUnitAI.RALLY + Vector2(3, i * 4), "")
	ai.pilot._attack()
	assert(ai.plans.pending.raid.ip == NetworkSim.EAST and ai.plans.pending.raid.seconds > 0.0)
	assert(not ops.units.any(func(bot: UnitBase) -> bool: return bot.auto_raid))
	assert(not ai.plans.redirect("raid", NetworkSim.WEST).is_empty())
	assert(ai.plans.pending.raid.ip == NetworkSim.EAST)
	ops.battle.reveal(NetworkSim.WEST)
	assert(ai.plans.redirect("raid", NetworkSim.WEST).is_empty())
	ai.pilot._attack()
	assert(ai.plans.pending.raid.ip == NetworkSim.WEST)
	assert(GameState.save_game().begins_with("Saved"))
	ai.plans.cancel("raid")
	assert(ai.autoplay and not ai.paused and ai.plans.blocked("raid", NetworkSim.WEST))
	assert(not ai.pilot.commit_raid(NetworkSim.WEST))
	assert(GameState.load_game().begins_with("Loaded"))
	assert(ai.plans.pending.raid.ip == NetworkSim.WEST)
	ops.battle.rivals[NetworkSim.WEST].cooldown = 1.0
	assert(not ai.pilot.commit_raid(NetworkSim.WEST))
	ops.battle.rivals[NetworkSim.WEST].cooldown = 0.0
	var manual: UnitBase = ops.units[1]
	ops.select_unit(manual)
	ops.move_selected(CombatUnitAI.HOME + Vector2(12, 12))
	assert(ai.plans.approve("raid") and "raid" not in ai.plans.pending)
	assert(game.rover.holding and not game.rover.auto_raid)
	assert(manual.state == "MOVE" and not manual.auto_raid)
	assert(ops.units.any(func(bot: UnitBase) -> bool: return bot.auto_raid and bot.target == NetworkSim.WEST))
	assert(GameState.save_game().begins_with("Saved") and GameState.load_game().begins_with("Loaded"))
	assert(ai.autoplay and ai.priorities.trade == 0 and ai.priorities.expansion == 3)
	var force: Array[UnitBase] = ops.units.filter(func(bot: UnitBase) -> bool: return bot.auto_raid)
	assert(force.size() >= 3)
	ops.select_unit(force[0])
	ops.move_selected(CombatUnitAI.HOME + Vector2(12, 12))
	ai.set_autoplay(false)
	assert(force[0].state == "MOVE" and not force[0].auto_raid)
	assert(force[1].state == "RETURN" and force[1].target == "")
	assert(game.rover.holding and not ai.autoplay)
	assert(DirAccess.remove_absolute(GameState.SAVE_PATH) == OK)


func _ready() -> void:
	get_tree().quit(1)
	if FileAccess.file_exists(GameState.SAVE_PATH) or FileAccess.file_exists(GameState.SAVE_PATH + ".tmp"):
		push_error("Checkpoint exists. Use an empty test directory.")
		return
	AudioSynth.muted = true
	_control()
	var large: bool = "--large" in OS.get_cmdline_user_args()
	assert(GameState.start_game("Kinetix Corp", 173, 336 if large else 192, 7 if large else 2, 1))
	if large:
		ai.set_priority("trade", 3)
		ai.set_priority("aggression", 3)
	ai.set_autoplay(true)
	var attacked: bool = false
	var informed: bool = false
	var supported: bool = false
	for i: int in (240 if large else 100):
		_advance(10)
		informed = informed or not ops.signals.pilot.intel.is_empty()
		supported = supported or ops.signals.effect in SignalDesk.MODES
		if large and i % 6 == 0:
			var claims: int = ops.battle.rivals.values().filter(func(r: Dictionary) -> bool: return r.looted).size()
			var fighters: int = ops.units.filter(func(bot: UnitBase) -> bool: return bot.faction.is_empty() and SquadOrders.fighter(bot)).size()
			print((i + 1) * 10, " / ", ai.command_status(), " / ", ai.expansion_status(), " / fighters ", fighters, " / fleet ", ops.owned_count(), " / claims ", claims)
		if ops.units.any(func(bot: UnitBase) -> bool: return bot.auto_raid):
			assert(ops.battle.peace_left() == 0.0)
			attacked = true
		if ops.battle.won:
			_advance(2)
			break
	assert(attacked and game.terminal.stage == 3 and ops.battle.won and ops.battle._secured())
	assert(informed and supported, "Expected Full Auto to collect intel and support at least one raid")
	assert(NetworkSim.current_ip == NetworkSim.home_ip and ops.valid(ops.snapshot()))
	print("Full auto priorities, takeover, saves, Ghost Trail, raids and victory passed")
	get_tree().quit(0)
