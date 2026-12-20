class_name KharosHistoryTest
extends Node

const PAD: Vector2i = Vector2i(97, 23)
@onready var game: RelayField = $TacticalWorld
@onready var ops: FieldOperations = game.ops
@onready var book: FieldHistory = ops.history


func _photo(label: String) -> void:
	if OS.get_environment("FIELD_SHOTS").is_empty():
		return
	game.hud.folded = true
	game.notice_seconds = 0.0
	game._process(0.0)
	for frame: int in 3:
		await RenderingServer.frame_post_draw
	assert(get_viewport().get_texture().get_image().save_png(OS.get_environment("FIELD_SHOTS").path_join(label + ".png")) == OK)


func _ground() -> bool:
	assert(GameState.start_game("Kinetix Corp", 173, 192, 2, 1, true, 0, [], [], true, 0))
	ops.advisor.set_paused(true)
	ops.opening.reset({}, false)
	game.focus = Vector2(140, -21)
	game.zoom = 34.0
	game.yaw = 0.37
	game.follow = false
	var point: Vector2 = ops.grid.center(PAD)
	var surface: RegolithHistory = game.terrain._history
	var virgin: PackedByteArray = surface._pixels.duplicate()
	var credits: int = GameState.credits
	ops.blueprint("Foundation")
	ops.update_preview(game.screen(point))
	ops.cancel()
	assert(not ops.grid.place("Foundation", GridBuilder.HQ))
	book.tick(ops, 0.3)
	assert(GameState.credits == credits and book.worksites.is_empty() and virgin == surface._pixels)
	await _photo("01-before")
	assert(ops.grid.place("Foundation", PAD))
	assert(book.worksites[point] == 0.0 and GameState.credits == credits - 180)
	book.tick(ops, 0.01)
	assert(virgin != surface._pixels)
	await _photo("02-graded")
	assert(ops.grid.place("SilicaRefinery", PAD))
	ops.grid.tick(10)
	book.tick(ops, 0.3)
	assert(book.worksites[point] == 0.5)
	await _photo("03-half")
	ops.grid.tick(10)
	var plant: BuildingBase = ops.grid.at(PAD)
	assert(book.worksites[point] == 1.0 and GameState.credits == credits - 780)
	ops.grid.damage(plant, 960)
	ops.record_hit(point + Vector2(3.0, 0.5), 1.0, 0.95, false)
	book.tick(ops, 0.3)
	var worn: PackedByteArray = surface._pixels.duplicate()
	await _photo("04-damaged")
	assert(ops.grid.repair(plant) and GameState.credits == credits - 960)
	book.tick(ops, 0.3)
	assert(surface._pixels == worn)
	var snap: Dictionary = book.snapshot()
	assert(GameState.save_game().begins_with("Saved"))
	assert(GameState.load_game().begins_with("Loaded"))
	ops.opening.reset({}, false)
	book.tick(ops, 0.3)
	assert(book.snapshot() == snap and game.terrain._history._pixels == worn)
	game.focus = Vector2(140, -21)
	game.zoom = 34.0
	await _photo("05-restored")
	book.reset(ops, {})
	assert(book.worksites.is_empty() and book.scars.is_empty())
	book.tick(ops, 0.3)
	assert(book.worksites[point] == 1.0)
	var seam: Vector2 = ops.vein(12)
	assert(not ops.vision.sees(seam))
	ops.extract_ore(12, 225)
	ops.record_hit(seam, 1.0, 1.0, true)
	book.tick(ops, 0.01)
	assert(not book.mines.has(seam) and book.scars.is_empty())
	var home: Vector2 = game.rover.pos
	game.rover.pos = seam
	ops.vision.refresh()
	game.rover.pos = home
	ops.vision.refresh()
	ops.extract_ore(12, 225)
	book.tick(ops, 0.3)
	assert(not ops.vision.sees(seam) and book.mines[seam] == 0.25)
	game.rover.pos = seam
	ops.vision.refresh()
	assert(book.mines[seam] == 0.50)
	return true


func _flood() -> bool:
	var terrain: KharosTerrain = game.terrain
	var site: Vector2 = ops.vein(0)
	book.reset(ops, {})
	var soil: RegolithHistory = terrain._history
	var before: float = terrain.height_at(site.x, site.y)
	for i: int in 500:
		book.impact(site, float(i % 11) * 0.1, false)
	book.impact(site, 1.0, true)
	book.tick(ops, 0.3)
	assert(book.scars.size() == 1 and book.scars[0].y == 4.0)
	var floor_y: float = terrain.height_at(site.x, site.y)
	assert(floor_y < before)
	for index: int in 180:
		var offset: Vector2 = Vector2(index % 15, index / 15) * 2.45
		book.impact(site - Vector2(32, 24) + offset, (index % 10) / 10.0, index % 8 == 3)
		book.tick(ops, 0.3)
		if index % 15 != 14:
			continue
		var copy: RegolithHistory = RegolithHistory.new(KharosTerrain.EXTENT, KharosTerrain.STEP, KharosTerrain.CELLS, soil._shelves)
		assert(copy.update(soil._sites, soil._mines, soil._scars, soil._ruts))
		assert(copy._pixels == soil._pixels and copy.height_bytes == soil.height_bytes)
	assert(book.scars.size() == FieldHistory.SCAR_LIMIT)
	assert(terrain.height_at(site.x, site.y) == floor_y)
	print("500 strikes, 180 overlaps, 12 equal full rebuilds / depth ", before - floor_y, " / marks ", book.scars.size())
	return true


func _ready() -> void:
	if FileAccess.file_exists(GameState.SAVE_PATH) or FileAccess.file_exists(PlanetRun.PROFILE):
		get_tree().quit(1)
		return
	game.set_process(false)
	AudioSynth.muted = true
	for stem: AudioStreamPlayer in AudioSynth._score:
		stem.stop()
	if not await _ground() or not _flood():
		get_tree().quit(1)
		return
	print("Kharos site commits, repair, restored layers, brief sight, hidden work and capped flood passed")
	get_tree().quit(0)
