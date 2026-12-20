class_name CommandParser
extends Node

signal output(text: String, tone: String)
signal changed()
signal progress(label: String, fraction: float)
signal cleared()
signal desk_reply(verb: String, text: String)

const HELP: String = """SIGNAL DESK
ops / shell                Open the signal desk or return here
target <name>              Select a commander, including allies
tune <1|2|3>               Match the six beats on the tape
listen / jam / abort       Get intel, disrupt or cancel
guard / decoy / repair     Stop, turn aside or fix an outage
watch                      Toggle automatic cyber defense
authorize / skip           Approve an AEGIS intercept or keep the tape
NETWORK
scan                       Find adjacent nodes
whois <ip>                 Inspect hardware and defenses
crack <ip>                 Open a root shell using installed software
proxy                      Recruit the connected node
bounce <hop> ... <target>  Prepare a route through your proxies
disconnect                 Return home and drop the route
FILES
ls  /  cat <file>          List files or read one
download <file>            Copy home and install upgrades
upload <file>              Copy a local file into this shell
rm <file>                  Delete an unprotected file
FORENSICS
trace_log                  Inspect previous sessions for coordinates
scrub_log                  Remove your trail before disconnecting
spoof_log <fake_ip>        Replace your trail with a decoy
GHOST TRAIL
base64 <text>              Read an encoded transmission
caesar <shift> <text>      Rotate letters by a signed shift
decode <ip>                Tune in to a solved address at its source
OPERATIONS
triangulate                Locate the connected rival core
inject_bomb <type>         turret_disable, radar_blind or rogue_bots
raid <ip>                  Send available combat robots
aegis                      Read the latest threat assessment
ai <mode> [model]          off, ollama or studio on loopback
join <room>  /  leave      Pair through the local relay
pvp status  /  pvp raid    Inspect your peer or launch a raid
pvp say <text>             Transmit to your paired operator
SYSTEM
status  /  clear           Show your rig or clear the screen
save  /  load              Local checkpoint at your home node
new <1|2|3> <seed> confirm  Generate a map with your current rules
help                       Show this reference"""
const FACTIONS: Array[String] = ["Kinetix Corp", "Cipher-Vane Collective", "Aether-Dynamics"]
const TRACE_SECONDS: float = 150.0
const HOP_BONUS: float = 60.0

var hops: Array[String] = []
var target: String = ""
var trace_left: float = 0.0
var job: String = ""
var argument: String = ""
var duration: float = 0.0
var elapsed: float = 0.0
var _base64: RegEx = RegEx.create_from_string("^[A-Za-z0-9+/]+={0,2}$")


func _process(delta: float) -> void:
	if GameState.field is FieldOperations and GameState.field.game.wheel_focused:
		delta = GameState.field.game.simulation_delta
	if trace_left > 0.0:
		trace_left = maxf(0.0, trace_left - delta)
		if trace_left == 0.0:
			_disconnect()
			output.emit("Trace complete. Remote link closed. Reconnect to retry.", "warn")
			changed.emit()
			return
	if job.is_empty():
		return
	elapsed += delta
	progress.emit(job, minf(elapsed / duration, 1.0))
	if elapsed >= duration:
		var action: String = job
		job = ""
		if action == "crack":
			NetworkSim.connect_root(argument, hops)
			hops.clear()
			target = ""
			output.emit("Root granted on %s. Try ls, then cat <file>.\nUse scrub_log just before disconnect." % argument, "ok")
		else:
			_copy(action, argument)
		progress.emit("", 0.0)
		changed.emit()


func _start(action: String, arg: String, seconds: float) -> void:
	job = action
	argument = arg
	duration = seconds
	elapsed = 0.0
	progress.emit(job, 0.0)


func _disconnect() -> void:
	if GameState.field != null:
		GameState.field.battle.check_trail(NetworkSim.current_ip)
	job = ""
	trace_left = 0.0
	hops.clear()
	target = ""
	NetworkSim.disconnect_root()
	progress.emit("", 0.0)


func submit(line: String) -> void:
	line = line.strip_edges()
	if line.is_empty():
		return
	if line.length() > 256 or "\n" in line or "\r" in line:
		output.emit("Use a single line of up to 256 characters.", "warn")
		return
	var parts: PackedStringArray = line.split(" ", false)
	var cmd: String = parts[0].to_lower()
	var arg: String = parts[1] if parts.size() > 1 else ""
	if cmd in SignalDesk.VERBS:
		var field: FieldOperations = GameState.field
		var result: String = "Open a match to use the signal desk."
		if parts.size() != (2 if cmd in ["target", "tune"] else 1):
			result = "Use target <name> or tune <1|2|3>." if cmd in ["target", "tune"] else "%s takes no arguments." % cmd
		elif field:
			result = field.signals.command(cmd, arg)
		output.emit("> " + line, "input")
		output.emit(result, "plain")
		desk_reply.emit(cmd, result)
		return
	if not job.is_empty() and cmd != "disconnect":
		output.emit("Link busy. Use disconnect to abort.", "warn")
		return
	output.emit("> " + line, "input")
	if cmd in ["join", "inject_bomb", "raid", "whois", "crack", "cat", "rm", "upload", "download", "spoof_log", "decode", "base64"]:
		if parts.size() != 2:
			output.emit("Expected one argument. Type help for syntax.", "warn")
			return
	elif cmd not in ["new", "caesar", "bounce", "ai", "pvp"] and parts.size() != 1:
		output.emit("Unexpected arguments. Type help for syntax.", "warn")
		return
	var ip: String = NetworkSim.current_ip
	var here: Dictionary = NetworkSim.nodes[ip]
	var local: bool = ip == NetworkSim.home_ip
	match cmd:
		"triangulate", "inject_bomb", "raid", "aegis", "ai", "join", "leave", "pvp":
			output.emit(_operations(cmd, arg, parts), "plain")
		"help":
			output.emit(HELP, "plain")
		"clear":
			cleared.emit()
		"status":
			var home: Dictionary = NetworkSim.nodes[NetworkSim.home_ip]
			output.emit("%s  /  %s\n%d MHz   %d MB   %d kbps   Cracker v%d\n%d CR   %d MW   %d / 3 vaulted blueprints\nSeed %d" % [GameState.syndicate, NetworkSim.home_ip, GameState.effective_cpu_mhz, home.ram_mb, home.bandwidth_kbps, tier(), GameState.credits, GameState.power_mw, GameState.vaulted_blueprints.size(), GameState.world_seed], "plain")
		"save", "load", "new":
			if not local:
				output.emit("Disconnect before changing checkpoints.", "warn")
			elif cmd == "new":
				_new_game(parts)
			elif cmd == "save":
				output.emit(GameState.save_game(), "plain")
			else:
				output.emit(GameState.load_game(), "plain")
				hops.clear()
				target = ""
		"scan":
			NetworkSim.record("SCAN")
			var found: Array[String] = NetworkSim.scan()
			if found.is_empty():
				output.emit("No public neighbors.", "plain")
			for address: String in found:
				var peer: Dictionary = NetworkSim.nodes[address]
				output.emit("%-15s  %-15s  %s  /  FW %d" % [address, peer.name, peer.kind, peer.firewall_lvl], "ok")
		"whois":
			if arg in NetworkSim.known:
				NetworkSim.record("WHOIS " + arg)
				output.emit(NetworkSim.inspect_ip(arg), "plain")
			else:
				output.emit("Unknown address. Run scan or follow a clue.", "warn")
		"bounce":
			_bounce(parts.slice(1))
		"crack":
			_crack(arg)
		"proxy":
			if local:
				output.emit("Open a remote shell first.", "warn")
			else:
				here.running_daemons["proxy"] = NetworkSim.home_ip
				NetworkSim.record("PROXY")
				output.emit("Proxy online. CPU pooled. Use bounce from home.", "ok")
		"ls", "cat", "rm", "upload", "download":
			_files(cmd, arg, here)
		"disconnect":
			_disconnect()
			output.emit("Local shell restored.", "ok")
		"scrub_log", "spoof_log":
			if local:
				output.emit("Use on a remote shell.", "warn")
			elif cmd == "spoof_log" and (not arg.is_valid_ip_address() or ":" in arg or arg in NetworkSim.route or arg == NetworkSim.home_ip):
				output.emit("Choose an IPv4 decoy outside your route.", "warn")
			else:
				output.emit(NetworkSim.scrub(arg), "plain")
		"trace_log":
			var result: String = NetworkSim.trace()
			if GameState.field != null and local and result.begins_with("Trace"):
				GameState.field.battle.reveal(result.get_slice("   ", 1).get_slice(">", 0))
			output.emit(result, "plain")
			NetworkSim.record("TRACE")
		"base64":
			var decoded: PackedByteArray = PackedByteArray()
			if arg.length() % 4 == 0 and _base64.search(arg) != null:
				decoded = Marshalls.base64_to_raw(arg)
			if decoded.is_empty() or Marshalls.raw_to_base64(decoded) != arg or not _printable(decoded):
				output.emit("Expected a Base64 transmission with printable text.", "warn")
			else:
				output.emit(decoded.get_string_from_ascii(), "ok")
		"caesar":
			if parts.size() < 3 or not arg.is_valid_int():
				output.emit("Use caesar <signed shift> <text>.", "warn")
			else:
				output.emit(_rotate(" ".join(parts.slice(2)), arg.to_int() % 26), "ok")
		"decode":
			NetworkSim.record("DECODE")
			output.emit(NetworkSim.decrypt_clue(arg), "plain")
		_:
			output.emit("Unknown command. Type help for the command list.", "warn")
	changed.emit()


func reset_session() -> void:
	job = ""
	trace_left = 0.0
	target = ""
	hops.clear()
	progress.emit("", 0.0)
	cleared.emit()
	changed.emit()


func _new_game(parts: PackedStringArray) -> void:
	var classic: bool = parts.size() == 5 and parts[3] == "classic"
	if (parts.size() != 4 and not classic) or parts[1] not in ["1", "2", "3"] or not parts[2].is_valid_int() or parts[2].length() > 10 or parts[2].to_int() < 0 or parts[2].to_int() > 2147483647 or parts[-1] != "confirm":
		output.emit("Restart discards unsaved progress. Use new <1|2|3> <seed 0..2147483647> confirm.", "warn")
		return
	var faction: String = FACTIONS[parts[1].to_int() - 1]
	if classic:
		GameState.start_game(faction, parts[2].to_int(), 192, 2, 1, false)
	else:
		GameState.start_game(faction, parts[2].to_int(), GameState.map_size, GameState.bot_count, GameState.difficulty,
			true, GameState.mode, GameState.teams if GameState.mode == Commanders.Mode.TEAMS else [],
			GameState.pacts if GameState.mode == Commanders.Mode.ALLIANCES else [], GameState.campaign, GameState.planets.biome)
	hops.clear()
	target = ""
	cleared.emit()
	output.emit("New link established. Run scan to start.", "ok")


func _printable(bytes: PackedByteArray) -> bool:
	for byte: int in bytes:
		if byte < 32 or byte > 126:
			return false
	return true


func _rotate(value: String, shift: int) -> String:
	var result: String = ""
	for letter: String in value:
		var code: int = letter.unicode_at(0)
		var base: int = 97 if code >= 97 else 65
		result += String.chr(base + posmod(code - base + shift, 26)) if code >= base and code < base + 26 else letter
	return result


func tier() -> int:
	for level: int in [3, 2, 1]:
		if "cracker_v%d.bin" % level in NetworkSim.nodes[NetworkSim.home_ip].files:
			return level
	return 0


func _bounce(path: PackedStringArray) -> void:
	if NetworkSim.current_ip != NetworkSim.home_ip or path.size() < 2:
		output.emit("At home, use bounce <proxy> ... <target>.", "warn")
		return
	var chain: Array[String] = []
	for ip: String in path:
		if ip not in NetworkSim.known or ip in chain or Commanders.peaceful("", ip):
			output.emit("Use distinct discovered nodes outside alliances and ceasefires.", "warn")
			return
		if chain.size() < path.size() - 1 and NetworkSim.nodes[ip].running_daemons.get("proxy") != NetworkSim.home_ip:
			output.emit("Recruit %s with proxy first." % ip, "warn")
			return
		chain.append(ip)
	target = chain.pop_back()
	hops = chain
	output.emit("Route armed. +%d s trace window. Run crack %s." % [hops.size() * HOP_BONUS, target], "ok")


func _crack(ip: String) -> void:
	if NetworkSim.current_ip != NetworkSim.home_ip:
		output.emit("Use disconnect before opening a new shell.", "warn")
	elif ip not in NetworkSim.known or ip == NetworkSim.home_ip:
		output.emit("Choose a discovered remote IP. Try scan.", "warn")
	elif GameState.planets.protected and ip in CombatUnitAI.BASES:
		output.emit("Settlement charter protects this core. Use OPS to listen.", "warn")
	elif Commanders.peaceful("", ip):
		output.emit("Ceasefire. Intrusion blocked." if Commanders.truce("", ip) else "Allied core. Intrusion blocked.", "warn")
	elif not target.is_empty() and target != ip:
		output.emit("Route reserved for %s. Use disconnect to reset." % target, "warn")
	else:
		var peer: Dictionary = NetworkSim.nodes[ip]
		if tier() < peer.required_tier:
			output.emit("Cracker v%d required. Download the upgrade from the previous relay." % peer.required_tier, "warn")
			return
		NetworkSim.record("LINK " + ip)
		trace_left = TRACE_SECONDS + HOP_BONUS * hops.size()
		_start("crack", ip, 1600.0 * float(peer.firewall_lvl) / GameState.effective_cpu_mhz)


func _files(cmd: String, name_arg: String, here: Dictionary) -> void:
	var local: bool = NetworkSim.current_ip == NetworkSim.home_ip
	var home: Dictionary = NetworkSim.nodes[NetworkSim.home_ip]
	var source: Dictionary = home.files if cmd == "upload" else here.files
	if cmd == "ls":
		NetworkSim.record("LS")
		output.emit("access.log   " + "   ".join(here.files.keys()), "plain")
		return
	if name_arg == "access.log" and cmd == "cat":
		NetworkSim.record("CAT access.log")
		output.emit("\n".join(here.access_log), "plain")
		return
	if name_arg not in source:
		output.emit("No such file in source. Try ls.", "warn")
		return
	if cmd == "cat":
		NetworkSim.record("CAT " + name_arg)
		output.emit(source[name_arg], "plain")
	elif cmd == "rm":
		if NetworkSim.is_protected(NetworkSim.current_ip, name_arg) or (local and name_arg in GameState.vaulted_blueprints):
			output.emit("Protected file.", "warn")
			return
		source.erase(name_arg)
		NetworkSim.record("RM " + name_arg)
		output.emit("Removed " + name_arg, "plain")
	elif local:
		output.emit("Transfers require a remote shell.", "warn")
	else:
		var dest: Dictionary = home.files if cmd == "download" else here.files
		if name_arg in dest or dest.size() >= 32:
			output.emit("Destination full or file already present.", "warn")
			return
		var kilobits: int = 512 if name_arg.ends_with(".bin") or name_arg.ends_with(".bp") else 128
		var speed: int = mini(int(home.bandwidth_kbps), int(here.bandwidth_kbps))
		for hop: String in NetworkSim.route:
			speed = mini(speed, int(NetworkSim.nodes[hop].bandwidth_kbps))
		_start(cmd, name_arg, float(kilobits) / speed)


func _copy(action: String, filename: String) -> void:
	var remote: Dictionary = NetworkSim.nodes[NetworkSim.current_ip].files
	var home: Dictionary = NetworkSim.nodes[NetworkSim.home_ip].files
	NetworkSim.record(action.to_upper() + " " + filename)
	if action == "upload":
		remote[filename] = home[filename]
	else:
		home[filename] = remote[filename]
		if filename.ends_with(".bp") and GameState.secure_blueprint(filename):
			output.emit("Ghost Trail complete. Tier-3 blueprint secured in the Vaulted Core.", "ok")
			return
	output.emit("%s complete  /  %s" % [action.capitalize(), filename], "ok")


func _operations(cmd: String, arg: String, parts: PackedStringArray) -> String:
	if GameState.field == null:
		return "Open the main scene to access field operations."
	var war: CombatUnitAI = GameState.field.battle
	match cmd:
		"triangulate", "inject_bomb":
			return war.hack(cmd, arg)
		"raid":
			if Commanders.peaceful("", arg):
				return "Cannot raid during a ceasefire." if Commanders.truce("", arg) else "Cannot raid an ally."
			if arg not in war.revealed:
				return "Use trace_log at home or triangulate inside a rival core."
			war.raid(arg)
			return "Return to the field to monitor orders."
		"aegis":
			war.consult()
			return "AEGIS / Assessment requested."
		"ai":
			if parts.size() in [2,3] and LLMBridge.set_mode(arg, parts[2] if parts.size() == 3 else ""):
				return "Model link %s. Heuristics available." % arg
			return "Use ai <off|ollama|studio> [model]."
		"join":
			if not LiveRelay.valid_room(arg):
				return "Use a 4–32 character room name with letters, digits, _ or -."
			war.relay.join(arg)
			return "Connecting to local relay."
		"leave":
			war.relay.leave()
			return "Relay disconnected."
		"pvp":
			if arg == "raid" and parts.size() == 2:
				return war.send_raid()
			if arg == "say" and parts.size() > 2:
				return "Message sent." if war.relay.send_event({"type":"message", "text":" ".join(parts.slice(2))}) else "No peer or invalid message."
			if arg == "status" and parts.size() == 2:
				if not war.relay.paired:
					return "Waiting for a peer." if war.relay.connected else "Offline."
				return "Peer connected  /  " + JSON.stringify(war.peer_state)
	return "Use pvp status, pvp raid or pvp say <text>."
