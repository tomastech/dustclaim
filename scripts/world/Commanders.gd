class_name Commanders
extends RefCounted

enum Mode { FREE, TEAMS, ALLIANCES }

const IPS: Array[String] = ["192.0.2.81", "192.0.2.96", "192.0.2.104", "192.0.2.115", "192.0.2.128", "192.0.2.139", "192.0.2.150"]
const NAMES: Array[String] = ["You", "East", "West", "Flint", "Vesper", "Sol", "Frost", "Moss"]
const COLORS: Array[Color] = [
	Color("78ffe1"), Color("ff715f"), Color("d09dff"), Color("ffbe47"),
	Color("60aeff"), Color("ff7ec1"), Color("e0f6ff"), Color("ace558")
]
const STYLES: Array[String] = ["Commander", "Raider", "Warden", "Prospector", "Flanker", "Siege", "Hunter", "Pioneer"]
const TRAITS: Array[String] = ["Player", "Bold", "Patient", "Greedy", "Cunning", "Relentless", "Opportunistic", "Restless"]

static var truces: Dictionary = {}


static func index(ip: String) -> int:
	if ip.is_empty() or ip == "192.0.2.1":
		return 0
	var slot: int = IPS.find(ip)
	return slot + 1 if slot >= 0 else -1


static func name_of(ip: String) -> String:
	var slot: int = index(ip)
	return NAMES[slot] if slot >= 0 else "Peer"


static func color(ip: String) -> Color:
	var slot: int = index(ip)
	return COLORS[slot] if slot >= 0 else COLORS[1]


static func model(ip: String) -> int:
	return maxi(3, 2 + index(ip))


static func strategy(ip: String) -> String:
	return STYLES[maxi(index(ip), 0)]


static func personality(ip: String) -> String:
	return TRAITS[maxi(index(ip), 0)]


static func team(ip: String) -> int:
	var slot: int = index(ip)
	return GameState.teams[slot] if slot >= 0 and slot < GameState.teams.size() else 0


static func allied(a: String, b: String) -> bool:
	if a == b:
		return true
	var i: int = index(a)
	var j: int = index(b)
	if i < 0 or j < 0 or i > GameState.bot_count or j > GameState.bot_count:
		return false
	if i == j:
		return true
	if GameState.mode == Mode.TEAMS:
		return GameState.teams[i] == GameState.teams[j]
	if GameState.mode == Mode.ALLIANCES:
		return (GameState.pacts[i] & (1 << j)) != 0
	return false


static func _pair(a: String, b: String) -> Vector2i:
	var i: int = index(a)
	var j: int = index(b)
	return Vector2i(mini(i, j), maxi(i, j))


static func mark_truce(a: String, b: String, active: bool) -> void:
	var pair: Vector2i = _pair(a, b)
	if active and pair.x >= 0 and pair.x < pair.y and pair.y <= GameState.bot_count and not allied(a, b):
		truces[pair] = true
	else:
		truces.erase(pair)


static func truce(a: String, b: String) -> bool:
	return not truces.is_empty() and _pair(a, b) in truces


static func peaceful(a: String, b: String) -> bool:
	return (GameState.planets.protected and index(a) >= 0 and index(b) >= 0) or allied(a, b) or truce(a, b)


static func enemy_count() -> int:
	var count: int = 0
	for i: int in GameState.bot_count:
		if not allied("", IPS[i]):
			count += 1
	return count
