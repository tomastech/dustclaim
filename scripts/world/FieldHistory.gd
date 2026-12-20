class_name FieldHistory
extends RefCounted

const SITE_LIMIT: int = RegolithHistory.MAX_SITES
const SCAR_LIMIT: int = RegolithHistory.MAX_SCARS
var removed: Array[float] = []
var scars: Array[Vector3] = []
var worksites: Dictionary = {}
var mines: Dictionary = {}
var ruts: Dictionary = {}
var _new_prints: bool = false
var _battle: CombatUnitAI
var _drops: Array = []
var _dirty: bool = true
var _delay: float = 0.0


func impact(point: Vector2, intensity: float, destroyed: bool) -> void:
	var radius: float = (2.9 + 1.1 * intensity) if destroyed else (0.85 + intensity * 1.15)
	var oldest_hit: int = -1
	for i: int in range(scars.size() - 1, -1, -1):
		var old: Vector3 = scars[i]
		if old.y <= 2.0:
			oldest_hit = i
		if point.distance_squared_to(Vector2(old.x, old.z)) < 1.44:
			if radius <= old.y:
				return
			scars.remove_at(i)
			break
	if scars.size() >= SCAR_LIMIT:
		if oldest_hit < 0 and not destroyed:
			return
		scars.remove_at(maxi(0, oldest_hit))
	scars.append(Vector3(point.x, radius, point.y))
	_dirty = true
	# Seat all wrecks from this step on the crater floor before the contact flash.
	if destroyed:
		_delay = 0.0


func _work(point: Vector2, code: String, remaining: float) -> void:
	var duration: float = GameState.units_buildings.buildings[code].build_seconds
	var progress: float = 1.0 if remaining <= 0 else clampf(snappedf(1.0 - remaining / duration, 0.1), 0.0, 1.0)
	_grade(point, progress)


func _grade(point: Vector2, progress: float) -> void:
	if not worksites.has(point) and worksites.size() >= SITE_LIMIT:
		return
	if worksites.get(point, -1.0) < progress:
		worksites[point] = progress
		_dirty = true


func _committed(point: Vector2, progress: float) -> void:
	if FieldOperations.kharos() and not _battle.ops.rebuilding:
		_grade(point, progress)
		if _dirty:
			_delay = 0.0


func track(ops: FieldOperations, bot: UnitBase, at: Vector2, direction: Vector2) -> void:
	if ruts.size() >= RegolithHistory.MAX_RUTS or bot.mine < 0 or bot.mine >= removed.size():
		return
	var seam: Vector2 = ops.vein(bot.mine)
	if at.distance_squared_to(seam) > 144.0 or not ops.spotted(bot) or not ops.vision.sees(at):
		return
	if not bot.faction.is_empty():
		var view: Rect2 = Rect2(Vector2.ZERO, ops.game.hud.size)
		if not ops.vision.sees(seam) or not view.has_point(ops.game.screen(at, 0.0)):
			return
	var center: Vector2 = at.snapped(Vector2.ONE * 0.125)
	if not ruts.has(center):
		# Half a turn covers both wheels. Quantization keeps the saved mask reproducible.
		ruts[center] = snappedf(fposmod(direction.angle() / PI, 1.0), 1.0 / 64.0)
		_new_prints = true


func observe_dry(ops: FieldOperations, i: int) -> void:
	# A planet-wide cutoff cancels dispatch without excavating untouched ground.
	if removed[i] <= FieldOperations.DEPOSIT - FieldOperations.MIN_ORE:
		return
	var point: Vector2 = ops.vein(i)
	if mines.get(point, 0.0) < 1.0 and ops.vision.sees(point):
		mines[point] = 1.0
		_dirty = true
		_delay = 0.0


func tick(ops: FieldOperations, delta: float) -> void:
	# A brief rescout can end between mesh updates, especially at 4x.
	for i: int in removed.size():
		if removed[i] > FieldOperations.DEPOSIT - FieldOperations.MIN_ORE:
			observe_dry(ops, i)
	_delay -= delta if ops.game.wheel_focused else delta / ops.speed
	if _delay > 0.0:
		return
	_delay = 0.25
	for b: BuildingBase in ops.grid.buildings:
		if b.code != "CommandCore":
			_work(b.world_pos, b.code, b.remaining)
	observe(ops)
	if _dirty or _new_prints:
		ops.game.terrain.update_history(_points(worksites), _points(mines), scars, _points(ruts))
		_new_prints = false
	if _dirty:
		for bot: UnitBase in ops.units:
			if bot.hp > 0.0:
				bot.align()
		if FieldOperations.kharos():
			ops.battle.reanchor()
		_dirty = false
	# The first tick after reset has both the restored terrain and current visibility.
	if not _drops.is_empty():
		for drop: Array in _drops:
			var point: Vector2 = Vector2(drop[0], drop[2])
			_battle.react(point, ops.game.terrain.air_contact(point), 0.7, true, drop[1], null, null, drop.size() == 4)
		_drops = []


func observe(ops: FieldOperations) -> void:
	for site: Dictionary in ops.industry.sites:
		if ops.vision.sees(site.pos):
			_work(site.pos, site.code, site.remaining)
	for i: int in removed.size():
		if removed[i] <= 0.0:
			continue
		var point: Vector2 = ops.vein(i)
		var step: float = 5.0 if removed[i] < 100.0 else 25.0
		var cut: float = floorf((removed[i] + 0.0001) / step) * step / FieldOperations.DEPOSIT
		if cut > mines.get(point, 0.0) and ops.vision.sees(point):
			if cut == 1.0:
				_delay = 0.0
			mines[point] = cut
			_dirty = true


static func _points(values: Dictionary) -> Array[Vector3]:
	var points: Array[Vector3] = []
	for p: Vector2 in values:
		points.append(Vector3(p.x, values[p], p.y))
	return points


func snapshot() -> Dictionary:
	var data: Dictionary = {"sites": [], "mines": [], "scars": []}
	for key: String in data:
		var records: Array[Vector3] = scars if key == "scars" else _points(mines if key == "mines" else worksites)
		for p: Vector3 in records:
			data[key].append([p.x, p.y, p.z])
	if not ruts.is_empty():
		data.ruts = []
		for p: Vector2 in ruts:
			data.ruts.append([p.x, ruts[p], p.y])
	data["removed"] = removed.duplicate()
	if is_instance_valid(_battle):
		for event: Dictionary in _battle.reactions:
			if event.destroyed and event.height >= 5.0 and event.age < CombatUnitAI.AIR_FALL and (event.own_loss or _battle.ops.vision.sees(event.point)):
				var drops: Array = data.get_or_add("drops", [])
				# Keep JSON rounding from turning a pending landing into an expired one.
				var drop: Array = [event.point.x, minf(event.age, CombatUnitAI.AIR_FALL - 1e-9), event.point.y]
				if event.own_loss:
					drop.append(true)
				drops.append(drop)
	return data


func valid(data: Variant, ops: FieldOperations) -> bool:
	if not data is Dictionary or data.is_empty():
		return data is Dictionary
	if data.size() != 4 + int(data.has("drops")) + int(data.has("ruts")) or not data.get("removed") is Array or data.removed.size() != KharosTerrain.VEINS.size():
		return false
	for amount: Variant in data.removed:
		if not ops._number(amount, 0, FieldOperations.DEPOSIT):
			return false
	var limits: Dictionary = {"sites": SITE_LIMIT, "mines": KharosTerrain.VEINS.size(), "scars": SCAR_LIMIT}
	if data.has("ruts"):
		limits.ruts = RegolithHistory.MAX_RUTS
	if data.has("drops"):
		limits.drops = CombatUnitAI.REACTION_LIMIT
	var extent: float = KharosTerrain.EXTENT
	for key: String in limits:
		var rows: Variant = data.get(key)
		if not rows is Array or rows.size() > limits[key]:
			return false
		for row: Variant in rows:
			if not row is Array:
				return false
			if row.size() != 3 and not (key == "drops" and row.size() == 4 and row[3] is bool and row[3]):
				return false
			if not ops._number(row[1], 0.0, 4.0 if key == "scars" else 1.0):
				return false
			if key == "drops" and row[1] >= CombatUnitAI.AIR_FALL:
				return false
			if not ops._number(row[0], -extent, extent) or not ops._number(row[2], -extent, extent):
				return false
	return true


func reset(ops: FieldOperations, data: Dictionary) -> void:
	_battle = ops.battle
	if not ops.grid.ground_work.is_connected(_committed):
		ops.grid.ground_work.connect(_committed)
	_drops = data.get("drops", [])
	removed.clear()
	if data.is_empty():
		for amount: float in ops.patches:
			removed.append(0.0 if GameState.campaign and GameState.planets.remaining <= 0.0 else FieldOperations.DEPOSIT - amount)
	else:
		removed.assign(data.removed)
	worksites.clear()
	mines.clear()
	ruts.clear()
	_new_prints = false
	for row: Array in data.get("ruts", []):
		ruts[Vector2(row[0], row[2])] = row[1]
	scars.clear()
	for row: Array in data.get("sites", []):
		worksites[Vector2(row[0], row[2])] = row[1]
	for row: Array in data.get("mines", []):
		mines[Vector2(row[0], row[2])] = row[1]
	for row: Array in data.get("scars", []):
		scars.append(Vector3(row[0], row[1], row[2]))
	_dirty = true
	_delay = 0.0
