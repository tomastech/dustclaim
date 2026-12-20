class_name RelayField
extends Node3D

signal wheel_focus_ended()

const WHEEL_RATE: float = 0.20
const Model = preload("res://scripts/world/RelayModels.gd")
static var LOCATIONS: Array[Vector2] = KharosTerrain.DEFAULT_LOCATIONS.duplicate()
const MODELS: Array[String] = ["CommandCore", "Sundial", "Mesa", "ColdStorage", "PrecursorVault"]
const TITLES: Array[String] = ["Command Core", "Sundial", "Mesa", "Cold Storage", "Precursor Vault"]
const RADII: Array[float] = [6.4, 4.3, 4.2, 4.2, 4.2]

@onready var terrain: KharosTerrain = $Terrain
@onready var camera: Camera3D = $Camera
@onready var sun: DirectionalLight3D = $Sun
@onready var rover: UnitBase = $Rover
@onready var terminal: TerminalOS = $Interface/Terminal
@onready var hud: FieldHUD = $Interface/HUD
@onready var ops: FieldOperations = $Operations
@onready var parser: CommandParser = terminal.parser

var setup: MatchSetup
var galaxy: GalaxyMap
var dispatch: FrontierDispatch
var transfer_left: float = 25.0
var course: int = -1
var course_name: String = ""
var presets: AegisPresets
var _warning_delay: float = 0.0
var edge_pan: Vector2 = Vector2.ZERO
var edge_exit: float = 0.0
var sites: Dictionary = {}
var ips: Array[String] = []
var navigation: AStarGrid2D = AStarGrid2D.new()
var _navigation_epoch: int = -1
var _terrain_rows: Array[Rect2i] = []
var route: PackedVector2Array:
	get:
		return rover.path
var destination: int = -1
var selected: bool:
	get:
		return not ops.squad.members.is_empty()
var follow: bool = false
var nav_frame: int = 0
var focus: Vector2 = Vector2.ZERO
var yaw: float = 0.0
var zoom: float = 30.0
var _fingers: Dictionary = {}
var _pinching: bool = false
var _span: Vector2
var _anchor: Vector3
var _initial_zoom: float
var _initial_yaw: float
var _touch_drag: bool = false
var _order_finger: int = -1
var _order_slop: float = 12.0
var _canvas: JavaScriptObject
var _cancel_count: int = 0
var _preview_cell: Vector2i
var _preview_visible: bool
var drag_start: Vector2
var drag_end: Vector2
var drag_button: MouseButton = MOUSE_BUTTON_NONE
var panning: bool = false
var additive: bool = false
var double_pick: bool = false
var moved: bool = false
var notice: String = ""
var notice_seconds: float = 0.0
var goal: int = 1
var minimap: Rect2
var marker: Rect2
var tape: String = ""
var channel: int = 0
var decoded: String = ""
var mismatch: bool = false
var _launching: bool = false
var _blocked_sample: int = 0
var wheel_focused: bool = false
var wheel := FieldWheel.new()
var lesson := preload("res://scripts/world/KharosLesson.gd").new()
var _opened_paused: bool = false
var simulation_delta: float = 0.0
var presentation_divisor: float:
	get: return 1.0 if wheel_focused else minf(ops.speed, 2.0)


func _enter_tree() -> void:
	# The landing screen already renders a full field underneath. Prepare its actual seed.
	if get_parent() == get_tree().root:
		GameState._configure(randi() & 0x7fffffff, GameState.map_size, GameState.bot_count, GameState.difficulty,
			true, GameState.mode, [], [], GameState.planets.suggested())
		GameState.rover = GameState.START


func _ready() -> void:
	if OS.has_feature("web"):
		_canvas = JavaScriptBridge.get_interface("document").getElementById("canvas")
	get_window().size_changed.connect(_resize)
	_resize()
	navigation.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	navigation.default_compute_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	navigation.default_estimate_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	ops.configure(self)
	presets = AegisPresets.new(ops)
	setup = MatchSetup.new()
	setup.web_canvas = _canvas
	setup.presets = presets
	setup.name = "MatchSetup"
	$Interface.add_child(setup)
	setup.requested.connect(_deploy)
	setup.practice_requested.connect(_practice)
	setup.cancelled.connect(_close_setup)
	setup.galaxy_requested.connect(open_galaxy)
	dispatch = FrontierDispatch.new()
	$Interface.add_child(dispatch)
	dispatch.setup(self)
	galaxy = GalaxyMap.new()
	$Interface.add_child(galaxy)
	galaxy.chosen.connect(_choose_destination)
	galaxy.dismissed.connect(_resume_field)
	hud.world.hidden.connect(_resume_field)
	GameState.campaign_changed.connect(_campaign_changed)
	parser.changed.connect(_sync)
	parser.output.connect(_report)
	wheel.attach(self)
	_reset()
	_camera(0.0)
	if get_tree().current_scene == self:
		open_setup(true)
		setup.seed_value = GameState.world_seed
		ops.renderer.sync(ops.units, camera, hud.size, 0.0)
		if OS.has_feature("web") and rover.rig.hull:
			hud.show()
			await ops.renderer.prime(ops)
			if setup.visible:
				hud.hide()
		for cover: Control in [setup, galaxy, terminal, hud.world]:
			cover.visibility_changed.connect(_field_visibility)
		_field_visibility()


func _field_visibility() -> void:
	var covered: bool = setup.visible or galaxy.visible or terminal.visible or hud.world.is_visible_in_tree()
	get_viewport().disable_3d = covered
	terrain.set_process(not covered)


func open_setup(first: bool = false) -> void:
	if GameState.practice:
		GameState.end_practice()
		first = true
	end_wheel_focus()
	_clear_touch()
	_cancel_drag()
	edge_pan = Vector2.ZERO
	hud.hide()
	parser.set_process(false)
	var career: PlanetRun = GameState.planets
	setup.planet_number = career.completed + 1
	setup.destination = career.suggested()
	setup.rank_level = career.level
	setup.rank_xp = career.xp % PlanetRun.RANK_STEP
	setup.rank_goal = PlanetRun.RANK_STEP
	setup.open(first)


func _close_setup() -> void:
	setup.hide()
	parser.set_process(true)
	hud.show()


func _practice() -> void:
	if not setup.visible or not setup.first or _launching or not setup.campaign or setup.destination != 0 or ops.battle.relay.active():
		return
	_launching = true
	if not GameState.start_game("Kinetix Corp", 173, 192, 2, 1, true, Commanders.Mode.FREE, [], [], true, 0, true):
		_launching = false
		setup.report("Practice could not start.")
		return
	terrain.practice_basin()
	await _land()
	ops.advisor.set_paused(true)
	ops.advisor.plans.drop("build")
	ops.opening.reset({}, false)
	_close_setup()
	_message("Practice / Exit via NEW")


func _deploy(load_checkpoint: bool, faction: int, seed_value: int, extent: int, bots: int, level: int, format_id: int, teams: Array, pacts: Array) -> void:
	if _launching:
		return
	_launching = true
	if load_checkpoint:
		var result: String = GameState.load_game()
		if not result.begins_with("Loaded"):
			_launching = false
			setup.report(result)
			return
	elif not GameState.start_game(CommandParser.FACTIONS[faction], seed_value, extent, bots, level, true, format_id, teams, pacts, setup.campaign, setup.destination):
		_launching = false
		setup.report("Check the selected match rules.")
		return
	await _land()
	if not load_checkpoint and setup.preset_slot >= 0:
		presets.apply(setup.preset_slot)
	_close_setup()
	if not load_checkpoint:
		_drop_notice()
	terminal._output("Kharos OS   /   %s   /   World %d" % [GameState.syndicate, GameState.world_seed], "input")
	terminal._output("Run scan to find nearby nodes. Type help for commands.", "dim")
	_camera(0.0)


func open_galaxy() -> void:
	if not setup.visible and not GameState.campaign:
		return
	end_wheel_focus()
	_clear_touch()
	_cancel_drag()
	edge_pan = Vector2.ZERO
	parser.set_process(false)
	var run: PlanetRun = GameState.planets
	var id: int = run.biome if run.result.is_empty() else run.suggested()
	if run.frontier or run.result:
		id = next_route()
	if run.planned >= 0:
		id = run.planned
	setup.set_process(false)
	galaxy.open(setup.destination if setup.visible else id, setup.rules[1] if setup.visible else GameState.bot_count, setup.visible)


func _resume_field() -> void:
	setup.set_process(true)
	if setup.visible:
		setup.start.grab_focus()
	else:
		parser.set_process(not (hud.world.visible and hud.world.research))


func _choose_destination(id: int) -> void:
	_resume_field()
	if setup.visible:
		setup._new_view = setup.elapsed
		setup.destination = id
		setup.queue_redraw()
	elif GameState.planets.result.is_empty():
		GameState.planets.planned = id
		ops.alert("Next destination / " + GameState.planets.destination_name(id) + " / Change with 8")
	else:
		next_planet(id)


func next_route() -> int:
	var run: PlanetRun = GameState.planets
	if run.planned >= 0:
		return run.planned
	if course >= 0:
		return course
	var prefs: Dictionary = ops.advisor.priorities
	var best: int = -1000
	for id: int in range(Frontier.FIRST, Frontier.END):
		var path: int = Frontier.chart(id, run.next_sector, GameState.bot_count).path
		if path == Frontier.Path.SIEGE and (not run.open_conflict or prefs.aggression < 2):
			continue
		var weight: int = [prefs.expansion, 2, 2, prefs.defense, prefs.trade, prefs.aggression][path]
		var score: int = weight * 6 + (id + run.next_sector * 3) % 7
		if (run.seals & (1 << path)) == 0:
			score += 18
		if run.frontier and run.chart.path == path:
			score -= 40
		if id % Frontier.FIRST == run.biome:
			score -= 16
		if score > best:
			course = id
			best = score
	return course


func transferring() -> bool:
	var run: PlanetRun = GameState.planets
	return run.result != "" and run.cruise and run.saved and ops.advisor.autoplay and not ops.advisor.paused and not ops.paused and not terminal.visible and ops.menu == "" and not hud.world.research and not (hud.world.visible and hud.world.radio)


func _departure(delta: float) -> void:
	if course_name.is_empty():
		course_name = GameState.planets.destination_name(next_route())
	if transferring():
		transfer_left = maxf(0, transfer_left - delta)
		if transfer_left <= 0.0:
			next_planet(next_route())


func next_planet(destination_id: int = -1) -> void:
	if GameState.practice:
		open_setup(true)
		return
	if GameState.planets.result.is_empty():
		return
	var settings: Dictionary = presets.current()
	var full: bool = ops.advisor.autoplay
	var cruise: bool = GameState.planets.cruise
	var speed: float = ops.speed
	var held: bool = ops.advisor.paused
	var groups: Array = GameState.teams if GameState.mode == Commanders.Mode.TEAMS else []
	var pacts: Array = GameState.pacts if GameState.mode == Commanders.Mode.ALLIANCES else []
	var next_seed: int = (GameState.world_seed + 1299709) % 2147483648
	_launching = true
	if GameState.start_game(GameState.syndicate, next_seed, GameState.map_size, GameState.bot_count, GameState.difficulty, true, GameState.mode, groups, pacts, true, destination_id):
		await _land()
		GameState.planets.cruise = cruise
		ops.speed = speed
		presets._activate(AegisPresets.CUSTOM, settings)
		ops.advisor.set_autoplay(full)
		ops.advisor.set_paused(held)
		_camera(0.0)
		ops.alert("Landing / %s / +%d CR rank grant" % [GameState.planets.title, GameState.planets.grant])
		_drop_notice()
	else:
		_launching = false
		GameState.planets.cruise = false
		ops.alert("Transit held. Choose a destination with 8.")


func _drop_notice() -> void:
	var finds: Expedition = ops.expedition
	if finds.drop >= 0:
		ops.alert("%s  /  Dead drop  /  %s  [7]" % [finds.sender(), Expedition.BOOSTS[finds.kit]])


func _model(code: String) -> Node3D:
	var body: Model = Model.new()
	body.name = code
	body.model_name = code
	return body


func _resize() -> void:
	end_wheel_focus()
	wheel.fingers.clear()
	_clear_touch()
	var window: Window = get_window()
	var base: Vector2i = Vector2i(450, 760) if window.size.x < window.size.y else Vector2i(1200, 750)
	if window.content_scale_size != base:
		window.content_scale_size = base


func _campaign_changed() -> void:
	if _launching:
		return
	if not (terminal.visible and FieldOperations.kharos()):
		_reset()
		return
	_launching = true
	parser.reset_session()
	await _land()
	terminal._focus_command()


func _land() -> void:
	var progress: MatchSetup.Landing
	var previous: ProcessMode = process_mode
	var paced: bool = OS.has_feature("web") and get_tree().current_scene == self
	var prepare: bool = paced and FieldOperations.kharos() and not ops.renderer.kharos_primed
	if paced:
		process_mode = Node.PROCESS_MODE_DISABLED
		if not terrain._mesh_current() or prepare:
			progress = MatchSetup.Landing.new()
			$Interface.add_child(progress)
			progress.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			hud.hide()
			hide()
			await RenderingServer.frame_post_draw
			await progress.checkpoint(0.0)
	await _reset(progress)
	if prepare and rover.rig.hull:
		show()
		get_viewport().disable_3d = false
		_camera(0.0)
		ops.renderer.sync(ops.units, camera, hud.size, 0.0)
		await ops.renderer.prime(ops, true)
		_field_visibility()
	if paced:
		# Let the final mesh upload finish before drawing the command deck.
		await get_tree().process_frame
		process_mode = previous
	if progress:
		progress.free()
		show()
		hud.visible = not terminal.visible
	_launching = false


func _reset(progress: MatchSetup.Landing = null) -> void:
	end_wheel_focus()
	wheel.target = {}
	simulation_delta = 0.0
	_clear_touch()
	stop()
	_cancel_drag()
	edge_pan = Vector2.ZERO
	course = -1
	course_name = ""
	transfer_left = 25.0
	sun.light_color = PlanetRun.LIGHT[GameState.planets.biome]
	if FieldOperations.kharos():
		BuildingBase.Foundry.prepare()
		if progress:
			await progress.checkpoint(0.01)
	await terrain.rebuild(progress)
	if progress:
		await progress.checkpoint(0.67, true)
	var reach: int = int(KharosTerrain.LIMIT)
	navigation.region = Rect2i(-reach, -reach, reach * 2 + 1, reach * 2 + 1)
	navigation.update()
	for site: Node3D in sites.values():
		site.queue_free()
	sites.clear()
	tape = ""
	decoded = ""
	notice_seconds = 0.0
	ops.rebuilding = true
	if ips.is_empty() or (_launching and terminal.visible):
		_sync()
	else:
		parser.reset_session()
	await ops.reset(GameState.field_data, progress)
	lesson.reset(ops)
	_warning_delay = 0.0
	await hud.reset_map(progress)
	dispatch.refresh()
	focus = CombatUnitAI.HOME + Vector2(5.8, -2.0) if GameState.rover == GameState.START else GameState.rover
	yaw = 0.37
	zoom = 34.0


func _sync() -> void:
	if _launching and terminal.visible and not ops.rebuilding:
		return
	var archive: String = NetworkSim.nodes[NetworkSim.SUNDIAL].next
	ips = [NetworkSim.home_ip, NetworkSim.SUNDIAL, NetworkSim.MESA, archive, NetworkSim.nodes[archive].next]
	goal = [1, 3, 4, 0][terminal.stage]
	if NetworkSim.current_ip != ips[goal] or goal not in [1, 3]:
		tape = ""
	var changed: bool = false
	for i: int in range(1, ips.size()):
		var visible_site: bool = i < 3 or ips[i] in NetworkSim.known
		if visible_site and not sites.has(i):
			var site: Node3D = _model(MODELS[i])
			site.position = ground(LOCATIONS[i])
			sites[i] = site
			$Sites.add_child(site)
			changed = true
		elif not visible_site and sites.has(i):
			sites[i].queue_free()
			sites.erase(i)
			changed = true
	if changed and not ops.rebuilding:
		_rebuild_grid()


func _rebuild_grid(progress: MatchSetup.Landing = null) -> void:
	navigation.fill_solid_region(navigation.region, false)
	# Only permanent obstacles belong to the coarse mesh. Every leg still checks the live grid.
	if _navigation_epoch != KharosTerrain.epoch:
		_navigation_epoch = KharosTerrain.epoch
		_terrain_rows.clear()
		for rock: Vector3 in terrain.obstacles():
			_block(Vector2(rock.x, rock.z), rock.y + 1.8, true)
		for point: Vector2 in CombatUnitAI.BASES.values():
			_block(point, 6.5, true)
		await _rebuild_mesh(progress)
	else:
		for strip: Rect2i in _terrain_rows:
			navigation.fill_solid_region(strip, true)
	for i: int in sites:
		_block(LOCATIONS[i], RADII[i] + 1.6)
	for b: BuildingBase in ops.grid.buildings:
		# The core has a 10 × 8 m foundation. Keep the same clearance on both axes.
		var half_size: Vector2i = Vector2i(6, 5) if b.code == "CommandCore" else Vector2i(4, 4)
		navigation.fill_solid_region(Rect2i(Vector2i(b.world_pos) - half_size, half_size * 2 + Vector2i.ONE), true)
	for site: Dictionary in ops.industry.sites:
		_block(site.pos, 4.7)
	for bot: UnitBase in ops.units:
		if bot.air or bot.carrier or not bot.visible:
			continue
		if navigation.is_point_solid(Vector2i(bot.pos.round())):
			bot.pos = _nearest(bot.pos)
			bot.align()
			if bot == rover:
				GameState.rover = bot.pos
		if bot.state == "ATTACK" and bot.hostile() and bot.faction in CombatUnitAI.BASES:
			continue
		if not path_open(bot.pos, bot.path):
			bot.path = find_route(bot.pos, bot.path[-1], false)
	ops.battle._replan(false)
	if ops.convoys:
		ops.convoys.reroute()


func _rebuild_mesh(progress: MatchSetup.Landing = null) -> void:
	var mesh: NavigationMesh = NavigationMesh.new()
	var verts: PackedVector3Array = []
	# Coarse navigation polygons guide long hauls. _clear checks the one-meter grid before accepting each leg.
	var count: int = int(KharosTerrain.EXTENT / 2.0)
	var stride: int = count + 1
	for row: int in stride:
		for col: int in stride:
			verts.append(Vector3(col * 4 - KharosTerrain.EXTENT, 0, row * 4 - KharosTerrain.EXTENT))
	mesh.vertices = verts
	# Fuse open cells into strips. Split shared edges at both rows' corners so the
	# navigation server can weld them without changing any walkable cell.
	var rows: Array[PackedInt32Array] = [PackedInt32Array()]
	for row: int in count:
		if progress and row % 12 == 0:
			await progress.checkpoint(0.85 + 0.02 * row / count)
		var ends: PackedInt32Array = []
		var inside: bool = false
		for col: int in count:
			var cell: Vector2i = Vector2i(col * 4 - KharosTerrain.LIMIT, row * 4 - KharosTerrain.LIMIT)
			if navigation.is_point_solid(cell) == inside:
				inside = not inside
				ends.append(col)
		if inside:
			ends.append(count)
		rows.append(ends)
	rows.append(PackedInt32Array())
	for row: int in count:
		if progress and row % 12 == 0:
			await progress.checkpoint(0.87 + 0.01 * row / count)
		var spans: PackedInt32Array = rows[row + 1]
		for i: int in range(0, spans.size(), 2):
			var first: int = spans[i]
			var last: int = spans[i + 1]
			var top: int = row * stride
			var edge: PackedInt32Array = [top + first]
			for corner: int in rows[row]:
				if corner > first and corner < last:
					edge.append(top + corner)
			edge.append(top + last)
			edge.append(top + stride + last)
			var below: PackedInt32Array = rows[row + 2]
			for j: int in range(below.size() - 1, -1, -1):
				if below[j] > first and below[j] < last:
					edge.append(top + stride + below[j])
			edge.append(top + stride + first)
			mesh.add_polygon(edge)
	if progress:
		await progress.checkpoint(0.88, true)
	$Navigation.navigation_mesh = mesh
	nav_frame = Engine.get_physics_frames()


func _block(center: Vector2, radius: float, permanent: bool = false) -> void:
	for x: int in range(floori(center.x - radius) + 1, ceili(center.x + radius)):
		var dx: float = x - center.x
		var reach: float = sqrt(maxf(0.0, radius * radius - dx * dx))
		var first: int = floori(center.y - reach) + 1
		var stop: int = ceili(center.y + reach)
		if stop <= first:
			continue
		var strip: Rect2i = Rect2i(x, first, 1, stop - first)
		navigation.fill_solid_region(strip, true)
		if permanent:
			_terrain_rows.append(strip)


func path_open(start: Vector2, path: PackedVector2Array) -> bool:
	for point: Vector2 in path:
		if navigation.is_point_solid(Vector2i(point.round())) or not _clear(start, point):
			return false
		start = point
	return true


func _nearest(target: Vector2) -> Vector2:
	var cell: Vector2 = target.round().clamp(-Vector2.ONE * KharosTerrain.LIMIT, Vector2.ONE * KharosTerrain.LIMIT)
	if not navigation.is_point_solid(Vector2i(cell)):
		return cell
	var best: Vector2 = GameState.rover
	var distance: float = INF
	for x: int in range(maxi(-int(KharosTerrain.LIMIT), roundi(target.x) - 13), mini(int(KharosTerrain.LIMIT), roundi(target.x) + 13) + 1):
		for z: int in range(maxi(-int(KharosTerrain.LIMIT), roundi(target.y) - 13), mini(int(KharosTerrain.LIMIT), roundi(target.y) + 13) + 1):
			var point: Vector2 = Vector2(x, z)
			var score: float = point.distance_squared_to(target)
			if score < distance and not navigation.is_point_solid(Vector2i(point)):
				best = point
				distance = score
	return best


func ground(point: Vector2) -> Vector3:
	return Vector3(point.x, terrain.height_at(point.x, point.y), point.y)


func ground_normal(point: Vector2) -> Vector3:
	var right: Vector3 = ground(point + Vector2.RIGHT) - ground(point - Vector2.RIGHT)
	var back: Vector3 = ground(point + Vector2.DOWN) - ground(point - Vector2.DOWN)
	return back.cross(right).normalized()


func screen(point: Vector2, lift: float = 0.0) -> Vector2:
	return camera.unproject_position(ground(point) + Vector3.UP * lift)


func project(pixel: Vector2) -> Vector2:
	var origin: Vector3 = camera.project_ray_origin(pixel)
	var ray: Vector3 = camera.project_ray_normal(pixel)
	var hit: Vector3 = origin - ray * (origin.y / ray.y)
	# Flat ground converges in two samples. Terraces cut by a crater can take several more.
	for step: int in 10:
		var next: Vector3 = origin + ray * ((terrain.height_at(hit.x, hit.z) - origin.y) / ray.y)
		if hit.distance_squared_to(next) < 0.000001:
			return Vector2(next.x, next.z)
		hit = next
	return Vector2(hit.x, hit.z)


func _drive(point: Vector2, site: int = -1) -> void:
	ops.opening.link_delay = 0.0
	var target: Vector2 = point.clamp(-Vector2.ONE * KharosTerrain.LIMIT, Vector2.ONE * KharosTerrain.LIMIT)
	if site >= 0:
		target += target.direction_to(GameState.rover) * (RADII[site] + 2.4)
	if not rover.visible or rover.carrier != null or rover.hostile():
		_message("Vanguard unavailable.")
		return
	rover.target = ""
	rover.holding = false
	if not rover.travel(target, "MOVE"):
		_message("Route blocked. Choose open ground.")
		return
	ops.select_unit(rover)
	destination = site
	if route.is_empty():
		_arrive()


func _sealed_goal(start: Vector2i, goal: Vector2i) -> bool:
	# Diagonals require both cardinal neighbors. Only reject a pocket we exhaust.
	var cells: Array[Vector2i] = [goal]
	var index: int = 0
	while index < cells.size():
		var cell: Vector2i = cells[index]
		if cell == start or cells.size() > 16:
			return false
		index += 1
		for offset: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var next: Vector2i = cell + offset
			if next == start:
				return false
			if next not in cells and navigation.region.has_point(next) and not navigation.is_point_solid(next):
				cells.append(next)
	return true


func find_route(start: Vector2, target: Vector2, server: bool) -> PackedVector2Array:
	var endpoint: Vector2 = _nearest(target)
	if start.distance_to(endpoint) > 0.15 and _clear(start, endpoint):
		return PackedVector2Array([endpoint])
	var points: PackedVector2Array = []
	if server and Engine.get_physics_frames() > nav_frame + 2:
		var rid: RID = get_world_3d().navigation_map
		var via: PackedVector3Array = NavigationServer3D.map_get_path(rid, Vector3(start.x, 0, start.y), Vector3(endpoint.x, 0, endpoint.y), true)
		var prev: Vector2 = start
		for xyz: Vector3 in via:
			var p: Vector2 = Vector2(xyz.x, xyz.z)
			var cell: Vector2i = Vector2i(p.round())
			if not navigation.region.has_point(cell) or navigation.is_point_solid(cell) or not _clear(prev, p):
				points.clear()
				break
			if p.distance_to(prev) > 0.15:
				points.append(p)
			prev = p
		if not points.is_empty() and points[-1].distance_to(endpoint) < 1.0:
			return points
		points.clear()
	var origin: Vector2i = Vector2i(start.round())
	var goal: Vector2i = Vector2i(endpoint)
	if _sealed_goal(origin, goal):
		return points
	var path: PackedVector2Array = navigation.get_point_path(origin, goal)
	var i: int = 0
	while i < path.size() - 1:
		var j: int = path.size() - 1
		while j > i + 1 and not _clear(path[i], path[j]):
			j -= 1
		points.append(path[j])
		i = j
	return points


func _clear(a: Vector2, b: Vector2) -> bool:
	var steps: int = ceili(a.distance_to(b) * 3.0)
	# Nearby candidate legs often cross the same wall. Recheck that sample on the live grid first.
	if _blocked_sample > 0 and _blocked_sample < steps and navigation.is_point_solid(Vector2i(a.lerp(b, float(_blocked_sample) / steps).round())):
		return false
	for i: int in range(1, steps):
		var cell: Vector2i = Vector2i(a.lerp(b, float(i) / steps).round())
		if navigation.is_point_solid(cell):
			_blocked_sample = i
			return false
	return true


func stop() -> void:
	rover.stop()
	rover.target = ""
	destination = -1
	follow = false


func _arrive() -> void:
	var site: int = destination
	stop()
	if site < 0:
		return
	if site == 0:
		_message("Command Core reached. Use the terminal to save.")
		return
	if NetworkSim.current_ip != NetworkSim.home_ip:
		_message("Remote link open. Scrub and disconnect before switching.")
		return
	if site == 1 or site == 2:
		parser.submit("scan")
	if ips[site] not in NetworkSim.known:
		_message("Unknown carrier. Scan from Sundial first.")
		return
	if not parser.target.is_empty() and parser.target != ips[site]:
		_message("Different route armed. Disconnect to clear.")
		return
	parser.submit("crack " + ips[site])


func _edge_direction(pixel: Vector2) -> Vector2:
	var margin: float = 26.0
	var inset: Vector2 = Vector2.ONE * margin
	var inner: Vector2 = pixel.clamp(inset, hud.size - inset)
	return ((pixel - inner) / margin).limit_length()


func _zoom(outward: bool, pixel: Vector2 = Vector2.INF) -> void:
	if wheel.visible:
		return
	var next: float = clampf(zoom * (1.125 if outward else 1.0 / 1.125), 16.0, 144.0)
	if next == zoom:
		return
	if pixel.is_finite() and FieldOperations.kharos() and _world_touch(pixel):
		var anchor: Vector3 = ground(project(pixel))
		follow = false
		zoom = next
		_frame_anchor(anchor, pixel)
	else:
		zoom = next


func _frame_anchor(anchor: Vector3, pixel: Vector2) -> void:
	_camera(0.0)
	var origin: Vector3 = camera.project_ray_origin(pixel)
	var ray: Vector3 = camera.project_ray_normal(pixel)
	var offset: Vector3 = anchor - (origin + ray * ((anchor.y - origin.y) / ray.y))
	focus += Vector2(offset.x, offset.z)
	_camera(0.0)


func _camera(delta: float) -> void:
	var portrait: bool = hud.size.x < 900.0
	if not wheel.visible and not terminal.visible and not setup.visible and not hud.world.visible and not hud.presets.editor.has_focus():
		var pan: Vector2 = Vector2(
			float(Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT)) - float(Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT)),
			float(Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN)) - float(Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP)))
		yaw += (float(Input.is_key_pressed(KEY_Q)) - float(Input.is_key_pressed(KEY_E))) * delta * 1.3
		if edge_exit > 0.0:
			edge_exit = maxf(0.0, edge_exit - delta)
			if edge_exit == 0.0:
				edge_pan = Vector2.ZERO
		if not pan.is_zero_approx():
			pan = pan.normalized()
		elif drag_button == MOUSE_BUTTON_NONE and not hud.expanded and get_viewport().gui_get_hovered_control() == null:
			pan = edge_pan
		if not pan.is_zero_approx():
			follow = false
			focus += pan.rotated(-yaw) * minf(delta, 0.1) * zoom * 0.95
	if follow and selected:
		focus = focus.lerp(ops.squad.center(), 1.0 - exp(-4.0 * delta))
	focus = focus.clamp(-Vector2.ONE * (KharosTerrain.EXTENT - 9), Vector2.ONE * (KharosTerrain.EXTENT - 9))
	camera.size = zoom * (maxf(1.7, 1.22 * hud.size.y / hud.size.x) if portrait else 1.0)
	var pitch: float = deg_to_rad(42)
	var distance: float = maxf(68.0, camera.size * 0.5 / tan(pitch) + 18.0)
	camera.rotation = Vector3(-pitch, yaw, 0.0)
	camera.position = Vector3(focus.x, 0, focus.y) + camera.basis.z * distance
	if ops.events._front.visible:
		ops.events._front.queue_redraw()
	var far_limit: float = distance * 2.0 + 10.0
	if not is_equal_approx(camera.far, far_limit):
		camera.far = far_limit
		sun.directional_shadow_max_distance = camera.far - 1.0


func _wheel_allowed() -> bool:
	return FieldOperations.kharos() and not _launching and not ops.rebuilding and GameState.planets.result.is_empty() \
		and not ops.battle.relay.active() \
		and not (setup.visible or galaxy.visible or terminal.visible or hud.world.visible or hud.expanded) \
		and ops.menu.is_empty() and tape.is_empty() and not hud.presets.editor.has_focus()


func begin_wheel_focus() -> bool:
	if wheel_focused or not _wheel_allowed():
		return false
	_opened_paused = ops.paused
	wheel_focused = true
	edge_pan = Vector2.ZERO
	return true


func end_wheel_focus() -> void:
	if wheel_focused or wheel.confirming:
		wheel_focused = false
		wheel_focus_ended.emit()


func _process(delta: float) -> void:
	simulation_delta = 0.0
	if wheel_focused and (ops.paused != _opened_paused or not _wheel_allowed()):
		end_wheel_focus()
	if setup.visible or galaxy.visible:
		return
	if GameState.planets.result != "":
		_departure(delta)
		if _launching:
			return
		if hud.world.visible and GameState.planets.frontier:
			hud.world.queue_redraw()
			return
	if hud.world.visible and hud.world.research:
		hud.world.queue_redraw()
		return
	if not ops.paused:
		hud.age_reports(delta)
		var left: float = minf(delta, 0.25) * (WHEEL_RATE if wheel_focused else ops.speed)
		var run: PlanetRun = GameState.planets
		var scoring: bool = run.frontier and run.result.is_empty()
		var closing: bool = FieldOperations.kharos() and run.result.is_empty()
		while left > 0.0:
			var dt: float = minf(left, 0.05)
			if scoring:
				if run.effective_left <= 0.0:
					run.tick(ops, 0.0)
					break
				dt = minf(dt, run.effective_left)
				if ops.expedition.stars:
					dt = ops.diplomacy.intel_limit(dt)
			elif closing and run.remaining <= 0.0:
				if run.grace <= 0.0:
					run.tick(ops, 0.0)
					break
				dt = minf(dt, run.grace)
			if rover.visible and not (rover.state == "LINK" and ops.advisor.paused) and (not route.is_empty() or not rover.face_on_arrival.is_zero_approx()):
				rover.advance(dt)
				if route.is_empty() and destination >= 0:
					_arrive()
			ops.tick(dt)
			if GameState.practice:
				lesson.tick(ops, dt)
			simulation_delta += dt
			dispatch.advance(dt)
			if rover.visible:
				GameState.rover = rover.pos
			if (scoring or closing) and run.result:
				break
			left -= dt
		ops.battle.play_contact()
	if wheel_focused and not _wheel_allowed():
		end_wheel_focus()
	_warning_delay -= delta
	if _warning_delay <= 0.0:
		_warning_delay = 0.6
		ops.advisor.warnings.refresh()
	if not terminal.visible:
		ops.squad.flash = maxf(0, ops.squad.flash - delta)
		notice_seconds = maxf(0.0, notice_seconds - delta)
		_camera(delta)
		if not get_viewport().disable_3d:
			ops.renderer.sync(ops.units, camera, hud.size, simulation_delta)
		wheel.refresh()
		if not wheel.visible and (not hud.touch or _touch_drag):
			ops.update_preview(get_viewport().get_mouse_position())
		hud.queue_redraw()


func _report(line: String, tone: String) -> void:
	if terminal.visible:
		return
	if tone == "ok" and line.is_valid_ip_address():
		decoded = line
	if tone == "warn" or line.begins_with("Ghost Trail complete"):
		_message(line.get_slice("\n", 0))
	elif line.begins_with("Root granted"):
		_message("Link established  /  " + NetworkSim.nodes[NetworkSim.current_ip].name)


func _message(line: String) -> void:
	notice = line
	notice_seconds = 3.5


func terminal_view() -> void:
	end_wheel_focus()
	_clear_touch()
	edge_pan = Vector2.ZERO
	ops.advisor.pilot.release_terminal()
	ops.cancel()
	hud.hide()
	terminal.show()
	_cancel_drag()


func signals_view() -> void:
	terminal_view()
	terminal._submit("ops")


func field_view() -> void:
	if terminal.desk.visible:
		terminal._desk_reply("shell", "")
	terminal.hide()
	hud.show()
	notice_seconds = 0.0
	_sync()


func action() -> void:
	ops.cancel()
	if not parser.job.is_empty():
		return
	var current: String = NetworkSim.current_ip
	if current != NetworkSim.home_ip:
		if current == ips[goal]:
			if goal == 4:
				parser.submit("download skycrane_t3.bp")
			elif not tape.is_empty():
				_lock_signal()
			else:
				parser.submit("cat ghost.log")
				tape = NetworkSim.nodes[current].files["ghost.log"]
				mismatch = false
				var address: String = NetworkSim.nodes[current].next
				var answer: int = address.get_slice(".", 3).to_int()
				channel = answer + (3 if answer % 2 == 0 else -4)
				if goal == 1:
					parser.submit("base64 " + tape.get_slice("base64 ", 1).get_slice("\n", 0))
		else:
			parser.submit("scrub_log")
			parser.submit("disconnect")
			_message("Log scrubbed. Local shell restored.")
	elif goal == 0:
		terminal_view()
		parser.submit("status")
	else:
		_drive(LOCATIONS[goal], goal)
		follow = true


func tune(amount: int) -> void:
	channel = clampi(channel + amount, 1, 254)
	mismatch = false


func _lock_signal() -> void:
	var prefix: String = "198.51.100." if goal == 1 else "203.0.113."
	var address: String = prefix + str(channel)
	var expected: String = NetworkSim.nodes[NetworkSim.current_ip].next
	parser.submit("decode " + address)
	mismatch = address != expected or address not in NetworkSim.known
	if mismatch:
		return
	tape = ""
	if parser.tier() < NetworkSim.nodes[address].required_tier:
		parser.submit("download cracker_v%d.bin" % NetworkSim.nodes[address].required_tier)


func _click(pixel: Vector2, order: bool, additive: bool = false) -> void:
	if hud.covers(pixel):
		return
	if not order and ops.menu == "standing" and not minimap.has_point(pixel) and hud.standing.pick(pixel):
		return
	if not additive and hud.plans.click(pixel, order):
		return
	if order and ops.build != "":
		ops.cancel()
		return
	if minimap.has_point(pixel):
		var point: Vector2 = ((pixel - minimap.position) / minimap.size - Vector2(0.5, 0.5)) * KharosTerrain.EXTENT * 2.0
		if not additive and ops.freight_click(pixel, order):
			return
		if ops.squad.armed.is_empty() and (hud.expanded or order):
			for i: int in ops.expedition.known:
				var cache: Vector2 = ops.expedition.points[i]
				if hud._map(cache).distance_to(pixel) <= (11.0 if hud.expanded else 5.5):
					if ops.expedition.recover(cache):
						if hud.expanded:
							hud.toggle_chart()
						follow = true
					return
		if ops.map_order(point, Vector2.INF, order):
			return
		if order or ops.squad.armed != "":
			if ops.squad.armed == "SCOUT":
				ops.squad.move(self, point)
				return
			if ops.squad.armed != "MOVE":
				for bot: UnitBase in ops.units:
					if bot.enemy() and ops.spotted(bot) and bot.pos.distance_to(point) < 3.0:
						ops.squad.focus_fire(self, bot)
						return
				var site: Dictionary = ops.site_at(point, Vector2.INF)
				if not site.is_empty():
					ops.attack_site(site)
					return
				for ip: String in ops.battle.revealed:
					if point.distance_to(CombatUnitAI.BASES[ip]) < 6.5:
						ops.attack_core(ip)
						return
			ops.move_selected(point, Vector2.ZERO, ops.squad.armed == "ATTACK")
		else:
			focus = point
			follow = false
			if hud.expanded:
				hud.toggle_chart()
		return
	var hit: Vector2 = project(pixel)
	if ops.build != "":
		ops.place(ops.grid.cell_at(hit), hud.touch)
		return
	if ops.map_order(hit, pixel, order):
		return
	if not order and not additive and ops.squad.armed == "" and marker.has_point(pixel) and NetworkSim.current_ip == NetworkSim.home_ip:
		action()
		return
	if ops.handle(hit, pixel, order, additive, double_pick):
		return
	for i: int in sites:
		if hit.distance_to(LOCATIONS[i]) < RADII[i] or screen(LOCATIONS[i], 3.5).distance_to(pixel) < 38:
			_drive(LOCATIONS[i], i)
			return
	if selected:
		ops.move_selected(hit)


func _cancel_drag() -> void:
	_order_finger = -1
	_touch_drag = false
	drag_button = MOUSE_BUTTON_NONE
	moved = false
	double_pick = false


func box() -> Rect2:
	return Rect2(drag_start, drag_end - drag_start).abs()


func orienting() -> bool:
	return moved and selected and (drag_button == MOUSE_BUTTON_RIGHT or _order_finger >= 0) \
		and ops.squad.armed not in ["CAPTURE", "PATROL", "RALLY"] and not minimap.has_point(drag_start)


func _face_order() -> void:
	var point: Vector2 = project(drag_start)
	ops.move_selected(point, project(drag_end) - point, ops.squad.armed == "ATTACK")


func _aim_touch(pixel: Vector2) -> void:
	drag_end = pixel
	moved = drag_start.distance_to(drag_end) > _order_slop
	if moved:
		follow = false


func _clear_touch() -> void:
	_fingers.clear()
	_pinching = false
	if _touch_drag:
		_cancel_drag()


func _world_touch(pixel: Vector2) -> bool:
	return not hud.world.visible and not hud.expanded and not hud.covers(pixel) and not minimap.has_point(pixel) \
		and ops.menu.is_empty() and not (dispatch.visible and dispatch.get_rect().has_point(pixel))


func _touch(event: InputEventScreenTouch) -> bool:
	if not event.pressed or event.canceled:
		var consumed: bool = _pinching or event.index == _order_finger
		if event.index == _order_finger:
			var canceled: bool = event.canceled or (_canvas != null and _cancel_count != _canvas.touchCancels)
			if not canceled and selected and ops.squad.armed in ["MOVE", "ATTACK"]:
				_aim_touch(event.position)
				if orienting():
					_face_order()
				else:
					_click(drag_start, false)
			_cancel_drag()
		_fingers.erase(event.index)
		if _fingers.is_empty() or event.canceled:
			_clear_touch()
		return consumed
	if _fingers.is_empty() and not ops.build.is_empty():
		_preview_cell = ops.cursor
		_preview_visible = ops.ghost.visible
	if _pinching:
		_fingers[event.index] = Vector2.INF
		return true
	_fingers[event.index] = event.position if _world_touch(event.position) else Vector2.INF
	if _fingers.size() == 1 and _fingers[event.index] != Vector2.INF and ops.build.is_empty() \
			and selected and ops.squad.armed in ["MOVE", "ATTACK"] and (drag_button == MOUSE_BUTTON_NONE or _touch_drag):
		_order_finger = event.index
		_touch_drag = true
		drag_button = MOUSE_BUTTON_LEFT
		drag_start = event.position
		drag_end = drag_start
		panning = false
		moved = false
		if _canvas:
			_cancel_count = _canvas.touchCancels
			_order_slop = 12.0 * hud.size.x / maxf(1, _canvas.clientWidth)
		return true
	if _fingers.size() != 2 or Vector2.INF in _fingers.values() or (drag_button != MOUSE_BUTTON_NONE and not _touch_drag):
		return false
	var points: Array = _fingers.values()
	_span = points[1] - points[0]
	_anchor = ground(project((points[0] + points[1]) * 0.5))
	_initial_zoom = zoom
	_initial_yaw = yaw
	_pinching = true
	if not ops.build.is_empty():
		ops.cursor = _preview_cell
		ops.ghost.visible = _preview_visible
		ops.ghost.position = ground(ops.grid.center(_preview_cell)) + Vector3.UP * 0.18
	_cancel_drag()
	edge_pan = Vector2.ZERO
	follow = false
	return true


func _move_finger(event: InputEventScreenDrag) -> void:
	if not _fingers.has(event.index) or _fingers[event.index] == Vector2.INF:
		return
	_fingers[event.index] = event.position
	if not _pinching or _fingers.size() != 2 or Vector2.INF in _fingers.values():
		return
	var points: Array = _fingers.values()
	var span: Vector2 = points[1] - points[0]
	var turn: float = _span.angle_to(span)
	zoom = clampf(_initial_zoom * maxf(12, _span.length()) / maxf(12, span.length()), 16, 144)
	yaw = _initial_yaw + signf(turn) * maxf(0.0, absf(turn) - 0.14)
	_frame_anchor(_anchor, (points[0] + points[1]) * 0.5)


func _input(event: InputEvent) -> void:
	if terminal.visible or not is_instance_valid(galaxy) or galaxy.visible:
		return
	if not setup.visible and wheel.capture(event):
		get_viewport().set_input_as_handled()
		return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_8 and not hud.presets.editor.has_focus():
		if (setup.visible and setup.campaign) or (not setup.visible and GameState.campaign):
			open_galaxy()
			get_viewport().set_input_as_handled()
			return
	if setup.visible:
		return
	if event is InputEventScreenTouch:
		edge_pan = Vector2.ZERO
		if _touch(event):
			get_viewport().set_input_as_handled()
		return
	if event is InputEventScreenDrag:
		_move_finger(event)
		if event.index == _order_finger:
			_aim_touch(event.position)
		if _pinching or event.index == _order_finger:
			get_viewport().set_input_as_handled()
		return
	if event is InputEventMouse and (_pinching or _order_finger >= 0) and event.device < 0:
		get_viewport().set_input_as_handled()
		return
	if event is InputEventMouseMotion:
		edge_exit = 0.0 if Rect2(Vector2.ZERO, hud.size).has_point(event.position) else 0.45
		edge_pan = _edge_direction(event.position) if event.device >= 0 and event.button_mask == 0 else Vector2.ZERO
	elif event is InputEventMouseButton:
		edge_pan = Vector2.ZERO
		if event.canceled:
			_cancel_drag()
			return
	if drag_button == MOUSE_BUTTON_NONE:
		return
	if event is InputEventMouseMotion:
		drag_end = event.position
		if moved or drag_start.distance_to(drag_end) > 5.0:
			moved = true
			follow = false
			if drag_button == MOUSE_BUTTON_LEFT and minimap.has_point(drag_start):
				var point: Vector2 = drag_end.clamp(minimap.position, minimap.end)
				focus = ((point - minimap.position) / minimap.size - Vector2(0.5, 0.5)) * KharosTerrain.EXTENT * 2.0
			elif panning:
				focus += project(drag_end - event.relative) - project(drag_end)
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton and event.button_index == drag_button and not event.pressed:
		drag_end = event.position
		if not panning:
			if not moved and drag_start.distance_to(drag_end) > 5.0:
				moved = true
			if not moved:
				_click(drag_end, drag_button == MOUSE_BUTTON_RIGHT, additive)
			elif orienting():
				_face_order()
			elif drag_button == MOUSE_BUTTON_LEFT and not minimap.has_point(drag_start):
				ops.select_group(ops.in_box(box()), additive)
		_cancel_drag()
		get_viewport().set_input_as_handled()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_WINDOW_FOCUS_OUT or what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		end_wheel_focus()
		if wheel:
			wheel.fingers.clear()
		_clear_touch()
		_cancel_drag()
		edge_pan = Vector2.ZERO
	elif what == NOTIFICATION_WM_MOUSE_EXIT:
		# Carry the pan across a window edge briefly, then stop if the mouse stays outside.
		edge_exit = 0.45


func _unhandled_input(event: InputEvent) -> void:
	if terminal.visible or setup.visible or galaxy.visible:
		return
	if hud.world.visible:
		if event is InputEventKey and event.pressed and not event.echo:
			if event.keycode in [KEY_ESCAPE, KEY_7]:
				hud.world.hide()
			elif hud.world.radio and event.keycode in [KEY_LEFT, KEY_RIGHT]:
				hud.world._press("older" if event.keycode == KEY_LEFT else "newer")
			elif event.keycode == KEY_P and not hud.world.research:
				ops.paused = not ops.paused
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if hud.presets.editor.has_focus():
			if event.keycode == KEY_ESCAPE:
				hud.presets.editor.release_focus()
			return
		if event.ctrl_pressed or event.meta_pressed:
			return
		match event.keycode:
			KEY_T: terminal_view()
			KEY_Y: ops.vision.toggle_borders()
			KEY_TAB: hud.toggle_chart()
			KEY_0: ops.pause_assistance()
			KEY_N: ops.redeploy()
			KEY_I: hud.toggle("advisor")
			KEY_1: hud.toggle("diplomacy")
			KEY_2: hud.plans.toggle()
			KEY_3: hud.standing.toggle()
			KEY_4: hud.presets.toggle()
			KEY_5: hud.presets.switches()
			KEY_6: signals_view()
			KEY_7: hud.world.open()
			KEY_J: hud.arm("PATROL")
			KEY_ENTER, KEY_KP_ENTER:
				if ops.squad.armed == "PATROL":
					ops.squad.start_patrol(self)
			KEY_K: hud.arm("CAPTURE")
			KEY_L: hud.arm("RALLY")
			KEY_O: ops.blueprint("Outpost")
			KEY_F: action()
			KEY_X: ops.hold()
			KEY_V: hud.arm("MOVE")
			KEY_G: hud.arm("SCOUT")
			KEY_C: hud.arm("ATTACK")
			KEY_Z: hud.cycle_formation()
			KEY_B: hud.toggle("build")
			KEY_R: hud.toggle("raid")
			KEY_P: ops.paused = not ops.paused
			KEY_H: hud.home()
			KEY_PERIOD: hud.locate_breach()
			KEY_COMMA: hud.locate_damage()
			KEY_U: hud.toggle("units")
			KEY_M: AudioSynth.adjust("master")
			KEY_ESCAPE:
				if ops.advisor.plans.editing:
					hud.plans._edit()
				elif hud.expanded:
					hud.toggle_chart()
				elif drag_button != MOUSE_BUTTON_NONE:
					_cancel_drag()
				elif ops.menu != "" or ops.build != "" or ops.squad.armed != "":
					ops.cancel()
				elif tape.is_empty():
					ops.select_group([])
				else:
					tape = ""
			KEY_BRACKETLEFT: tune(-1)
			KEY_BRACKETRIGHT: tune(1)
			KEY_SPACE: hud._focus_selection()
			KEY_EQUAL, KEY_PLUS, KEY_KP_ADD: _zoom(false)
			KEY_MINUS, KEY_KP_SUBTRACT: _zoom(true)
	elif event is InputEventMouseButton and event.pressed:
		if event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			_zoom(event.button_index == MOUSE_BUTTON_WHEEL_DOWN, event.position)
		elif event.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_MIDDLE, MOUSE_BUTTON_RIGHT]:
			if event.button_index == MOUSE_BUTTON_LEFT and hud.chart_key.has_point(event.position) and drag_button == MOUSE_BUTTON_NONE:
				hud.toggle_chart()
				return
			if event.button_index == MOUSE_BUTTON_LEFT and hud.legend.has_point(event.position) and drag_button == MOUSE_BUTTON_NONE:
				ops.vision.toggle_borders()
				return
			if hud.covers(event.position) or drag_button != MOUSE_BUTTON_NONE:
				return
			if event.button_index == MOUSE_BUTTON_RIGHT and ops.build != "":
				ops.cancel()
				return
			_touch_drag = event.device < 0 and event.button_index == MOUSE_BUTTON_LEFT
			drag_button = event.button_index
			drag_start = event.position
			drag_end = drag_start
			moved = false
			additive = event.shift_pressed
			double_pick = event.double_click and drag_button == MOUSE_BUTTON_LEFT
			panning = drag_button == MOUSE_BUTTON_MIDDLE or (event.alt_pressed and drag_button == MOUSE_BUTTON_LEFT)
