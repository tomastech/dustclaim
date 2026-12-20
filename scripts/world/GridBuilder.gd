class_name GridBuilder
extends Node3D

signal destroyed(point: Vector2, model: RelayModels)
signal layout_changed()
signal completed(building: BuildingBase)
signal ground_work(point: Vector2, progress: float)
signal construction_started(code: String, cell: Vector2i, price: int)
signal notify(text: String)

const Building = preload("res://scenes/world/BuildingBase.tscn")
const Models = preload("res://scripts/world/RelayModels.gd")
static var HQ: Vector2i:
	get:
		return Vector2i(KharosTerrain.HOME * 0.5) + Vector2i(32, 32)
static var BOUNDS: Rect2i:
	get:
		return bounds_for(int(KharosTerrain.EXTENT))
const PAVING: Array[String] = ["ConcreteSlab", "Foundation"]

var slabs: Dictionary = {}
var buildings: Array[BuildingBase] = []
var _terrain: KharosTerrain
var _basalt: PackedByteArray = []
var _epoch: int = -1
var _occupied: Dictionary = {}
var _paving: MultiMesh = MultiMesh.new()
var _concrete: ShaderMaterial = ShaderMaterial.new()


func configure(terrain: KharosTerrain) -> void:
	_terrain = terrain
	var source: Models = Models.new()
	source.model_name = "ConcreteSlab"
	add_child(source)
	var visual: MeshInstance3D = source.find_children("*", "MeshInstance3D", true, false)[0]
	_paving.transform_format = MultiMesh.TRANSFORM_3D
	_paving.mesh = visual.mesh
	var batch: MultiMeshInstance3D = MultiMeshInstance3D.new()
	batch.name = "Concrete"
	batch.multimesh = _paving
	_concrete.shader = preload("res://scripts/world/Paving.gdshader")
	_concrete.set_shader_parameter("trim", preload("res://assets/textures/trim_palette.png"))
	_concrete.set_shader_parameter("grain_map", KharosTerrain._grain)
	_concrete.set_shader_parameter("fault_map", KharosTerrain._joints)
	batch.material_override = _concrete
	source.free()
	add_child(batch)
	reset()


func reset() -> void:
	_clear()
	for tile: Vector2i in _tiles("CommandCore", HQ):
		slabs[tile] = true
	_spawn("CommandCore", HQ, float(GameState.units_buildings.buildings.CommandCore.max_hp), 0.0, false)
	_refresh_grid()


func cell_at(pos: Vector2) -> Vector2i:
	return Vector2i((pos * 0.5 + Vector2(32, 32)).round())


func center(cell: Vector2i) -> Vector2:
	return Vector2(cell) * 2.0 - Vector2(64, 64)


func basalt(cell: Vector2i) -> bool:
	var area: Rect2i = BOUNDS
	if not area.has_point(cell):
		return false
	if _epoch != KharosTerrain.epoch:
		_basalt.resize(area.get_area())
		_basalt.fill(0)
		_epoch = KharosTerrain.epoch
	var index: int = (cell.y - area.position.y) * area.size.x + cell.x - area.position.x
	if _basalt[index] == 0:
		_basalt[index] = 2 if _terrain.is_basalt(center(cell)) else 1
	return _basalt[index] == 2


func _interior(cell: Vector2i) -> bool:
	var point: Vector2 = center(cell)
	return maxf(absf(point.x), absf(point.y)) <= KharosTerrain.BUILD_LIMIT


func at(cell: Vector2i) -> BuildingBase:
	return _occupied.get(cell)


func footprint(code: String) -> int:
	if code == "CommandCore":
		return 5
	return 1 if code == "ConcreteSlab" else 3


func _tiles(code: String, cell: Vector2i) -> Array[Vector2i]:
	var radius: int = footprint(code) >> 1
	var tiles: Array[Vector2i] = []
	for x: int in range(-radius, radius + 1):
		for z: int in range(-radius, radius + 1):
			tiles.append(cell + Vector2i(x, z))
	return tiles


func cost(code: String) -> int:
	if code == "Outpost":
		return cost("SilicaRefinery") + cost("Foundation")
	if code in PAVING:
		return int(GameState.units_buildings.terrain.ConcreteSlab.cost_credits) * (9 if code == "Foundation" else 1)
	return int(GameState.units_buildings.buildings[code].cost_credits) if code in GameState.units_buildings.buildings else 0


func power_after(code: String) -> int:
	var spec: Dictionary = GameState.units_buildings.buildings.get("SilicaRefinery" if code == "Outpost" else code, {})
	return GameState.power_mw + int(spec.get("power_mw", 0))


func needs_pad(code: String, cell: Vector2i) -> bool:
	if code == "Outpost" or code in PAVING:
		return false
	for tile: Vector2i in _tiles(code, cell):
		if tile not in slabs:
			return true
	return false


func site_relief(cell: Vector2i, span: int) -> float:
	var point := center(cell)
	var low := INF
	var high := -INF
	for x: int in range(-span, span + 1):
		for z: int in range(-span, span + 1):
			var height := _terrain.height_at(point.x + x, point.y + z)
			low = minf(low, height)
			high = maxf(high, height)
	return high - low


func _pay(code: String, cell: Vector2i) -> void:
	var price := cost(code)
	GameState.credits -= price
	if FieldOperations.kharos():
		construction_started.emit(code, cell, price)


func reason(code: String, cell: Vector2i) -> String:
	if code == "CommandCore" or (code not in PAVING and code not in GameState.units_buildings.buildings):
		return "Choose a buildable structure."
	if not _interior(cell):
		return "Keep the site at least 6 m inside the sector."
	for tile: Vector2i in _tiles(code, cell):
		if not basalt(tile):
			return "Place the whole footprint on basalt."
		if tile in _occupied:
			return "Another structure occupies this site."
		if code in PAVING and tile in slabs:
			return "Concrete already covers this tile."
	if GameState.credits < cost(code):
		return "Need %d more credits." % (cost(code) - GameState.credits)
	for building: BuildingBase in buildings:
		if building.powered:
			var offset: Vector2i = (cell - building.cell).abs()
			var radii: int = (footprint(code) >> 1) + (footprint(building.code) >> 1)
			if maxi(offset.x, offset.y) - radii <= 2:
				return ""
	return "Build within two tiles of a powered building."


func place(code: String, cell: Vector2i) -> bool:
	var denial: String = reason(code, cell)
	if not denial.is_empty():
		notify.emit(denial)
		return false
	_pay(code, cell)
	if code in PAVING:
		for tile: Vector2i in _tiles(code, cell):
			slabs[tile] = true
		_draw_slabs()
		if code == "Foundation":
			ground_work.emit(center(cell), 0.0)
		return true
	var unpaved := needs_pad(code, cell)
	var stats: Dictionary = GameState.units_buildings.buildings[code]
	var health: float = stats.max_hp * (0.6 if unpaved else 1.0)
	_spawn(code, cell, health, float(stats.build_seconds), unpaved)
	ground_work.emit(center(cell), 0.0)
	layout_changed.emit()
	if unpaved:
		notify.emit("Incomplete foundation. Repair to stop decay.")
	return true


func _outpost_location(cell: Vector2i) -> bool:
	var point: Vector2 = center(cell)
	if point.distance_to(center(HQ)) <= 20.0 or not _interior(cell):
		return false
	for core: Vector2 in CombatUnitAI.BASES.values():
		if point.distance_to(core) < 12.6:
			return false
	for relay: Vector2 in KharosTerrain.SITES:
		if point.distance_to(relay) < 9.0:
			return false
	if not _terrain.clear_ground(point, 4.0):
		return false
	for index: int in KharosTerrain.ore_candidates(point):
		var ore: Vector3 = KharosTerrain.VEINS[index]
		if point.distance_to(Vector2(ore.x, ore.z)) <= ForwardBases.ORE_RANGE:
			return true
	return false


func outpost_reason(cell: Vector2i) -> String:
	for tile: Vector2i in _tiles("Outpost", cell):
		if not basalt(tile):
			return "Place all nine outpost tiles on basalt."
		if tile in _occupied:
			return "Another structure occupies this site."
	if center(cell).distance_to(center(HQ)) <= 20.0:
		return "Deploy outposts beyond 20 m from the core."
	if not _outpost_location(cell):
		return "Choose open basalt near a deposit, clear of rocks and relays."
	return ""


func establish_outpost(cell: Vector2i, captured_hp: float = 0.0) -> bool:
	var captured: bool = captured_hp > 0.0
	if not outpost_reason(cell).is_empty() or not is_finite(captured_hp):
		return false
	var stats: Dictionary = GameState.units_buildings.buildings.SilicaRefinery
	if not captured:
		if GameState.credits < cost("Outpost"):
			return false
		_pay("Outpost", cell)
	for tile: Vector2i in _tiles("Outpost", cell):
		slabs[tile] = true
	var health: float = minf(captured_hp, stats.max_hp) if captured else float(stats.max_hp)
	var building: BuildingBase = _spawn("SilicaRefinery", cell, health, 0.0 if captured else float(stats.build_seconds), false, true)
	ground_work.emit(building.world_pos, 1.0 if captured else 0.0)
	_refresh_grid()
	if captured:
		completed.emit(building)
	return true


func _spawn(code: String, cell: Vector2i, hp: float, remaining: float, unstable: bool, outpost: bool = false) -> BuildingBase:
	var building: BuildingBase = Building.instantiate()
	building.cell = cell
	building.world_pos = center(cell)
	building.code = code
	building.hp = hp
	building.remaining = remaining
	building.unstable = unstable
	building.outpost = outpost
	var point: Vector2 = building.world_pos
	building.position = Vector3(point.x, _terrain.height_at(point.x, point.y), point.y)
	for tile: Vector2i in _tiles(code, cell):
		_occupied[tile] = building
		if tile in slabs:
			building.position.y = _terrain.height_at(point.x, point.y) + 0.1
	buildings.append(building)
	add_child(building)
	_raise_model(building)
	return building


func _raise_model(building: BuildingBase) -> void:
	var duration: float = GameState.units_buildings.buildings[building.code].build_seconds
	building.model.construct(building.remaining, duration)


func _draw_slabs() -> void:
	_concrete.set_shader_parameter("survey", FieldOperations.kharos())
	_concrete.set_shader_parameter("history_map", _terrain._history.texture)
	_concrete.set_shader_parameter("span", KharosTerrain.EXTENT * 2.0)
	_paving.instance_count = slabs.size()
	var i: int = 0
	for cell: Vector2i in slabs:
		var point: Vector2 = center(cell)
		var pos: Vector3 = Vector3(point.x, _terrain.height_at(point.x, point.y), point.y)
		_paving.set_instance_transform(i, Transform3D(Basis.IDENTITY, pos))
		i += 1


func _power() -> void:
	var counts: Dictionary = {}
	for building: BuildingBase in buildings:
		if building.remaining <= 0.0:
			counts[building.code] = int(counts.get(building.code, 0)) + 1
	GameState.structures = counts
	for building: BuildingBase in buildings:
		building.powered = building.remaining <= 0.0 and (building.code != "RadarArray" or GameState.radar_online)
		building.refresh()


func _refresh_grid() -> void:
	_draw_slabs()
	_power()
	layout_changed.emit()


func tick(delta: float) -> void:
	if delta <= 0.0:
		return
	for building: BuildingBase in buildings.duplicate():
		if building.unstable:
			damage(building, building.max_hp * 0.002 * delta)
			if building.hp <= 0.0:
				continue
		if building.remaining <= 0.0 and building.model is BuildingBase.Foundry:
			building.model.plant_step(delta)
		if building.remaining > 0.0:
			building.remaining = 0.0 if building.remaining <= delta + 0.0000001 else building.remaining - delta
			_raise_model(building)
			if building.remaining == 0.0:
				_power()
				ground_work.emit(building.world_pos, 1.0)
				completed.emit(building)
			else:
				building.refresh()


func repair_cost(building: BuildingBase) -> int:
	if building not in buildings or (building.hp >= building.max_hp and not building.unstable):
		return 0
	return maxi(1, ceili(cost(building.code) * 0.5 * (1.0 - building.hp / building.max_hp)))


func repair(building: BuildingBase) -> bool:
	var price: int = repair_cost(building)
	if price == 0:
		notify.emit("No repairs needed.")
		return false
	if GameState.credits < price:
		notify.emit("Repair needs %d credits." % price)
		return false
	GameState.credits -= price
	building.hp = building.max_hp
	building.unstable = false
	building.refresh()
	if building.code != "CommandCore" and building.remaining <= 0.0:
		ground_work.emit(building.world_pos, 1.0)
	return true


func damage(building: BuildingBase, amount: float) -> void:
	if building not in buildings or not is_finite(amount) or amount <= 0.0:
		return
	building.hp = maxf(1.0 if building.code == "CommandCore" else 0.0, building.hp - amount)
	if building.hp > 0.0:
		building.refresh()
		return
	destroyed.emit(building.world_pos, building.model)
	_remove(building)
	notify.emit("%s destroyed." % ("Forward outpost" if building.outpost else FieldOperations.LABELS[building.code]))


func surrender(building: BuildingBase) -> void:
	if building in buildings and building.outpost:
		_remove(building)


func _remove(building: BuildingBase) -> void:
	for tile: Vector2i in _tiles(building.code, building.cell):
		_occupied.erase(tile)
	buildings.erase(building)
	building.queue_free()
	_power()
	layout_changed.emit()


func snapshot() -> Dictionary:
	var pads: Array = []
	var entries: Array = []
	for tile: Vector2i in slabs:
		pads.append([tile.x, tile.y])
	for building: BuildingBase in buildings:
		var row: Dictionary = {
			"code": building.code, "cell": [building.cell.x, building.cell.y],
			"hp": building.hp, "remaining": building.remaining, "unstable": building.unstable,
			"outpost": building.outpost
		}
		if building.code == "BotFoundry" and building.rally.is_finite():
			row.rally = [building.rally.x, building.rally.y]
		entries.append(row)
	return {"slabs": pads, "buildings": entries}


func _number(value: Variant, limit: float, minimum: float = 0.0) -> bool:
	return (value is float or value is int) and is_finite(value) and value >= minimum and value <= limit


static func bounds_for(count: int) -> Rect2i:
	var start: int = 32 - (count >> 1)
	return Rect2i(start, start, count, count)


func _cell(value: Variant, area: Rect2i = BOUNDS) -> Vector2i:
	if value is Array and value.size() == 2:
		if _number(value[0], area.end.x - 1, area.position.x) and _number(value[1], area.end.y - 1, area.position.y) and value[0] == int(value[0]) and value[1] == int(value[1]):
			return Vector2i(int(value[0]), int(value[1]))
	return area.end


func valid(data: Dictionary) -> bool:
	if not data.get("slabs") is Array or data.slabs.size() > BOUNDS.get_area():
		return false
	if not data.get("buildings") is Array or data.buildings.size() * 9 > BOUNDS.get_area():
		return false
	var pads: Dictionary = {}
	var used: Dictionary = {}
	for point: Variant in data.slabs:
		var tile: Vector2i = _cell(point)
		if not basalt(tile) or tile in pads:
			return false
		pads[tile] = true
	var core: bool = false
	for entry: Variant in data.buildings:
		if not entry is Dictionary or not entry.get("code") is String or entry.code not in GameState.units_buildings.buildings:
			return false
		var stats: Dictionary = GameState.units_buildings.buildings[entry.code]
		if not _number(entry.get("hp"), stats.max_hp) or entry.hp <= 0 or not entry.get("unstable") is bool:
			return false
		if not _number(entry.get("remaining"), stats.build_seconds):
			return false
		var cell: Vector2i = _cell(entry.get("cell"))
		if not _interior(cell):
			return false
		var paved: bool = true
		for tile: Vector2i in _tiles(entry.code, cell):
			if not basalt(tile) or tile in used:
				return false
			used[tile] = true
			paved = paved and tile in pads
		if entry.unstable and paved:
			return false
		if not entry.get("outpost", false) is bool:
			return false
		if entry.get("outpost", false) and (entry.code != "SilicaRefinery" or not paved or not _outpost_location(cell)):
			return false
		if entry.has("rally"):
			if entry.code != "BotFoundry" or not entry.rally is Array or entry.rally.size() != 2:
				return false
			if not _number(entry.rally[0], KharosTerrain.LIMIT, -KharosTerrain.LIMIT) or not _number(entry.rally[1], KharosTerrain.LIMIT, -KharosTerrain.LIMIT):
				return false
		if entry.code == "CommandCore":
			if cell != HQ or not paved or entry.remaining != 0 or entry.hp < 1:
				return false
			core = true
	return core


func _clear() -> void:
	for building: BuildingBase in buildings:
		building.queue_free()
	buildings.clear()
	_occupied.clear()
	slabs.clear()


func restore(data: Dictionary) -> void:
	if not valid(data):
		return
	_clear()
	for point: Array in data.slabs:
		slabs[_cell(point)] = true
	for entry: Dictionary in data.buildings:
		var building: BuildingBase = _spawn(entry.code, _cell(entry.cell), entry.hp, entry.remaining, entry.unstable, entry.get("outpost", false))
		if entry.has("rally"):
			building.rally = Vector2(entry.rally[0], entry.rally[1])
	_refresh_grid()
