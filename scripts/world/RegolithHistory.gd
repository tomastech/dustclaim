class_name RegolithHistory
extends RefCounted

const MAX_SITES: int = 256
const MAX_MINES: int = 100
const MAX_SCARS: int = 128
const MAX_RUTS: int = 4096

var texture: ImageTexture
var extracted: Dictionary = {}
var relief: ImageTexture
var relief_changed: bool = false
var height_bytes: PackedByteArray
var _relief_map: Image
var _step: float
var _stride: int
var _shelves: PackedFloat32Array
var _density: float
var _image: Image
var _pixels: PackedByteArray
var _side: int
var _sites: Array[Vector3] = []
var _mines: Array[Vector3] = []
var _scars: Array[Vector3] = []
var _ruts: Array[Vector3] = []


func _init(extent: float, step: float, cells: int, shelves: PackedFloat32Array) -> void:
	_density = minf(1.5, 384.0 / extent)
	_side = roundi(2.0 * extent * _density)
	_image = Image.create(_side, _side, false, Image.FORMAT_RGBA8)
	_pixels.resize(_side * _side * 4)
	texture = ImageTexture.create_from_image(_image)
	_step = step
	_stride = cells + 1
	_shelves = shelves
	height_bytes.resize(_stride * _stride)
	height_bytes.fill(128)
	_relief_map = Image.create_from_data(_stride, _stride, false, Image.FORMAT_R8, height_bytes)
	relief = ImageTexture.create_from_image(_relief_map)


func _snapshot(points: Array[Vector3], limit: int, burns: bool = false) -> Array[Vector3]:
	var result: Array[Vector3] = []
	for i: int in mini(limit, points.size()):
		var point: Vector3 = points[i]
		if burns:
			point.y = clampf(snappedf(point.y, 0.125), 0.5, 9.0)
		else:
			point.y = clampf(point.y, 0.0, 1.0)
		result.append(point)
	return result


func _pit_radius(cut: float) -> float:
	var first_load: float = minf(1.0, cut * FieldOperations.DEPOSIT / 100.0)
	return 1.15 + 1.6 * sqrt(first_load) + 2.9 * sqrt(cut)


func update(worksites: Array[Vector3], mines: Array[Vector3], scars: Array[Vector3], ruts: Array[Vector3]) -> bool:
	var pads: Array[Vector3] = _snapshot(worksites, MAX_SITES)
	var cuts: Array[Vector3] = _snapshot(mines, MAX_MINES)
	var burns: Array[Vector3] = _snapshot(scars, MAX_SCARS, true)
	relief_changed = false
	if _mines == cuts and _scars == burns and _sites == pads and _ruts == ruts:
		return false
	# New pads can be stamped without erasing any previous haul tracks.
	var replay: bool = not _grows(_sites, pads) or not _grows(_mines, cuts)
	replay = replay or (_ruts != ruts and ruts.slice(0, _ruts.size()) != _ruts)
	var clear_burns: bool = not replay and not _grows(_scars, burns)
	var erased: Array[Vector3] = []
	if replay:
		_pixels.fill(0)
		extracted.clear()
	elif clear_burns:
		# A rolling scar list must not force a redraw of every pad and ore route on Titan.
		for old: Vector3 in _scars:
			if old not in burns:
				_erase_burn(old)
				erased.append(old)
	for i: int in pads.size():
		if replay or i >= _sites.size() or pads[i] != _sites[i]:
			var site: Vector3 = pads[i]
			_stamp(Vector2(site.x, site.z), 4.65 + 1.55 * site.y, 0)
	for i: int in cuts.size():
		var mine: Vector3 = cuts[i]
		if mine.y > 0.0 and (replay or i >= _mines.size() or mine != _mines[i]):
			var center: Vector2 = Vector2(mine.x, mine.z)
			extracted[Vector2i((center * 8.0).round())] = mine.y
			var strength: float = 0.64 * minf(1.0, mine.y * FieldOperations.DEPOSIT / 100.0) + 0.36 * sqrt(mine.y)
			_stamp(center, _pit_radius(mine.y), 1, strength)
	for i: int in range(0 if replay else _ruts.size(), ruts.size()):
		var pair: Vector3 = ruts[i]
		var offset: Vector2 = Vector2.from_angle(pair.y * PI).orthogonal() * RelayModels.DRIVES.CrawlerHarvester.y
		var point: Vector2 = Vector2(pair.x, pair.z)
		_stamp(point - offset, 0.86, 3, 0.85)
		_stamp(point + offset, 0.86, 3, 0.85)
	_ruts = ruts
	if replay or _scars != burns:
		for scar: Vector3 in burns:
			if replay or scar not in _scars or _overlap(scar, erased):
				_stamp(Vector2(scar.x, scar.z), scar.y, 2)
	var area: Rect2i
	if _mines != cuts:
		area = _changed_area(cuts, _mines, true, area)
		area = _changed_area(_mines, cuts, true, area)
	if _scars != burns:
		area = _changed_area(burns, _scars, false, area)
		area = _changed_area(_scars, burns, false, area)
	_sites = pads
	_mines = cuts
	_scars = burns
	_image.set_data(_side, _side, false, Image.FORMAT_RGBA8, _pixels)
	texture.update(_image)
	area = area.intersection(Rect2i(0, 0, _stride, _stride))
	relief_changed = area.has_area()
	if relief_changed:
		if area.get_area() > _stride * _stride / 4:
			height_bytes.fill(128)
			area = Rect2i(0, 0, _stride, _stride)
		else:
			for z: int in range(area.position.y, area.end.y):
				for x: int in range(area.position.x, area.end.x):
					height_bytes[z * _stride + x] = 128
		for mine: Vector3 in _mines:
			_excavate(mine, _pit_radius(mine.y), 0.62 * mine.y, area)
		for scar: Vector3 in _scars:
			if scar.y >= 1.5:
				_excavate(scar, scar.y, 0.055 * scar.y, area)
		_relief_map.set_data(_stride, _stride, false, Image.FORMAT_R8, height_bytes)
		relief.update(_relief_map)
	return true


func _overlap(scar: Vector3, erased: Array[Vector3]) -> bool:
	for old: Vector3 in erased:
		var span: float = 1.37 * (maxf(scar.y, 1.5 / _density) + maxf(old.y, 1.5 / _density))
		if absf(scar.x - old.x) <= span and absf(scar.z - old.z) <= span:
			return true
	return false


func _changed_area(before: Array[Vector3], after: Array[Vector3], pits: bool, area: Rect2i) -> Rect2i:
	for p: Vector3 in before:
		if (pits or p.y >= 1.5) and p not in after:
			var radius: float = _pit_radius(p.y) if pits else p.y
			var center: Vector2 = Vector2(p.x, p.z) / _step + Vector2.ONE * (0.5 * (_stride - 1))
			var low: Vector2i = Vector2i((center - Vector2.ONE * (radius / _step)).floor())
			var patch: Rect2i = Rect2i(low, Vector2i.ONE * (ceili(2.0 * radius / _step) + 2))
			area = area.merge(patch) if area.has_area() else patch
	return area


func _excavate(point: Vector3, radius: float, depth: float, area: Rect2i) -> void:
	# One signed five-millimetre sample per existing ground vertex, shared with picking.
	var center: Vector2 = Vector2(point.x, point.z) / _step + Vector2.ONE * (0.5 * (_stride - 1))
	var r: float = radius / _step
	for y: int in range(maxi(area.position.y, ceili(center.y - r)), mini(area.end.y, floori(center.y + r) + 1)):
		for x: int in range(maxi(area.position.x, ceili(center.x - r)), mini(area.end.x, floori(center.x + r) + 1)):
			var i: int = y * _stride + x
			if _shelves[i] <= 7.7:
				continue
			var d: float = Vector2(x, y).distance_to(center) / r
			var bowl: float = smoothstep(0.17, 0.66, d) - 1.0
			var lip: float = 0.29 * (1.0 - smoothstep(0.0, 0.22, absf(d - 0.77)))
			var delta: int = roundi((bowl + lip) * depth * 200.0)
			if absi(delta) > absi(height_bytes[i] - 128):
				height_bytes[i] = clampi(128 + delta, 0, 255)


func _grows(old: Array[Vector3], current: Array[Vector3]) -> bool:
	if old.size() > current.size():
		return false
	for i: int in old.size():
		if current[i].x != old[i].x or current[i].z != old[i].z or current[i].y < old[i].y:
			return false
	return true


func _erase_burn(scar: Vector3) -> void:
	var center: Vector2 = Vector2(scar.x, scar.z) * _density + Vector2.ONE * (_side * 0.5 - 0.5)
	var reach: float = maxf(1.5, scar.y * _density) * 1.37
	for y: int in range(maxi(0, ceili(center.y - reach)), mini(_side, floori(center.y + reach) + 1)):
		for x: int in range(maxi(0, ceili(center.x - reach)), mini(_side, floori(center.x + reach) + 1)):
			_pixels[(y * _side + x) * 4 + 2] = 0


func _stamp(point: Vector2, radius: float, channel: int, strength: float = 1.0) -> void:
	var center: Vector2 = point * _density + Vector2.ONE * (_side * 0.5 - 0.5)
	var r: float = maxf(1.5, radius * _density)
	var extent: float = r * 1.37 if channel == 2 else r
	var axis: Vector2 = Vector2.from_angle(point.x * 2.67 - point.y * 1.31)
	for y: int in range(maxi(0, ceili(center.y - extent)), mini(_side, floori(center.y + extent) + 1)):
		for x: int in range(maxi(0, ceili(center.x - extent)), mini(_side, floori(center.x + extent) + 1)):
			var offset: Vector2 = Vector2(x, y) - center
			var distance: float = offset.length()
			if channel == 0:
				distance = maxf(absf(offset.x), absf(offset.y))
			elif channel == 2:
				var downrange: float = offset.dot(axis)
				distance = Vector2(downrange * 0.91, offset.cross(axis) * 1.08).length() - 0.16 * downrange
			if distance < r:
				var i: int = (y * _side + x) * 4 + channel
				_pixels[i] = maxi(_pixels[i], roundi(strength * 255.0 * (1.0 - distance / r)))
