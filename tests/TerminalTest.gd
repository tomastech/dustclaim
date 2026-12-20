class_name TerminalTest
extends Node

const Parser = preload("res://scripts/terminal/CommandParser.gd")

var parser: Parser = Parser.new()
var reply: String
var fraction: float
var failed: bool = false


func _run(command: String) -> String:
	reply = ""
	parser.submit(command)
	if not parser.job.is_empty():
		parser._process(parser.duration)
	return reply


func _check(condition: bool, label: String) -> void:
	if not condition:
		failed = true
		push_error("%s  /  %s" % [label, reply])


func _ready() -> void:
	get_tree().quit(1)
	add_child(parser)
	if FileAccess.file_exists(GameState.SAVE_PATH) or FileAccess.file_exists(GameState.SAVE_PATH + ".tmp"):
		push_error("Checkpoint exists. Run this test in an empty user data directory.")
		return
	parser.output.connect(func(text: String, _tone: String) -> void: reply = text)
	parser.progress.connect(func(_label: String, value: float) -> void: fraction = value)
	_run("new 1 173 classic confirm")
	_check(GameState.power_mw == 50 and GameState.protected_credits == 500, "Starting core")
	GameState.structures.merge({"RadarArray": 1, "BotFoundry": 1})
	_check(not GameState.radar_online and GameState.foundry_speed == 0.5, "Brownout")
	GameState.structures.GeothermalTap = 1
	_check(GameState.radar_online and GameState.foundry_speed == 1.0, "Restored power")
	var home: String = NetworkSim.home_ip
	var relay: String = NetworkSim.SUNDIAL
	var cpu: int = GameState.effective_cpu_mhz
	_run("crack " + relay)
	_check(NetworkSim.current_ip == home and "Grid (106, -34)" in _run("trace_log"), "Discovery gate and inbound trace")
	_run("scan")
	_check("Sundial" in _run("whois " + relay), "Scan and inspect")
	_run("crack " + NetworkSim.EAST)
	_check(NetworkSim.current_ip == home, "Tier gate")
	_run("bounce " + relay + " " + NetworkSim.EAST)
	_check(parser.hops.is_empty(), "Reject unowned proxy")
	parser.submit("crack " + relay)
	var initial_duration: float = parser.duration
	parser._process(initial_duration * 0.5)
	_check(fraction == 0.5 and NetworkSim.current_ip == home, "Asynchronous progress")
	_run("disconnect")
	parser._process(initial_duration)
	_check(NetworkSim.current_ip == home and parser.job.is_empty(), "Cancel crack")
	_run("crack " + relay)
	_run("proxy")
	_check(GameState.effective_cpu_mhz > cpu, "Proxy CPU")
	_run("upload axle.txt")
	_check("axle.txt" in _run("ls"), "Upload")
	_run("rm axle.txt")
	_check("axle.txt" not in _run("ls"), "Delete")
	_run("rm ghost.log")
	var tape: String = _run("cat ghost.log")
	var archive: String = _run("base64 " + tape.get_slice("base64 ", 1).get_slice("\n", 0))
	_run("decode 192.0.2.255")
	_check(archive.is_valid_ip_address() and archive not in NetworkSim.known, "Protected tape and rejected answer")
	_run("decode " + archive)
	_run("download cracker_v2.bin")
	_check(parser.tier() == 2 and parser.duration == 2.0, "Bandwidth and upgrade")
	_run("scrub_log")
	_run("disconnect")
	_check(NetworkSim.nodes[relay].access_log.is_empty(), "Scrub")
	_run("bounce " + relay + " " + archive)
	_run("crack " + archive)
	_check(NetworkSim.route == [relay] and parser.trace_left > Parser.TRACE_SECONDS, "Bounce bonus")
	_run("disconnect")
	_run("crack " + archive)
	_check(home + ">" + relay in _run("trace_log"), "Trace bounced route")
	_run("spoof_log 192.0.2.250")
	_check("192.0.2.250" in _run("trace_log"), "Spoof")
	tape = _run("cat ghost.log")
	var channel: int = tape.get_slice("(", 1).to_int() - tape.get_slice("(", 2).to_int()
	var vault: String = "203.0.113.%d" % channel
	_run("decode " + vault)
	_run("download cracker_v3.bin")
	_run("disconnect")
	_run("crack " + vault)
	parser.submit("download skycrane_t3.bp")
	parser._process(parser.trace_left)
	_check(NetworkSim.current_ip == home and GameState.vaulted_blueprints.is_empty(), "Timeout cancels transfer")
	_run("crack " + vault)
	_check("complete" in _run("download skycrane_t3.bp"), "Vault unlocked")
	_run("disconnect")
	_run("rm skycrane_t3.bp")
	_check("skycrane_t3.bp" in _run("ls"), "Vaulted file protected")
	var snapshot: Dictionary = NetworkSim.snapshot()
	if "Saved" not in _run("save"):
		push_error(reply)
		return
	_run("new 2 999 classic confirm")
	_check(GameState.world_seed == 999 and parser.tier() == 1, "Reset")
	_run("load")
	_check(GameState.world_seed == 173 and GameState.vaulted_blueprints == ["skycrane_t3.bp"], "Load")
	_check(NetworkSim.snapshot() == snapshot and GameState.radar_online, "Restore network and power")
	_check(DirAccess.remove_absolute(GameState.SAVE_PATH) == OK, "Remove test checkpoint")
	if not failed:
		print("Terminal integration passed")
		get_tree().quit(0)
