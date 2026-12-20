class_name CampaignState
extends Node

signal campaign_changed()

var planets: PlanetRun = PlanetRun.new()
var _career: PlanetRun
var practice: bool:
	get: return _career != null
var campaign: bool:
	get: return planets.number > 0

const SIZES: Array[int] = [144, 192, 240, 288, 336]
const MAX_BOTS: Array[int] = [2, 4, 6, 7, 7]
var mode: int = Commanders.Mode.FREE
var teams: Array[int] = [1, 2, 3]
var pacts: Array[int] = [0, 0, 0]
var START: Vector2 = Vector2(-2, 6)
var map_size: int = 192
var bot_count: int = 2
var difficulty: int = 1
var generated: bool = false
const SAVE_PATH := "user://signal_silica.json"
const SAVE_LIMIT := 1048576
const STARTING_CREDITS := 2000
const VAULT_SLOTS := 3

var units_buildings: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/units_buildings.json"))
var syndicate_tech: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/syndicate_tech.json"))
var world_seed: int = 4071
var syndicate: String = "Kinetix Corp"
var credits: int = STARTING_CREDITS
var raw_silica: int = 0
var rover: Vector2 = START
var field: Node
var field_data: Dictionary = {}
var structures: Dictionary = {"CommandCore": 1}
var vaulted_blueprints: Array[String] = []

var protected_credits: int:
	get:
		return ceili(credits * 0.25)

var protected_silica: int:
	get:
		return ceili(raw_silica * 0.25)

var power_mw: int:
	get:
		var net: int = 25 if planets.rank >= 5 and structures.get("CommandCore", 0) > 0 else 0
		if planets.frontier and structures.has("CommandCore"):
			net += planets.chart.power
			if planets.crew == Frontier.Path.WATCH:
				net += 45
		for building: String in structures:
			net += int(structures[building]) * int(units_buildings.buildings[building].power_mw)
		return net

var radar_online: bool:
	get:
		return structures.get("RadarArray", 0) > 0 and power_mw >= 0

var foundry_speed: float:
	get:
		var rate: float = (0.5 if power_mw < 0 else 1.0) * (1.2 if planets.rank >= 6 else 1.0)
		if planets.frontier:
			rate *= planets.chart.factory
		return rate * 1.1 if planets.active_tech(PlanetEvents.World.EMBER) else rate

var effective_cpu_mhz: int:
	get:
		var total: int = 0
		for ip: String in NetworkSim.nodes:
			var machine: Dictionary = NetworkSim.nodes[ip]
			if ip == NetworkSim.home_ip or machine.running_daemons.get("proxy") == NetworkSim.home_ip:
				total += int(machine.cpu_mhz)
		return total


func _ready() -> void:
	planets.read_profile()


func _relations_valid(bots: int, format_id: int, groups: Array, links: Array) -> bool:
	if format_id == Commanders.Mode.FREE:
		return groups.is_empty() and links.is_empty()
	if bots < 1:
		return false
	if format_id == Commanders.Mode.TEAMS:
		if groups.size() != bots + 1 or not links.is_empty():
			return false
		for group: Variant in groups:
			if not _is_count(group) or group < 1 or group > bots + 1:
				return false
		return true
	if format_id != Commanders.Mode.ALLIANCES or not groups.is_empty() or links.size() != bots + 1:
		return false
	for mask: Variant in links:
		if not _is_count(mask) or mask >= (1 << (bots + 1)):
			return false
	for i: int in links.size():
		if int(links[i]) & (1 << i):
			return false
		for j: int in i:
			if ((int(links[i]) >> j) & 1) != ((int(links[j]) >> i) & 1):
				return false
	return true


func _configure(seed_value: int, extent: int, bots: int, level: int, procedural: bool, format_id: int, groups: Array, links: Array, terrain_id: int = 0) -> void:
	mode = format_id
	teams = []
	pacts = []
	for slot: int in bots + 1:
		teams.append(int(groups[slot]) if mode == Commanders.Mode.TEAMS else slot + 1)
		pacts.append(int(links[slot]) if mode == Commanders.Mode.ALLIANCES else 0)
	world_seed = seed_value
	map_size = extent
	bot_count = bots
	difficulty = level
	generated = procedural
	var home: Vector2 = CombatUnitAI.DEFAULT_HOME
	var bases: Dictionary = CombatUnitAI.DEFAULT_BASES.duplicate()
	if procedural:
		var rng: RandomNumberGenerator = RandomNumberGenerator.new()
		rng.seed = seed_value ^ 0x36E4A1
		var angle: float = rng.randf_range(0, TAU)
		# Separate arcs keep a clear approach to each core, even on the smallest field.
		home = (Vector2.from_angle(angle) * (extent - 54 + rng.randf_range(-3, 3))).snapped(Vector2(2, 2))
		bases.clear()
		for i: int in bots:
			var jitter: float = 0.1 if bots <= 3 else 0.045
			var heading: float = angle + TAU * (i + 1) / (bots + 1) + rng.randf_range(-jitter, jitter)
			var radius: float = extent - 42 + rng.randf_range(-6, 6)
			bases[Commanders.IPS[i]] = (Vector2.from_angle(heading) * radius).snapped(Vector2(2, 2))
	START = home + Vector2(8, 6)
	RelayField.LOCATIONS = []
	for point: Vector2 in KharosTerrain.DEFAULT_LOCATIONS:
		RelayField.LOCATIONS.append(home + point - CombatUnitAI.DEFAULT_HOME)
	KharosTerrain.configure_map(seed_value, extent, RelayField.LOCATIONS, bases, procedural, terrain_id)
	CombatUnitAI.configure_map(home, bases)


func end_practice() -> void:
	if practice:
		planets = _career
		_career = null


func start_game(full_name: String, seed_value: int, extent: int, bots: int, level: int, procedural: bool = true,
		format_id: int = Commanders.Mode.FREE, groups: Array = [], links: Array = [], expedition: bool = false, destination: int = -1, drill: bool = false) -> bool:
	if destination < -1 or destination >= Frontier.END or (destination >= Frontier.FIRST and (not procedural or not expedition)):
		return false
	if not syndicate_tech.has(full_name) or seed_value < 0 or seed_value > 2147483647:
		return false
	if extent not in SIZES or bots < 0 or bots > MAX_BOTS[SIZES.find(extent)] or level < 0 or level > 2:
		return false
	if not _relations_valid(bots, format_id, groups, links):
		return false
	if not procedural and (extent != 192 or bots != 2 or level != 1 or format_id != Commanders.Mode.FREE):
		return false
	if drill and not (expedition and destination == 0 and procedural and seed_value in [173, 951060807] and extent == 192 and bots == 2 and level == 1 and format_id == Commanders.Mode.FREE and full_name == "Kinetix Corp"):
		return false
	end_practice()
	if drill:
		_career = planets
		planets = PlanetRun.new()
		planets.profile_ok = false
	var id: int = (planets.suggested() if destination < 0 else destination) if expedition else 0
	if id >= Frontier.FIRST:
		seed_value = Frontier.chart(id, planets.next_sector, bots).seed
	_configure(seed_value, extent, bots, level, procedural, format_id, groups, links, id % Frontier.FIRST)
	syndicate = full_name
	planets.start(expedition, id)
	credits = STARTING_CREDITS + (planets.grant if expedition else 0)
	raw_silica = 0
	structures = {"CommandCore": 1}
	vaulted_blueprints.clear()
	rover = START
	field_data = {}
	NetworkSim.reset_world(seed_value)
	campaign_changed.emit()
	return true


func secure_blueprint(filename: String) -> bool:
	if not _is_blueprint(filename):
		return false
	if filename not in vaulted_blueprints:
		if vaulted_blueprints.size() >= VAULT_SLOTS:
			return false
		vaulted_blueprints.append(filename)
	return true


func save_game() -> String:
	if practice:
		return "Practice uses temporary progress. Your save is unchanged."
	if NetworkSim.current_ip != NetworkSim.home_ip:
		return "Disconnect before saving."
	var world: Dictionary = {
		"version": 4 if campaign or generated or mode != Commanders.Mode.FREE else 2,
		"field": field.snapshot() if field != null else field_data,
		"seed": world_seed,
		"syndicate": syndicate,
		"credits": credits,
		"raw_silica": raw_silica,
		"rover": [rover.x, rover.y],
		"structures": structures,
		"vaulted_blueprints": vaulted_blueprints,
		"network": NetworkSim.snapshot()
	}
	if world.version == 4:
		if campaign:
			world["planet"] = planets.snapshot()
		world["generated"] = generated
		world["map_size"] = map_size
		world["bots"] = bot_count
		world["difficulty"] = difficulty
		world["mode"] = mode
		world["teams"] = teams if mode == Commanders.Mode.TEAMS else []
		world["pacts"] = pacts if mode == Commanders.Mode.ALLIANCES else []
	if not _valid_world(world):
		return "Save refused. Invalid campaign data."
	var normalized: Dictionary = JSON.parse_string(JSON.stringify(world))
	var checksum: String = JSON.stringify(normalized).sha256_text()
	var text: String = JSON.stringify({"checksum": checksum, "world": world})
	var size: int = text.to_utf8_buffer().size()
	if size > SAVE_LIMIT:
		return "Save exceeds the 1 MiB local limit."
	return "Saved locally. World %d." % world_seed if write_local(SAVE_PATH, text) else "Save failed. Previous save retained."


func write_local(path: String, text: String) -> bool:
	var pending: String = path + ".tmp"
	var file: FileAccess = FileAccess.open(pending, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(text)
	file.flush()
	var written: bool = file.get_error() == OK and file.get_length() == text.to_utf8_buffer().size()
	file.close()
	return written and DirAccess.rename_absolute(pending, path) == OK


func load_game() -> String:
	if practice:
		return "Leave practice via New Game, then choose Load Save."
	if NetworkSim.current_ip != NetworkSim.home_ip:
		return "Disconnect before loading."
	var file: FileAccess = FileAccess.open(SAVE_PATH, FileAccess.READ)
	if file == null:
		return "No readable local save."
	if file.get_length() > SAVE_LIMIT:
		return "Save exceeds the 1 MiB local limit."
	var document: JSON = JSON.new()
	if document.parse(file.get_as_text()) != OK or not document.data is Dictionary:
		return "Invalid save file."
	var envelope: Dictionary = document.data
	if not envelope.get("world") is Dictionary or not envelope.get("checksum") is String:
		return "Invalid save file."
	var world: Dictionary = envelope.world
	if envelope.checksum != JSON.stringify(world).sha256_text() or not _valid_settings(world):
		return "Corrupt or incompatible save."
	# Validate against the saved geometry before replacing any live entities.
	var previous: Array = [world_seed, map_size, bot_count, difficulty, generated, mode, teams, pacts]
	var configured: bool = int(world.version) == 4
	var procedural: bool = world.get("generated", true) if configured else int(world.version) == 3
	var saved_planet: Dictionary = world.get("planet", {})
	var previous_terrain: int = planets.terrain_id
	var terrain_id: int = 0 if saved_planet.get("legacy", false) else int(saved_planet.get("biome", 0))
	_configure(int(world.seed), int(world.map_size) if procedural else 192, int(world.bots) if procedural else 2, int(world.difficulty) if procedural else 1, procedural,
		int(world.mode) if configured else 0, world.teams if configured else [], world.pacts if configured else [], terrain_id)
	var prior_run: Dictionary = planets.snapshot()
	planets.restore(world.get("planet", {}))
	if not _valid_world(world) or not NetworkSim.restore(world.network, world_seed, world.syndicate):
		_configure(previous[0], previous[1], previous[2], previous[3], previous[4], previous[5], previous[6], previous[7], previous_terrain)
		planets.restore(prior_run)
		return "Invalid campaign data. Current world retained."
	field_data = world.get("field", {})
	syndicate = world.syndicate
	credits = int(world.credits)
	raw_silica = int(world.raw_silica)
	rover = Vector2(world.rover[0], world.rover[1])
	for building: String in world.structures:
		world.structures[building] = int(world.structures[building])
	structures = world.structures
	vaulted_blueprints.assign(world.vaulted_blueprints)
	campaign_changed.emit()
	return "Loaded world %d. %s." % [world_seed, syndicate]


func _valid_settings(world: Dictionary) -> bool:
	if not _is_count(world.get("seed")) or not _is_count(world.get("version")):
		return false
	if world.has("planet") and (world.version != 4 or not _is_count(world.get("bots")) or not planets.valid(world.planet, int(world.bots))):
		return false
	if world.has("planet") and world.planet.has("frontier"):
		var chart: Dictionary = Frontier.chart(Frontier.FIRST + int(world.planet.biome), int(world.planet.frontier.sector), int(world.bots))
		if not world.get("generated", true) or world.seed != chart.seed:
			return false
	if int(world.version) in [1, 2]:
		return true
	if not _is_count(world.get("map_size")) or int(world.map_size) not in SIZES or not _is_count(world.get("bots")):
		return false
	if not _is_count(world.get("difficulty")) or world.difficulty > 2:
		return false
	if int(world.version) == 3:
		return world.map_size <= 240 and world.bots <= 2
	if int(world.version) != 4 or world.bots > MAX_BOTS[SIZES.find(int(world.map_size))] or not _is_count(world.get("mode")):
		return false
	if not world.get("generated", true) is bool:
		return false
	if not world.get("generated", true) and (world.map_size != 192 or world.bots != 2 or world.difficulty != 1):
		return false
	return world.get("teams") is Array and world.get("pacts") is Array \
		and _relations_valid(int(world.bots), int(world.mode), world.teams, world.pacts)


func _valid_world(world: Dictionary) -> bool:
	if not world.get("rover") is Array or world.rover.size() != 2:
		return false
	for axis: Variant in world.rover:
		if not (axis is float or axis is int) or not is_finite(axis) or absf(axis) > KharosTerrain.LIMIT:
			return false
	if not _valid_settings(world) or not world.get("network") is Dictionary:
		return false
	if not world.get("field", {}) is Dictionary:
		return false
	if not world.get("field", {}).is_empty() and (field == null or not field.valid(world.field)):
		return false
	if not syndicate_tech.has(world.get("syndicate")) or not world.get("structures") is Dictionary:
		return false
	for field: String in ["seed", "credits", "raw_silica"]:
		if not _is_count(world.get(field)):
			return false
	var cells: int = 0
	for building: String in world.structures:
		if not units_buildings.buildings.has(building) or not _is_count(world.structures[building]):
			return false
		cells += int(world.structures[building])
	if cells > GridBuilder.BOUNDS.get_area() or world.structures.get("CommandCore", 0) != 1:
		return false
	if not world.get("vaulted_blueprints") is Array or world.vaulted_blueprints.size() > VAULT_SLOTS:
		return false
	for item: Variant in world.vaulted_blueprints:
		if not item is String or not _is_blueprint(item) or world.vaulted_blueprints.count(item) != 1:
			return false
	return true


func _is_count(value: Variant) -> bool:
	return (value is int or value is float) and value >= 0 and value <= 2147483647 and value == int(value)


func _is_blueprint(filename: String) -> bool:
	return filename.length() <= 64 and filename.is_valid_filename() and filename.ends_with(".bp")
