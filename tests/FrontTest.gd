class_name FrontTest
extends Node

@onready var game: RelayField = $Main
@onready var ops: FieldOperations = game.ops
@onready var war: CombatUnitAI = ops.battle


func _run(seconds: int) -> void:
	for frame: int in range(seconds * 20):
		game._process(0.05)


func _ready() -> void:
	get_tree().quit(1)
	AudioSynth.muted = true
	ops.advisor.set_paused(true)
	var east: String = NetworkSim.EAST
	var west: String = NetworkSim.WEST
	var base: Vector2 = CombatUnitAI.BASES[east]
	var site: Dictionary = ops.industry._site(east, "SilicaRefinery")
	assert(not site.model.visible and ops.site_at(site.pos, Vector2.INF).is_empty())
	var origin: Vector2 = game.rover.pos
	var survey: Vector2 = Vector2(32, 34)
	var coverage: int = ops.vision.coverage()
	var key: InputEventKey = InputEventKey.new()
	key.pressed = true
	key.keycode = KEY_G
	game._unhandled_input(key)
	assert(ops.squad.armed == "SCOUT")
	game._click(game.hud._map(survey), false)
	assert(game.rover.state == "SCOUT")
	_run(1)
	var sortie: Dictionary = JSON.parse_string(JSON.stringify(ops.snapshot()))
	assert(ops.valid(sortie))
	ops.reset(sortie)
	assert(game.rover.state == "SCOUT" and game.rover.scout_origin == origin)
	sortie.units[0].scout[2] = 900
	assert(not ops.valid(sortie))
	_run(25)
	assert(game.rover.pos.distance_to(origin) <= 1.0 and game.rover.path.is_empty())
	assert(ops.vision.coverage() > coverage and ops.vision.explored(survey) and not ops.vision.sees(survey))
	var guard: UnitBase = war._guards(east)[0]
	assert(not ops.spotted(guard) and not guard.rig.visible)
	assert(ops.under_cursor(ops.bot_pixel(guard), true) == null)
	war.reveal(east)
	assert(not war.rendered[east].visible and not ops.vision.sees(base))
	var saved: Dictionary = JSON.parse_string(JSON.stringify(ops.snapshot()))
	assert(ops.valid(saved))
	ops.reset(saved)
	assert(ops.vision.explored(survey) and not war.rendered[east].visible)
	saved.units[-1].patrol = 12
	assert(not ops.valid(saved))
	saved.units[-1].patrol = -1
	saved.erase("industry")
	saved.erase("vision")
	assert(ops.valid(saved))

	game.parser.submit("new 1 173 classic confirm")
	ops.advisor.set_paused(true)
	site = ops.industry._site(east, "SilicaRefinery")
	var scout: UnitBase = ops.spawn("VanguardRover", game._nearest(site.pos + site.pos.direction_to(base) * 7.0))
	_run(1)
	assert(east in war.revealed and war.rendered[east].visible and site.seen and site.model.visible)
	ops.select_unit(scout)
	game._click(game.hud._map(site.pos), true)
	assert(scout.state == "SIEGE")
	_run(2)
	assert(site.hp < site.maximum)
	ops.destroy(scout, "Scout lost")
	_run(1)
	assert(not war.rendered[east].visible and not site.model.visible and ops.vision.explored(base))
	assert(ops.site_at(site.pos, Vector2.INF).is_empty())
	origin = game._nearest(base + base.direction_to(CombatUnitAI.HOME) * 55.0)
	game.rover.pos = origin
	GameState.rover = origin
	game.rover.align()
	ops.select_unit(game.rover)
	game.hud.arm("SCOUT")
	game._click(game.hud._map(base), false)
	assert(game.rover.state == "SCOUT")
	var withdrew: bool = false
	for frame: int in range(500):
		game._process(0.05)
		if game.rover.state == "RETURN" and game.rover.pos.distance_to(base) > 12:
			withdrew = true
	assert(withdrew and game.rover.pos.distance_to(origin) < 1.0)

	game.parser.submit("new 1 173 classic confirm")
	ops.advisor.set_paused(true)
	assert(war.peace_left() == 360.0)
	ops.select_army()
	ops.move_selected(Vector2(19, 44))
	_run(5)
	var sentry: UnitBase = war._guards(east)[0]
	var start: Vector2 = sentry.pos
	var remaining: float = war.peace_left()
	ops.paused = true
	_run(5)
	assert(sentry.pos == start and war.turn == 0 and war.peace_left() == remaining)
	ops.paused = false
	_run(5)
	assert(sentry.pos.distance_to(start) > 5 and sentry.state == "PATROL")
	assert(sentry.travel(base, "EXPLORE") and sentry not in war._guards(east))
	sentry.path.clear()
	war.combat(sentry, 0.05)
	assert(sentry in war._guards(east) and sentry.state == "PATROL")
	war.tick(war.peace_left() - 0.25)
	assert(is_equal_approx(war.peace_left(), 0.25))
	saved = JSON.parse_string(JSON.stringify(ops.snapshot()))
	assert(ops.valid(saved))
	ops.reset(saved)
	assert(is_equal_approx(war.peace_left(), 0.25))
	saved.battle.opening = -1.0
	assert(not ops.valid(saved))
	saved.battle.erase("opening")
	saved.battle.erase("wave_gap")
	saved.battle.rivals[east].wave = 78.0
	assert(ops.valid(saved))
	war.tick(60.0)
	assert(war.peace_left() == 0.0)
	for ip: String in CombatUnitAI.BASES:
		war._decision(ip, {"target_ip": NetworkSim.home_ip, "action": "launch_raid"})
		war._decision(ip, {"target_ip": NetworkSim.home_ip, "action": "hack_and_scrub"})
		assert(not war._guards(ip).is_empty() and war.blind == 0.0)
	sentry = war._guards(east)[0]
	var second: UnitBase = war._guards(west)[0]
	war.tick(0.25)
	assert(sentry.state == "ATTACK" and second.state == "PATROL")
	war._decision(west, {"target_ip": NetworkSim.home_ip, "action": "launch_raid"})
	war.tick(CombatUnitAI.STAGGER - 0.25)
	assert(second.state == "PATROL")
	war.tick(0.25)
	assert(second.state == "ATTACK")
	var seen: bool = false
	var returned: bool = false
	for frame: int in range(1400):
		game._process(0.05)
		seen = seen or ops.spotted(sentry)
		if sentry.patrol >= 0 and sentry.pos.distance_to(CombatUnitAI.HOME) <= 12.0 and sentry.state == "PATROL":
			returned = true
			break
	assert(seen and returned)
	assert(GameState.credits < GameState.STARTING_CREDITS and ops.valid(JSON.parse_string(JSON.stringify(ops.snapshot()))))
	print("Scouting, fog, siege, patrols, two live assaults and withdrawal passed")
	get_tree().quit(0)
