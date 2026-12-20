class_name HarvesterAI
extends RefCounted

const UNLOAD_TIME: float = 1.6
const TIME_EPSILON: float = 0.0000005
const REACH: float = 8.5
const CLEARANCE: float = 4.2
static var _arm: ArrayMesh
static var _metal: StandardMaterial3D


static func intake(ops: FieldOperations, start: Vector2, target: BuildingBase = null) -> Dictionary:
	var best: float = INF
	var result: Dictionary = {}
	for plant: BuildingBase in ops.grid.buildings:
		if target and plant != target or plant.code != "SilicaRefinery" or plant.remaining > 0.0 or plant.hp <= 0.0:
			continue
		var home: Vector2 = plant.world_pos
		if start.distance_to(home) <= REACH:
			return {"plant": plant, "path": PackedVector2Array()}
		if start.distance_to(home) - REACH >= best:
			continue
		var path: PackedVector2Array = ops.dock_path(start, home)
		if path.is_empty():
			continue
		var distance: float = 0.0
		var prev: Vector2 = start
		for point: Vector2 in path:
			distance += prev.distance_to(point)
			prev = point
		if distance < best:
			best = distance
			result = {"plant": plant, "path": path}
	return result


static func assigned(ops: FieldOperations, bot: UnitBase) -> bool:
	if not is_instance_valid(ops.docks.get(bot)) or bot.hp <= 0.0 or bot.holding or bot.carrier:
		return false
	var plant: BuildingBase = ops.docks[bot]
	return bot.state in ["RETURN_TO_REFINERY", "UNLOADING"] and plant.hp > 0.0 and plant in ops.grid.buildings


static func valid_dock(bot: Dictionary, sites: Array) -> bool:
	if bot.code != "CrawlerHarvester" or bot.faction != "" or bot.holding or not bot.dock is Array:
		return false
	if bot.cargo <= 0 and not (bot.get("haul") is Dictionary and bot.haul.get("state") == "RETURN_TO_REFINERY"):
		return false
	for site: Dictionary in sites:
		if site.code == "SilicaRefinery" and site.remaining <= 0 and site.cell == bot.dock:
			return true
	return false


static func _vacant(ops: FieldOperations, bot: UnitBase, point: Vector2) -> bool:
	for other: UnitBase in ops.units:
		if other == bot or other.air or other.carrier or not other.faction.is_empty() or other.hp <= 0:
			continue
		var goal: Vector2 = other.pos if other.path.is_empty() else other.path[-1]
		if goal.distance_to(point) < CLEARANCE:
			return false
	return true


static func _lane(ops: FieldOperations, bot: UnitBase, center: Vector2, radius: float) -> PackedVector2Array:
	var axis: Vector2 = center.direction_to(bot.pos)
	for turn: int in [0, 1, -1, 2, -2, 3]:
		var goal: Vector2 = center + axis.rotated(turn * PI / 3.0) * radius
		if not _vacant(ops, bot, goal):
			continue
		var path: PackedVector2Array = ops.game.find_route(bot.pos, goal, false)
		if path.is_empty() or path[-1].distance_to(goal) >= 1.5 or not _vacant(ops, bot, path[-1]):
			continue
		if radius > REACH:
			if path.size() > 1 or _crosses_queue(ops, bot, path[-1]):
				continue
		return path
	return []


static func _crosses_queue(ops: FieldOperations, bot: UnitBase, goal: Vector2) -> bool:
	for other: UnitBase in ops.docks:
		var start: Vector2 = other.pos
		for end: Vector2 in other.path:
			var near: PackedVector2Array = Geometry2D.get_closest_points_between_segments(bot.pos, goal, start, end)
			if near[0].distance_to(near[1]) < CLEARANCE:
				return true
			start = end
	return false


static func _reserve(nav: AStarGrid2D, spot: Vector2, reserved: Array[Vector2i], radius: float = CLEARANCE) -> void:
	for x: int in range(-4, 5):
		for y: int in range(-4, 5):
			var cell: Vector2i = Vector2i(spot.round()) + Vector2i(x, y)
			if Vector2(cell).distance_to(spot) < radius and nav.region.has_point(cell) and not nav.is_point_solid(cell):
				reserved.append(cell)
				nav.set_point_solid(cell)


static func _approach(ops: FieldOperations, bot: UnitBase, center: Vector2, route: PackedVector2Array) -> PackedVector2Array:
	var nav: AStarGrid2D = ops.game.navigation
	var reserved: Array[Vector2i] = []
	for other: UnitBase in ops.units:
		if bot == other or other.air or other.carrier or not other.faction.is_empty() or other.hp <= 0.0:
			continue
		if other.code != "CrawlerHarvester":
			if other.path.is_empty() and other.pos.distance_to(center) < 14.0 and other.pos.distance_to(bot.pos.round()) >= 3.8:
				_reserve(nav, other.pos, reserved, 3.8)
			continue
		var spot: Vector2 = other.pos if other.path.is_empty() else other.path[-1]
		if spot.distance_to(center) > REACH:
			continue
		if bot.pos.round().distance_to(spot) >= CLEARANCE:
			_reserve(nav, spot, reserved)
		if not other.path.is_empty() and other.pos.distance_to(center) < 18.0 and bot.pos.round().distance_to(other.pos) >= CLEARANCE \
				and bot.pos.direction_to(center).dot(other.pos.direction_to(center)) < 0.92:
			_reserve(nav, other.pos, reserved)
	var path: PackedVector2Array = route
	if not reserved.is_empty() and not ops.game.path_open(bot.pos, path):
		path = ops.game.find_route(bot.pos, path[-1], false)
	if path.is_empty() or path[-1].distance_to(center) > REACH or not _vacant(ops, bot, path[-1]):
		path = _lane(ops, bot, center, 6.0)
	for cell: Vector2i in reserved:
		nav.set_point_solid(cell, false)
	return route if path.is_empty() else path


static func dispatch(ops: FieldOperations, bot: UnitBase, target: BuildingBase = null) -> bool:
	if bot.carrier or bot.hp <= 0:
		return false
	if assigned(ops, bot) and bot.state == "UNLOADING" and (not target or target == ops.docks[bot]):
		return true
	var dock: Dictionary = intake(ops, bot.pos, target)
	if dock.is_empty():
		return false
	var path: PackedVector2Array = dock.path
	if not path.is_empty():
		path = _approach(ops, bot, dock.plant.world_pos, path)
	_release(ops, bot)
	ops.docks[bot] = dock.plant
	bot.holding = false
	bot.timer = 0.0
	bot.path = path
	bot.state = "RETURN_TO_REFINERY"
	return true


static func resume_haul(ops: FieldOperations, bot: UnitBase, haul: Dictionary) -> void:
	bot.heading = haul.heading
	bot.align()
	var path: PackedVector2Array = []
	for point: Array in haul.path:
		path.append(Vector2(point[0], point[1]))
	if not bot.faction.is_empty():
		# RivalIndustry rechecks the assigned plant and distance before extracting or paying.
		if ops.game.path_open(bot.pos, path):
			bot.state = haul.state
			bot.path = path
			bot.speed = haul.speed
			if bot.state == "UNLOADING":
				bot.timer = haul.time
		return
	var returning: bool = haul.state == "RETURN_TO_REFINERY"
	var target: Vector2 = ops.docks[bot].world_pos if returning else ops.vein(bot.mine)
	var reach: float = REACH if returning else 6.5
	# New obstacles can invalidate a saved leg. Keep the fresh dock plan or recompute the approach.
	var end: Vector2 = bot.pos if path.is_empty() else path[-1]
	if end.distance_to(target) > reach or not ops.game.path_open(bot.pos, path):
		if not returning and not ops.seek(bot, bot.mine):
			bot.stop()
		return
	bot.state = haul.state
	bot.path = path
	bot.speed = haul.speed


static func _release(ops: FieldOperations, bot: UnitBase) -> void:
	if not ops.docks.has(bot):
		return
	var site: Variant = ops.docks[bot]
	ops.docks.erase(bot)
	if is_instance_valid(site) and site.get_meta(&"unloader", 0) == bot.get_instance_id():
		site.remove_meta(&"unloader")
		site.model.intake(0.0)
		var arm: MeshInstance3D = site.model.get_node_or_null("Coupler")
		if arm:
			arm.hide()


static func advance_docks(ops: FieldOperations, delta: float) -> void:
	ops.dock_step += 1
	for index: int in range(ops.receipts.size() - 1, -1, -1):
		ops.receipts[index].age += delta / ops.speed
		if ops.receipts[index].age >= 1.5:
			ops.receipts.remove_at(index)
	var reported: bool = false
	for bot: UnitBase in ops.docks.keys():
		if assigned(ops, bot):
			continue
		_release(ops, bot)
		if bot.hp > 0 and not bot.holding and not bot.carrier and bot.state in ["RETURN_TO_REFINERY", "UNLOADING"]:
			bot.stop()
			var routed: bool = dispatch(ops, bot)
			if not routed:
				bot.state = "WAIT FOR REFINERY"
			if not reported:
				ops.alert("Intake lost / Rerouting cargo." if routed else "Intake lost / Cargo held. Rebuild a refinery.")
				reported = true


static func _coupler(model: RelayModels) -> MeshInstance3D:
	var arm: MeshInstance3D = model.get_node_or_null("Coupler")
	if arm:
		return arm
	if not _arm:
		var beam := SurfaceTool.new()
		beam.begin(Mesh.PRIMITIVE_TRIANGLES)
		var vertices: Array = BoxMesh.new().get_mesh_arrays()
		for part: Array in [
			[0.0, 0.58, 0.30, Color("425769")], [0.58, 0.97, 0.20, Color("b5b5a4")],
			[0.03, 0.12, 0.40, Color("ffac36")], [0.49, 0.56, 0.34, Color("ffac36")],
			[0.92, 1.0, 0.46, Color("183340")], [0.93, 0.965, 0.49, Color("3df9e8")]
		]:
			for index: int in vertices[Mesh.ARRAY_INDEX]:
				var v: Vector3 = vertices[Mesh.ARRAY_VERTEX][index]
				beam.set_color(part[3])
				beam.set_normal(vertices[Mesh.ARRAY_NORMAL][index])
				beam.add_vertex(Vector3(v.x * part[2], v.y * part[2], -lerpf(part[0], part[1], 0.5 - v.z)))
		_arm = beam.commit()
		_metal = StandardMaterial3D.new()
		_metal.vertex_color_use_as_albedo = true
		_metal.vertex_color_is_srgb = true
	arm = MeshInstance3D.new()
	arm.name = "Coupler"
	arm.mesh = _arm
	arm.material_override = _metal
	arm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	model.add_child(arm)
	return arm


static func couple(bot: UnitBase, plant: BuildingBase) -> void:
	plant.set_meta(&"unloader", bot.get_instance_id())
	var phase: float = clampf(1.0 - bot.timer / UNLOAD_TIME, 0.0, 1.0)
	plant.model.intake(phase)
	var arm: MeshInstance3D = _coupler(plant.model)
	var reach: float = 1.0
	if OrbitUI.motion:
		reach = smoothstep(0.33, 0.60, phase) * (1.0 - smoothstep(0.91, 1.0, phase))
	arm.visible = reach > 0.01
	if not arm.visible:
		return
	var origin: Vector3 = plant.model.discharge_socket()
	var offset: Vector3 = bot.rig.to_global(Vector3(0, 1.58, 1.91)) - origin
	var basis: Basis = Basis.looking_at(offset)
	basis.z *= offset.length() * reach
	arm.global_transform = Transform3D(basis, origin)


static func _receipt(ops: FieldOperations, bot: UnitBase, plant: BuildingBase, amount: int, delivered: int, share: int) -> void:
	var receipt: Dictionary = {
		"unit": bot.get_instance_id(), "intake": plant.get_instance_id(), "point": plant.world_pos,
		"raw": amount, "delivered": GameState.planets.delivered[0] - delivered,
		"share": GameState.planets.shares[0] - share, "tick": ops.dock_step, "age": 0.0
	}
	ops.cargo_delivered.emit(receipt.duplicate())
	receipt.loads = 1
	for old: Dictionary in ops.receipts:
		if old.intake == receipt.intake:
			receipt.loads += old.loads
			receipt.raw += old.raw
			receipt.share += old.share
			receipt.delivered += old.delivered
			ops.receipts.erase(old)
			break
	if ops.receipts.size() == FieldOperations.LIMIT:
		ops.receipts.pop_front()
	ops.receipts.append(receipt)


static func order(ops: FieldOperations, bot: UnitBase, mine: int) -> String:
	if not ops.known_ore(mine):
		return "Deposit dry." if mine >= 0 and mine < ops.patches.size() and ops.vision.explored(ops.vein(mine)) else "Choose a known deposit."
	if bot.cargo >= bot.config.cargo_capacity - 0.001:
		return "Bin full. Unload first."
	if not ops.closest_plant(bot.pos):
		return "Finish a refinery first."
	if not ops.seek(bot, mine):
		return "No route to vein %02d. Try another deposit." % (mine + 1)
	return ""


static func tick(ops: FieldOperations, bot: UnitBase, delta: float) -> void:
	if bot.holding or bot.carrier != null:
		return
	if bot.state == "SEEK_SILICA" and not ops.known_ore(bot.mine):
		_redirect(ops, bot)
		return
	if not bot.path.is_empty():
		return
	var local: bool = FieldOperations.kharos()
	var plant: BuildingBase = ops.docks[bot] if assigned(ops, bot) else ops.closest_plant(bot.pos)
	if not is_instance_valid(plant):
		bot.state = "WAIT FOR REFINERY"
		return
	if local and bot.state in ["SEEK_SILICA", "HARVESTING"]:
		if bot.mine >= 0 and bot.mine < ops.patches.size() and bot.pos.distance_to(ops.vein(bot.mine)) > 6.5:
			if not ops.seek(bot, bot.mine):
				bot.stop()
				bot.holding = true
				ops.alert("Crawler stopped / Route to vein %02d blocked." % (bot.mine + 1))
			return
	match bot.state:
		"SEEK_SILICA":
			bot.state = "HARVESTING"
		"HARVESTING":
			if bot.mine < 0 or bot.mine >= ops.patches.size():
				bot.stop()
				return
			if ops.patches[bot.mine] < FieldOperations.MIN_ORE:
				_redirect(ops, bot)
				return
			var rate: float = float(bot.config.silica_per_second) * ops.expedition.extraction(bot)
			var space: float = GameState.planets.load_goal("", bot.config.cargo_capacity) - bot.cargo
			var engaged := local and bot.digging()
			var amount: float = ops.extract_ore(bot.mine, minf(space, rate * delta))
			if engaged and amount > 0.0:
				# Cross the same tooth contact as UnitRenderer, even on a short final bite.
				var phase := fposmod(bot.cargo, 4.0)
				var bite := minf(4.0, phase + amount + ops.patches[bot.mine]) * 0.28
				if phase < bite and phase + amount >= bite:
					AudioSynth.play_at("bite", ops.vein(bot.mine))
			bot.cargo += amount
			ops.hazard.vibrate(bot, delta * 2.0)
			if space <= amount + 0.001 or ops.patches[bot.mine] <= 0.001:
				if not ops.return_to_base(bot):
					bot.stop()
					if local:
						ops.alert("Intake blocked / Cargo held. Open a route.")
						bot.timer = 1.0
		"RETURN_TO_REFINERY":
			if bot.pos.distance_to(plant.world_pos) <= REACH:
				if bot.cargo <= 0.0:
					_release(ops, bot)
					bot.stop()
					return
				if local:
					ops.docks[bot] = plant
					bot.face(bot.pos - plant.world_pos, delta)
					if plant.has_meta(&"unloader"):
						return
				bot.state = "UNLOADING"
				bot.timer = UNLOAD_TIME
				if local:
					couple(bot, plant)
			else:
				if not ops.return_to_base(bot) and local:
					bot.stop()
					ops.alert("Intake blocked / Cargo held. Open a route.")
					bot.timer = 1.0
		"UNLOADING":
			var due: float = bot.timer
			bot.timer -= delta
			if local:
				if bot.cargo <= 0.0 or bot.pos.distance_to(plant.world_pos) > REACH:
					_release(ops, bot)
					bot.stop()
					return
				ops.docks[bot] = plant
				bot.face(bot.pos - plant.world_pos, delta)
				couple(bot, plant)
			if bot.timer <= TIME_EPSILON:
				if bot.pos.distance_to(plant.world_pos) <= REACH:
					var yield_amount: int = roundi(bot.cargo)
					var delivered: int = GameState.planets.delivered[0] if local else 0
					var share: int = GameState.planets.shares[0] if local else 0
					GameState.raw_silica += yield_amount
					GameState.planets.deliver("", yield_amount, due)
					bot.cargo = 0.0
					if local and yield_amount > 0:
						_receipt(ops, bot, plant, yield_amount, delivered, share)
						AudioSynth.play_at("deposit", plant.world_pos)
					elif not local:
						AudioSynth.play("deposit")
				bot.stop()
				if local:
					_release(ops, bot)
					if plant in ops.docks.values():
						bot.path = _lane(ops, bot, plant.world_pos, 11.0)
						if not bot.path.is_empty():
							bot.state = "MOVE"
		_:
			bot.timer -= delta
			if bot.timer > 0.0:
				return
			if bot.cargo > 0.01:
				if not ops.return_to_base(bot) and local:
					bot.timer = 1.0
			elif not ops.advisor.paused:
				bot.timer = 2.0
				if ops.advisor.enabled.harvest:
					ops.advisor.assign_harvest(bot)
				else:
					ops.seek(bot)


static func _redirect(ops: FieldOperations, bot: UnitBase) -> void:
	var mine: int = bot.mine
	bot.stop()
	bot.mine = -1
	if mine < 0 or mine >= ops.patches.size():
		return
	ops.history.observe_dry(ops, mine)
	var response: String = "Crawler awaiting orders."
	if bot.cargo <= 0.0 and ops.advisor.assign_harvest(bot):
		response = "Rerouted to vein %02d." % (bot.mine + 1)
	elif ops.return_to_base(bot):
		response = "Crawler returning."
	ops.report_dry(mine, response)
