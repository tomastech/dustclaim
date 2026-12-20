class_name WheelRescueTest
extends "res://tests/RaidLaneTest.gd"

func _ready() -> void:
	set_process(false)
	game.set_process(false)
	game.parser.set_process(false)
	AudioSynth.muted = true
	for stem: AudioStreamPlayer in AudioSynth._score:
		stem.stop()
	for key: int in SEEDS:
		for shelf: bool in [true, false]:
			for mode: String in ["strip", "cancel", "wheel"]:
				_stage(key, shelf, false)
				ops.speed = 4
				assert(await _rescue(mode))
				await get_tree().process_frame
	print("12 rescues from first sight, order strip, immediate cancel and 5-second wheel passed")
	get_tree().quit()


func _rescue(mode: String) -> bool:
	var start := -1.0
	var arm := -1.0
	var dial := game.wheel
	for frame: int in 1200:
		game._process(1.0 / 60)
		_watch()
		if warned and start < 0:
			start = ops.battle.clock
			if mode != "strip":
				assert(dial.open_at(game.hud.wheel_rect().get_center(), FieldWheel.NONE))
				dial._focus(6)
				if mode == "cancel":
					dial.dismissed.emit()
					assert(worker.holding and not dial.visible)
				else:
					for step: int in 300:
						game._process(1.0 / 60)
						_watch()
					assert(absf(ops.battle.clock - start - 1) < 0.0001)
					if not OS.get_environment("PLATES").is_empty():
						await RenderingServer.frame_post_draw
						var pic := get_viewport().get_texture().get_image()
						assert(pic.save_png(OS.get_environment("PLATES").path_join("%s-%s.png" % [GameState.world_seed, seam])) == OK)
					dial._activate(6)
					assert(dial.confirming and worker.holding and not game.wheel_focused)
					dial._activate(6)
			if mode != "wheel":
				game.hud.bar._profile("Link")
				for button: CommandBar.Action in game.hud.bar.keys:
					if button.visible and button.op == "primary" and button.title == "Unload":
						button.button_down.emit()
						button.pressed.emit()
						break
			assert(worker.state == "RETURN_TO_REFINERY" and worker.cargo == 100)
			arm = ops.battle.clock - start
		if GameState.planets.delivered[0] > 0:
			print("ESCAPE ", GameState.world_seed, " ", seam, " ", mode, " ", snappedf(arm, 0.001), " ", snappedf(ops.battle.clock - start, 0.01), " ", worker.hp)
			return GameState.planets.delivered[0] == 100 and worker.cargo == 0 and worker.hp > 0 and ops.speed == 4
	return false
