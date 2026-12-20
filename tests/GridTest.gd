class_name GridTest
extends Node

const REFINERY: Vector2i = Vector2i(22, 32)
const TAP: Vector2i = Vector2i(27, 37)
const FOUNDRY: Vector2i = Vector2i(18, 32)
const RADAR: Vector2i = Vector2i(22, 37)

var failed: bool = false
var refineries: int = 0


func _check(condition: bool, label: String) -> void:
	if not condition:
		push_error(label)
		failed = true


func _completed(building: BuildingBase) -> void:
	if building.code == "SilicaRefinery":
		refineries += 1


func _ready() -> void:
	get_tree().quit(1)
	var terrain: KharosTerrain = KharosTerrain.new()
	add_child(terrain)
	var grid: GridBuilder = GridBuilder.new()
	add_child(grid)
	grid.configure(terrain)
	grid.completed.connect(_completed)
	var core: BuildingBase = grid.at(GridBuilder.HQ)
	_check(core.powered and core.world_pos == Vector2(-10, 0), "Starting core")
	_check(grid.at(Vector2i(25, 30)) == core and grid.slabs.size() == 25, "5 by 5 footprint")
	_check(GridBuilder.BOUNDS == Rect2i(-64, -64, 192, 192), "Expanded sector")
	_check(grid.cell_at(grid.center(TAP)) == TAP and grid.center(Vector2i.ZERO) == Vector2(-64, -64), "Original cell mapping")
	for point: Vector2 in [Vector2(-190, -190), Vector2(190, 190), Vector2(-150, -136), Vector2(148, 138)]:
		var cell: Vector2i = grid.cell_at(point)
		_check(GridBuilder.BOUNDS.has_point(cell) and grid.center(cell) == point, "Expanded cell mapping")
		_check(is_finite(terrain.height_at(point.x, point.y)), "Outer height")
	_check(not grid.basalt(Vector2i(-65, 0)) and not grid.basalt(Vector2i(128, 0)), "Map bounds")
	_check(grid._cell([-1, -1]) == Vector2i(-1, -1) and not GridBuilder.BOUNDS.has_point(grid._cell([0.5, 0])), "Signed cell validation")
	_check(KharosTerrain.VEINS.size() > KharosTerrain.LEGACY_VEIN_COUNT * 2, "Additional ore fields")
	for old: Vector2 in KharosTerrain.LEGACY_CORES.values():
		_check(grid.basalt(grid.cell_at(old)), "Former core plateau")
	for rival: Vector2 in KharosTerrain.RIVAL_SITES:
		_check(grid.basalt(grid.cell_at(rival)), "Rival plateau")
		for disc: Vector3 in terrain.obstacles():
			_check(rival.distance_to(Vector2(disc.x, disc.z)) >= 10.0 + disc.y, "Rival base clearance")
	for vein: Vector3 in KharosTerrain.VEINS:
		_check(not grid.basalt(grid.cell_at(Vector2(vein.x, vein.z))), "Mineral on sand")
	_check(not grid.place("Foundation", Vector2i(32, 32)), "Reject sand")
	_check(not grid.place("PulseTurret", FOUNDRY), "Reject distant build")
	_check(not grid.place("Foundation", GridBuilder.HQ), "Reject occupied footprint")
	_check(not grid.place("CommandCore", REFINERY), "Reject second core")
	_check(GameState.credits == GameState.STARTING_CREDITS, "Rejected orders cost nothing")
	_check(grid.place("Foundation", REFINERY), "Full pad")
	_check(grid.slabs.size() == 34 and GameState.credits == GameState.STARTING_CREDITS - 180, "Pad cost")
	_check(grid.place("SilicaRefinery", REFINERY), "Refinery order")
	var plant: BuildingBase = grid.at(REFINERY)
	_check(plant.hp == plant.max_hp and not plant.unstable and not plant.powered, "Paved construction")
	_check(not grid.place("ConcreteSlab", REFINERY) and not grid.place("BotFoundry", FOUNDRY), "Construction blocks extension")
	grid.tick(1.0)
	var pending: Dictionary = JSON.parse_string(JSON.stringify(grid.snapshot()))
	_check(grid.valid(pending), "Pending snapshot")
	grid.restore(pending)
	_check(grid.at(REFINERY).remaining == 19.0 and refineries == 0, "Restored timer")
	grid.tick(19.0)
	_check(refineries == 1 and GameState.power_mw == 10, "Refinery completion")
	grid.restore(grid.snapshot())
	grid.tick(1.0)
	_check(refineries == 1, "Restore never grants a second harvester")
	GameState.credits = 0
	_check(not grid.place("ConcreteSlab", TAP - Vector2i(0, 1)), "Insufficient credits")
	GameState.credits = 20000
	_check(grid.place("ConcreteSlab", TAP - Vector2i(0, 1)), "Single slab within two tiles")
	_check(grid.place("GeothermalTap", TAP), "Tap on partial pad")
	var tap: BuildingBase = grid.at(TAP)
	_check(tap.unstable and tap.hp == tap.max_hp * 0.6, "Immediate integrity penalty")
	grid.tick(3.0)
	_check(tap.hp < tap.max_hp * 0.6 and grid.repair_cost(tap) > 0, "Unstable structure decays")
	var after_repair: int = GameState.credits - grid.repair_cost(tap)
	_check(grid.repair(tap) and GameState.credits == after_repair, "Paid repair")
	grid.tick(10.0)
	_check(not tap.unstable and tap.hp == tap.max_hp and GameState.power_mw == 160, "Repair stops decay")
	_check(grid.place("BotFoundry", FOUNDRY) and grid.place("RadarArray", RADAR), "Expand from powered edge")
	grid.tick(25.0)
	_check(GameState.radar_online and GameState.foundry_speed == 1.0, "Online radar")
	grid.damage(tap, tap.max_hp)
	_check(grid.at(TAP) == null and not grid.at(RADAR).powered and GameState.foundry_speed == 0.5, "Brownout")
	core = grid.at(GridBuilder.HQ)
	grid.damage(core, core.max_hp * 2)
	_check(core.hp == 1.0 and core.powered, "Core survives")
	var bad: Dictionary = grid.snapshot()
	bad.buildings.append(bad.buildings[0])
	_check(not grid.valid(bad), "Reject overlap")
	bad = grid.snapshot()
	bad.slabs.append([1.5, 1])
	_check(not grid.valid(bad), "Reject fractional tile")
	bad = grid.snapshot()
	bad.buildings[1].hp = -1
	grid.restore(bad)
	_check(not grid.valid(bad) and grid.at(REFINERY).hp > 0, "Reject corrupt data before mutation")
	grid.reset()
	for x: int in [27, 22, 18, 14]:
		for z: int in [32, 37, 41]:
			var cell: Vector2i = Vector2i(x, z)
			if cell != GridBuilder.HQ:
				for disc: Vector3 in terrain.obstacles():
					var offset: Vector2 = (grid.center(cell) - Vector2(disc.x, disc.z)).abs() - Vector2(3, 3)
					_check(offset.max(Vector2.ZERO).length() >= disc.y, "Build site clearance")
				_check(grid.place("Foundation", cell) and grid.place("GeothermalTap", cell), "Plateau capacity %s" % cell)
				grid.tick(10.0)
	_check(grid.buildings.size() == 12, "Plateau holds eleven additional structures")
	for point: Vector2 in [Vector2(-150, -136), Vector2(148, 138)]:
		var remote: Vector2i = grid.cell_at(point)
		_check(grid.establish_outpost(remote, 601.0), "Expanded outpost %s" % remote)
		var saved: Dictionary = JSON.parse_string(JSON.stringify(grid.snapshot()))
		_check(grid.valid(saved), "Expanded save")
		grid.restore(saved)
		_check(grid.at(remote) != null and grid.at(remote).world_pos == point and grid.at(remote).hp == 601.0, "Restored distant outpost")
	_check(not grid._interior(grid.cell_at(Vector2(188, 0))) and grid._interior(grid.cell_at(Vector2(-186, 0))), "Building limit")
	if not failed:
		print("Grid integration passed")
		get_tree().quit(0)
