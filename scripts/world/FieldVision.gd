class_name FieldVision
extends Node3D

static var SIZE: int:
	get:
		return int(KharosTerrain.EXTENT)
static var CELLS: int:
	get:
		return SIZE * SIZE
static var WIDTH: int:
	get:
		return SIZE * 2
const LEGACY: int = 64
const BIN: float = 32.0
const RADII: Dictionary = {
	"KestrelScout": 34.0, "BastionTank": 21.0,
	"CommandCore": 23.0, "VanguardRover": 20.0, "SpectreSaboteur": 23.0, "SkyCraneDrone": 23.0
}

var mask: ImageTexture
var territory: ImageTexture
var _territory_extra: ImageTexture
var borders: bool = true
var _hubs: Dictionary = {}
var _veil: ShaderMaterial
var _ops: FieldOperations
var _sources: Array[Vector3] = []
var _sectors: Dictionary = {}
var _bits: PackedByteArray = PackedByteArray()
var _visible: PackedInt64Array
var _rows: PackedInt64Array
var _pixels: PackedByteArray
var _offset: Vector2
var _bounds: Rect2
var _size: int
var _veil_mesh: MeshInstance3D
var _count: int = 0
var _elapsed: float = 0.0


func configure(sim: FieldOperations) -> void:
	_ops = sim
	var blank: Image = Image.create(SIZE, SIZE, false, Image.FORMAT_RGBA8)
	blank.fill(Color8(9, 20, 33, 255))
	mask = ImageTexture.create_from_image(blank)
	var material: ShaderMaterial = ShaderMaterial.new()
	_veil = material
	territory = ImageTexture.create_from_image(Image.create(WIDTH, WIDTH, false, Image.FORMAT_RGBA8))
	_territory_extra = ImageTexture.create_from_image(Image.create(1, 1, false, Image.FORMAT_RGBA8))
	material.shader = preload("res://scripts/world/FieldVision.gdshader")
	material.set_shader_parameter("survey", mask)
	material.set_shader_parameter("control_map", territory)
	material.set_shader_parameter("control_extra", _territory_extra)
	var palette: PackedVector3Array = []
	for color: Color in Commanders.COLORS:
		palette.append(Vector3(color.r, color.g, color.b))
	material.set_shader_parameter("banners", palette)
	material.render_priority = -100
	var sheet: QuadMesh = QuadMesh.new()
	sheet.size = Vector2(2, 2)
	_veil_mesh = MeshInstance3D.new()
	_veil_mesh.name = "Veil"
	_veil_mesh.mesh = sheet
	_veil_mesh.material_override = material
	_veil_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_veil_mesh)


func valid(saved: Variant) -> bool:
	if not saved is String:
		return false
	return saved.is_empty() or (saved.length() in [CELLS >> 2, LEGACY * LEGACY >> 2] and saved.is_valid_hex_number(false) and saved[0] not in ["-", "+"])


func reset(saved: String) -> void:
	var biome: int = KharosTerrain.biome
	var soil: Color = KharosTerrain.LOWLAND[biome].lerp(KharosTerrain.CREST[biome], 0.4)
	var tint: Vector3 = Vector3(soil.r, soil.g, soil.b)
	tint *= 0.77 / tint.dot(Vector3(0.26, 0.63, 0.11))
	_veil.set_shader_parameter("ink_tint", tint.lerp(Vector3.ONE * 0.75, 0.16))
	_veil.set_shader_parameter("wind_offset", Vector2.ZERO)
	_size = SIZE
	_offset = Vector2.ONE * _size
	_bounds = Rect2(-_offset, _offset * 2.0)
	_veil_mesh.extra_cull_margin = WIDTH
	_hubs = {}
	_sectors.clear()
	if territory.get_width() != WIDTH:
		territory.set_image(Image.create(WIDTH, WIDTH, false, Image.FORMAT_RGBA8))
	_bits = PackedByteArray()
	_bits.resize(CELLS >> 3)
	if not saved.is_empty() and valid(saved):
		var decoded: PackedByteArray = saved.hex_decode()
		if decoded.size() == _bits.size():
			_bits = decoded
		else:
			var padding: int = (SIZE - LEGACY) >> 1
			for row: int in LEGACY:
				var start: int = ((row + padding) * SIZE + padding) >> 3
				for column: int in (LEGACY >> 3):
					_bits[start + column] = decoded[row * (LEGACY >> 3) + column]
	_visible.resize((CELLS + 63) >> 6)
	_rows.resize(_visible.size())
	_visible.fill(0)
	_count = 0
	var blank: Image = Image.create(SIZE, SIZE, false, Image.FORMAT_RGBA8)
	blank.fill(Color8(9, 20, 33, 255))
	_pixels = blank.get_data()
	for byte: int in _bits.size():
		if not _bits[byte]:
			continue
		for bit: int in 8:
			if _bits[byte] & (1 << bit):
				_pixels[(byte * 8 + bit) * 4 + 3] = 132
				_count += 1
	_sources.clear()
	var survey: Image = Image.create_from_data(_size, _size, false, Image.FORMAT_RGBA8, _pixels)
	if mask.get_width() == _size:
		mask.update(survey)
	else:
		mask.set_image(survey)
	refresh()


func snapshot() -> String:
	return _bits.hex_encode()


func coverage() -> int:
	return 100 if _count == CELLS else mini(99, roundi(100.0 * _count / CELLS))


func surveyed_cells() -> int:
	return _count


func _marked(index: int) -> bool:
	return (_bits[index >> 3] & (1 << (index & 7))) != 0


func explored(point: Vector2) -> bool:
	var cell: Vector2i = Vector2i(((point + _offset) * 0.5).floor())
	return Rect2i(0, 0, _size, _size).has_point(cell) and _marked(cell.y * _size + cell.x)


func sees(point: Vector2) -> bool:
	if not _bounds.has_point(point):
		return false
	var nearby: Array[Vector3] = _sources
	if not _sectors.is_empty():
		var key: Vector2i = Vector2i(((point + _offset) / BIN).floor())
		if not _sectors.has(key):
			return false
		nearby = _sectors[key]
	for source: Vector3 in nearby:
		if point.distance_squared_to(Vector2(source.x, source.y)) <= source.z * source.z:
			return true
	return false


func _index_sensors() -> void:
	_sectors.clear()
	if _sources.size() < 16:
		return
	for sensor: Vector3 in _sources:
		var center: Vector2 = Vector2(sensor.x, sensor.y) + _offset
		var span: Vector2 = Vector2.ONE * sensor.z
		var low: Vector2i = Vector2i(((center - span) / BIN).floor())
		var high: Vector2i = Vector2i(((center + span) / BIN).floor())
		for x: int in range(low.x, high.x + 1):
			for y: int in range(low.y, high.y + 1):
				var key: Vector2i = Vector2i(x, y)
				if not _sectors.has(key):
					var group: Array[Vector3] = []
					_sectors[key] = group
				_sectors[key].append(sensor)


func tick(delta: float) -> void:
	var terrain: KharosTerrain = _ops.game.terrain
	if OrbitUI.motion:
		_veil.set_shader_parameter("wind_offset", terrain.wind * (terrain.exposure * 0.18))
	_elapsed += delta
	if _elapsed >= 0.08:
		refresh()


func sensor_range(bot: UnitBase) -> float:
	return float(RADII.get(bot.code, 13.0)) + _ops.expedition.sensor(bot)


func refresh() -> void:
	_elapsed = 0.0
	var sensors: Array[Vector3] = []
	var feeds: Array[String] = []
	for ship: FreightConvoy in _ops.convoys.ships:
		if ship.sender == "" or ship.receiver == "" or _ops.signals.blocks(ship.sender, "feed") or _ops.signals.blocks(ship.receiver, "feed"):
			sensors.append(Vector3(ship.pos.x, ship.pos.y, 9.0))
	for ip: String in CombatUnitAI.BASES:
		if Commanders.allied("", ip) or _ops.diplomacy.sharing(ip) or _ops.signals.blocks(ip, "feed"):
			feeds.append(ip)
			var base: Vector2 = CombatUnitAI.BASES[ip]
			sensors.append(Vector3(base.x, base.y, RADII.CommandCore))
	for bot: UnitBase in _ops.units:
		if bot.hp > 0 and bot.carrier == null and (bot.friendly() or bot.faction in feeds):
			sensors.append(Vector3(bot.pos.x, bot.pos.y, sensor_range(bot)))
	if not feeds.is_empty():
		for site: Dictionary in _ops.industry.sites:
			if site.hp > 0.0 and site.remaining <= 0.0 and site.ip in feeds:
				sensors.append(Vector3(site.pos.x, site.pos.y, 18.0 if site.code == "PulseTurret" else 13.0))
	for building: BuildingBase in _ops.grid.buildings:
		if building.hp <= 0 or building.remaining > 0:
			continue
		var radius: float = RADII.get(building.code, 13.0)
		if building.powered and building.code == "RadarArray" and _ops.battle.radar():
			radius = GameState.units_buildings.buildings.RadarArray.range_m
		elif building.powered and building.code == "PulseTurret" and GameState.power_mw >= 0:
			radius = 18.0
		sensors.append(Vector3(building.world_pos.x, building.world_pos.y, radius))
	if sensors == _sources:
		return
	_sources = sensors
	_index_sensors()
	if FieldOperations.kharos() and not _ops.rebuilding:
		_ops.history.observe(_ops)
	_rows.fill(0)
	for source: Vector3 in _sources:
		var center: Vector2 = (Vector2(source.x, source.y) + _offset - Vector2.ONE) * 0.5
		var radius: float = source.z * 0.5
		for z: int in range(maxi(0, ceili(center.y - radius)), mini(_size, floori(center.y + radius) + 1)):
			var dx: float = sqrt(maxf(0, radius * radius - (z - center.y) * (z - center.y)))
			var left: int = z * _size + maxi(0, ceili(center.x - dx))
			var right: int = z * _size + mini(_size - 1, floori(center.x + dx))
			if left > right:
				continue
			var first: int = left >> 6
			var last: int = right >> 6
			var begin: int = -1 << (left & 63)
			var end: int = ~(-2 << (right & 63))
			if first == last:
				_rows[first] |= begin & end
			else:
				_rows[first] |= begin
				_rows[last] |= end
				for block: int in range(first + 1, last):
					_rows[block] = -1
	if _rows == _visible:
		return
	for block: int in _rows.size():
		var changed: int = _rows[block] ^ _visible[block]
		if changed == 0:
			continue
		for offset: int in range(0, 64, 8):
			var delta: int = (changed >> offset) & 255
			if not delta:
				continue
			var index: int = block * 64 + offset
			var seen: int = (_rows[block] >> offset) & 255
			var newly_seen: int = seen & ~_bits[index >> 3]
			_bits[index >> 3] |= seen
			for x: int in 8:
				var bit: int = 1 << x
				if delta & bit:
					if newly_seen & bit:
						_count += 1
					_pixels[(index + x) * 4 + 3] = 0 if seen & bit else 132
	var previous: PackedInt64Array = _visible
	_visible = _rows
	_rows = previous
	mask.update(Image.create_from_data(_size, _size, false, Image.FORMAT_RGBA8, _pixels))


func toggle_borders() -> void:
	borders = not borders
	_veil.set_shader_parameter("show_control", borders)


func update_control() -> void:
	var hubs: Dictionary = {CombatUnitAI.HOME: 0}
	for b: BuildingBase in _ops.grid.buildings:
		if b.outpost and b.remaining <= 0.0:
			hubs[b.world_pos] = 0
	for ip: String in _ops.battle.revealed:
		if ip not in CombatUnitAI.BASES:
			continue
		var core: Vector2 = CombatUnitAI.BASES[ip]
		if sees(core):
			hubs[core] = Commanders.index(ip)
	for site: Dictionary in _ops.industry.sites:
		if site.outpost and site.code == "SilicaRefinery" and site.remaining <= 0.0 and site.model.visible:
			hubs[site.pos] = Commanders.index(site.ip)
	if hubs == _hubs:
		return
	_hubs = hubs
	var pixels: PackedByteArray = PackedByteArray()
	var extra: PackedByteArray = PackedByteArray()
	var width: int = _size * 2
	pixels.resize(width * width * 4)
	for point: Vector2 in hubs:
		var slot: int = hubs[point]
		if slot >= 4 and extra.is_empty():
			extra.resize(width * width * 4)
		var buffer: PackedByteArray = pixels if slot < 4 else extra
		var channel: int = slot & 3
		var radius: int = 16 if point == CombatUnitAI.HOME or point in CombatUnitAI.BASES.values() else 12
		var cell: Vector2i = Vector2i((point + _offset).floor())
		for y: int in range(maxi(0, cell.y - radius - 2), mini(width, cell.y + radius + 3)):
			for x: int in range(maxi(0, cell.x - radius - 2), mini(width, cell.x + radius + 3)):
				var distance: float = point.distance_to(Vector2(x - _size + 0.5, y - _size + 0.5))
				var offset: int = (y * width + x) * 4 + channel
				buffer[offset] = clampi(roundi((radius + 2.0 - distance) * 14), buffer[offset], 255)
	territory.update(Image.create_from_data(width, width, false, Image.FORMAT_RGBA8, pixels))
	_veil.set_shader_parameter("extra_control", not extra.is_empty())
	if not extra.is_empty():
		var map: Image = Image.create_from_data(width, width, false, Image.FORMAT_RGBA8, extra)
		if _territory_extra.get_width() != width:
			_territory_extra.set_image(map)
		else:
			_territory_extra.update(map)
