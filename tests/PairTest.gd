class_name PairTest
extends Node

@onready var game: RelayField = $Main
@onready var war: CombatUnitAI = game.ops.battle


func _ready() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if args.size() != 1 or args[0] not in ["attack", "defend"]:
		push_error("Run one client with -- attack and another with -- defend.")
		get_tree().quit(1)
		return
	get_tree().create_timer(25.0).timeout.connect(get_tree().quit.bind(1))
	game.ops.pause_assistance()
	var credits: int = GameState.credits
	game.ops.speed = 4.0 if args[0] == "defend" else 1.0
	game.terminal_view()
	game.parser.submit("join pair-test")
	while not war.relay.paired or war.peer_state.is_empty():
		await get_tree().process_frame
	assert(war.peer_state.credits == credits and war.peer_state.units == 3)
	game.parser.submit("pvp status")
	assert("Peer connected" in game.terminal.log_view.get_parsed_text())
	game.parser.submit("pvp say Ready")
	while "Peer / Ready" not in game.ops.alerts:
		await get_tree().process_frame
	if args[0] == "attack":
		game.parser.submit("pvp raid")
		assert(war.awaiting)
		game.parser.submit("pvp raid")
		assert("wait for pending raids" in game.terminal.log_view.get_parsed_text())
		while war.awaiting:
			await get_tree().process_frame
		assert(war.relay.paired and GameState.credits == credits + 320)
		game.parser.submit("pvp say Settled")
		while not war.pending:
			await get_tree().process_frame
		game.ops.paused = true
		assert(game.ops.owned_count() == 3 and game.ops.snapshot().units.size() == game.ops.units.size() - 2)
		await get_tree().create_timer(1.2).timeout
		game.parser.submit("pvp say Cancel")
		while war.relay.paired:
			await get_tree().process_frame
		assert(game.ops.snapshot().units.size() == game.ops.units.size() and not war.pending and war.peer_state.is_empty())
	else:
		game.field_view()
		game.ops.select_army()
		game.ops.move_selected(Vector2(-7, 23))
		while not war.pending:
			await get_tree().process_frame
		assert(game.ops.owned_count() == 3 and game.ops.snapshot().units.size() == game.ops.units.size() - 2)
		while "Peer / Settled" not in game.ops.alerts:
			await get_tree().process_frame
		assert(not war.pending and GameState.credits == credits - 320)
		game.parser.submit("pvp raid")
		assert(war.awaiting)
		while "Peer / Cancel" not in game.ops.alerts:
			await get_tree().process_frame
	game.parser.submit("leave")
	assert(not war.relay.connected and not war.relay.paired and not war.awaiting)
	print("Pair test passed / %s / %d CR" % [args[0], GameState.credits])
	get_tree().quit(0)
