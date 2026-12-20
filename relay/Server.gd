class_name RelayServer
extends Node

const Relay = preload("res://scripts/terminal/LiveRelay.gd")

var _server: TCPServer = TCPServer.new()
var _clients: Dictionary = {}


func _ready() -> void:
	if _server.listen(Relay.PORT, "127.0.0.1") != OK:
		push_error("Cannot bind the local game relay.")
		get_tree().quit(1)
		return
	print("DUSTCLAIM relay on 127.0.0.1:%d" % Relay.PORT)


func _process(_delta: float) -> void:
	if _server.is_connection_available():
		var stream: StreamPeerTCP = _server.take_connection()
		var socket: WebSocketPeer = Relay.socket()
		if _clients.size() < 16 and socket.accept_stream(stream) == OK:
			_clients[socket] = {"room": "", "other": null, "until": Time.get_ticks_msec() + 5000, "rate": {}, "loot": false}
	for socket: WebSocketPeer in _clients.keys():
		socket.poll()
		var client: Dictionary = _clients[socket]
		if socket.get_ready_state() >= WebSocketPeer.STATE_CLOSING or (client.other == null and Time.get_ticks_msec() > client.until):
			_drop(socket)
			continue
		while socket.get_available_packet_count() > 0:
			if not _relay(socket, Relay.read_packet(socket)):
				_drop(socket)
				break


func _relay(socket: WebSocketPeer, packet: Dictionary) -> bool:
	var sender: Dictionary = _clients[socket]
	if sender.room.is_empty():
		if packet.size() != 2 or packet.get("type") != "join" or not packet.get("room") is String or not Relay.valid_room(packet.room):
			return false
		for peer: WebSocketPeer in _clients:
			var other: Dictionary = _clients[peer]
			if other.room == packet.room:
				if other.other != null:
					return false
				sender.other = peer
				other.other = socket
				_peer_status(peer)
				break
		sender.room = packet.room
		_peer_status(socket)
		return true
	if sender.other == null or not Relay.allowed(packet, sender.rate):
		return false
	if packet.type == "loot":
		if not sender.loot:
			return false
		sender.loot = false
	elif packet.type == "raid":
		_clients[sender.other].loot = true
	return sender.other.send_text(JSON.stringify(packet)) == OK


func _peer_status(socket: WebSocketPeer) -> void:
	var client: Dictionary = _clients[socket]
	client.until = Time.get_ticks_msec() + 120000
	client.rate.clear()
	client.loot = false
	socket.send_text(JSON.stringify({"type": "pair", "ready": client.other != null}))


func _drop(socket: WebSocketPeer) -> void:
	var other: WebSocketPeer = _clients[socket].other
	if other != null:
		_clients[other].other = null
		_peer_status(other)
	socket.close()
	_clients.erase(socket)


func _exit_tree() -> void:
	for socket: WebSocketPeer in _clients:
		socket.close()
	_server.stop()
