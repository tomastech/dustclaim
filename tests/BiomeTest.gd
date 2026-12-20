class_name BiomeTest
extends Node

@onready var game: RelayField = $TacticalWorld


func _maps() -> void:
	for slot: int in GameState.SIZES.size():
		var extent: int = GameState.SIZES[slot]
		for trial: int in 15:
			var bots: int = 0 if trial % 4 == 0 else GameState.MAX_BOTS[slot]
			for i: int in PlanetRun.WORLDS.size():
				GameState._configure(2173 + trial * 105, extent, bots, 1, true, 0, [], [], i)
				assert(KharosTerrain.biome == i and KharosTerrain.VEINS.size() == KharosTerrain.vein_count(extent, bots))
				for p: Vector2 in KharosTerrain.RIVAL_SITES + [KharosTerrain.HOME]:
					assert(game.terrain.is_basalt(p) and game.terrain.clear_ground(p, 10.0))
				for vein: Vector3 in KharosTerrain.VEINS:
					assert(not game.terrain.is_basalt(Vector2(vein.x, vein.z)))


func _terrain() -> Array:
	var dunes: MeshInstance3D = game.terrain.get_node("Dunes")
	var surface: ShaderMaterial = dunes.material_override
	assert(surface.get_shader_parameter("biome") == KharosTerrain.biome)
	assert(surface.get_shader_parameter("grain_map") == KharosTerrain._grain)
	assert(surface.get_shader_parameter("fault_map") == KharosTerrain._joints)
	assert(surface.get_shader_parameter("art") == preload("res://assets/textures/orbital.png"))
	assert(surface.get_shader_parameter("offset") == KharosTerrain._phase)
	var variation: float = 0.0
	for z: int in range(-96, 96, 12):
		for x: int in range(-96, 96, 12):
			var h: float = KharosTerrain._land_height(x, z)
			var next: float = KharosTerrain._land_height(x + PI / 0.21, z)
			variation += absf(next - h)
	assert(variation / 256 > 0.10, "Elevation repeated at the former Vesper canyon spacing")
	var vein: Vector3 = KharosTerrain.VEINS[0]
	var point: Vector2 = Vector2(vein.x, vein.z).snapped(Vector2.ONE * KharosTerrain.STEP)
	var tiles: Array[Node] = dunes.get_children()
	tiles.append(dunes)
	var shaded: bool = false
	var triangles: int = 0
	for part: MeshInstance3D in tiles:
		assert(part.material_override == surface)
		var bounds: AABB = part.mesh.get_aabb()
		triangles += part.mesh.surface_get_array_index_len(0) / 3
		if point.x < bounds.position.x or point.x > bounds.end.x or point.y < bounds.position.z or point.y > bounds.end.z:
			continue
		var data: Array = part.mesh.surface_get_arrays(0)
		var vertices: PackedVector3Array = data[Mesh.ARRAY_VERTEX]
		var shade: PackedVector2Array = data[Mesh.ARRAY_TEX_UV]
		for index: int in vertices.size():
			if Vector2(vertices[index].x, vertices[index].z) == point:
				assert(shade[index].y < 0.8)
				shaded = true
	assert(shaded and triangles == 2 * KharosTerrain.CELLS * (KharosTerrain.CELLS + 4))
	var pads: PackedVector2Array = []
	var heights: PackedFloat32Array = []
	for p: Vector2 in KharosTerrain.site_candidates():
		if game.terrain.is_basalt(p):
			pads.append(p)
	for sample: Vector2 in [Vector2(42, -39), Vector2(-5, 23), Vector2(-15, -30), Vector2(58, 65), Vector2(71, -70)]:
		heights.append(game.terrain.height_at(sample.x, sample.y))
	return [KharosTerrain.VEINS.duplicate(), pads, heights, game.terrain._dust(Vector3.ZERO, 15.0)]


func _ready() -> void:
	var capture: bool = "--capture" in OS.get_cmdline_user_args()
	var overview: bool = "--overview" in OS.get_cmdline_user_args()
	if not capture:
		get_tree().quit(1)
	AudioSynth.muted = true
	for stem: AudioStreamPlayer in AudioSynth._score:
		stem.stop()
	if not capture:
		_maps()
	var layouts: Array = []
	for i: int in PlanetRun.WORLDS.size():
		assert(GameState.start_game("Kinetix Corp", 173, 144, 2, 1, true, 0, [], [], true, i))
		assert(KharosTerrain.biome == i)
		for p: Vector2 in KharosTerrain.RIVAL_SITES:
			assert(not game.find_route(game.rover.pos, p, false).is_empty())
		var layout: Array = _terrain()
		for other: Array in layouts:
			for j: int in layout.size():
				assert(layout[j] != other[j])
		layouts.append(layout)
		if capture:
			print(PlanetRun.WORLDS[i], " layout ", hash([layout[0], layout[1], game.terrain.obstacles()]))
			game.ops.paused = true
			for wide: int in (2 if overview else 1):
				game.zoom = 144.0 if wide else 42.0
				game.hud.visible = not wide
				game.ops.vision.visible = not wide
				if wide:
					game.focus = Vector2.ZERO
				for frame: int in 3:
					await RenderingServer.frame_post_draw
				var image: Image = get_viewport().get_texture().get_image()
				if image.save_png("user://%s%d.png" % ["overview" if wide else "biome", i]) != OK:
					get_tree().quit(1)
					return
	if capture:
		print("Terrain captures saved to ", OS.get_user_data_dir())
	assert(GameState.start_game("Kinetix Corp", 173, 144, 2, 1))
	assert(KharosTerrain.biome == 0 and _terrain() == layouts[0])
	if capture:
		await get_tree().create_timer(0.3).timeout
	print("Six world meshes, buildable shelves, deposits, rival paths and map replay passed")
	get_tree().quit(0)
