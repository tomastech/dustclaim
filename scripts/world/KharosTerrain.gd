class_name KharosTerrain
extends Node3D

const Trim = preload("res://scripts/world/Trim.gd")
const History = preload("res://scripts/world/RegolithHistory.gd")
enum { KHAROS, EMBER, NACRE, MERIDIAN, VESPER, GLASSWATER }
const LANDSCAPES: Array[String] = ["Basalt dunes", "Volcanic ridges", "Pearl ice flats", "Gold terraces", "Fracture valleys", "Crystal shoals"]
const MINERALS: Array[Color] = [Color("35e9d8"), Color("ffbf30"), Color("3763ff"), Color("ffef72"), Color("ff64b7"), Color("67ffa2")]
const LOWLAND: Array[Color] = [Color("c86531"), Color("ed4b21"), Color("497a9c"), Color("744729"), Color("281542"), Color("185e69")]
const CREST: Array[Color] = [Color("ffb766"), Color("632b31"), Color("c8dbee"), Color("edd16f"), Color("ca91d7"), Color("93e1cb")]
const BEDROCK: Array[Color] = [Color("414048"), Color("302736"), Color("354960"), Color("46372c"), Color("292035"), Color("163d4b")]
const ORE_LEVEL: Array[float] = [0.0, -0.36, -0.13, -0.65, -0.6, -0.22]
const MESA_HEIGHT: Array[float] = [1.0, 1.28, 0.62, 1.14, 1.52, 0.76]
const PRISM_RADIUS: float = 0.15
const CRYSTAL_HEIGHT: Array[float] = [1.0, 1.12, 1.4, 0.8, 1.6, 0.83]
static var biome: int = KHAROS
static var EXTENT: float = 192.0
static var LIMIT: float = 190.0
static var BUILD_LIMIT: float = 186.0
static var STEP: float = 1.5
static var CELLS: int = 256
const LEGACY_VEIN_COUNT: int = 11
const DEFAULT_LOCATIONS: Array[Vector2] = [Vector2(-10, 0), Vector2(12, -6), Vector2(27, 16), Vector2(-28, -20), Vector2(13, -30)]
const DEFAULT_BASES: Dictionary = {"192.0.2.81": Vector2(148, -132), "192.0.2.96": Vector2(-144, 132)}
static var HOME: Vector2 = Vector2(-10, 0)
static var SITES: Array[Vector2] = DEFAULT_LOCATIONS.slice(1)
const LEGACY_CORES: Dictionary = {"192.0.2.81": Vector2(42, -40), "192.0.2.96": Vector2(-38, 38)}
static var RIVAL_SITES: Array[Vector2] = [Vector2(148, -132), Vector2(-144, 132)]
const SHELVES: Array[Vector4] = [
	Vector4(148, -132, 20, 20), Vector4(-144, 132, 20, 20),
	Vector4(94, -78, 10, 15), Vector4(-90, 80, 11, 16),
	Vector4(148, 138, 10, 17), Vector4(-151, -136, 10, 17),
	Vector4(-164, 29, 13, 9), Vector4(162, -30, 17, 10),
	Vector4(-106, 2, 10, 14), Vector4(105, 10, 11, 17),
	Vector4(2, -106, 15, 11), Vector4(9, 111, 18, 11),
	Vector4(-106, -92, 16, 10), Vector4(106, 97, 17, 11),
	Vector4(-58, -150, 11, 16), Vector4(57, 151, 11, 16),
	Vector4(-11, 152, 15, 10), Vector4(11, -144, 18, 11),
	Vector4(-149, -69, 10, 17), Vector4(143, 59, 10, 16),
	Vector4(-96, 165, 11, 13), Vector4(84, -170, 11, 13),
	Vector4(-59, -105, 8, 16), Vector4(55, 102, 9, 17),
	Vector4(-170, 86, 13, 7), Vector4(174, -84, 11, 8),
	Vector4(51, -116, 15, 9), Vector4(-57, 123, 14, 8),
	Vector4(-119, -34, 15, 8), Vector4(122, 34, 15, 8)
]
const MESAS: Array[Vector3] = [
	Vector3(-25, 3.8, -10), Vector3(-21, 1.9, -9), Vector3(-6, 3.5, -17.5),
	Vector3(-2, 1.6, -17), Vector3(23, 4.1, -8), Vector3(21, 2.1, -4.7),
	Vector3(-44, 4.0, 7), Vector3(-42, 2.1, 3), Vector3(15, 2.9, 18.5),
	Vector3(-37, 5, -13), Vector3(-34, 3.8, -9), Vector3(-20, 4, -32),
	Vector3(-8, 3.2, -37), Vector3(3, 5, -40), Vector3(19, 3, -39),
	Vector3(33, 5, -22), Vector3(35, 3, -26), Vector3(38, 4.5, 9),
	Vector3(34, 3, 28), Vector3(0, 4.5, 25), Vector3(-22, 4.8, 29)
]
const DEFAULT_VEINS: Array[Vector3] = [
	Vector3(1, 1.6, 9), Vector3(-2.1, 1.65, -7.5), Vector3(9.7, 1.4, 5),
	Vector3(18, 1.7, -11), Vector3(-15, 1.5, -9.5), Vector3(-24, 2, -28),
	Vector3(5, 1.8, -24), Vector3(20, 1.7, -27), Vector3(30, 2, 7),
	Vector3(23, 1.6, 23), Vector3(-41, 2, 18),
	Vector3(128, 2, -117), Vector3(-124, 2, 116), Vector3(80, 2.4, -76), Vector3(-76, 2.4, 78),
	Vector3(167, 1.9, -151), Vector3(-164, 1.9, 151), Vector3(162, 2.6, 136), Vector3(-166, 2.6, -131),
	Vector3(-164, 2.2, 14), Vector3(164, 2.2, -14), Vector3(-90, 2.1, -2), Vector3(89, 2.1, 8),
	Vector3(0, 2.1, -91), Vector3(14, 2.1, 96), Vector3(-103, 2.2, -77), Vector3(104, 2.3, 81),
	Vector3(-74, 2.5, -153), Vector3(72, 2.5, 154), Vector3(-6, 2.3, 168), Vector3(8, 2.3, -160),
	Vector3(-164, 2.4, -66), Vector3(158, 2.4, 56), Vector3(-112, 2.3, 164), Vector3(100, 2.3, -170)
]
static var VEINS: Array[Vector3] = DEFAULT_VEINS.duplicate()
const SPIRES: Array[Vector3] = [
	Vector3(-117, 6.4, -151), Vector3(-112, 4.7, -145), Vector3(-109, 3.2, -140),
	Vector3(118, 7.5, 138), Vector3(124, 4.5, 140), Vector3(115, 3.2, 130),
	Vector3(63, 5.2, -67), Vector3(67, 3.2, -65), Vector3(-63, 5.1, 68),
	Vector3(-139, 5.8, 51), Vector3(-134, 3.1, 54), Vector3(140, 6.2, -51),
	Vector3(28, 5.7, -126), Vector3(24, 4.0, -131), Vector3(-33, 5.2, 133),
	Vector3(122, 5.0, -92), Vector3(127, 3.5, -90), Vector3(-112, 5.6, 96)
]
const STRATA: Array[Vector2] = [
	Vector2(1, -0.5), Vector2(0.94, 0.18), Vector2(0.78, 0.24), Vector2(0.76, 0.43),
	Vector2(0.68, 0.49), Vector2(0.59, 0.81), Vector2(0.66, 0.85), Vector2(0.58, 1)
]
const ROCK: Array[Color] = [
	Color("784132"), Color("c46536"), Color("973f28"), Color("e2874c"),
	Color("8b3929"), Color("542e31"), Color("b45734"), Color("d8814e")
]

var _heights: PackedFloat32Array = PackedFloat32Array()
const CHUNK: float = 96.0
var _rock_chunks: Dictionary = {}
var _surface: SurfaceTool = SurfaceTool.new()
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _placements: Dictionary = {}
var _drawn: int = -1
var _rendered_map: Array = []
var _stone: ShaderMaterial
var _cliffs: ShaderMaterial
var _history: History
var wind: Vector2 = Vector2.RIGHT
var exposure: float = 0.0
var _ore: MultiMesh
var _tailings: MultiMeshInstance3D
var _shards: Array[Transform3D] = []
var _summits: Dictionary = {}
var _branch_axes: Array[Basis] = []
var _prism_points: PackedVector3Array = []
var _spent: PackedFloat32Array = []
var ore_tips: PackedFloat32Array = []
var _selection: Vector3 = Vector3.ZERO
var _perimeters: PackedVector3Array = []
static var _grain: ImageTexture
static var _joints: ImageTexture
static var _erosion: FastNoiseLite = FastNoiseLite.new()
static var epoch: int = 0
static var randomized: bool = false
static var _map_seed: int = 0
static var _phase: Vector2 = Vector2.ZERO
static var _visual_state: int = 0
static var _map_key: Array = []
static var _discs: Array[Vector3] = []
static var _shelves: Dictionary = {}
static var _nearby: Dictionary = {}
static var _pads: Array[Vector4] = []
static var _ore_cells: Dictionary = {}


func _init() -> void:
	if epoch == 0:
		configure_map(0, 192, DEFAULT_LOCATIONS, DEFAULT_BASES, false)


static func vein_count(extent: int, bots: int) -> int:
	return DEFAULT_VEINS.size() + 6 * maxi(0, bots - 2) + 16 * maxi(0, floori((extent - 240) / 48.0))


static func configure_map(seed_value: int, extent: int, locations: Array[Vector2], bases: Dictionary, generated: bool, biome_id: int = KHAROS) -> void:
	var seed_key: int = seed_value if generated else 0
	if not generated or biome_id < 0 or biome_id >= LANDSCAPES.size():
		biome_id = KHAROS
	var sides: Array[Vector2] = []
	var keys: Array = bases.keys()
	keys.sort()
	for ip: String in keys:
		sides.append(bases[ip])
	var key: Array = [generated, seed_key, float(extent), locations[0], locations.slice(1), keys, sides, biome_id]
	if _map_key == key:
		return
	epoch += 1
	biome = biome_id
	_map_seed = seed_key
	_erosion.seed = seed_key ^ (biome * 48611)
	_erosion.frequency = 1.0
	_erosion.fractal_type = FastNoiseLite.FRACTAL_NONE
	randomized = generated
	EXTENT = float(extent)
	LIMIT = EXTENT - 2.0
	BUILD_LIMIT = EXTENT - 6.0
	STEP = 2.0 if extent > 240 else 1.5
	CELLS = roundi(EXTENT * 2.0 / STEP)
	HOME = locations[0]
	SITES = locations.slice(1)
	RIVAL_SITES = sides
	_map_key = key
	_phase = Vector2.ZERO
	_discs.clear()
	_shelves.clear()
	_nearby.clear()
	_pads.clear()
	_ore_cells.clear()
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	if generated:
		rng.seed = seed_key ^ 0x315A5E ^ (biome * 0x9E3779B9)
		_phase = Vector2(rng.randf_range(-32.0, 32.0), rng.randf_range(-32.0, 32.0))
		_generate(rng)
	else:
		rng.seed = 1904
		_legacy(rng)
	for i: int in VEINS.size():
		var vein: Vector3 = VEINS[i]
		_index(_ore_cells, Vector2(vein.x, vein.z), Vector2.ONE * ForwardBases.ORE_RANGE, i)
	_visual_state = rng.state


const PRACTICE_RIDGE: Array[Vector3] = [Vector3(-25, 5.6, -10), Vector3(-26, 5.0, -23)]
const PRACTICE_SHELF: Array[Vector4] = [Vector4(-12, -9, 6, 9), Vector4(-14, -21, 6, 9), Vector4(-16, -29, 6, 5)]


func practice_basin() -> void:
	# Invalidate the shape even when the next ordinary landing uses this seed.
	_map_key = _map_key + ["split ridge"]
	epoch += 1
	for ridge: Vector3 in PRACTICE_RIDGE:
		var point := HOME + Vector2(ridge.x, ridge.z)
		assert(clear_ground(point, ridge.y + 1.8))
		_disc(point, ridge.y)
	for piece: Vector4 in PRACTICE_SHELF:
		_pad(piece + Vector4(HOME.x, HOME.y, 0, 0))


static func _pad(shelf: Vector4) -> void:
	_pads.append(shelf)
	var span: Vector2 = Vector2(shelf.z, shelf.w) + Vector2(7.0, 7.0)
	_index(_shelves, Vector2(shelf.x, shelf.y), span, shelf)


static func site_candidates() -> Array:
	var limit: int = int(BUILD_LIMIT)
	if not randomized:
		var legacy: Array[Vector2] = []
		for x: int in range(-limit, limit + 1, 2):
			for z: int in range(-limit, limit + 1, 2):
				legacy.append(Vector2(x, z))
		return legacy
	var cells: Dictionary = {}
	for region: Vector4 in _pads:
		var x_start: int = maxi(-limit, ceili((region.x - region.z) * 0.5) * 2)
		var z_start: int = maxi(-limit, ceili((region.y - region.w) * 0.5) * 2)
		for x: int in range(x_start, mini(limit, floori(region.x + region.z)) + 1, 2):
			for z: int in range(z_start, mini(limit, floori(region.y + region.w)) + 1, 2):
				cells[Vector2(x, z)] = true
	var ordered: Array = cells.keys()
	ordered.sort()
	return ordered


static func ore_candidates(point: Vector2) -> Array:
	return _ore_cells.get(_sector(point), [])


static func _disc(point: Vector2, radius: float, ore: bool = false) -> void:
	var stone: Vector3 = Vector3(point.x, radius, point.y)
	_discs.append(stone)
	if ore:
		VEINS.append(stone)
	_index(_nearby, point, Vector2.ONE * (radius + (14.0 if randomized else 5.0)), stone)


static func _sector(p: Vector2) -> Vector2i:
	return Vector2i((p / 32.0).floor())


static func _index(buckets: Dictionary, point: Vector2, span: Vector2, item: Variant) -> void:
	var lower: Vector2i = _sector(point - span)
	var upper: Vector2i = _sector(point + span)
	for x: int in range(lower.x, upper.x + 1):
		for z: int in range(lower.y, upper.y + 1):
			var key: Vector2i = Vector2i(x, z)
			if not buckets.has(key):
				buckets[key] = []
			buckets[key].append(item)


func clear_ground(point: Vector2, width: float) -> bool:
	return _available(point, width)


static func _available(point: Vector2, width: float) -> bool:
	var candidates: Array = _nearby.get(_sector(point), []) if width <= (14.0 if randomized else 5.0) else _discs
	for rock: Vector3 in candidates:
		var radius: float = width + rock.y
		if point.distance_squared_to(Vector2(rock.x, rock.z)) < radius * radius:
			return false
	return true


static func _legacy(rng: RandomNumberGenerator) -> void:
	for shelf: Vector4 in SHELVES:
		_pad(shelf)
	VEINS.assign(DEFAULT_VEINS)
	_discs.assign(MESAS)
	_discs.append_array(VEINS)
	for i: int in range(90):
		var p: Vector2 = Vector2(rng.randf_range(-74, 74), rng.randf_range(-74, 74))
		if maxf(absf(p.x), absf(p.y)) > 43.0 and _original_shelf(p.x, p.y) > 12:
			_discs.append(Vector3(p.x, rng.randf_range(1.7, 5.3), p.y))
	_discs.append_array(SPIRES)
	for disc: Vector3 in _discs:
		_index(_nearby, Vector2(disc.x, disc.z), Vector2.ONE * (disc.y + 5.0), disc)
	for i: int in range(260):
		var p: Vector2 = Vector2(rng.randf_range(-188, 188), rng.randf_range(-188, 188))
		if maxf(absf(p.x), absf(p.y)) < 79.0 or _basalt(p.x, p.y) < 14:
			continue
		var radius: float = rng.randf_range(1.7, 4.7)
		if _available(p, radius + 3.0):
			_disc(p, radius)


static func _generate(rng: RandomNumberGenerator) -> void:
	VEINS.clear()
	var target: int = vein_count(int(EXTENT), RIVAL_SITES.size())
	_pad(Vector4(HOME.x, HOME.y, 7, 7))
	_pad(Vector4(HOME.x - 12, HOME.y + 8, rng.randi_range(18, 19), rng.randi_range(14, 16)))
	_pad(Vector4(HOME.x - 4, HOME.y - 29, 8, 8))
	_pad(Vector4(HOME.x + 25, HOME.y + 22, 8, 9))
	_disc(HOME + Vector2(rng.randi_range(13, 15), rng.randi_range(12, 14)), 1.7, true)
	_disc(HOME + Vector2(rng.randi_range(9, 12), -rng.randi_range(9, 12)), 1.6, true)
	_disc(HOME + Vector2(-rng.randi_range(4, 6), -rng.randi_range(11, 13)), 1.5, true)
	_disc(HOME + Vector2(rng.randi_range(25, 28), -rng.randi_range(16, 18)), 1.9, true)
	_disc(HOME + Vector2(-rng.randi_range(16, 18), -rng.randi_range(31, 34)), 2.0, true)
	for p: Vector2 in [Vector2(-26, -11), Vector2(-12, -15), Vector2(6, -23), Vector2(14, -32), Vector2(37, -8), Vector2(41, 5), Vector2(7, 26), Vector2(-21, 29)]:
		var point: Vector2 = HOME + p + Vector2(rng.randi_range(-2, 2), rng.randi_range(-2, 2))
		var radius: float = rng.randf_range(2.3, 4.5)
		if _available(point, radius + 6.0) and _basalt(point.x, point.y) >= 10.0 and _relay_clear(point, radius + 10.0):
			_disc(point, radius)
	for core: Vector2 in RIVAL_SITES:
		_pad(Vector4(core.x, core.y, 20, 20))
		var slope: float = -1.0 if rng.randi_range(0, 1) == 0 else 1.0
		var axis: Vector2 = Vector2(20, 18 * slope)
		if rng.randi_range(0, 1) == 1:
			axis = Vector2(axis.y, axis.x)
		_disc(core + axis, 2.0, true)
		_disc(core - axis, 2.0, true)
	var clusters: PackedVector2Array = []
	var edge: int = int(EXTENT) - 25
	for core: Vector2 in RIVAL_SITES:
		var inward: Vector2 = core.direction_to(HOME)
		for trial: int in range(128):
			var heading: Vector2 = inward.rotated(rng.randf_range(-1.35, 1.35))
			var choice: Vector2 = (core + heading * rng.randi_range(70, 97)).round()
			if maxf(absf(choice.x), absf(choice.y)) > edge or choice.distance_squared_to(HOME) < 90.0 * 90.0:
				continue
			if _basin(rng, clusters, choice, 42.0):
				break
	for trial: int in range(3200):
		if VEINS.size() >= target:
			break
		var candidate: Vector2 = Vector2(rng.randi_range(-edge, edge), rng.randi_range(-edge, edge))
		_basin(rng, clusters, candidate, 42.0 if trial < 400 else 34.0, trial < 800)
	if VEINS.size() < target:
		for x: int in range(-edge, edge, 10):
			for z: int in range(-edge, edge, 10):
				if VEINS.size() == target:
					break
				var p: Vector2 = Vector2(x, z)
				if _frontier(p, 14.0) and _basalt(x, z) > 12.0 and _available(p, 12.0):
					_disc(p, 2.0, true)
	var density: float = 120.0 if EXTENT > 240 else 95.0
	density *= [1.0, 0.8, 1.8, 1.1, 0.72, 1.35][biome]
	for trial: int in range(roundi(EXTENT * EXTENT / density)):
		var p: Vector2 = Vector2(rng.randf_range(-BUILD_LIMIT, BUILD_LIMIT), rng.randf_range(-BUILD_LIMIT, BUILD_LIMIT))
		if not _frontier(p, 6.0) or _basalt(p.x, p.y) < 14.0:
			continue
		var radius: float = rng.randf_range(5.2, 7.1) if trial % 11 == 0 else rng.randf_range(1.6, 4.4)
		if _available(p, radius + 6.5):
			_disc(p, radius)


static func _relay_clear(point: Vector2, spacing: float) -> bool:
	for site: Vector2 in SITES:
		if point.distance_squared_to(site) < spacing * spacing:
			return false
	return true


static func _frontier(p: Vector2, margin: float) -> bool:
	if Rect2(HOME - Vector2(30, 40), Vector2(78, 72)).grow(margin).has_point(p):
		return false
	for base: Vector2 in RIVAL_SITES:
		if p.distance_to(base) < 33.0 + margin:
			return false
	return true


static func _basin(rng: RandomNumberGenerator, clusters: PackedVector2Array, center: Vector2, spacing: float, prefer_seams: bool = false) -> bool:
	if not _frontier(center, 20.0):
		return false
	for basin: Vector2 in clusters:
		if center.distance_squared_to(basin) < spacing * spacing:
			return false
	var axis: Vector2 = Vector2.from_angle(PI * 0.5 * rng.randi_range(0, 3)).round()
	var pad: Vector2 = center - axis * 8.0
	var ore: Vector2 = center + axis * 8.0
	if prefer_seams and biome != KHAROS and _ore_score(ore.x, ore.y) > ORE_LEVEL[biome]:
		return false
	var depth: float = rng.randi_range(8, 10)
	var width: float = rng.randi_range(10, 13)
	if spacing <= 34.0 and biome == KHAROS:
		width = 10.0
		depth = 8.0
	elif biome != KHAROS:
		depth = [0, 8, 10, 10, 7, 7][biome]
		width = [0, 9, 12, 14, 12, 14][biome]
	_pad(Vector4(pad.x, pad.y, depth if axis.y == 0.0 else width, depth if axis.x == 0.0 else width))
	_disc(ore, rng.randf_range(1.8, 2.6), true)
	clusters.append(center)
	return true


func _ready() -> void:
	rebuild()


func _mesh_current() -> bool:
	if _drawn != epoch and _rendered_map == _map_key:
		_drawn = epoch
	return _drawn == epoch


func rebuild(progress: MatchSetup.Landing = null) -> void:
	if _mesh_current():
		update_history([], [], [])
		_climate()
		return
	_drawn = epoch
	_rendered_map = _map_key
	for node: Node in get_children():
		if node.name in ["Dunes", "Strata", "BasaltMesa", "BasaltPebble", "AetherSilica", "Tailings"]:
			remove_child(node)
			node.queue_free()
	_heights.clear()
	_shards.clear()
	_summits.clear()
	_ore = null
	_tailings = null
	_spent.clear()
	_spent.resize(VEINS.size())
	_spent.fill(-1.0)
	ore_tips.resize(VEINS.size())
	_surface.clear()
	for model: String in ["BasaltMesa", "BasaltPebble", "AetherSilica"]:
		var path: String = "res://assets/models/" + model + ".glb"
		if ResourceLoader.exists(path):
			var packed: PackedScene = load(path) as PackedScene
			if packed == null:
				continue
			var root: Node = packed.instantiate()
			var parts: Array[Node] = root.find_children("*", "MeshInstance3D", true, false)
			if root is MeshInstance3D:
				parts.push_front(root)
			if not parts.is_empty() and (parts[0] as MeshInstance3D).mesh != null:
				var batch: MultiMeshInstance3D = MultiMeshInstance3D.new()
				batch.name = model
				batch.multimesh = MultiMesh.new()
				batch.multimesh.transform_format = MultiMesh.TRANSFORM_3D
				var mesh: Mesh = (parts[0] as MeshInstance3D).mesh
				if biome != KHAROS:
					mesh = Trim.paint(mesh, 5, MINERALS[biome] if model == "AetherSilica" else CREST[biome].darkened(0.24))
				batch.multimesh.mesh = mesh
				batch.material_override = Trim.material()
				add_child(batch)
				_placements[model] = _shards if model == "AetherSilica" else []
			root.free()
	await _ground(progress)
	_rng.seed = (_map_seed ^ 0x315A5E ^ (biome * 0x9E3779B9)) if randomized else 1904
	_rng.state = _visual_state
	var origin: Vector2 = HOME + Vector2(10, 0)
	for index: int in _discs.size():
		if progress and index % 8 == 0:
			await progress.checkpoint(0.54 + 0.09 * index / _discs.size())
		var disc: Vector3 = _discs[index]
		var center: Vector3 = Vector3(disc.x, height_at(disc.x, disc.z), disc.z)
		if disc in VEINS:
			_crystals(center, disc.y)
		else:
			_rock(center, disc.y, true)
		for i: int in range(12 if maxf(absf(disc.x - origin.x), absf(disc.z - origin.y)) < 70.0 else 4):
			var offset: Vector2 = Vector2.from_angle(_rng.randf() * TAU) * disc.y * _rng.randf_range(0.75, 1.5)
			_pebble(center.x + offset.x, center.z + offset.y, _rng.randf_range(0.1, 0.43))
	for i: int in range(700):
		if progress and i % 128 == 0:
			await progress.checkpoint(0.63)
		var p: Vector2 = origin + Vector2(_rng.randf_range(-67, 67), _rng.randf_range(-67, 67))
		if maxf(absf(p.x), absf(p.y)) > LIMIT:
			continue
		if _basalt(p.x, p.y) > 7.3:
			_pebble(p.x, p.y, _rng.randf_range(0.06, 0.24))
	for i: int in range(520):
		if progress and i % 128 == 0:
			await progress.checkpoint(0.64)
		var p: Vector2 = origin + Vector2(_rng.randf_range(-43, 3), _rng.randf_range(-11, 27))
		if absf(_basalt(p.x, p.y) - 8.2) < 1.5:
			_pebble(p.x, p.y, _rng.randf_range(0.09, 0.42))
	for i: int in range(750):
		if progress and i % 128 == 0:
			await progress.checkpoint(0.65)
		var p: Vector2 = Vector2(_rng.randf_range(-LIMIT, LIMIT), _rng.randf_range(-LIMIT, LIMIT))
		if maxf(absf(p.x - origin.x), absf(p.y - origin.y)) >= 70 and _basalt(p.x, p.y) > 8.0:
			_pebble(p.x, p.y, _rng.randf_range(0.08, 0.45))
	for chunk: SurfaceTool in _rock_chunks.values():
		if progress:
			await progress.checkpoint(0.66)
		_surface = chunk
		_finish("Strata")
	_rock_chunks.clear()
	if not _shards.is_empty() and not _placements.has("AetherSilica"):
		var crystals: MultiMeshInstance3D = MultiMeshInstance3D.new()
		crystals.name = "AetherSilica"
		crystals.multimesh = MultiMesh.new()
		crystals.multimesh.transform_format = MultiMesh.TRANSFORM_3D
		crystals.multimesh.mesh = _prism()
		crystals.material_override = Trim.material()
		add_child(crystals)
		_placements.AetherSilica = _shards
	for model: String in _placements:
		var batch: MultiMesh = (get_node(model) as MultiMeshInstance3D).multimesh
		if model == "AetherSilica":
			_ore = batch
			_ore.use_colors = true
		batch.instance_count = _placements[model].size()
		if batch == _ore:
			_branch_axes.resize(batch.instance_count)
			_lower_ore()
			continue
		for i: int in range(batch.instance_count):
			batch.set_instance_transform(i, _placements[model][i])
	_placements.clear()


func _finish(label: String) -> void:
	var batch: MeshInstance3D = MeshInstance3D.new()
	if label == "Dunes":
		batch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		batch.extra_cull_margin = 0.7
		batch.material_override = _stone
	else:
		batch.material_override = _cliffs if _cliffs else Trim.material()
	batch.mesh = _surface.commit()
	_surface.clear()
	var first: Node = get_node_or_null(NodePath(label))
	if first:
		first.add_child(batch)
	else:
		batch.name = label
		add_child(batch)


static func _tile(noise: FastNoiseLite) -> ImageTexture:
	var tile: Image = noise.get_seamless_image(256, 256)
	tile.generate_mipmaps()
	return ImageTexture.create_from_image(tile)


func _regolith() -> ShaderMaterial:
	if not _grain:
		var noise: FastNoiseLite = FastNoiseLite.new()
		noise.frequency = 0.036
		noise.fractal_octaves = 5
		_grain = _tile(noise)
		noise.noise_type = FastNoiseLite.TYPE_CELLULAR
		noise.cellular_return_type = FastNoiseLite.RETURN_DISTANCE2_SUB
		noise.fractal_type = FastNoiseLite.FRACTAL_NONE
		_joints = _tile(noise)
	var stone: ShaderMaterial = ShaderMaterial.new()
	stone.shader = preload("res://scripts/world/Regolith.gdshader")
	stone.set_shader_parameter("biome", biome)
	stone.set_shader_parameter("grain_map", _grain)
	stone.set_shader_parameter("fault_map", _joints)
	stone.set_shader_parameter("art", preload("res://assets/textures/orbital.png"))
	stone.set_shader_parameter("offset", _phase)
	stone.set_shader_parameter("history_map", _history.texture)
	stone.set_shader_parameter("history_span", 2.0 * EXTENT)
	stone.set_shader_parameter("relief_map", _history.relief)
	return stone


func update_history(worksites: Array[Vector3], mines: Array[Vector3], scars: Array[Vector3], ruts: Array[Vector3] = []) -> void:
	if _history and _history.update(worksites, mines, scars, ruts):
		_stone.set_shader_parameter("weathered", not (worksites.is_empty() and mines.is_empty() and scars.is_empty() and ruts.is_empty()))
		if _history.relief_changed:
			_lower_ore()


func extraction_height(seam: int) -> float:
	return minf(1.3, ore_tips[seam] * 0.82)


func _lower_ore() -> void:
	if not _ore or VEINS.is_empty():
		return
	var count: int = _shards.size() / VEINS.size()
	var basin := FieldOperations.kharos()
	var piles := 0
	for i: int in VEINS.size():
		var deposit: Vector3 = VEINS[i]
		var key: Vector2i = Vector2i((Vector2(deposit.x, deposit.z) * 8.0).round())
		var spent: float = _history.extracted.get(key, 0.0)
		var resized: bool = spent != _spent[i]
		_spent[i] = spent
		if basin and spent > 0.0:
			piles = _spoil(deposit, spent, piles)
		for j: int in count:
			var index: int = i * count + j
			var pose: Transform3D = _shards[index]
			var cut: float = minf(1.0, spent * (1.0 + float(j % 4) * 0.18))
			var sink: float = (0.16 if count > 1 else 0.0) + cut * 0.18
			pose.origin.y = height_at(pose.origin.x, pose.origin.z) - sink
			if not resized and pose.origin.y == _shards[index].origin.y:
				continue
			_shards[index] = pose
			var width: float = 1.0 - 0.58 * cut
			var height: float = 1.0 - cut * 0.99
			var shade: float = cut * 0.78
			if j == 0:
				var full: float = pose.basis.y.y * _ore.mesh.get_aabb().end.y
				if cut < 1.0 and full > sink:
					height = lerpf(1.0, minf(1.0, (0.52 + sink) / full), cut)
					width = 1.0 - 0.45 * cut
					shade = cut * 0.24
				ore_tips[i] = maxf(0.0, full * height - sink) if cut < 1.0 else 0.0
			pose.basis = pose.basis.scaled_local(Vector3(width, height, width))
			_branch_axes[index] = pose.basis if pose.basis.y.y > sink else Basis.from_scale(Vector3.ZERO)
			_ore.set_instance_transform(index, pose)
			var tint := Color.WHITE.darkened(shade)
			if basin and j > 0 and cut < 1.0:
				# The newly fractured side facets are lighter than the buried bases.
				var edge := smoothstep(0.0, 0.11, cut) * (1.0 - smoothstep(0.48, 0.85, cut))
				tint = tint.lerp(Color(0.72, 1.15, 1.08), edge * 0.75)
			_ore.set_instance_color(index, tint)
	if _tailings:
		_tailings.multimesh.visible_instance_count = piles


func _spoil(deposit: Vector3, cut: float, start: int) -> int:
	# One small fan per surveyed excavation. Rebuild only when relief changes,
	# using the same stable world bearing and surveyed fraction after reload.
	const PIECES := 12
	if not _tailings:
		_tailings = MultiMeshInstance3D.new()
		_tailings.name = "Tailings"
		_tailings.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_tailings.material_override = Trim.material()
		var cobble := CylinderMesh.new()
		cobble.top_radius = 0.23
		cobble.bottom_radius = 0.54
		cobble.height = 1.0
		cobble.radial_segments = 5
		cobble.rings = 0
		_tailings.multimesh = MultiMesh.new()
		_tailings.multimesh.transform_format = MultiMesh.TRANSFORM_3D
		_tailings.multimesh.use_colors = true
		_tailings.multimesh.mesh = Trim.paint(cobble, 5)
		_tailings.multimesh.instance_count = mini(VEINS.size(), History.MAX_MINES) * PIECES
		add_child(_tailings)
	var center := Vector2(deposit.x, deposit.z)
	var angle := fposmod(center.dot(Vector2(0.42, 0.37)), TAU)
	var amount := sqrt(cut) * PIECES
	for i: int in ceili(amount):
		var side := (1.0 if i % 2 else -1.0) * (i + 0.5) / PIECES
		var direction := angle + side * 0.59
		var shift := sin(i * 5.3 + angle)
		var point := center + Vector2.from_angle(direction) * (_history._pit_radius(cut) * (0.90 + shift * 0.18))
		var height := height_at(point.x, point.y)
		var scale_m := (0.52 + 0.60 * sqrt(cut) + shift * 0.28) * minf(1.0, amount - i)
		scale_m *= 1.0 - 0.69 * side * side
		var block := Basis(Vector3.UP, -direction + 0.44 * shift) * Basis(Vector3.RIGHT, shift * 0.19)
		block = block.scaled_local(Vector3(1.28, 0.37, 1.48) * scale_m)
		_tailings.multimesh.set_instance_transform(start, Transform3D(block, Vector3(point.x, height - 0.055 * scale_m, point.y)))
		_tailings.multimesh.set_instance_color(start, Color("b97650").darkened((1.0 + shift) * 0.22))
		start += 1
	return start


func pick_branch(seam: int, camera: Camera3D, pixel: Vector2) -> bool:
	var count: int = _shards.size() / VEINS.size()
	var radius_px: float = PRISM_RADIUS * camera.get_viewport().get_visible_rect().size.y / camera.size
	# At close range the centre prism can project beyond the ten-pixel aim strip.
	var root := seam * count
	var wide := _branch_axes[root].x.length() * radius_px > 10.0
	var sample := pixel.floor() + Vector2.ONE * 0.5
	for index: int in range(root if wide else root + 1, (seam + 1) * count):
		var axes: Basis = _branch_axes[index]
		if axes.y.y <= 0.0:
			continue
		var base: Vector3 = _shards[index].origin
		var foot: Vector2 = camera.unproject_position(base)
		var tip: Vector2 = camera.unproject_position(base + axes.y)
		var reach := axes.x.length() * radius_px + 1.21
		if pixel.distance_squared_to(Geometry2D.get_closest_point_to_segment(pixel, foot, tip)) > reach * reach:
			continue
		# Clip the narrow hit strip to the actual facets so gaps between leaning tips stay open.
		var outline: PackedVector2Array = []
		for vertex: Vector3 in _prism_points:
			outline.append(camera.unproject_position(base + axes * vertex))
		# Integer pointer coordinates can land at the corner of a covered pixel.
		# Also test its raster centre, keeping both checks inside the real silhouette.
		var hull := Geometry2D.convex_hull(outline)
		if Geometry2D.is_point_in_polygon(pixel, hull) or Geometry2D.is_point_in_polygon(sample, hull):
			return true
		for j: int in range(1, hull.size()):
			if sample.distance_squared_to(Geometry2D.get_closest_point_to_segment(sample, hull[j - 1], hull[j])) <= 0.25:
				return true
	return false


func _climate() -> void:
	# A charted landing can reuse a frontier mesh. The atmosphere belongs to the expedition.
	var run: PlanetRun = GameState.planets
	var basin: bool = FieldOperations.kharos()
	_stone.set_shader_parameter("basin", basin)
	if basin != (_cliffs != null):
		_cliffs = null
		if basin:
			_cliffs = ShaderMaterial.new()
			_cliffs.shader = preload("res://scripts/world/Strata.gdshader")
			_cliffs.set_shader_parameter("grain", _grain)
			_cliffs.set_shader_parameter("fault", _joints)
		var rocks: MeshInstance3D = get_node_or_null("Strata")
		if rocks:
			rocks.material_override = _cliffs if basin else Trim.material()
			for chunk: MeshInstance3D in rocks.get_children():
				chunk.material_override = rocks.material_override
	_selection = Vector3.ZERO
	_perimeters.clear()
	_stone.set_shader_parameter("capture_count", 0)
	exposure = 0.0
	_stone.set_shader_parameter("squad", _selection)
	_stone.set_shader_parameter("exposure", 0.0)
	var key: int = run.chart.seed if run.frontier else _map_seed
	var axis: Vector2 = Vector2.from_angle(float(key % 719) * TAU / 719.0)
	var stretch: float = 0.73 + float((key >> 10) % 70) * 0.01
	# The shader maps the world into wind space. Invert that rotation for moving objects.
	wind = Vector2(axis.x, -axis.y) * (1.7 / 1.2 / stretch)
	_stone.set_shader_parameter("wind", axis * stretch)
	_stone.set_shader_parameter("velocity", wind)
	if not run.frontier:
		_stone.set_shader_parameter("climate", -1)
		return
	var chart: Dictionary = run.chart
	_stone.set_shader_parameter("climate", chart.hazard)
	_stone.set_shader_parameter("spectrum", chart.tint)


func advance(delta: float) -> void:
	if OrbitUI.motion:
		exposure += delta


func _process(_delta: float) -> void:
	_stone.set_shader_parameter("exposure", exposure)
	# A single soft footprint keeps the selected group legible without a pass per vehicle.
	var field: RelayField = get_parent() as RelayField
	if field and field.ops:
		_capture_lines(field.ops)
		var group: SquadOrders = field.ops.squad
		var focus: Vector3 = Vector3.ZERO
		if not group.members.is_empty():
			var center: Vector2 = group.center()
			focus = Vector3(center.x, center.y, 6.0 + minf(13.0, group.members.size() * 1.8))
		if _selection != focus:
			_selection = focus
			_stone.set_shader_parameter("squad", _selection)


func _capture_lines(ops: FieldOperations) -> void:
	var front: ForwardBases = ops.forward
	var site: Vector2 = ops.events.site
	var survey: bool = site.is_finite() and not ops.events.recording() and ops.vision.sees(site)
	if not survey and front.holds.is_empty() and front.target.is_empty() and _perimeters.is_empty():
		return
	# Each active post needs one center/radius and one color. Give the player's order first slot.
	var lines: PackedVector3Array = []
	var focus: Vector2 = front.target.get("pos", Vector2.INF)
	if focus.is_finite() and ops.vision.sees(focus):
		var ink: Color = FieldHUD.RED if front.contested else FieldHUD.MINT
		lines.append(Vector3(focus.x, focus.y, ForwardBases.RADIUS))
		lines.append(Vector3(ink.r, ink.g, ink.b))
	if survey:
		lines.append(Vector3(site.x, site.y, PlanetEvents.RADIUS))
		lines.append(Vector3(FieldHUD.GOLD.r, FieldHUD.GOLD.g, FieldHUD.GOLD.b))
	for point: Vector2 in front.holds:
		if lines.size() == 16:
			break
		if point == focus or not ops.vision.sees(point):
			continue
		var hold: Dictionary = front.holds[point]
		var ink: Color = FieldHUD.ORANGE if hold.contested else Commanders.color(hold.ip)
		lines.append(Vector3(point.x, point.y, ForwardBases.RADIUS))
		lines.append(Vector3(ink.r, ink.g, ink.b))
	if lines == _perimeters:
		return
	_perimeters = lines
	_stone.set_shader_parameter("capture_count", lines.size() / 2)
	if not lines.is_empty():
		var padded: PackedVector3Array = lines.duplicate()
		padded.resize(16)
		_stone.set_shader_parameter("capture_lines", padded)


func obstacles() -> Array[Vector3]:
	return _discs.duplicate()


func is_basalt(point: Vector2) -> bool:
	return _basalt(point.x, point.y) <= 6.7


static func _original_shelf(x: float, z: float) -> float:
	var dx: float = absf(x + 10) * 0.84
	var dz: float = absf(z)
	var home: float = maxf(dx, dz) + 0.23 * minf(dx, dz)
	var shelf: float = maxf(absf(x + 22) - 11.5, absf(z - 9) - 7.5)
	var rock: float = minf(home, shelf) + 0.42 * sin(0.61 * x + 0.37 * z)
	for rival: Vector2 in LEGACY_CORES.values():
		rock = minf(rock, rival.distance_to(Vector2(x, z)) - 4.5)
	for ip: String in RivalIndustry.LEGACY_PADS:
		for pad: Vector2 in RivalIndustry.LEGACY_PADS[ip]:
			rock = minf(rock, pad.distance_to(Vector2(x, z)))
	return rock


static func _basalt(x: float, z: float) -> float:
	var point: Vector2 = Vector2(x, z)
	var distance: float = maxf(absf(x), absf(z))
	if not randomized and distance < 68.0:
		return _central_shelf(x, z)
	var shelf: float = 32.0
	var sector: Vector2i = _sector(point)
	if _shelves.has(sector):
		for pad: Vector4 in _shelves[sector]:
			var dx: float = absf(x - pad.x)
			var dz: float = absf(z - pad.y)
			var edge: float = maxf(dx - pad.z, dz - pad.w) + minf(dx, dz) * 0.21
			shelf = minf(shelf, edge + 6.7)
	return shelf


static func _central_shelf(x: float, z: float) -> float:
	var rock: float = _original_shelf(x, z)
	for rival: Vector2 in LEGACY_CORES.values():
		rock = minf(rock, rival.distance_to(Vector2(x, z)) - 11.5)
	rock = minf(rock, maxf(absf(x + 29) - 12.0, absf(z + 41) - 3.0))
	rock = minf(rock, maxf(absf(x - 38) - 3.0, absf(z + 8) - 6.0))
	rock = minf(rock, maxf(absf(x - 21) - 10.0, absf(z - 37) - 2.0))
	return minf(rock, maxf(absf(x + 54) - 1.0, absf(z - 13) - 5.0))


# Ore rolls consume a specific RNG sequence that existing checkpoints depend on.
static func _ore_score(x: float, z: float) -> float:
	match biome:
		EMBER:
			var fold: float = sin(x * 0.17 + z * 0.08 + 0.7 * sin(z * 0.23) + _phase.x)
			return 1.84 * absf(fold) - 0.92 + 0.24 * sin(z * 0.57)
		NACRE:
			var ring: float = sin((Vector2(x, z) + _phase).length() * 0.28 + 0.4 * cos(x * 0.22))
			return 0.095 * cos(x * 0.22 - z * 0.16) - 0.34 * smoothstep(0.66, 1.0, ring)
		MERIDIAN:
			var mesa: float = sin(z * 0.13 + 0.88 * cos(x * 0.12) + _phase.y) + 0.34 * cos(x * 0.35)
			return 0.39 * floorf(2.4 * mesa + 0.5)
		VESPER:
			var fault: float = absf(sin(x * 0.21 + 1.12 * absf(sin(z * 0.16)) + _phase.x))
			return 0.28 + 0.21 * cos(z * 0.46) - 1.85 * (1.0 - smoothstep(0.0, 0.65, fault))
		GLASSWATER:
			var current: float = sin(z * 0.21 - x * 0.07 + 0.97 * sin(x * 0.15) + _phase.y)
			return -0.24 + 0.95 * smoothstep(-0.25, 1.0, current)
	return 0.0


static func _land_height(x: float, z: float) -> float:
	var region: float = _erosion.get_noise_2d(x * 0.006 + 18.4, z * 0.006 - 14.2)
	var flow: float = _erosion.get_noise_2d(x * 0.011 - 7.5, z * 0.011 + 31.7)
	var u: float = x + 17.0 * region + 3.0 * flow
	var v: float = z - 10.0 * flow + 5.0 * region
	var fold: float = _erosion.get_noise_2d(u * 0.016, v * 0.016)
	var talus: float = _erosion.get_noise_2d(u * 0.043 + 7.0, v * 0.043 - 6.0)
	match biome:
		EMBER:
			var ridge: float = absf(fold + 0.17 * talus)
			return -0.88 + 1.68 * smoothstep(0.02, 0.74, ridge) + 0.28 * talus + 0.39 * region
		NACRE:
			var snow: float = smoothstep(-0.49, 0.3, fold + region * 0.57)
			return -0.46 + snow * (0.59 + 0.36 * absf(talus)) + 0.07 * flow
		MERIDIAN:
			var step: float = 2.4 * fold + 1.5 * region + 0.35 * talus
			return 0.39 * (floorf(step) + smoothstep(0.3, 0.75, step - floorf(step))) + 0.08 * talus
		VESPER:
			var channel: float = absf(fold + 0.12 * talus + 0.18 * region)
			var width: float = 0.36 + flow * 0.12
			var fork: float = 1.0 - smoothstep(0.0, 0.24, absf(talus - 0.32 * fold))
			var cut: float = 1.0 - smoothstep(0.0, width, channel)
			var tributary: float = fork * smoothstep(-0.15, 0.58, region) * 0.6
			return 0.27 + 0.43 * region + 0.27 * talus - maxf(cut, tributary) * (1.53 + region * 0.48)
		GLASSWATER:
			var islands: float = smoothstep(-0.26, 0.53, fold + 0.67 * region + talus * 0.24)
			return -0.27 + islands * (0.98 + talus * 0.26) + 0.09 * flow
	var wind: float = _erosion.get_noise_2d(u * 0.019, (v + u * 0.35) * 0.067)
	return 0.73 * fold + 0.33 * region + 0.57 * (0.35 - absf(wind)) + 0.13 * talus


func _elevation(x: float, z: float, shelf: float) -> float:
	if shelf <= 7.7:
		return 0.68
	var dune: float = _land_height(x, z)
	if maxf(absf(x - HOME.x - 10.0), absf(z - HOME.y)) < 40.0:
		for site: Vector2 in SITES:
			var distance: Vector2 = (Vector2(x, z) - site).abs()
			dune *= smoothstep(4.5, 8.5, maxf(distance.x, distance.y))
	if shelf < 15.0:
		var fan: float = _erosion.get_noise_2d(x * 0.039 + 16, z * 0.039)
		return lerpf(0.68, dune, smoothstep(7.7, 12.9 + 1.86 * fan, shelf))
	return dune


func height_at(x: float, z: float) -> float:
	if _heights.is_empty() or (_drawn != epoch and not _mesh_current()):
		return _elevation(x, z, _basalt(x, z))
	var grid: Vector2 = (Vector2(x, z) + Vector2.ONE * EXTENT) / STEP
	var ix: int = clampi(floori(grid.x), 0, CELLS - 1)
	var iz: int = clampi(floori(grid.y), 0, CELLS - 1)
	var u: float = clampf(grid.x - ix, 0, 1)
	var v: float = clampf(grid.y - iz, 0, 1)
	var i: int = iz * (CELLS + 1) + ix
	var a: float = _heights[i]
	var b: float = _heights[i + 1]
	var c: float = _heights[i + CELLS + 2]
	var d: float = _heights[i + CELLS + 1]
	var relief: PackedByteArray = _history.height_bytes
	a += (relief[i] - 128) * 0.005
	b += (relief[i + 1] - 128) * 0.005
	c += (relief[i + CELLS + 2] - 128) * 0.005
	d += (relief[i + CELLS + 1] - 128) * 0.005
	if u > v:
		return a + (b - a) * u + (c - b) * v
	return a + (d - a) * v + (c - d) * u


func _contact(stride: int) -> PackedFloat32Array:
	var shade: PackedFloat32Array = []
	shade.resize(stride * stride)
	shade.fill(1.0)
	for disc: Vector3 in _discs:
		var p: Vector2 = (Vector2(disc.x, disc.z) + Vector2.ONE * EXTENT) / STEP
		var radius: float = 1.0 + disc.y / STEP
		for z: int in range(maxi(0, floori(p.y - radius)), mini(stride, ceili(p.y + radius))):
			for x: int in range(maxi(0, floori(p.x - radius)), mini(stride, ceili(p.x + radius))):
				var i: int = z * stride + x
				var edge: float = p.distance_to(Vector2(x, z)) / radius
				shade[i] = minf(shade[i], 0.53 + 0.47 * smoothstep(0.35, 1.0, edge))
	# The fixed landing pads are level. Bake their contact into the ground UVs once.
	_pad_shadow(shade, stride, HOME, Vector2(5.1, 4.65))
	# Only the two public relays exist at landfall. Uncharted sites must stay hidden.
	for site: Vector2 in SITES.slice(0, 2):
		_pad_shadow(shade, stride, site, Vector2(3.35, 2.85))
	return shade


func _pad_shadow(shade: PackedFloat32Array, stride: int, center: Vector2, half_size: Vector2) -> void:
	var grid: Vector2 = (center + Vector2.ONE * EXTENT) / STEP
	var reach: int = ceili((half_size.x + 2.4) / STEP)
	for z: int in range(maxi(0, floori(grid.y) - reach), mini(stride, ceili(grid.y) + reach + 1)):
		for x: int in range(maxi(0, floori(grid.x) - reach), mini(stride, ceili(grid.x) + reach + 1)):
			var gap: Vector2 = (Vector2(x, z) - grid).abs() * STEP - half_size
			var fade: float = smoothstep(-0.2, 2.3, maxf(gap.x, gap.y))
			var i: int = z * stride + x
			shade[i] = minf(shade[i], 0.53 + 0.47 * fade)


func _ground(progress: MatchSetup.Landing = null) -> void:
	var points: PackedVector3Array = PackedVector3Array()
	var shelves: PackedFloat32Array = []
	for row: int in range(CELLS + 1):
		if progress:
			await progress.checkpoint(0.27 * row / CELLS)
		for col: int in range(CELLS + 1):
			var x: float = col * STEP - EXTENT
			var z: float = row * STEP - EXTENT
			var shelf: float = _basalt(x, z)
			var y: float = _elevation(x, z, shelf)
			shelves.append(shelf)
			_heights.append(y)
			points.append(Vector3(x, y, z))
	var stride: int = CELLS + 1
	var shade: PackedFloat32Array = _contact(stride)
	_history = History.new(EXTENT, STEP, CELLS, shelves)
	_stone = _regolith()
	_climate()
	# Adjacent pieces use the same height field, including their edge normals.
	var span: int = roundi(CHUNK / STEP)
	for z: int in range(0, CELLS, span):
		for x: int in range(0, CELLS, span):
			var width: int = mini(span, CELLS - x) + 1
			var depth: int = mini(span, CELLS - z) + 1
			_surface.begin(Mesh.PRIMITIVE_TRIANGLES)
			for row: int in depth:
				if progress and row % 8 == 0:
					await progress.checkpoint(0.27 + 0.22 * (z + (x * depth + row * width) / float(CELLS)) / CELLS)
				for col: int in width:
					_vertex((z + row) * stride + x + col, points, shelves, shade)
					if row > 0 and col > 0:
						var i: int = row * width + col
						_quad(i - width - 1, i - width, i, i - 1)
			_finish("Dunes")
	for side: int in 4:
		var base: int = [0, CELLS, points.size() - 1, points.size() - stride][side]
		var row_step: int = [1, stride, -1, -stride][side]
		_surface.begin(Mesh.PRIMITIVE_TRIANGLES)
		for i: int in stride:
			var index: int = base + row_step * i
			var point: Vector3 = points[index]
			_vertex(index, points, shelves, shade)
			_surface.set_uv(Vector2(16.0, 1.0))
			_surface.set_color(LOWLAND[biome].lerp(CREST[biome], 0.5) if biome != KHAROS else Color("dc8644"))
			_surface.set_normal(Vector3.UP)
			_surface.add_vertex(Vector3(point.x * 2.5, -1, point.z * 2.5))
			if i > 0:
				_quad(2 * i - 1, 2 * i + 1, 2 * i, 2 * i - 2)
		_finish("Dunes")
	_rng.seed = 4177 ^ _map_seed
	for i: int in shelves.size():
		if progress and i % 1024 == 0:
			await progress.checkpoint(0.50 + 0.04 * i / shelves.size())
		if shelves[i] < 7.7 or shelves[i] > 9.3 or _rng.randf() > 0.19:
			continue
		var rim: Vector3 = points[i]
		for size: float in [0.61, 0.34, 0.19]:
			var drift: Vector2 = Vector2.from_angle(_rng.randf() * TAU) * (0.9 - size)
			_pebble(rim.x + drift.x, rim.z + drift.y, size * _rng.randf_range(0.63, 1.0))


func _vertex(i: int, points: PackedVector3Array, shelves: PackedFloat32Array, shade: PackedFloat32Array) -> void:
	var stride: int = CELLS + 1
	var left: float = _heights[i - 1] if i % stride > 0 else _heights[i]
	var right: float = _heights[i + 1] if i % stride < CELLS else _heights[i]
	var back: float = _heights[i - stride] if i >= stride else _heights[i]
	var front: float = _heights[i + stride] if i + stride < points.size() else _heights[i]
	var valley: float = (left + right + back + front) * 0.25 - points[i].y
	_surface.set_uv(Vector2(shelves[i], shade[i] * clampf(1.0 - valley * 0.72, 0.65, 1.12)))
	_surface.set_normal(Vector3(left - right, STEP * 2, back - front).normalized())
	_surface.set_color(_dust(points[i], shelves[i]))
	_surface.add_vertex(points[i])


func _quad(a: int, b: int, c: int, d: int) -> void:
	_surface.add_index(a)
	_surface.add_index(b)
	_surface.add_index(c)
	_surface.add_index(a)
	_surface.add_index(c)
	_surface.add_index(d)


func _dust(p: Vector3, r: float) -> Color:
	var tint: float = clampf(0.5 + p.y * 0.36, 0, 1)
	if biome == NACRE:
		tint = smoothstep(-0.47, 0.41, p.y)
	elif biome == GLASSWATER:
		tint = smoothstep(-0.25, 0.65, p.y)
	elif biome == EMBER:
		tint = smoothstep(-1.05, 0.29, p.y)
	elif biome == MERIDIAN:
		tint = clampf(0.45 + 0.29 * p.y + 0.13 * cos(p.y * PI / 0.39), 0.0, 1.0)
	var sand: Color = LOWLAND[biome].lerp(CREST[biome], tint)
	var frontier: float = smoothstep(54.0, 115.0, maxf(absf(p.x), absf(p.z)))
	if biome == KHAROS and frontier > 0.0:
		var vein: float = p.z + 0.42 * p.x + 7.0 * sin(p.x * 0.044) + 3.7 * sin(p.z * 0.068)
		var marl: float = 0.5 + 0.5 * sin(vein * 0.16 + 0.5 * cos(vein * 0.41))
		var salts: Color = Color("c48961").lerp(Color("ffdfa2"), tint)
		var iron: Color = Color("a54431").lerp(Color("eb9553"), tint)
		var region: float = 0.5 + 0.3 * sin(p.x * 0.018 - p.z * 0.03) + 0.18 * cos(p.z * 0.018 + p.x * 0.03)
		sand = sand.lerp(iron.lerp(salts, region), frontier * (0.44 + 0.54 * marl))
	if r > 15.0:
		return sand
	var weathering: float = _erosion.get_noise_2d(p.x * 0.079, p.z * 0.079)
	var flank: float = _erosion.get_noise_2d(p.x * 0.039 + 16, p.z * 0.039)
	r += 1.4 * weathering - 1.8 * flank
	var top: Color = Color("655653") if biome == KHAROS else BEDROCK[biome].lightened(0.13)
	var basalt: Color = BEDROCK[biome].lerp(top, 0.5 + 0.46 * weathering)
	var rim: Color = Color("8f533a") if biome == KHAROS else CREST[biome].darkened(0.32)
	basalt = basalt.lerp(rim, smoothstep(4.0, 9.3, r))
	return basalt.lerp(sand, smoothstep(6.1, 11.0, r))


func _face(a: Vector3, b: Vector3, c: Vector3, tint: Color) -> void:
	_surface.set_normal((c - a).cross(b - a).normalized())
	_surface.set_color(tint)
	_surface.add_vertex(a)
	_surface.add_vertex(b)
	_surface.add_vertex(c)


func _pebble(x: float, z: float, radius: float) -> void:
	# Loose stones share the static rock batch. Scatter them on the future spoil lip,
	# leaving the floor clear for the moving deposit and its depression.
	var p: Vector2 = Vector2(x, z)
	for id: int in ore_candidates(p):
		var vein: Vector3 = VEINS[id]
		var delta: Vector2 = p - Vector2(vein.x, vein.z)
		if delta.length_squared() < 4.2 * 4.2:
			p += delta.normalized() * (4.2 - delta.length()) * 1.52
	_rock(Vector3(p.x, height_at(p.x, p.y), p.y), radius, false)


# Cache a flight envelope while building the mesa. No triangle queries during flight.
func _summit(center: Vector3, radius: float, top: float) -> void:
	var point: Vector2 = Vector2(center.x, center.z)
	var rim: float = radius + 1.8
	_index(_summits, point, Vector2.ONE * (rim + 13.0), Vector4(point.x, point.y, rim, top))


func air_contact(point: Vector2) -> float:
	var sector: Vector2i = _sector(point)
	if not _summits.has(sector):
		return 6.0
	var floor_y: float = height_at(point.x, point.y)
	var climb: float = 0.0
	for peak: Vector4 in _summits[sector]:
		var d: float = point.distance_to(Vector2(peak.x, peak.y))
		# The slung hull rides 3.5 m below the aim point. Clear the rim by 0.6 m.
		var rise: float = peak.w - floor_y - 1.9
		climb = maxf(climb, rise * (1.0 - smoothstep(peak.z, peak.z + 13.0, d)))
	return 6.0 + climb


func _rock(center: Vector3, radius: float, mesa: bool) -> void:
	var yaw: float = _rng.randf() * TAU
	var height: float = radius * (_rng.randf_range(0.8, 1.35) if mesa else _rng.randf_range(0.34, 0.75))
	var pinnacle: bool = mesa and radius >= 5.0 and maxf(absf(center.x), absf(center.z)) > 65.0
	var weathering: float = 0.5 + 0.5 * _erosion.get_noise_2d(center.x * 0.11, center.z * 0.11) if mesa else 0.0
	if pinnacle:
		height = radius * (1.1 + 0.79 * weathering)
	if mesa:
		height *= MESA_HEIGHT[biome] * (1.14 - 0.52 * weathering)
	elif biome == NACRE or biome == VESPER:
		height *= 1.4
	elif biome == MERIDIAN or biome == GLASSWATER:
		height *= 0.68
	var model: String = "BasaltMesa" if mesa else "BasaltPebble"
	if _placements.has(model):
		if mesa:
			var bounds: AABB = (get_node(model) as MultiMeshInstance3D).multimesh.mesh.get_aabb()
			_summit(center, radius, center.y + height * bounds.end.y)
		_placements[model].append(Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3(radius, height, radius)), center))
		return
	var cell: Vector2i = Vector2i(((Vector2(center.x, center.z) + Vector2.ONE * EXTENT) / CHUNK).floor())
	if not _rock_chunks.has(cell):
		var chunk: SurfaceTool = SurfaceTool.new()
		chunk.begin(Mesh.PRIMITIVE_TRIANGLES)
		chunk.set_uv(Vector2(5.5 / 16.0, 0.5))
		_rock_chunks[cell] = chunk
	_surface = _rock_chunks[cell]
	var count: int = 9 if mesa else (4 if biome == NACRE or biome == VESPER else 5)
	var rim: PackedVector3Array = PackedVector3Array()
	var taper: float = 0.72 + 0.23 * cos(center.z)
	var crag: float = clampf(weathering + [0.0, 0.18, 0.33, -0.33, 0.32, 0.04][biome], 0.0, 1.0) if mesa else 0.0
	for i: int in range(count):
		var angle: float = yaw + TAU * i / count
		var tilt: float = 0.15 * sin(angle + yaw) if mesa else 0.0
		var ridge: float = 1.0 + crag * 0.21 * sin(angle * 4.0)
		rim.append(Vector3(cos(angle) * ridge, tilt + _rng.randf_range(-0.1, 0.07), sin(angle) * taper * ridge) * _rng.randf_range(0.76, 1.05))
	var last: PackedVector3Array = PackedVector3Array()
	var stone: Color = Color("6c4340").lerp(Color("c97343"), _rng.randf())
	if _basalt(center.x, center.z) < 10:
		stone = Color("514045").lerp(Color("8d6757"), _rng.randf())
	if biome != KHAROS:
		stone = BEDROCK[biome].lerp(CREST[biome], stone.r)
	if biome == VESPER and mesa:
		stone = Color("282035").lerp(Color("764783"), weathering)
	var shift: Vector3 = Vector3(sin(yaw), 0, cos(yaw)) * radius * (0.25 if mesa else 0.05)
	var summit: float = center.y + height
	var rings: int = STRATA.size() if mesa else 2
	for j: int in range(rings):
		var profile: Vector2 = STRATA[j] if mesa else (Vector2(1, -0.32) if j == 0 else Vector2(0.57, 0.75))
		if mesa:
			profile.x = lerpf(profile.x, maxf(0.08, 1.0 - 0.91 * maxf(0.0, profile.y)), crag)
			profile.y -= crag * 0.12 * maxf(0.0, profile.y)
		var ring: PackedVector3Array = PackedVector3Array()
		for edge: Vector3 in rim:
			var top: float = profile.y + edge.y * (1.0 + crag * 0.7)
			if mesa:
				summit = maxf(summit, center.y + top * height)
			ring.append(center + shift * profile.y + Vector3(edge.x * radius * profile.x, top * height, edge.z * radius * profile.x))
		for i: int in range(count):
			var k: int = (i + 1) % count
			if j > 0:
				var color: Color = ROCK[j - 1].lerp(stone, 0.22) if mesa else stone.darkened(0.21)
				if pinnacle:
					color = Color("f6c682") if j in [3, 6] else color.lerp(Color("482d43"), 0.47)
				if biome != KHAROS and mesa:
					color = BEDROCK[biome].lerp(stone, ROCK[j - 1].r)
				if mesa:
					color = color.lerp(stone, 0.63 * crag).darkened(0.12 * (1.0 - profile.y))
					if j >= 6 and biome in [NACRE, VESPER]:
						color = color.lerp(CREST[biome], 0.15 + 0.31 * weathering)
				_face(last[i], last[k], ring[k], color)
				_face(last[i], ring[k], ring[i], color)
			if j == rings - 1:
				_face(ring[i], ring[k], center + shift + Vector3.UP * height, ROCK[-1].lerp(stone, 0.4) if mesa and biome == KHAROS else stone.lightened(0.12))
		last = ring
	if mesa and crag > 0.4:
		for i: int in [0, 3, 6]:
			var dir: Vector3 = Vector3(rim[i].x, 0, rim[i].z)
			var foot: Vector3 = center + dir * radius * 0.64
			foot.y = height_at(foot.x, foot.z) - 0.22 * radius
			var peak: Vector3 = foot + shift + Vector3.UP * (height * (0.32 + absf(rim[i].y)) + 0.22 * radius)
			for j: int in 6:
				var a: Vector3 = foot + dir.rotated(Vector3.UP, -j * TAU / 6) * radius * 0.42
				var b: Vector3 = foot + dir.rotated(Vector3.UP, -(j + 1) * TAU / 6) * radius * 0.42
				_face(a, b, peak, stone.darkened(0.10))
	if mesa:
		_summit(center, radius, summit)


func _crystals(center: Vector3, radius: float) -> void:
	var yaw: float = _rng.randf() * TAU
	var height: float = CRYSTAL_HEIGHT[biome]
	if _placements.has("AetherSilica"):
		_placements.AetherSilica.append(Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3(1, height, 1) * radius), center))
		return
	for i: int in range(9):
		var angle: float = yaw + i * 2.4
		var tilt: Vector3 = Vector3(cos(angle), 0, sin(angle))
		var base: Vector3 = center + tilt * (i * 0.085 * radius)
		base.y = height_at(base.x, base.z) - 0.16
		var h: float = radius * (1.38 - 0.115 * i)
		var axis: Vector3 = Vector3.UP * height + tilt * (i * 0.09)
		var basis: Basis = Basis(tilt, axis, Vector3(-tilt.z, 0, tilt.x))
		_shards.append(Transform3D(basis.scaled(Vector3.ONE * h), base))


func _prism() -> ArrayMesh:
	# All nine shards use this single mesh. Their transforms supply the individual lean and height.
	_surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	_surface.set_uv(Vector2(5.5 / 16.0, 0.5))
	_prism_points = [Vector3.UP]
	for j: int in 5:
		var a: Vector3 = Vector3.RIGHT.rotated(Vector3.UP, -TAU * j / 5.0) * PRISM_RADIUS
		var b: Vector3 = Vector3.RIGHT.rotated(Vector3.UP, -TAU * (j + 1) / 5.0) * PRISM_RADIUS
		var c: Vector3 = b + Vector3.UP * 0.74
		var d: Vector3 = a + Vector3.UP * 0.74
		_prism_points.append(a)
		_prism_points.append(d)
		var shade: Color = Color("118c91") if biome == KHAROS else MINERALS[biome].darkened(0.5)
		var tint: Color = shade if j % 2 == 0 else MINERALS[biome]
		var tip: Color = MINERALS[biome].lightened(0.52)
		if biome == KHAROS:
			tip = Color("a6ffef") if j % 2 == 0 else Color("70ffdc")
		_face(a, b, c, tint.darkened(0.25))
		_face(a, c, d, tint)
		_face(d, c, Vector3.UP, tip)
	var prism: ArrayMesh = _surface.commit()
	_surface.clear()
	return prism
