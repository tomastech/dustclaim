class_name FrontierTest
extends Node

@onready var game: RelayField = $TacticalWorld
@onready var ops: FieldOperations = game.ops
@onready var run: PlanetRun = GameState.planets


func _charts() -> void:
	var seeds: Dictionary = {}
	for sector: int in range(1, 1001):
		var modes: int = 0
		for id: int in range(6, 12):
			var info: Dictionary = Frontier.chart(id, sector, 2)
			assert(info == Frontier.chart(id, sector, 2) and info.name.length() <= 14)
			assert(not seeds.has(info.seed) and info.hazard in range(6) and info.stock > 4000)
			var solo: Dictionary = Frontier.chart(id, sector, 0)
			assert(solo.seed == info.seed and solo.name == info.name and solo.stock * 3 == info.stock and solo.hazard == info.hazard)
			if solo.path == Frontier.Path.PACT:
				var target: int = solo.quota + 400
				assert(target == solo.pact_target and target <= solo.stock - 200 and target >= 1000)
				assert(info.pact_target == info.quota + 400 and info.quota in range(1000, 1401, 100))
				assert(solo.goal == "Deliver %d ore" % target and info.goal.ends_with("%d ore" % (info.quota + 400)))
			elif solo.path == Frontier.Path.RUSH:
				assert(solo.quota < solo.stock)
			seeds[info.seed] = true
			modes |= 1 << int(info.path)
		assert(modes == 63)
	for sector: int in [4, 160]:
		var solo: Dictionary = Frontier.chart(7, sector, 0)
		var contested: Dictionary = Frontier.chart(7, sector, 2)
		assert(solo.stock == (1790 if sector == 4 else 1580) and contested.pact_target == 1800)


func _decks() -> void:
	var expedition: PlanetRun = PlanetRun.new()
	var previous: int = -1
	var first: Array[int] = []
	for cycle: int in 125:
		var deck: Array[int] = []
		for slot: int in 8:
			var sector: int = cycle * 8 + slot + 1
			var tape: int = FrontierDispatch.deal(sector)
			assert(tape in range(8) and tape != previous and tape not in deck)
			for id: int in range(Frontier.FIRST, Frontier.END):
				expedition.start(true, id, sector)
				assert(expedition.tape == tape)
			deck.append(tape)
			previous = tape
		if cycle == 0:
			first = deck
		elif cycle == 1:
			assert(deck != first)


func _land(path: int, bots: int = 2) -> void:
	var id: int = 6 + posmod(path - run.next_sector + 1, 6)
	var info: Dictionary = Frontier.chart(id, run.next_sector, bots)
	assert(GameState.start_game("Kinetix Corp", 173, 192, bots, 1, true, 0, [], [], true, id))
	assert(run.frontier and run.chart == info and info.path == path and GameState.world_seed == info.seed)
	assert(run.title == info.name and run.limit == info.stock and run.ore_value == info.price)
	assert(GameState.power_mw == 50 + info.power + (25 if run.rank >= 5 else 0))
	assert(ops.events._climate == info.hazard and ops.events._world == run.biome)
	assert(run.valid(run.snapshot(), bots))


func _cargo(slot: String) -> void:
	var amount: int = run.chart.quota
	for i: int in ops.patches.size():
		var extracted: int = int(ops.extract_ore(i, amount))
		run.deliver(slot, extracted)
		amount -= extracted
		if amount == 0:
			break
	assert(amount == 0)
	run.tick(ops, 0.1)


func _travel() -> void:
	_land(Frontier.Path.RUSH)
	var name: String = run.title
	var story: Array = game.dispatch._tape()
	assert(run.progress(ops).ends_with(" · tied"))
	run.tick(ops, 40.0)
	assert(game.dispatch.pending() == 0)
	game.dispatch.open_prompt()
	assert(game.dispatch.opened and game.dispatch.pick(1) and not game.dispatch.pick(0))
	game._choose_destination(7)
	assert(run.planned == 7 and GameState.save_game().begins_with("Saved"))
	var invalid: Dictionary = run.snapshot()
	invalid.frontier.tape = FrontierDispatch.TAPES.size()
	assert(not run.valid(invalid, 2))
	invalid.frontier.tape = run.tape
	invalid.frontier.choices = 7
	assert(not run.valid(invalid, 2))
	invalid.frontier.choices = 6
	assert(not run.valid(invalid, 2))
	invalid.frontier.elapsed = INF
	assert(not run.valid(invalid, 2))
	ops.advisor.set_autoplay(true)
	run.tick(ops, 105.0)
	assert(game.dispatch.pending() == 1)
	ops.advisor.set_paused(true)
	game.dispatch.advance(25)
	assert(run.choices == 2)
	ops.advisor.set_paused(false)
	game.dispatch.advance(21)
	assert(run.choices in [6, 10] and game.dispatch.pending() < 0)
	var manual: Dictionary = game.dispatch.receipt(0)
	var automatic: Dictionary = game.dispatch.receipt(1)
	assert(manual.author == "YOU" and automatic.author == "AEGIS" and run.voyage.is_empty())
	_cargo("")
	assert(run.secured and run.saved and run.chain == 1 and run.seals == 1)
	assert(run.voyage.size() == 1)
	var record: Dictionary = run.voyage.front().duplicate(true)
	assert(record.number == 1 and record.sector == 1 and record.biome == run.biome and record.bots == 2)
	assert(record.tape == run.tape and record.choices == run.choices and record.elapsed == 145)
	assert(record.award == run.award and record.result == run.result and record.crew == -1)
	assert(record.progress.ends_with("%d ahead" % run.chart.quota))
	var xp: int = run.xp
	var career: PlanetRun = PlanetRun.new()
	career.read_profile()
	assert(career.profile_ok and career.xp == xp and career.seals == 1 and career.next_sector == 2)
	var expected: String = run.destination_name(7)
	var atlas: PlanetAtlas = game.hud.world
	atlas.open()
	atlas._press("radio")
	assert(atlas.radio and atlas.log_page == 0 and atlas.past.is_empty())
	game._process(26)
	assert(run.title == name and game.transfer_left == 25.0)
	atlas._press("radio")
	atlas._press("cruise")
	game._process(26)
	assert(run.title == name)
	atlas._press("cruise")
	ops.paused = true
	game._process(26)
	assert(run.title == name)
	ops.paused = false
	game._process(26)
	assert(run.title == expected and ops.advisor.autoplay and run.chart.sector == 2 and run.choices == 0)
	atlas.open()
	atlas._press("radio")
	assert(atlas.radio and atlas.log_page == 1 and atlas.past.size() == 1 and atlas.past[0] == record)
	assert(atlas.archived_chart.name == name and run.title == expected)
	var click: InputEventMouseButton = InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	click.position = atlas.field.get_center()
	atlas._gui_input(click)
	assert(atlas.visible and atlas.log_page == 1)
	atlas._press("newer")
	assert(atlas.log_page == 0)
	atlas._press("older")
	assert(atlas.log_page == 1)
	atlas.hide()
	assert(career.voyage.size() == 1 and game.dispatch.receipt(0, career.voyage[0]) == manual)
	assert(game.dispatch.receipt(1, career.voyage[0]) == automatic)
	var restored: String = GameState.load_game()
	assert(restored.begins_with("Loaded"), restored)
	assert(run.title == name and run.planned == 7 and run.choices == 2 and run.elapsed == 40)
	assert(game.dispatch._tape() == story)
	assert(game.dispatch.receipt(0).author == "YOU" and game.dispatch.receipt(1).is_empty())
	_cargo("")
	assert(run.award == 0 and run.xp == xp and run.chain == 1)
	assert(run.voyage.size() == 1 and run.voyage[0] == record)


func _hold_deadlines() -> void:
	for cutoff: int in 3:
		for margin: float in [-0.001, 0.0, 0.001]:
			var test: PlanetRun = PlanetRun.new()
			test.start(true, Frontier.FIRST + run.biome, run.chart.sector)
			test.completed = test.number
			test.uplink = test.hold_target() - 0.123 - margin
			# Charter, grace and simultaneous cutoffs all fall within the third step.
			test.elapsed = test.chart.minutes * 60 - (45.0 if cutoff == 1 else 0.123)
			if cutoff != 0:
				test.remaining = 0.0
				test.grace = 0.123
			assert(is_equal_approx(test.effective_left, 0.123))
			for step: int in 3:
				test.tick(ops, 0.05)
			assert(test.secured == (margin <= 0.0) and test.result != "")
			assert(is_equal_approx(test.uplink, test.hold_target() - maxf(margin, 0.0)))


func _modes() -> void:
	_land(Frontier.Path.RELICS)
	ops.events.completed = 1
	run.tick(ops, 1)
	assert(run.result.is_empty())
	game.terminal.stage = 3
	run.tick(ops, 1)
	assert(not run.secured)
	ops.events.completed = 3
	_cargo("")
	assert(run.secured)
	_land(Frontier.Path.OBSERVATORY)
	ops.events.completed = 2
	for i: int in 5:
		ops.expedition.owners[i] = ""
	run.tick(ops, 1)
	assert(not run.secured)
	ops.grid._spawn("GeothermalTap", GridBuilder.HQ + Vector2i.RIGHT * 6, 600, 0, false)
	ops.grid._spawn("RadarArray", GridBuilder.HQ + Vector2i.DOWN * 7, 400, 0, false)
	ops.grid._power()
	run.tick(ops, 1)
	assert(run.secured)
	for path: int in [Frontier.Path.WATCH, Frontier.Path.SIEGE]:
		_land(path)
		var siege: bool = path == Frontier.Path.SIEGE
		assert(run.holding_grid and run.hold_target() == (120 if siege else 90))
		assert(Frontier.hold_status(ops, siege) == ("0/2 guns" if siege else "Need radar"))
		var grid: GridBuilder = ops.grid
		var post: BuildingBase = grid._spawn("SilicaRefinery", GridBuilder.HQ + Vector2i.LEFT * 7, 600, 0, false, true)
		grid._spawn("GeothermalTap", GridBuilder.HQ + Vector2i.RIGHT * 6, 600, 0, false)
		grid._spawn("RadarArray", GridBuilder.HQ + Vector2i.DOWN * 7, 400, 0, false)
		grid._power()
		if path == Frontier.Path.SIEGE:
			assert(run.open_conflict and not Frontier.power_ready(ops, true))
			for i: int in 2:
				grid._spawn("PulseTurret", GridBuilder.HQ - Vector2i(i * 3, 5), 300, 0, false)
			grid._power()
		else:
			ops.battle.blind = 4
			assert(not Frontier.power_ready(ops, false) and "Radar jam 4s" in run.progress(ops))
			ops.battle.blind = 0
		post.powered = false
		assert(not Frontier.uplink_site(ops) and "Need outpost" in run.progress(ops))
		post.powered = true
		assert(Frontier.uplink_site(ops) == post)
		ops.defense.kind = "turrets" if siege else "radar"
		ops.defense.outage = 17.5
		assert(not Frontier.power_ready(ops, siege) and "18s" in run.progress(ops))
		ops.defense.kind = ""
		ops.defense.outage = 0.0
		assert("Uplink live" in run.progress(ops))
		_hold_deadlines()
		run.tick(ops, 60)
		assert(run.uplink == 60 and run.result.is_empty())
		GameState.structures.GeothermalTap = 0
		run.tick(ops, 10)
		assert(run.uplink == 55 and "add tap" in run.progress(ops))
		grid._power()
		run.tick(ops, 65)
		assert(run.secured)
	_land(Frontier.Path.PACT)
	var ship: FreightConvoy = FreightConvoy.new()
	ship.sender = NetworkSim.WEST
	ship.receiver = ""
	ship.cargo = "silica"
	ops.diplomacy.delivered(ship)
	run.tick(ops, 1)
	assert(run.freight == 0 and not run.secured)
	ship.sender = ""
	ship.receiver = NetworkSim.WEST
	ops.diplomacy.delivered(ship)
	assert(run.freight == 1)
	ops.diplomacy.delivered(ship)
	ship.free()
	run.tick(ops, 1)
	assert(run.freight == 2 and not run.secured)
	_cargo("")
	assert(run.secured and run.seals == 63 and run.best_chain == 6)
	_land(Frontier.Path.RUSH)
	var base_power: int = GameState.power_mw
	game.hud.world.open()
	game.hud.world._press("crew3")
	game.hud.world._press("call")
	assert(run.crew == Frontier.Path.WATCH and GameState.power_mw == base_power + 45)
	assert(not game.dispatch.call_crew(0))
	assert(GameState.save_game().begins_with("Saved"))
	run.crew = -1
	assert(GameState.load_game().begins_with("Loaded"))
	assert(GameState.power_mw == base_power + 45 and not game.dispatch.call_crew(5))
	var invalid: Dictionary = run.snapshot()
	invalid.frontier.crew = 6
	assert(not run.valid(invalid, 2))
	run.deliver("", 723)
	run.deliver(NetworkSim.EAST, 900)
	assert(run.progress(ops).ends_with("177 behind"))
	_cargo(NetworkSim.WEST)
	assert(run.voyage[-1].progress.ends_with("%d behind" % (run.chart.quota - 723)))
	assert(run.result == "Rival claim" and run.chain == 0 and run.best_chain == 6)
	_land(Frontier.Path.PACT, 0)
	var goal: int = run.chart.pact_target
	assert(run.progress(ops) == "Ore 0/%d" % goal)
	run.deliver("", goal - 1)
	assert(not run._achieved(ops, 0.1))
	run.deliver("", 1)
	assert(run._achieved(ops, 0.1))
	_land(Frontier.Path.PACT, 0)
	ops.advisor.set_autoplay(true)
	game.hud.world.open()
	run.tick(ops, 75.0)
	game.dispatch.advance(1.0)
	assert(run.crew < 0)
	game.hud.world.hide()
	game.dispatch.advance(1.0)
	assert(run.crew >= 0)
	run.tick(ops, 999)
	assert(run.result == "Window closed" and not run.secured)
	game.next_planet(0)
	assert(not run.frontier and run.biome == 0 and run.title == "Kharos IV")


func _read_profile(data: Dictionary) -> PlanetRun:
	assert(GameState.write_local(PlanetRun.PROFILE, JSON.stringify(data)))
	var career: PlanetRun = PlanetRun.new()
	career.read_profile()
	return career


func _flight_log() -> void:
	var before: Array[Dictionary] = run.voyage.duplicate(true)
	assert(before.size() == 8 and before[-2].crew == Frontier.Path.WATCH and before[-2].result == "Rival claim")
	run.remaining = 0
	run.tick(ops, 61.0)
	assert(run.result == "Seams depleted" and run.saved and run.voyage == before)
	# Find a solo dispatch that awards ore, then offers to share intel or sell it.
	for i: int in 9:
		assert(GameState.start_game("Kinetix Corp", 173, 192, 0, 1, true, 0, [], [], true, 10))
		if run.tape in [0, 3, 5, 7]:
			break
	assert(run.voyage == before)
	run.tick(ops, 41)
	assert(game.dispatch.pick(0 if run.tape in [0, 3] else 1))
	run.tick(ops, 105)
	assert(game.dispatch.pick(0))
	var ore: Dictionary = game.dispatch.receipt(0)
	var intel: Dictionary = game.dispatch.receipt(1)
	assert(ore.outcome.contains("%d CR" % (75 * run.ore_value)) and intel.outcome.contains("caches marked"))
	run.tick(ops, 999)
	assert(run.saved and run.voyage.size() == 8 and run.voyage.slice(0, 7) == before.slice(1))
	assert(GameState.start_game("Kinetix Corp", 173, 192, 2, 1, true, 0, [], [], true, 11))
	var profile: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(PlanetRun.PROFILE))
	var stored: PlanetRun = PlanetRun.new()
	stored.read_profile()
	assert(stored.profile_ok and stored.voyage.size() == 8)
	var solo: Dictionary = stored.voyage.back()
	assert(solo.bots == 0 and solo.price != run.ore_value and solo.number == run.completed)
	assert(game.dispatch.receipt(0, solo) == ore and game.dispatch.receipt(1, solo) == intel)
	var sale: Dictionary = solo.duplicate(true)
	sale.choices = (int(solo.choices) & 3) | (2 << 2)
	assert(game.dispatch.receipt(1, sale).outcome == "+190 CR now")
	var invalid: Dictionary = profile.duplicate(true)
	invalid.voyage[-1].replies[1].marked = 4
	assert(not _read_profile(invalid).profile_ok)
	invalid = profile.duplicate(true)
	invalid.voyage[1] = invalid.voyage[0]
	assert(not _read_profile(invalid).profile_ok)
	invalid = profile.duplicate(true)
	invalid.erase("voyage")
	var legacy: PlanetRun = _read_profile(invalid)
	assert(legacy.profile_ok and legacy.voyage.is_empty() and legacy.xp == run.xp)
	assert(_read_profile(profile).profile_ok)


func _radio() -> void:
	for speed: int in [1, 4]:
		for read: bool in [true, false]:
			_land(Frontier.Path.RUSH)
			ops.advisor.set_autoplay(true)
			ops.speed = speed
			run.tick(ops, 41)
			var card: FrontierDispatch = game.dispatch
			card._process(0.0)
			if read:
				card.open_prompt()
			game.hud.world.open()
			card._process(0.0)
			assert(not card.visible)
			for i: int in 88 / speed:
				game._process(0.25)
			game.hud.world.hide()
			card._process(0)
			if read:
				assert(card.opened and card.visible and not run.choices)
				assert(card.pick(1) and not run.replies[0].auto)
			assert(run.choices in [1, 2] and not card.opened)
			var entry: Dictionary = card.receipt(0)
			assert(entry.author == ("YOU" if read else "AEGIS") and not entry.outcome.is_empty())
			assert(run.valid(JSON.parse_string(JSON.stringify(run.snapshot())), 2))
			var invalid: Dictionary = run.snapshot()
			invalid.frontier.replies[0].marked = 5
			assert(not run.valid(invalid, 2))


func _legacy_radio() -> void:
	# Find an old checkpoint whose seed-based title would repeat on the next draw.
	var sector: int = 0
	for boundary: int in range(ceili(run.next_sector / 8.0) * 8, 1024, 8):
		if Frontier.chart(6, boundary, 2).seed % 8 == FrontierDispatch.deal(boundary + 1):
			sector = boundary
			break
	assert(sector > 0)
	run.start(true, 6, sector)
	var old: int = run.chart.seed % 8
	var story: Array = FrontierDispatch.TAPES[old]
	var legacy: Dictionary = run.snapshot()
	legacy.frontier.erase("tape")
	legacy.frontier.elapsed = 145
	legacy.frontier.replies[0] = {"auto": false, "at": 41, "marked": 1}
	for first: int in [1, 2]:
		legacy.frontier.choices = first
		assert(run.valid(legacy, 2))
		run.restore(legacy.duplicate(true))
		assert(game.dispatch._tape() == story and game.dispatch.pending() == 1)
		assert(game.dispatch.receipt(0).action == story[2][first * 2 - 1])
		assert(game.dispatch.pick(1, true))
		var reply: Dictionary = game.dispatch.receipt(1)
		assert(reply.author == "AEGIS" and reply.action == story[2 + first][3])
		var completed: Dictionary = run.snapshot()
		assert(completed.frontier.tape == old)
		completed.frontier.erase("tape")
		run.restore(JSON.parse_string(JSON.stringify(completed)))
		assert(game.dispatch.receipt(1) == reply and game.dispatch._tape() == story)
	run.tick(ops, 999)
	assert(run.saved and run.crossed == sector)
	var career: PlanetRun = PlanetRun.new()
	career.read_profile()
	career.start(true, 7)
	assert(career.chart.sector == sector + 1 and career.tape != old)
	run.start(true, 9)
	assert(run.tape == career.tape)


func _race_drop(id: int) -> void:
	var finds: Expedition = ops.expedition
	var point: Vector2 = finds.points[id]
	var setup: Dictionary = finds.snapshot()
	var rival: UnitBase = ops.spawn("VanguardRover", point, NetworkSim.WEST)
	for rate: int in [1, 4]:
		ops.speed = rate
		for hz: int in [20, 60, 120]:
			for early: UnitBase in [game.rover, rival]:
				finds.reset(setup)
				for bot: UnitBase in [game.rover, rival]:
					var side: float = 1.0 if bot == early else -1.0
					bot.pos = point + Vector2.RIGHT * (4.05 if bot == early else -4.20)
					bot.heading = side * PI * 0.5
					bot.engaging = false
					bot.cooldown = 4
					bot.path = PackedVector2Array([point])
					bot.state = "MOVE"
					bot.speed = 5
				for frame: int in 8:
					game._process(1.0 / hz)
					if finds.owners[id] != "-":
						break
				assert(finds.owners[id] == early.faction)
	finds.reset(setup)
	game.rover.pickup_origin = point + Vector2(4.01, 0)
	game.rover.pos = point + Vector2(3.92, 0)
	rival.pickup_origin = point - Vector2(4.2, 0)
	rival.pos = point - Vector2(3.7, 0)
	finds.resolve_pickups()
	assert(finds.owners[id] == "")


func _drops() -> void:
	var finds: Expedition = ops.expedition
	var atlas: PlanetAtlas = game.hud.world
	var seen: Dictionary = {}
	for tape: int in FrontierDispatch.TAPES.size():
		for first: int in 2:
			var route: int = FrontierDispatch.ending(tape, first, 0)
			assert(FrontierDispatch.drop_kit(route) != FrontierDispatch.drop_kit(route + 1))
			for second: int in 2:
				var note: String = FrontierDispatch.DROP_NOTES[route + second]
				assert(note not in seen and not note.is_empty())
				seen[note] = true
	assert(seen.size() == 32)
	for k: int in 4:
		_land(Frontier.Path.RUSH)
		run.tape = [0, 0, 4, 0][k]
		run.tick(ops, 41)
		assert(game.dispatch.pick([1, 0, 0, 1][k]))
		run.tick(ops, 105)
		assert(game.dispatch.pick([1, 0, 0, 0][k], k == 1))
		run.tick(ops, 999)
		assert(run.saved)
		game.next_planet(7)
		var id: int = finds.drop
		assert(id > 0 and id in finds.known and finds.kit == k and finds.owners[id] == "-")
		var pos: Vector2 = finds.points[id]
		var legacy: Dictionary = finds.snapshot()
		legacy.erase("drop")
		assert(finds.valid(legacy))
		for bad: Variant in [[0, 0], [1, 32], [id, 1.1], [Expedition.COUNT, 1], "wrong", [id]]:
			var invalid: Dictionary = finds.snapshot()
			invalid.drop = bad
			assert(not finds.valid(invalid))
		ops.advisor.set_paused(true)
		assert(GameState.save_game().begins_with("Saved"))
		finds.reset(legacy)
		assert(finds.drop == -1)
		if k == Expedition.Kit.DRIVE:
			assert(GameState.load_game().begins_with("Loaded"))
			_race_drop(id)
		var message: String = GameState.load_game()
		assert(message.begins_with("Loaded"), message)
		assert(id == finds.drop and finds.kit == k and finds.points[id] == pos and id in finds.known)
		if k == Expedition.Kit.DRIVE:
			atlas.open()
			atlas._press("drop")
			assert(not atlas.visible and game.rover.state == "MOVE" and game.rover.path[-1].distance_to(pos) <= Expedition.RADIUS)
			for i: int in 180:
				game._process(0.25)
				if finds.owners[id] != "-":
					break
			assert(finds.owners[id] == "")
		else:
			var bot: UnitBase = ops.spawn("VanguardRover", pos, NetworkSim.WEST if k == Expedition.Kit.PLATE else "")
			finds.resolve_pickups()
			assert(finds.owners[id] == bot.faction)
		var owner: String = finds.owners[id]
		var bot: UnitBase = game.rover
		for unit: UnitBase in ops.units:
			if unit.faction == owner:
				bot = unit
				break
		var active: Array[float] = [finds.mobility(bot), finds.sensor(bot), finds.extraction(bot), finds.armor(bot)]
		finds.kit = -1
		var base: Array[float] = [finds.mobility(bot), finds.sensor(bot), finds.extraction(bot), finds.armor(bot)]
		assert(is_equal_approx(active[k], [base[0] * 1.06, base[1] + 3, base[2] * 1.08, base[3] * 0.95][k]))
		finds.kit = k
		finds._claim(id, NetworkSim.EAST)
		assert(finds.owners[id] == owner and id not in finds.known)
		assert(GameState.save_game().begins_with("Saved"))
		assert(GameState.load_game().begins_with("Loaded"))
		assert(finds.kit == k and finds.owners[id] == owner and id not in finds.known)
		run.tick(ops, 999)
		game.next_planet(7)
		assert(finds.drop < 0 and finds.kit < 0)


func _observatory() -> void:
	var finds: Expedition = ops.expedition
	_land(Frontier.Path.RUSH)
	assert(finds.stars.is_empty())
	_land(Frontier.Path.OBSERVATORY)
	var stars: Array[int] = finds.stars.duplicate()
	assert(run.protected and stars.size() == 3 and finds.valid(finds.snapshot()))
	var a: int = stars[0]
	var b: int = stars[1]
	for bad: Variant in ["bad", [a, b], [a, b, b], [a, b, 2.5], [a, b, Expedition.COUNT]]:
		var invalid: Dictionary = finds.snapshot()
		invalid.stars = bad
		assert(not finds.valid(invalid))
	finds._claim(a, NetworkSim.EAST)
	finds._claim(b, NetworkSim.WEST)
	assert(finds.star_count() == 0)
	assert(PactChange.set_ally(ops, NetworkSim.EAST, true) and finds.star_count() == 1)
	assert(ops.diplomacy.negotiate(NetworkSim.WEST, "intel") and finds.star_count() == 2)
	assert(ops.grid.place("GeothermalTap", GridBuilder.HQ + Vector2i.LEFT * 4))
	assert(ops.grid.place("RadarArray", GridBuilder.HQ + Vector2i.DOWN * 4))
	ops.grid.tick(30.0)
	var setup: Dictionary = finds.snapshot()
	finds._claim(stars[2], NetworkSim.EAST)
	finds._claim(stars[2], "")
	assert(finds.owners[stars[2]] == NetworkSim.EAST and finds.star_count(true) == 0)
	finds._claim(finds.owners.find("-"), "")
	ops.events.completed = 2
	run.tick(ops, 1)
	assert(ops.battle.radar() and finds.star_count() == 3 and finds.owners.count("") == 1 and not run.result)
	finds.reset(setup)
	finds._claim(stars[2], "")
	assert(GameState.save_game().begins_with("Saved"))
	assert(PactChange.set_ally(ops, NetworkSim.EAST, false) and finds.star_count() == 2)
	assert(ops.diplomacy.breach(NetworkSim.WEST) and finds.star_count() == 1)
	run.tick(ops, 1)
	assert(not run.result and GameState.load_game().begins_with("Loaded"))
	assert(finds.stars == stars and finds.star_count() == 3 and finds.owners.count("") == 1)
	var legacy: Dictionary = finds.snapshot()
	legacy.erase("stars")
	assert(finds.valid(legacy))
	finds.reset(legacy)
	run.tick(ops, 1)
	assert(finds.stars.is_empty() and not run.result and GameState.load_game().begins_with("Loaded"))
	ops.battle.blind = 4
	run.tick(ops, 1)
	assert(not run.result)
	ops.battle.blind = 0
	ops.events.completed = 1
	run.tick(ops, 1)
	assert(not run.result)
	ops.events.completed = 2
	var progress: String = run.progress(ops)
	run.tick(ops, 1)
	assert(run.secured and run.saved and "3/3" in progress and run.voyage[-1].progress == progress)
	assert(run.firebird == 2 and "2 shared" in progress)
	var invalid_run: Dictionary = run.snapshot()
	invalid_run.frontier.shared_stars = 3
	assert(not run.valid(invalid_run, 2))
	assert(ops.diplomacy.breach(NetworkSim.WEST) and finds.star_count() == 2)
	assert(GameState.save_game().begins_with("Saved") and GameState.load_game().begins_with("Loaded"))
	assert(run.firebird == 2 and finds.star_count() == 2 and run._objectives(ops) == progress)
	assert(run.voyage[-1].progress == progress)


func _observatory_deadlines() -> void:
	run.crossed = ceili(run.next_sector / 6.0) * 6
	_land(Frontier.Path.OBSERVATORY)
	assert(PlanetEvents.QUESTS[run.biome][1].task == PlanetEvents.Task.PROBE)
	ops.opening.reset({}, false)
	ops.advisor.set_paused(true)
	assert(ops.grid.place("GeothermalTap", GridBuilder.HQ + Vector2i.LEFT * 4))
	assert(ops.grid.place("RadarArray", GridBuilder.HQ + Vector2i.DOWN * 4))
	ops.grid.tick(30.0)
	var finds: Expedition = ops.expedition
	for id: int in finds.stars:
		finds._claim(id, NetworkSim.WEST if id == finds.stars[0] else "")
	assert(ops.diplomacy.auto_negotiate(0, 2).is_empty() and finds.star_count() == 2)
	assert("Heart" in ops.diplomacy.auto_negotiate(2, 2) and finds.star_count() == 3)
	var deal: Dictionary = ops.diplomacy.snapshot()
	var probe: Dictionary = ops.events.snapshot()
	probe.completed = 1
	run.completed = run.number
	for limit: String in ["clock", "grace", "intel"]:
		if limit == "intel":
			deal.deals[Diplomacy._pair("", NetworkSim.WEST)].left = 1
			deal.fraction = 0.877
		for margin: float in [-0.002, 0.0, 0.002]:
			run.result = ""
			run.secured = false
			run.elapsed = run.chart.minutes * 60 - (0.123 if limit == "clock" else 0.18)
			run.remaining = 0.0 if limit == "grace" else run.limit
			run.grace = 0.123
			ops.diplomacy.reset(deal)
			probe.target = 0.123 + margin
			ops.events.reset(probe)
			ops.paused = false
			ops.speed = 4
			game._process(0.05)
			assert(run.result and run.secured == (margin <= 0.0), "%s deadline at %.3f" % [limit, margin])
			assert(run.firebird == (1 if run.secured else -1))
			assert(not run.secured or "1 shared" in run._objectives(ops))


func _atlas_taps() -> void:
	run.crossed = 1
	var id: int = Frontier.FIRST + 1
	assert(GameState.start_game("Kinetix Corp", 173, 336, 7, 1, true, 0, [], [], true, id))
	var atlas: PlanetAtlas = game.hud.world
	var heart: Vector2 = ops.expedition.points[ops.expedition.stars[0]]
	var offset: Vector2 = Vector2(26, -17)
	ops.events.site = heart + (offset if heart.x < 0 else -offset)
	var tap: InputEventMouseButton = InputEventMouseButton.new()
	tap.pressed = true
	tap.button_index = MOUSE_BUTTON_LEFT
	ops.select_unit(game.rover)
	game.rover.stop()
	ops.squad.orders.clear()
	for point: Vector2 in [ops.events.site, heart]:
		atlas.open()
		atlas.field = Rect2(134.5, 62, 301, 301)
		assert(atlas._map(heart).distance_to(atlas._map(ops.events.site)) < 14.0)
		tap.position = atlas._map(point)
		atlas._gui_input(tap)
		if point == heart:
			assert(ops.squad.orders == PackedVector2Array([heart]))
		else:
			assert(game.focus == point and ops.squad.orders.is_empty())


func _voyage() -> void:
	_land(Frontier.Path.RUSH)
	ops.advisor.set_autoplay(true)
	for sector: int in range(1, 9):
		assert(run.frontier and run.chart.sector == sector and run.crew < 0 and run.choices == 0)
		assert(ops.advisor.autoplay and not ops.advisor.paused and not game.hud.world.visible)
		var drop: int = ops.expedition.drop
		assert((drop >= 0) == (sector > 1 and run.voyage[-1].choices > 2))
		var before: int = run.xp
		var crews: int = run.seals
		for i: int in 4200:
			game.parser._process(0.25)
			game._process(0.25)
			if run.result:
				break
		assert(run.result and run.saved and run.completed == sector and run.crossed == sector)
		assert(run.xp == before + run.award and run.award > 0)
		assert(run.voyage.size() == sector and run.voyage[-1].sector == sector)
		for i: int in 2:
			var reply: Dictionary = game.dispatch.receipt(i, run.voyage[-1])
			assert(reply == game.dispatch.receipt(i) and (reply.is_empty() or reply.author == "AEGIS"))
		if crews and run.elapsed > 76:
			assert(run.crew >= 0 and (crews & (1 << run.crew)))
		if drop >= 0:
			print("Drop / ", ops.expedition.sender(), " / ", Expedition.BOOSTS[ops.expedition.kit], " / winner ", Commanders.name_of(ops.expedition.owners[drop]) if ops.expedition.owners[drop] != "-" else "none")
		print("Sector %d / %s / %s / %ds / %s / crew %d" % [sector, run.title, run.chart.mode, run.elapsed, run.result, run.crew])
		if sector == 8:
			break
		game.hud.world.open()
		var route: String = run.destination_name(game.next_route())
		for i: int in 100:
			game._process(0.25)
		assert(run.title == route and not run.result and game.transfer_left == 25)
		await get_tree().process_frame
	var saved: PlanetRun = PlanetRun.new()
	saved.read_profile()
	assert(saved.profile_ok and saved.crossed == 8 and saved.xp == run.xp and saved.seals == run.seals and saved.seals > 0)
	assert(saved.voyage.size() == 8 and saved.voyage.front().sector == 1 and saved.voyage.back().sector == 8)
	print("Eight consecutive Full Auto charters, crew calls, seven transfers and career readback passed")


func _photo(label: String) -> void:
	for i: int in 3:
		await RenderingServer.frame_post_draw
	assert(get_viewport().get_texture().get_image().save_png("user://" + label + ".png") == OK)


func _stars() -> void:
	game.set_process(false)
	game.parser.set_process(false)
	for stem: AudioStreamPlayer in AudioSynth._score:
		stem.stop()
	_land(Frontier.Path.OBSERVATORY)
	ops.advisor.set_autoplay(false)
	ops.advisor.set_paused(true)
	ops.speed = 4
	game.hud.folded = false
	game._process(0.0)
	var atlas: PlanetAtlas = game.hud.world
	var finds: Expedition = ops.expedition
	await _photo("StarField")
	assert(game.hud.stars_key.visible)
	game.hud.stars_key.pressed.emit()
	await _photo("StarMap")
	assert(atlas.visible and atlas.controls.star0.visible)
	atlas.controls.star0.pressed.emit()
	assert(not atlas.visible)
	for i: int in 175:
		game._process(0.05)
		if finds.owners[finds.stars[0]] == "":
			break
	assert(finds.owners[finds.stars[0]] == "")
	finds._claim(finds.stars[1], NetworkSim.WEST)
	atlas.open()
	await _photo("StarDeal")
	atlas.controls.star1.pressed.emit()
	assert(not atlas.visible and game.hud.partner == NetworkSim.WEST)
	ops.cancel()
	assert(ops.diplomacy.negotiate(NetworkSim.WEST, "intel"))
	run.seals = 63
	atlas.open()
	await _photo("StarShared")
	atlas.controls.star2.pressed.emit()
	for i: int in 300:
		game._process(0.05)
		if finds.constellation():
			break
	assert(finds.constellation())
	ops.grid._spawn("GeothermalTap", GridBuilder.HQ + Vector2i.RIGHT * 6, 600, 0, false)
	ops.grid._spawn("RadarArray", GridBuilder.HQ + Vector2i.DOWN * 7, 400, 0, false)
	ops.grid._power()
	var jobs: Dictionary = ops.events.snapshot()
	jobs.completed = 2
	ops.events.reset(jobs)
	run.tick(ops, 0.1)
	assert(run.secured and run.firebird == 1)
	game._process(0.0)
	await _photo("StarWin")
	print("Heart and Tail recovered, West supplied Wing, Firebird settlement passed")


func _ready() -> void:
	AudioSynth.muted = true
	for path: String in [GameState.SAVE_PATH, PlanetRun.PROFILE]:
		if FileAccess.file_exists(path) or FileAccess.file_exists(path + ".tmp"):
			get_tree().quit(1)
			return
	if "--stars" in OS.get_cmdline_user_args():
		await _stars()
		get_tree().quit(0)
		return
	if "--voyage" in OS.get_cmdline_user_args():
		await _voyage()
		get_tree().quit(0)
		return
	if "--capture" in OS.get_cmdline_user_args():
		for stem: AudioStreamPlayer in AudioSynth._score:
			stem.stop()
		_land(Frontier.Path.RUSH)
		ops.paused = true
		run.tick(ops, 41)
		game.dispatch.open_prompt()
		await _photo("TapeA")
		game.dispatch.pick(0)
		run.tick(ops, 105)
		game.dispatch.open_prompt()
		await _photo("TapeB")
		game.dispatch.pick(1, true)
		game.hud.world.open()
		await _photo("Charter")
		game.hud.world._press("radio")
		await _photo("RadioLog")
		game.hud.world.hide()
		ops.advisor.set_autoplay(true)
		ops.paused = false
		_cargo("")
		await _photo("Secured")
		run.seals = 63
		_land(Frontier.Path.WATCH)
		ops.paused = true
		game.hud.world.open()
		game.hud.world._press("crew3")
		await _photo("Crews")
		game.hud.world._press("radio")
		await _photo("Voyage")
		get_tree().quit(0)
		return
	get_tree().quit(1)
	_charts()
	_decks()
	_travel()
	_modes()
	_flight_log()
	_radio()
	_legacy_radio()
	_drops()
	_observatory()
	_observatory_deadlines()
	_atlas_taps()
	print("Firebird, deadlines, atlas targeting, 32 dead drops, four perks, rival recovery, 12,000 charts, 125 shuffled decks, legacy radio, eight-entry flight log, six seals, saves and fleet departure passed")
	get_tree().quit(0)
