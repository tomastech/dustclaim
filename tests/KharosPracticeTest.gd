class_name KharosPracticeTest
extends Node

@onready var game: RelayField = $TacticalWorld


func _ready() -> void:
	game.set_process(false)
	game.parser.set_process(false)
	AudioSynth.muted = true
	for layer: AudioStreamPlayer in AudioSynth._score:
		layer.stop()
	if FileAccess.file_exists(GameState.SAVE_PATH) or FileAccess.file_exists(PlanetRun.PROFILE):
		push_error("Use an isolated practice test profile.")
		get_tree().quit(1)
		return
	assert(GameState.start_game("Kinetix Corp", 173, 192, 2, 1, true, 0, [], [], true, 0))
	var original := GameState.planets
	var layout := KharosTerrain._map_key.duplicate(true)
	assert(original.discover_tech() and original.saved)
	GameState.credits = 1703
	assert(GameState.save_game().begins_with("Saved"))
	var checkpoint := FileAccess.get_file_as_bytes(GameState.SAVE_PATH)
	var career := FileAccess.get_file_as_bytes(PlanetRun.PROFILE)
	game.open_setup(true)
	var menu := game.setup
	menu.destination = 0
	menu.queue_redraw()
	await get_tree().process_frame
	await get_tree().process_frame
	assert(menu.drill.visible and menu.load_key.visible)
	if "--capture" in OS.get_cmdline_user_args():
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("user://Practice.png")
	menu.drill.pressed.emit()
	assert(not menu.visible and GameState.practice and not GameState.planets.profile_ok)
	assert(GameState.planets.protected and GameState.planets.limit == 8100 and GameState.credits == 2000)
	assert(game.ops.advisor.paused and game.ops.opening.queue.is_empty() and not game.ops.paused)
	assert(KharosTerrain._map_key != layout)
	game.ops.battle.relay.join("practice")
	assert(not game.ops.battle.relay.active() and GameState.planets.discover_tech())
	assert(GameState.save_game().begins_with("Practice") and GameState.load_game().begins_with("Leave"))
	for i: int in 120:
		game._process(1.0 / 60)
	assert(GameState.credits == 2000 and game.ops.grid.buildings.size() == 1)
	game.open_setup()
	assert(menu.first and menu.visible and not menu.back.visible and menu.load_key.visible)
	assert(not GameState.practice and GameState.planets == original)
	assert(FileAccess.get_file_as_bytes(GameState.SAVE_PATH) == checkpoint)
	assert(FileAccess.get_file_as_bytes(PlanetRun.PROFILE) == career)
	menu.load_key.pressed.emit()
	assert(not menu.visible and GameState.credits == 1703 and KharosTerrain._map_key == layout)
	game.open_setup(true)
	menu.destination = 1
	menu.queue_redraw()
	await get_tree().process_frame
	await get_tree().process_frame
	assert(not menu.drill.visible)
	print("Kharos practice passed / separate map, no relay, temporary rank, career and checkpoint intact")
	get_tree().quit()
