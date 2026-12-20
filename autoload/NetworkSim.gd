class_name VirtualNetwork
extends Node

const Riddles = preload("res://scripts/terminal/RiddleGenerator.gd")
const SUNDIAL: String = "192.0.2.17"
const MESA: String = "192.0.2.38"
const EAST: String = "192.0.2.81"
const WEST: String = "192.0.2.96"
const MAX_LOG: int = 96

var home_ip: String = "192.0.2.1"
var nodes: Dictionary
var known: Array[String] = []
var current_ip: String
var route: Array[String] = []
var _clock: int = 0
var _session_start: int = 0


func _ready() -> void:
	reset_world(GameState.world_seed)


func reset_world(seed_value: int) -> void:
	nodes = _build(seed_value, GameState.syndicate)
	known = [home_ip]
	_clock = 0
	disconnect_root()


func _build(seed_value: int, syndicate: String) -> Dictionary:
	var trail: Dictionary = Riddles.generate(seed_value)
	var factions: Array = GameState.syndicate_tech.keys()
	factions.erase(syndicate)
	factions.sort()
	var starter: Dictionary = GameState.syndicate_tech[syndicate].starting_software
	var world: Dictionary = {}
	world[home_ip] = _node(home_ip, "Command Core", "home", syndicate, RelayField.LOCATIONS[0],
		1, 1, [SUNDIAL, EAST], starter.duplicate())
	for ip: String in CombatUnitAI.BASES:
		if not Commanders.allied("", ip):
			world[home_ip].access_log.append("[000000] %s PROBE" % ip)
			break
	world[SUNDIAL] = _node(SUNDIAL, "Sundial", "relay", "Sundial Miners", RelayField.LOCATIONS[1],
		1, 1, [home_ip, MESA, WEST], {
			"ghost.log": trail.side_a,
			"cracker_v2.bin": "Sundial oscillator / Tier 2 firewall pulse.",
			"dispatch.txt": "Send the next ore load to Mesa. No one answers from the pit."
		})
	world[SUNDIAL].next = trail.archive
	world[MESA] = _node(MESA, "Mesa", "relay", "Night Dispatch", RelayField.LOCATIONS[2],
		2, 1, [SUNDIAL, WEST], {"shift.txt": "Two proxy hops give a long return echo."})
	if EAST in CombatUnitAI.BASES:
		world[EAST] = _node(EAST, "East Battery", "core", factions[0], CombatUnitAI.BASES[EAST],
			4, 2, [home_ip, WEST], {"orders.txt": "Tag all returning ore crawlers."})
	if WEST in CombatUnitAI.BASES:
		world[WEST] = _node(WEST, "West Battery", "core", factions[1], CombatUnitAI.BASES[WEST],
			4, 2, [MESA, EAST, SUNDIAL], {"orders.txt": "Divert foundry power to radar."})
	factions.append(syndicate)
	for i: int in range(2, GameState.bot_count):
		var ip: String = Commanders.IPS[i]
		var parent: String = [home_ip, SUNDIAL, MESA][i % 3]
		world[parent].links.append(ip)
		var orders: String = "%s / %s" % [Commanders.personality(ip), Commanders.strategy(ip)]
		world[ip] = _node(ip, Commanders.name_of(ip) + " Battery", "core", factions[i % 3], CombatUnitAI.BASES[ip],
			4, 2, [parent], {"orders.txt": orders})
	world[trail.archive] = _node(trail.archive, "Cold Storage", "archive", "Sundial Miners",
		RelayField.LOCATIONS[3], 3, 2, [SUNDIAL], {
			"ghost.log": trail.side_b,
			"cracker_v3.bin": "Recovered oscillator / Tier 3 firewall pulse."
		})
	world[trail.archive].next = trail.vault
	world[trail.vault] = _node(trail.vault, "Precursor Vault", "vault", "Unknown",
		RelayField.LOCATIONS[4], 5, 3, [trail.archive], {
			"skycrane_t3.bp": "Tier 3 / SkyCraneDrone / Twin-rotor lift and automatic recovery."
		})
	for ip: String in [EAST, WEST]:
		if ip not in world:
			for host: Dictionary in world.values():
				host.links.erase(ip)
	return world


func _cell(point: Vector2) -> Vector2i:
	return Vector2i((point * 0.5 + Vector2(32, 32)).round())


func _node(ip: String, title: String, kind: String, owner: String, point: Vector2,
		wall: int, tier: int, links: Array, files: Dictionary) -> Dictionary:
	return {
		"ip_address": ip, "name": title, "kind": kind, "owner": owner,
		"grid_coords": _cipher(ip, _cell(point)), "links": links,
		"cpu_mhz": 1200 * tier, "ram_mb": 2048 * tier,
		"bandwidth_kbps": 256 if kind == "relay" else mini(512 * tier, 1024),
		"firewall_lvl": wall, "encryption_lvl": tier, "required_tier": tier,
		"files": files, "running_daemons": {}, "access_log": []
	}


func _cipher(ip: String, cell: Vector2i) -> Vector2i:
	var key: int = ip.hash()
	return Vector2i(cell.x ^ (key & 65535), cell.y ^ (key >> 16))


func coordinates(ip: String) -> Vector2i:
	return _cipher(ip, nodes[ip].grid_coords)


func intrusion(ip: String, entry: String) -> void:
	_clock += 1
	var logs: Array = nodes[home_ip].access_log
	logs.append("[%06d] %s %s" % [_clock, ip, entry])
	if logs.size() > MAX_LOG:
		logs.pop_front()


func scan() -> Array[String]:
	var visible: Array[String] = []
	for ip: String in nodes[current_ip].links:
		if ip not in known:
			known.append(ip)
		visible.append(ip)
	return visible


func inspect_ip(ip: String) -> String:
	if ip not in known:
		return "Unknown address. Run scan or follow a Ghost Trail."
	var host: Dictionary = nodes[ip]
	var heading: String = host.name
	if host.kind == "core":
		var relation: String = "Ally" if Commanders.allied("", ip) else "Opponent"
		heading += " / %s %s / %s" % [Commanders.personality(ip), Commanders.strategy(ip), "Ceasefire" if Commanders.truce("", ip) else relation]
	return "%s   %s   /   %s\nTier %d   %d MHz   %d MB   %d kbps\nFirewall %d   Encryption %d   Requires cracker v%d" % [
		heading, host.owner, ip, host.required_tier, host.cpu_mhz, host.ram_mb,
		host.bandwidth_kbps, host.firewall_lvl, host.encryption_lvl, host.required_tier
	]


func decrypt_clue(text: String) -> String:
	if not nodes[current_ip].has("next"):
		return "No cipher here. Read ghost.log at its source."
	if text != nodes[current_ip].next:
		return "Carrier mismatch. Read ghost.log and try again."
	if text not in known:
		known.append(text)
	return "Signal locked. %s   /   %s\nTake cracker_v%d.bin before you disconnect." % [
		nodes[text].name, text, nodes[text].required_tier
	]


func is_protected(ip: String, filename: String) -> bool:
	return _protected(nodes[ip], filename)


func _protected(host: Dictionary, filename: String) -> bool:
	match host.kind:
		"home":
			return filename == "cracker_v1.bin"
		"relay":
			return host.ip_address == SUNDIAL and filename in ["ghost.log", "cracker_v2.bin"]
		"archive":
			return filename in ["ghost.log", "cracker_v3.bin"]
		"vault":
			return filename == "skycrane_t3.bp"
	return false


func connect_root(ip: String, hops: Array[String]) -> void:
	current_ip = ip
	route = hops.duplicate()
	_session_start = nodes[ip].access_log.size()
	record("ROOT")


func disconnect_root() -> void:
	current_ip = home_ip
	route.clear()
	_session_start = 0


func record(action: String) -> void:
	var logbook: Array = nodes[current_ip].access_log
	var path: String = home_ip
	if not route.is_empty():
		path += ">" + ">".join(route)
	_clock += 1
	logbook.append("[%06d] %s %s" % [_clock, path, action.strip_escapes().left(256)])
	if logbook.size() > MAX_LOG:
		logbook.pop_front()
		_session_start = maxi(0, _session_start - 1)


func scrub(fake_ip: String = "") -> String:
	if current_ip == home_ip:
		return "Connect to a remote node first."
	if fake_ip != "" and (not fake_ip.is_valid_ip_address() or ":" in fake_ip or fake_ip == home_ip or fake_ip in route):
		return "Choose a different IPv4 address."
	var logbook: Array = nodes[current_ip].access_log
	var count: int = 0
	for i: int in range(logbook.size() - 1, -1, -1):
		var parts: PackedStringArray = logbook[i].split(" ", false, 2)
		if parts[1].get_slice(">", 0) != home_ip:
			continue
		count += 1
		if fake_ip.is_empty():
			logbook.remove_at(i)
		else:
			logbook[i] = "~%s %s %s" % [parts[0], fake_ip, parts[2].get_slice(" ", 0)]
	_session_start = logbook.size()
	return "%d tracks %s. Disconnect now to stay clear." % [count, "scrubbed" if fake_ip.is_empty() else "spoofed"]


func trace() -> String:
	var logbook: Array = nodes[current_ip].access_log
	var end: int = logbook.size() if current_ip == home_ip else _session_start
	for i: int in range(end - 1, -1, -1):
		var path: String = logbook[i].get_slice(" ", 1)
		var origin: String = path.get_slice(">", 0)
		if logbook[i].begins_with("~"):
			return "Invalid pulse signature for %s. No grid lock." % origin
		if origin == current_ip:
			continue
		if not nodes.has(origin):
			return "No grid lock for " + origin
		var cell: Vector2i = coordinates(origin)
		return "Trace   %s   /   Grid (%d, %d)" % [path, cell.x, cell.y]
	return "No incoming tracks from closed sessions."


func snapshot() -> Dictionary:
	var state: Dictionary = {}
	for ip: String in nodes:
		var host: Dictionary = nodes[ip]
		state[ip] = {
			"files": host.files, "running_daemons": host.running_daemons,
			"access_log": host.access_log
		}
	return {"known": known, "clock": _clock, "nodes": state}.duplicate(true)


func restore(data: Dictionary, expected_seed: int = GameState.world_seed,
		expected_syndicate: String = GameState.syndicate) -> bool:
	if not data.get("known") is Array or not data.get("nodes") is Dictionary:
		return false
	if typeof(data.get("clock")) not in [TYPE_INT, TYPE_FLOAT]:
		return false
	if data.clock < 0 or data.clock > 2147483647 or data.clock != int(data.clock):
		return false
	if not GameState.syndicate_tech.has(expected_syndicate):
		return false
	var world: Dictionary = _build(expected_seed, expected_syndicate)
	if data.nodes.size() != world.size() or home_ip not in data.known:
		return false
	var discovered: Array[String] = []
	for ip: Variant in data.known:
		if not ip is String or not world.has(ip) or ip in discovered:
			return false
		discovered.append(ip)
	for ip: String in world:
		var entry: Variant = data.nodes.get(ip)
		if not entry is Dictionary or not _valid_entry(world, ip, entry):
			return false
	for ip: String in world:
		for key: String in ["files", "running_daemons", "access_log"]:
			world[ip][key] = data.nodes[ip][key].duplicate()
	nodes = world
	known = discovered
	_clock = int(data.clock)
	disconnect_root()
	return true


func _valid_entry(world: Dictionary, ip: String, entry: Dictionary) -> bool:
	if not entry.get("running_daemons") is Dictionary or not entry.get("files") is Dictionary:
		return false
	if not entry.running_daemons.is_empty() and entry.running_daemons != {"proxy": home_ip}:
		return false
	if not entry.get("access_log") is Array or entry.access_log.size() > MAX_LOG:
		return false
	for line: Variant in entry.access_log:
		if not line is String or line.length() > 512 or line.split(" ", false, 2).size() != 3:
			return false
	for file: Variant in entry.files:
		var payload: Variant = entry.files[file]
		if not file is String or not payload is String:
			return false
		var recognized: bool = false
		for source: Dictionary in world.values():
			if source.files.get(file) == payload:
				recognized = true
				break
		if not recognized:
			return false
	for file: String in world[ip].files:
		if _protected(world[ip], file) and entry.files.get(file) != world[ip].files[file]:
			return false
	return true
