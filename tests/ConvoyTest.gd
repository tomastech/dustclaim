class_name ConvoyTest
extends Node

const WEST: String = NetworkSim.WEST
const EAST: String = NetworkSim.EAST

@onready var game: RelayField = $TacticalWorld
@onready var ops: FieldOperations = game.ops


func _start() -> ConvoyFleet:
	assert(GameState.start_game("Kinetix Corp", 173, 192, 2, 1))
	ops.advisor.set_paused(true)
	return ops.convoys


func _wait(seconds: int) -> void:
	for step: int in seconds * 10:
		game._process(0.1)


func _roads(fleet: ConvoyFleet, ship: FreightConvoy) -> void:
	var mesh: NavigationMesh = game.get_node("Navigation").navigation_mesh
	var waypoint: Vector2 = ship.pos.lerp(ship.path[0], 0.5)
	var dock: Vector2 = ship.path[-1]
	game._rebuild_grid()
	assert(game.get_node("Navigation").navigation_mesh == mesh)
	ship.path.insert(0, waypoint)
	# Check the same obstruction as both a waypoint and an interior point on a long leg.
	game.navigation.set_point_solid(Vector2i(waypoint.round()))
	assert(not game.path_open(ship.pos, ship.path))
	ship.path.remove_at(0)
	assert(not game.path_open(ship.pos, ship.path))
	fleet.reroute()
	assert(ship.path[-1] == dock and game.path_open(ship.pos, ship.path))
	game.navigation.set_point_solid(Vector2i(dock))
	fleet.reroute()
	assert(ship.path[-1] != dock and game.path_open(ship.pos, ship.path))
	game._rebuild_grid()
	assert(ship.path[-1] == dock and game.path_open(ship.pos, ship.path))


func _contact(outcome: String) -> bool:
	var fleet: ConvoyFleet = _start()
	var incoming: bool = outcome == "delivery"
	assert(ops.diplomacy._settle(WEST, "" if incoming else EAST, "sell", 200))
	var ship: FreightConvoy = fleet.ships[0]
	var unseen: Vector2 = ship.pos
	ship.pos = CombatUnitAI.RALLY
	ship.path = PackedVector2Array([ship.pos + Vector2(12, 0)])
	ship.heading = -PI / 2.0
	ship.speed = FreightConvoy.CRUISE
	ship.show()
	var gun: UnitBase = ops.spawn("BastionTank", ship.pos + Vector2(-6, 4), EAST if incoming else "")
	gun.face(ship.pos - gun.pos, 1.0)
	ops.vision.refresh()
	game.follow = false
	game.focus = ship.pos
	game._camera(0.0)
	fleet._assign(gun, ship, false, false)
	fleet.fight(gun, 0.05)
	var shot: Dictionary = ops.battle.shots[-1]
	var hit: Dictionary = ops.battle.reactions[-1]
	var mark: Vector3 = ops.history.scars[-1]
	ship.advance(0.1)
	ops.battle._advance_shots(0.1)
	assert(hit.point == ship.pos and hit.origin == shot.contact and hit.attacker == gun.pos)
	assert(ops.history.scars[-1] == mark and Vector2(mark.x, mark.z) != ship.pos)
	AudioSynth._next_play.erase("armor")
	AudioSynth._armor_quiet_until = 0
	if incoming:
		AudioSynth.muted = false
		ops.battle.play_contact()
		AudioSynth.muted = true
		ship.path.clear()
		fleet.tick(0.0)
		assert(fleet.ships.is_empty() and ops.diplomacy.has_license("", WEST))
	elif outcome == "loss":
		ship.hp = 1.0
		gun.cooldown = 0.0
		fleet.fight(gun, 1.0)
		assert(fleet.ships.is_empty() and shot.target == null)
	else:
		ship.pos = unseen
		assert(not ops.vision.sees(unseen))
	ops.battle._advance_shots(0.0)
	AudioSynth.muted = false
	ops.battle.play_contact()
	AudioSynth.muted = true
	assert(AudioSynth._next_play.has("armor") == incoming and hit not in ops.battle.reactions)
	if outcome == "loss":
		var blast: Dictionary = ops.battle.reactions[-1]
		return blast.destroyed and blast.point == ship.pos and not blast.has("victim") and shot.contact == blast.origin
	return ops.battle.reactions.is_empty() and ops.battle.shots.is_empty()


func _ready() -> void:
	get_tree().quit(1)
	if FileAccess.file_exists(GameState.SAVE_PATH) or FileAccess.file_exists(GameState.SAVE_PATH + ".tmp"):
		push_error("Checkpoint exists. Use an empty test directory.")
		return
	AudioSynth.muted = true
	var fleet: ConvoyFleet = _start()
	var money: int = GameState.credits
	var funds: int = ops.battle.rivals[WEST].credits
	assert(ops.diplomacy.negotiate(WEST, "sell", 200))
	assert(fleet.ships.size() == 1 and GameState.credits == money and ops.battle.rivals[WEST].credits == funds - 200)
	var ship: FreightConvoy = fleet.ships[0]
	var location: Vector2 = ship.pos
	assert(ship.visible and ship.cargo == "tech" and ship.path.size() > 0 and not fleet.can_raid(ship))
	_roads(fleet, ship)
	assert(fleet.order(ship) and fleet.escorts(ship) == 1)
	_wait(3)
	assert(location.distance_to(ship.pos) > 5.0 and fleet.assigned(game.rover))
	location = ship.pos
	assert(GameState.save_game().begins_with("Saved") and GameState.load_game().begins_with("Loaded"))
	fleet = ops.convoys
	ship = fleet.ships[0]
	assert(ship.pos.distance_to(location) < 0.1 and ship.price == 200 and fleet.escorts(ship) == 1)
	ops.select_unit(game.rover)
	ops.move_selected(CombatUnitAI.RALLY)
	_wait(1)
	assert(not fleet.assigned(game.rover) and game.rover.state != "ESCORT")
	assert(GameState.credits == money and not ops.diplomacy.has_license(WEST, ""))
	for i: int in 1600:
		game._process(0.1)
		if fleet.ships.is_empty():
			break
	assert(fleet.ships.is_empty() and GameState.credits == money + 200 and ops.diplomacy.has_license(WEST, ""))
	assert(ops.diplomacy.trust(WEST) >= 57)

	fleet = _start()
	assert(ops.diplomacy.negotiate(WEST, "supply", 120))
	assert(fleet.partners("") == 1 and fleet.ships.is_empty())
	for site: Dictionary in ops.industry.sites:
		site.remaining = 0.0
	GameState.raw_silica = 80
	fleet.tick(0.1)
	assert(GameState.raw_silica == 40 and fleet.ships.size() == 1 and fleet.route(WEST).wait > 89)
	assert(ops.battle.rivals[WEST].credits == funds - 120 and GameState.credits == money)
	var broken: Dictionary = ops.snapshot()
	broken.convoys.ships[0].price = 5000
	assert(not ops.valid(broken))
	broken = ops.snapshot()
	broken.convoys.routes[0].buyer = ""
	assert(not ops.valid(broken))
	for step: int in 1800:
		fleet.tick(0.1)
		if GameState.raw_silica == 0:
			break
	assert(GameState.credits == money + 120 and fleet.ships.size() == 1 and fleet.ships[0].serial == 2)
	fleet.cancel_route(WEST)
	assert(fleet.routes.is_empty() and fleet.ships.size() == 1)
	for step: int in 1800:
		fleet.tick(0.1)
	assert(GameState.credits == money + 240 and fleet.ships.is_empty())

	fleet = _start()
	assert(ops.diplomacy._settle(WEST, EAST, "sell", 200))
	ship = fleet.ships[0]
	assert(not ship.visible and not fleet.order(ship))
	for i: int in 3:
		var patrol: UnitBase = ops.spawn("VanguardRover", ship.pos, WEST)
		patrol.patrol = i
	fleet._detail(ship, WEST, true)
	assert(fleet.escorts(ship) == 0)
	var extra: UnitBase = ops.spawn("VanguardRover", ship.pos, WEST)
	extra.patrol = 0
	fleet._detail(ship, WEST, true)
	assert(fleet.escorts(ship) == 1 and ops.battle._guard_count(WEST) == 3)
	for bot: UnitBase in ops.units:
		bot.pos = ship.pos + Vector2(1, 0)
		bot.align()
	ops.vision.refresh()
	fleet.tick(0.05)
	ops.select_army()
	assert(ship.visible and fleet.can_raid(ship))
	PactChange.set_truce(ops, EAST, "", true)
	assert(not fleet.order(ship))
	PactChange.set_truce(ops, EAST, "", false)
	assert(fleet.order(ship))
	for step: int in 250:
		game._process(0.05)
		if fleet.ships.is_empty():
			break
	assert(fleet.ships.is_empty() and ops.diplomacy.has_license("", WEST))
	assert(not ops.diplomacy.has_license(EAST, WEST) and ops.battle.rivals[EAST].credits == funds)
	assert(ops.diplomacy.trust(EAST) <= 17 and ops.diplomacy.trust(WEST) <= 17)
	assert(ops.diplomacy.cooldown(WEST) > 0 and not ops.diplomacy.propose(EAST))

	fleet = _start()
	assert(ops.diplomacy.negotiate(WEST, "sell", 200))
	ship = fleet.ships[0]
	var guard: UnitBase = ops.spawn("VanguardRover", ship.pos, "")
	var pirate: UnitBase = ops.spawn("VanguardRover", ship.pos + Vector2(2, 0), EAST)
	pirate.patrol = 1
	ops.battle._opening = 0.0
	ops.advisor.set_paused(false)
	fleet.tick(0.1)
	assert(pirate.state == "INTERCEPT" and fleet.escorts(ship) > 0)
	ops.select_unit(guard)
	assert(fleet.order(ship))
	for step: int in 40:
		game._process(0.05)
	assert(pirate.hp < pirate.maximum and ship.hp < 200)
	assert(ops.diplomacy.trust(WEST, EAST) < 50 and ops.diplomacy.trust("", EAST) < 50)
	assert(ops.valid(ops.snapshot()))
	for outcome: String in ["delivery", "fog", "loss"]:
		assert(_contact(outcome))
	assert(DirAccess.remove_absolute(GameState.SAVE_PATH) == OK)
	print("Freight movement, escrow, saves, repeated shipments, escorts, interception, protection and piracy passed")
	get_tree().quit(0)
