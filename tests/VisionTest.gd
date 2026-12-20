class_name VisionTest
extends Node

@onready var game: RelayField = $Main


func _legacy(vision: FieldVision) -> void:
	var old: PackedByteArray = []
	old.resize(512)
	old[0] = 129
	old[7] = 128
	old[511] = 128
	var saved: String = old.hex_encode()
	assert(vision.valid(saved) and not vision.valid("+" + saved.substr(1)))
	vision.reset(saved)
	assert(vision.explored(Vector2(-63, -63)) and vision.explored(Vector2(-49, -63)))
	assert(vision.explored(Vector2(63, -63)) and vision.explored(Vector2(63, 63)))
	assert(not vision.explored(Vector2(-63, 63)) and not vision.explored(Vector2(-61, -63)))
	assert(not vision.explored(Vector2(-191, -191)) and not vision.explored(Vector2(191, 191)))
	assert(not vision.sees(Vector2(63, 63)) and vision.snapshot().length() == 9216)
	var migrated: String = vision.snapshot()
	vision.reset(migrated)
	assert(vision.snapshot() == migrated)


func _terrain_frame(drawn: bool) -> Image:
	game.terrain.visible = drawn
	for i: int in 3:
		await RenderingServer.frame_post_draw
	return get_viewport().get_texture().get_image()


func _haze() -> bool:
	AudioSynth.muted = true
	for stem: AudioStreamPlayer in AudioSynth._score:
		stem.stop()
	game.set_process(false)
	game.set_process_input(false)
	game.set_process_unhandled_input(false)
	for biome: int in [KharosTerrain.VESPER, KharosTerrain.NACRE, KharosTerrain.KHAROS]:
		assert(GameState.start_game("Kinetix Corp", 173, 192, 2, 1, true, 0, [], [], true, Frontier.FIRST + biome))
		OrbitUI.motion = false
		game.hud.hide()
		game.follow = false
		game.focus = CombatUnitAI.HOME + Vector2(5.8, -2.0)
		game.zoom = 94
		game.ops.vision.refresh()
		var survey: PackedByteArray = game.ops.vision._pixels.duplicate()
		for turn: int in 2:
			game.yaw = 0.37 + turn * PI / 2.0
			game._camera(0.0)
			var field: Image = await _terrain_frame(true)
			var blank: Image = await _terrain_frame(false)
			game.terrain.visible = true
			assert(field.save_png("user://Haze%d-%d.png" % [biome, turn]) == OK)
			assert(game.ops.vision._pixels == survey)
			var w: int = field.get_width()
			var h: int = field.get_height()
			var center: Rect2i = Rect2i(w * 2 / 5, h * 2 / 5, w / 5, h / 5)
			assert(field.get_region(center).get_data() != blank.get_region(center).get_data())
			for x: int in [0, w - w / 6]:
				var edge: Rect2i = Rect2i(x, 0, w / 6, h)
				assert(field.get_region(edge).get_data() == blank.get_region(edge).get_data(), "Unexplored terrain changed the haze")
	return true


func _ready() -> void:
	if "--capture" in OS.get_cmdline_user_args():
		if DisplayServer.get_name() == "headless" or not await _haze():
			get_tree().quit(1)
			return
		print("Haze and sensor isolation passed across three biomes and two bearings")
		get_tree().quit(0)
		return
	get_tree().quit(1)
	var ops: FieldOperations = game.ops
	var vision: FieldVision = ops.vision
	var opening: int = vision.coverage()
	var cells: int = vision.surveyed_cells()
	assert(opening > 0 and opening < 50)
	assert(vision.mask.get_size() == Vector2(192, 192))
	assert(vision.territory.get_size() == Vector2(384, 384))
	assert(vision.sees(game.LOCATIONS[0]) and vision.sees(game.LOCATIONS[1]))
	var outpost: Vector2 = Vector2(104, -144)
	ops.spawn("VanguardRover", outpost, NetworkSim.EAST)
	vision.tick(0.1)
	assert(not vision.sees(outpost) and not vision.explored(outpost))
	var scout: UnitBase = ops.spawn("VanguardRover", outpost)
	vision.tick(0.1)
	assert(vision.sees(outpost + Vector2(0, 20)) and not vision.sees(outpost + Vector2(0, 21)))
	assert(vision.explored(outpost) and vision.surveyed_cells() > cells)
	ops.expedition.scores[""][2] = 1
	vision.refresh()
	assert(vision.sees(outpost + Vector2(0, 22)) and not vision.sees(outpost + Vector2(0, 23)))
	ops.expedition.scores[""][2] = 0
	vision.refresh()
	assert(not vision.sees(outpost + Vector2(0, 22)))
	scout.flipped = 5.0
	vision.refresh()
	assert(not vision.sees(outpost) and vision.explored(outpost))
	var chart: String = vision.snapshot()
	assert(ops.snapshot().vision == chart)
	assert(vision.valid("") and vision.valid(chart) and chart.length() == 9216)
	assert(not vision.valid(null) and not vision.valid(chart.left(-1)) and not vision.valid("x" + chart.substr(1)))
	vision.reset("")
	assert(not vision.explored(outpost) and vision.coverage() == opening)
	vision.reset(chart)
	assert(vision.explored(outpost) and vision.snapshot() == chart)
	_legacy(vision)
	ops.grid._spawn("RadarArray", Vector2i(12, 17), 600.0, 0.0, false)
	ops.grid._power()
	vision.refresh()
	var flank: Vector2 = Vector2(-40, 4)
	assert(vision.sees(flank))
	ops.battle.blind = 5.0
	vision.refresh()
	assert(not vision.sees(flank) and vision.explored(flank))
	print("Vision integration passed")
	get_tree().quit(0)
