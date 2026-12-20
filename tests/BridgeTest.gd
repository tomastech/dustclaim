class_name BridgeTest
extends Node

var server: RelayServer = RelayServer.new()
var first: LiveRelay = LiveRelay.new()
var second: LiveRelay = LiveRelay.new()
var reports: Array[String] = []
var actions: Array[Dictionary] = []
var packets: Array[Dictionary] = []


func _exchange(done: Callable) -> bool:
	var deadline: int = Time.get_ticks_msec() + 2000
	while Time.get_ticks_msec() < deadline:
		server._process(0.0)
		first._process(0.0)
		second._process(0.0)
		if done.call():
			return true
		OS.delay_msec(2)
	return false


func _ready() -> void:
	get_tree().quit(1)
	var context: Dictionary = {"turn": 1, "credits": 600, "power_mw": -20, "units": 0}
	LLMBridge.advice.connect(func(text: String) -> void: reports.append(text))
	LLMBridge.decision.connect(func(_ip: String, action: Dictionary) -> void: actions.append(action))
	LLMBridge.request_advice(context)
	assert("Grid" in reports[0])
	assert(not LLMBridge.set_mode("remote") and not LLMBridge.set_mode("ollama", "../bad"))
	LLMBridge.request_turn(NetworkSim.EAST, context)
	LLMBridge._resolve(NetworkSim.EAST, context, "bad JSON")
	LLMBridge._resolve(NetworkSim.EAST, context, '{"action":"launch_raid","target_ip":"unknown","message":""}')
	assert(actions.size() == 3 and actions[0] == actions[1] and actions[1] == actions[2])
	LLMBridge._resolve(NetworkSim.EAST, context, '{"action":"send_diplomacy_msg","target_ip":"192.0.2.1","message":"Truce?"}')
	assert(actions.back().message == "Truce?")
	var timed_out: HTTPRequest = HTTPRequest.new()
	LLMBridge.add_child(timed_out)
	LLMBridge._requests[NetworkSim.EAST] = timed_out
	LLMBridge._complete(HTTPRequest.RESULT_TIMEOUT, 0, [], PackedByteArray(), timed_out, NetworkSim.EAST, context)
	assert(actions.size() == 5 and actions.back() == actions[0])
	add_child(server)
	assert(server._server.is_listening())
	add_child(first)
	add_child(second)
	first.received.connect(func(event: Dictionary) -> void: packets.append(event))
	second.received.connect(func(event: Dictionary) -> void: packets.append(event))
	first.join("test-relay")
	second.join("test-relay")
	assert(_exchange(func() -> bool: return first.paired and second.paired))
	assert(not first.send_event({"type": "raid", "units": 4.5}))
	assert(not second.send_event({"type": "loot", "credits": 50}))
	assert(first.send_event({"type": "raid", "units": 2}))
	assert(not first.send_event({"type": "raid", "units": 2}))
	assert(_exchange(func() -> bool: return packets.size() == 1))
	assert(packets[0].units == 2 and second.send_event({"type": "loot", "credits": 50}))
	assert(second.send_event({"type": "message", "text": "Copy."}))
	assert(first.send_event({"type": "state", "credits": 800, "units": 2, "power_mw": -20}))
	assert(_exchange(func() -> bool: return packets.size() == 4))
	assert(first._peer.send_text('{"type":"raid","units":50}') == OK)
	assert(_exchange(func() -> bool: return not second.paired))
	assert(second.connected and packets.size() == 4)
	print("Bridge integration passed")
	get_tree().quit(0)
