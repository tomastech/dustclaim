class_name Frontier
extends RefCounted

enum Path { RUSH, RELICS, OBSERVATORY, WATCH, PACT, SIEGE }
const FIRST: int = 6
const END: int = 12
const MODES: Array[String] = ["Gold rush", "Relic hunt", "Observatory", "Grid watch", "Convoy pact", "Siege"]
const ROOTS: Array[String] = ["Oris", "Cairn", "Iona", "Nix", "Ada", "Morrow", "Fara", "Kite", "Haven", "Varo", "Tarn", "Sable", "Luce", "Dara", "Mira", "Eos"]
const LANDS: Array[String] = ["Hollow", "Vale", "Drift", "Scar", "Rise", "Deep", "Delta", "Shore", "Spur", "Reach", "Crown", "Fall"]
const CALLS: Array[String] = [
	"The last ferry is still on the pad. Its engines need a full refinery shipment before the tide turns.",
	"The missing convoy hid its flight recorder in three pieces. Some of the voices on it are still alive.",
	"A child's star chart matches the ground beneath us. Find the way home and beam it to the fleet.",
	"The nightside cities are going dark. A steady radar carrier can wake their emergency generators.",
	"Two fleets have half a map each. Open a trade lane and get their navigators talking again.",
	"The watchtower is dark. Power its guns and hold the line. Your first broadcast may draw a counterattack."
]
const EPILOGUES: Array[String] = [
	"The ferry lifts through the dust, heavy with passengers. Its pilot leaves a bearing in the ash.",
	"The final voice on the recorder gives a departure time. The convoy is still out there.",
	"The stars line up. Behind the third marker a dormant transmitter begins calling the fleet.",
	"One by one the city lights come back. A thousand rooftops blink the same set of coordinates.",
	"The maps fit. Tonight both crews sleep under the same flag, with one route left to survey.",
	"The gun crews stand down. A sealed flight plan waits inside the abandoned watchtower."
]
const TRAITS: Array[String] = ["Blue current", "Dry season", "Deep lodes", "Thin crust", "Polar forge", "Solar debt"]
const EFFECTS: Array[String] = [
	"+35 MW at HQ · ore yields 15% less", "+1 CR per ore · 25% less ore",
	"25% more ore · trains 15% slower", "20% faster mining · 20% less ore",
	"25% faster training · −20 MW at HQ", "−25 MW at HQ · +1 CR per ore"
]


static func chart(id: int, sector: int, bots: int) -> Dictionary:
	var biome: int = id - FIRST
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = (sector * 0x9E3779B1 + biome * 0x106689D) & 0x7fffffff
	var seed_value: int = rng.randi_range(1, 2147483646)
	var root: String = ROOTS[rng.randi_range(0, ROOTS.size() - 1)]
	if sector > 1:
		var onset: String = ["Ar", "Cal", "Bel", "Dar", "El", "Fen", "Gil", "Har", "Is", "Jor", "Kas", "Lor", "Mer", "Nor", "Os", "Vel"][seed_value % 16]
		root = onset + ["a", "eo", "in", "en", "ia", "is", "on", "ius", "ora", "ys", "eth", "ea", "us", "iel", "os", "ai"][(seed_value / 16) % 16]
	var name: String = root + " " + LANDS[(sector + biome * 5) % LANDS.size()]
	var path: int = (biome + sector - 1) % MODES.size()
	var trait_id: int = rng.randi_range(0, TRAITS.size() - 1)
	var stock: int = roundi(PlanetRun.RESERVES[biome] * rng.randf_range(0.91, 1.12) * [1.0, 0.75, 1.25, 0.8, 1.0, 1.0][trait_id])
	var price: int = PlanetRun.PRICE[biome] + int(trait_id in [1, 5])
	var rate: int = PlanetRun.YIELD_RATE[biome] + [-15, 0, 0, 20, 0, 0][trait_id]
	var minutes: int = rng.randi_range(9, 12) + (4 if path == Path.SIEGE else 0)
	var quota: int = rng.randi_range(10, 14) * 100
	# A lone crew needs the ore route. Leave two full crawler loads for cargo losses.
	if path == Path.PACT and bots == 0:
		quota = mini(quota, (stock / 100) * 100 - 600)
	var goals: Array[String] = [
		"First to deliver %d ore" % quota if bots else "Deliver %d ore" % quota,
		"Vault + 3 expeditions + 600 ore",
		"Radar + 2 tasks + (5 caches or 3 stars)",
		"Power radar and an outpost for 90 s",
		"2 exports + 600 ore, or %d ore" % (quota + 400) if bots else "Deliver %d ore" % (quota + 400),
		"War · hold 2 turrets + outpost for 120 s"
	]
	var story: String = "The watchtower is dark. Power its guns and hold the line until the fleet arrives." if path == Path.SIEGE and bots == 0 else CALLS[path]
	return {"name": name, "sector": sector, "seed": seed_value, "biome": biome, "path": path, "mode": MODES[path],
		"story": story, "goal": goals[path], "minutes": minutes, "quota": quota, "pact_target": quota + 400, "trait": TRAITS[trait_id],
		"effect": EFFECTS[trait_id], "power": [35, 0, 0, 0, -20, -25][trait_id],
		"factory": [1.0, 1.0, 0.85, 1.0, 1.25, 1.0][trait_id], "price": price, "rate": rate, "stock": stock * (bots + 1),
		"hazard": (biome + rng.randi_range(1, 5)) % FIRST, "tint": Color.from_hsv(fposmod(sector * 0.618034 + biome * 0.278 + rng.randf() * 0.1, 1.0), 0.51, 1.0)}


static func uplink_site(ops: FieldOperations) -> BuildingBase:
	for b: BuildingBase in ops.grid.buildings:
		if b.outpost and b.code == "SilicaRefinery" and b.remaining <= 0 and b.hp > 0 and b.powered:
			return b
	return null


enum Block { NONE, POWER, GUNS, JAMMED, RADAR, OUTPOST }


static func _block(ops: FieldOperations, siege: bool) -> Block:
	if GameState.power_mw < 0:
		return Block.POWER
	if siege:
		if GameState.structures.get("PulseTurret", 0) < 2:
			return Block.GUNS
		if ops.defense.offline("turrets"):
			return Block.JAMMED
	elif not ops.battle.radar():
		return Block.JAMMED if GameState.radar_online else Block.RADAR
	return Block.NONE if uplink_site(ops) else Block.OUTPOST


static func power_ready(ops: FieldOperations, siege: bool) -> bool:
	return _block(ops, siege) == Block.NONE


static func hold_status(ops: FieldOperations, siege: bool) -> String:
	match _block(ops, siege):
		Block.POWER:
			return "%d MW · add tap" % GameState.power_mw
		Block.GUNS:
			return "%d/2 guns" % GameState.structures.get("PulseTurret", 0)
		Block.RADAR:
			return "Need radar"
		Block.JAMMED:
			if siege:
				return "Guns jammed %ds" % ceili(ops.defense.outage)
			var jam: float = ops.defense.outage if ops.defense.offline("radar") else 0.0
			return "Radar jam %ds" % ceili(maxf(jam, ops.battle.blind))
		Block.OUTPOST:
			return "Need outpost"
	return "Uplink live"


static func clock(seconds: float) -> String:
	var s: int = maxi(0, ceili(seconds))
	return "%02d:%02d" % [s / 60, s % 60]
