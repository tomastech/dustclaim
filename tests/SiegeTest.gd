class_name SiegeTest
extends FrontierTest

@onready var war: CombatUnitAI = ops.battle


func _advance(seconds: float) -> void:
	for i: int in roundi(seconds * 4):
		game.parser._process(0.25)
		game._process(0.25)


func _sortie() -> int:
	var count: int = 0
	for bot: UnitBase in ops.units:
		if war.claim_point(bot) == war.challenge_post and bot.faction == war.challenge_ip:
			count += 1
	return count


func _build_post(post: Vector2i) -> void:
	ops.opening.reset({}, false)
	ops.advisor.set_autoplay(false)
	ops.advisor.set_paused(true)
	assert(ops.forward.reason(post).is_empty())
	ops.blueprint("Outpost")
	ops.place(post)
	for offset: Vector2i in [Vector2i(-5, -1), Vector2i(-5, 2)]:
		assert(ops.grid.place("Foundation", GridBuilder.HQ + offset))
		assert(ops.grid.place("PulseTurret", GridBuilder.HQ + offset))
	assert(ops.grid.place("GeothermalTap", GridBuilder.HQ + Vector2i(-2, 4)))
	assert(GameState.credits == 60)
	ops.speed = 4


func _titan(capture: bool) -> void:
	run.crossed = 3
	assert(GameState.start_game("Kinetix Corp", 173, 336, 7, 1, true, 0, [], [], true, 8))
	assert(run.chart.sector == 4 and run.chart.path == Frontier.Path.SIEGE)
	var post: Vector2i = GridBuilder.HQ + Vector2i(10, 10)
	_build_post(post)
	var point: Vector2 = ops.grid.center(post)
	_advance(13.75)
	var far: String = Commanders.IPS[4]
	assert(war._guards(far).size() >= 2 and war._guards(NetworkSim.EAST).size() == 1)
	assert(war.challenge_ip.is_empty() and war._muster_left > 10)
	assert(GameState.save_game().begins_with("Saved"))
	for step: int in 15:
		_advance(0.25)
		if war.challenge_left > 0:
			break
	assert(war.challenge_ip == NetworkSim.EAST and war.challenge_left > 23)
	_advance(6)
	assert(_sortie() > 0 and war._guards(NetworkSim.EAST).size() >= 1)
	for step: int in 48:
		_advance(0.25)
		if ops.forward.threat_at(point):
			break
	assert(ops.forward.threat_at(point) == NetworkSim.EAST and not run.result)
	if capture:
		game.follow = false
		game.zoom = 18
		game.focus = CombatUnitAI.HOME
		game._process(0)
		await _photo("TitanWarning")
		assert(game.hud.damage_key.visible)
		game.hud.damage_key.pressed.emit()
		assert(game.focus == point)
		game._process(0)
		await _photo("TitanCapture")
		var title: String = "%s CAPTURING   %d%%" % [Commanders.name_of(NetworkSim.EAST).to_upper(), roundi(ops.forward.holds[point].progress * 100)]
		var plate: Vector2 = Vector2(ceilf(game.hud._mono_width[13] * title.length()) + 22, 27)
		var drawn: bool = false
		for i: int in game.hud.tags.size() - 2:
			if game.hud.tags[i].size == plate:
				assert(game.hud.tags[i + 1].end.y <= game.hud.tags[i + 2].position.y)
				drawn = true
		assert(drawn and game.terrain._perimeters.size() == 2)
	# Replay without waiting for East once less than a training cycle remains.
	assert(GameState.load_game().begins_with("Loaded"))
	assert(war._muster_left > 10 and war.challenge_ip.is_empty())
	war._muster_left = 5.0
	war._challenge(1.0)
	assert(war.challenge_ip == far and war.challenge_left == CombatUnitAI.WARNING_TIME)
	run.start(false)
	run.crossed = 0


func _rush() -> void:
	_land(Frontier.Path.SIEGE)
	var post: Vector2i = GridBuilder.HQ + Vector2i(-10, 1)
	_build_post(post)
	_advance(8.0)
	var wait: float = war._muster_left
	assert(run.uplink > 10 and wait > 0 and war.challenge_ip.is_empty())
	assert(GameState.save_game().begins_with("Saved") and GameState.load_game().begins_with("Loaded"))
	assert(is_equal_approx(wait, war._muster_left))
	ops.speed = 4
	_advance(9.0)
	assert(war.challenge_left > 0.0 and war.challenge_post == ops.grid.center(post))
	_advance(6.0)
	assert(_sortie() > 0 and not war.challenge_status())
	var sent: int = _sortie()
	assert(GameState.save_game().begins_with("Saved") and GameState.load_game().begins_with("Loaded"))
	assert(_sortie() == sent and war.challenge_left == 0.0 and war._muster_left == 0.0)


func _unopposed() -> void:
	for bots: int in [0, 2]:
		var id: int = Frontier.FIRST + posmod(Frontier.Path.SIEGE - run.next_sector + 1, 6)
		var mode: int = Commanders.Mode.FREE if bots == 0 else Commanders.Mode.TEAMS
		assert(GameState.start_game("Kinetix Corp", 173, 192, bots, 1, true, mode, [] if bots == 0 else [1, 1, 1], [], true, id))
		assert(Commanders.enemy_count() == 0)
		var grid: GridBuilder = ops.grid
		grid._spawn("SilicaRefinery", GridBuilder.HQ + Vector2i(12, 0), 600, 0, false, true)
		grid._spawn("GeothermalTap", GridBuilder.HQ + Vector2i(6, 0), 600, 0, false)
		for i: int in 2:
			grid._spawn("PulseTurret", GridBuilder.HQ - Vector2i(i * 3, 5), 300, 0, false)
		grid._power()
		assert(Frontier.power_ready(ops, true))
		war.tick(0.05)
		assert(war.challenge_left == 0 and war.challenge_ip.is_empty() and war._muster_left == 0)


func _checkpoint() -> void:
	run.crossed = 2
	_land(Frontier.Path.SIEGE)
	ops.speed = 1
	ops.advisor.set_autoplay(true)
	for i: int in 1200:
		_advance(0.25)
		if war.challenge_left > 0.0:
			break
	assert(war.challenge_left > 23.7 and war.challenge_ip == NetworkSim.EAST and war.peace_left() > 0)
	assert(_sortie() == 0 and war.challenge_post == Frontier.uplink_site(ops).world_pos)
	_advance(6.0)
	assert(GameState.save_game().begins_with("Saved"))
	var state: Dictionary = war.snapshot().duplicate(true)
	state.challenge.left = 25
	assert(not war.valid(state))
	state.challenge.left = 15
	state.challenge.ip = "peer"
	assert(not war.valid(state))
	state.challenge.ip = NetworkSim.EAST
	state.challenge.post = []
	assert(not war.valid(state))
	state.erase("challenge")
	assert(war.valid(state))
	war.reset(state)
	assert(war.challenge_left == 0.0 and war.challenge_ip == "")


func _replay(speed: int, mode: int) -> void:
	assert(GameState.load_game().begins_with("Loaded"))
	assert(war.challenge_left > 17.7 and war.challenge_ip == NetworkSim.EAST)
	ops.advisor.set_autoplay(mode == 2)
	ops.advisor.set_paused(mode == 0)
	ops.speed = speed
	var before: float = war.challenge_left
	var point: Vector2 = war.challenge_post
	ops.paused = true
	game._process(0.2)
	assert(war.challenge_left == before)
	ops.paused = false
	var wall: float = 0.0
	while war.challenge_left > 0.0 and wall < 19:
		assert(_sortie() == 0)
		game._process(1.0 / 60)
		wall += 1.0 / 60
	assert(wall >= before / speed - 0.00001 and wall < before / speed + 0.017)
	assert(_sortie() > 0 and war._guards(NetworkSim.EAST).size() >= 1)
	assert(war.challenge_post == point and war.peace_left() > 0)
	assert(war.challenge_status().is_empty())
	PactChange.set_truce(ops, "", NetworkSim.EAST, true)
	assert(_sortie() == 0 and war.challenge_status().is_empty())


func _peace() -> void:
	assert(GameState.load_game().begins_with("Loaded"))
	PactChange.set_truce(ops, "", NetworkSim.EAST, true)
	war.tick(0.05)
	assert(war.challenge_ip == "" and war.challenge_left == 0)
	PactChange.set_truce(ops, "", NetworkSim.EAST, false)
	war.tick(0.05)
	assert(war.challenge_left == 0 and _sortie() == 0)
	assert(GameState.load_game().begins_with("Loaded"))
	war._wave_gap = 10
	war._challenge(24)
	assert(war.challenge_ip == "" and war.challenge_left == 0)


func _field(capture: bool) -> void:
	assert(GameState.load_game().begins_with("Loaded"))
	ops.advisor.set_autoplay(true)
	ops.speed = 1
	var point: Vector2 = war.challenge_post
	if capture:
		ops.select_unit(game.rover)
		game.follow = false
		game.zoom = 35
		game._process(0)
		await _photo("Warning")
		assert(game.hud.uplink_key.visible)
		game.hud.uplink_key.pressed.emit()
		assert(game.focus == point and ops.unit == game.rover and ops.speed == 1)
		await _photo("Reinforce")
		game.hud.world.open()
		await _photo("Charter")
		game.hud.world.hide()
	var seen: bool = false
	var outage: bool = false
	for i: int in 1300:
		var old: float = run.uplink
		_advance(0.25)
		if not seen and war.challenge_left == 0 and war.challenge_status():
			seen = true
			if capture:
				await _photo("Contact")
		if not outage and run.uplink < old:
			outage = true
			if capture:
				await _photo("Outage")
		if run.result:
			break
	print("Siege / ", run.title, " / visible contact ", seen, " / interrupted ", outage, " / ", run.result, " at ", run.elapsed)
	assert(seen and outage and run.secured and war.challenge_left == 0 and war.challenge_status().is_empty())


func _ready() -> void:
	if FileAccess.file_exists(GameState.SAVE_PATH) or FileAccess.file_exists(PlanetRun.PROFILE):
		get_tree().quit(1)
		return
	game.set_process(false)
	game.parser.set_process(false)
	AudioSynth.muted = true
	await _titan("--capture" in OS.get_cmdline_user_args())
	_rush()
	_checkpoint()
	for speed: int in [1, 4]:
		for mode: int in 3:
			_replay(speed, mode)
	_peace()
	await _field("--capture" in OS.get_cmdline_user_args())
	_unopposed()
	print("Titan arrival and fallback, Siege warning, reserve, truce, checkpoint, all control modes and Full Auto defense passed")
	get_tree().quit(0)
