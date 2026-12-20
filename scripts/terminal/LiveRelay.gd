class_name LiveRelay
extends Node

signal notice(text: String)
signal received(event: Dictionary)
signal disconnected()

const PORT: int = 18743
const INTERVAL_MS: Dictionary = {"raid": 10000, "loot": 1000, "message": 1000, "state": 500}

var connected: bool = false
var paired: bool = false
var _peer: WebSocketPeer
var _room: String
var _deadline: int
var _sent: Dictionary = {}
var _owes_loot: bool = false
var _awaiting_loot: bool = false


static func valid_room(room: String) -> bool:
	return room.strip_edges() == room and RegEx.create_from_string("^[a-zA-Z0-9_-]{4,32}$").search(room) != null


static func socket() -> WebSocketPeer:
	var peer: WebSocketPeer = WebSocketPeer.new()
	peer.inbound_buffer_size = 4096
	peer.outbound_buffer_size = 4096
	peer.max_queued_packets = 16
	return peer


static func read_packet(peer: WebSocketPeer) -> Dictionary:
	var data: PackedByteArray = peer.get_packet()
	if not peer.was_string_packet() or data.size() > 512:
		return {}
	for byte: int in data:
		if byte < 32 or byte > 126:
			return {}
	var json: JSON = JSON.new()
	if json.parse(data.get_string_from_ascii()) != OK or not json.data is Dictionary:
		return {}
	return json.data


static func _integer(value: Variant, low: int, high: int) -> bool:
	return (value is int or value is float) and value >= low and value <= high and value == int(value)


static func valid(event: Dictionary) -> bool:
	match event.get("type"):
		"raid":
			return event.size() == 2 and _integer(event.get("units"), 1, 4)
		"loot":
			return event.size() == 2 and _integer(event.get("credits"), 0, 500)
		"message":
			if event.size() != 2 or not event.get("text") is String or event.text.length() > 140 or event.text.strip_edges().is_empty():
				return false
			for byte: int in event.text.to_utf8_buffer():
				if byte < 32 or byte > 126:
					return false
			return true
		"state":
			return event.size() == 4 and _integer(event.get("credits"), 0, 2147483647) and _integer(event.get("units"), 0, 4096) and _integer(event.get("power_mw"), -1000000, 1000000)
	return false


static func allowed(event: Dictionary, cooldown: Dictionary) -> bool:
	var now: int = Time.get_ticks_msec()
	if not valid(event) or now < cooldown.get(event.type, 0):
		return false
	cooldown[event.type] = now + INTERVAL_MS[event.type]
	return true


func active() -> bool:
	return _peer != null or connected or paired


func join(room: String) -> void:
	if GameState.practice:
		notice.emit("Practice is local. Leave via New Game to join a room.")
		return
	if not valid_room(room):
		notice.emit("Use 4-32 letters, digits, hyphens or underscores for the room.")
		return
	leave()
	_room = room
	_peer = socket()
	_deadline = Time.get_ticks_msec() + 5000
	if _peer.connect_to_url("ws://127.0.0.1:%d" % PORT) != OK:
		_offline()
	else:
		notice.emit("Connecting to the local relay.")


func leave() -> void:
	if _peer != null:
		_peer.close()
		_peer = null
	connected = false
	_set_pair(false)


func _set_pair(active: bool) -> void:
	var lost: bool = paired and not active
	paired = active
	_owes_loot = false
	_awaiting_loot = false
	_sent.clear()
	if lost:
		disconnected.emit()


func _offline() -> void:
	leave()
	notice.emit("Relay offline or room full. Solo play remains active.")


func send_event(event: Dictionary) -> bool:
	if not paired or (event.get("type") == "loot" and not _owes_loot) or not allowed(event, _sent):
		return false
	if _peer.send_text(JSON.stringify(event)) != OK:
		_offline()
		return false
	if event.type == "loot":
		_owes_loot = false
	elif event.type == "raid":
		_awaiting_loot = true
	return true


func _process(_delta: float) -> void:
	if _peer == null:
		return
	_peer.poll()
	var state: int = _peer.get_ready_state()
	if state >= WebSocketPeer.STATE_CLOSING or (not connected and Time.get_ticks_msec() > _deadline):
		_offline()
		return
	if state != WebSocketPeer.STATE_OPEN:
		return
	if not _room.is_empty():
		if _peer.send_text(JSON.stringify({"type": "join", "room": _room})) != OK:
			_offline()
			return
		_room = ""
	while _peer != null and _peer.get_available_packet_count() > 0:
		var event: Dictionary = read_packet(_peer)
		if event.get("type") == "pair" and event.get("ready") is bool:
			connected = true
			_set_pair(event.ready)
			notice.emit("Rival linked." if paired else "Waiting for a rival.")
		elif paired and valid(event):
			if event.type == "raid":
				_owes_loot = true
			elif event.type == "loot":
				if not _awaiting_loot:
					_offline()
					return
				_awaiting_loot = false
			for key: String in ["credits", "units", "power_mw"]:
				if event.has(key):
					event[key] = int(event[key])
			received.emit(event)
		else:
			_offline()


func _exit_tree() -> void:
	leave()
