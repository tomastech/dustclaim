class_name ArsenalTest
extends Node

@onready var game: RelayField = $TacticalWorld
@onready var ops: FieldOperations = game.ops


func _land(rank: int) -> void:
	GameState.planets.completed = maxi(rank - 1, 0)
	GameState.planets.xp = GameState.planets.completed * PlanetRun.RANK_STEP
	assert(GameState.start_game("Kinetix Corp", 173, 192, 2, 1, rank != 2, 0, [], [], rank > 0, 0))
	assert(GameState.planets.rank == rank)
	GameState.credits = 6000
	var cell: Vector2i = GridBuilder.HQ + Vector2i.LEFT * 5
	assert(ops.grid.place("Foundation", cell) and ops.grid.place("BotFoundry", cell))
	ops.grid.tick(60)
	ops.select_building(ops.grid.at(cell))
	game.hud.toggle("train")


func _train() -> void:
	var funds: int = GameState.credits
	ops.train("KestrelScout")
	ops.train("BastionTank")
	assert(ops.orders.size() == 2 and GameState.credits == funds - 1100)
	var deployed: Dictionary = ops.orders.front()
	ops._industry(22.0)
	assert(not ops.cancel_training(deployed) and GameState.credits == funds - 1100)
	ops._industry(44.0)
	assert(ops.orders.is_empty())


func _cancel_training() -> void:
	_land(4)
	var funds: int = GameState.credits
	var cell: Vector2i = ops.structure.cell
	GameState.credits = 349
	assert(not ops.training_reason("VanguardRover").is_empty())
	GameState.credits = funds
	for i: int in FieldOperations.QUEUE_LIMIT:
		assert(ops.training_reason("VanguardRover").is_empty())
		ops.train("VanguardRover")
	assert(not ops.training_reason("VanguardRover").is_empty())
	var head: Dictionary = ops.orders[0]
	var second: Dictionary = ops.orders[1]
	assert(head == second and not is_same(head, second))
	assert(not ops.cancel_training(head.duplicate(true)))
	assert(ops.cancel_training(second) and not ops.cancel_training(second))
	assert(is_same(ops.orders[0], head) and GameState.credits == funds - 4 * 350)
	assert(GameState.power_mw < 0 and ops.training_eta() == 20.0)
	ops._industry(5.0)
	ops.paused = true
	assert(ops.training_progress() == 0.25 and ops.training_eta() == 15.0)
	var waiting: Dictionary = ops.orders.back()
	assert(ops.cancel_training(head) and ops.paused and not ops.cancel_training(head))
	assert(ops.training_progress() == 0.0 and ops.training_eta() == 20.0)
	assert(GameState.save_game().begins_with("Saved") and GameState.load_game().begins_with("Loaded"))
	assert(ops.orders.size() == 3 and not ops.cancel_training(waiting))
	assert(GameState.credits == funds - 3 * 350)
	var plant: BuildingBase = ops.grid.at(cell)
	ops.grid.damage(plant, plant.max_hp)
	assert(not ops.training_hold().is_empty() and is_inf(ops.training_eta()))
	assert(not ops.training_reason("VanguardRover", plant).is_empty())
	for order: Dictionary in ops.orders.duplicate():
		assert(ops.cancel_training(order))
	assert(GameState.credits == funds and ops.training_eta() == 0.0 and ops.orders.is_empty())
	assert(GameState.save_game().begins_with("Saved") and GameState.load_game().begins_with("Loaded"))
	assert(GameState.credits == funds and ops.orders.is_empty())


func _action(op: String) -> CommandBar.Action:
	for key: CommandBar.Action in game.hud.bar.keys:
		if key.visible and key.op == op:
			return key
	return null


func _commands() -> void:
	_land(4)
	ops.paused = true
	var plant: BuildingBase = ops.structure
	ops.select_unit(game.rover)
	game.rover.cooldown = game.rover.config.cooldown_seconds
	await get_tree().process_frame
	await get_tree().process_frame
	var attack: CommandBar.Action = _action("ATTACK")
	assert(attack and attack.timer == game.rover.cooldown and attack.fraction == 0.0)
	assert(attack.glyph == 1 and _action("MOVE").glyph == 0 and _action("PATROL").glyph == 5)
	assert(game.hud.fold.visible and game.hud.control_card.has_area())
	var card: Vector2 = game.hud.control_card.get_center()
	game.hud.fold.pressed.emit()
	await get_tree().process_frame
	assert(not game.hud.control_card.has_area() and not game.hud.covers(card))
	game.hud.fold.pressed.emit()
	await get_tree().process_frame
	assert(game.hud.covers(card))
	assert(_action("link") and not _action("formation") and not _action("RALLY"))
	ops.tick(game.rover.cooldown * 0.5)
	await get_tree().process_frame
	assert(is_equal_approx(attack.fraction, 0.5) and not attack.disabled)
	ops.tick(game.rover.cooldown)
	await get_tree().process_frame
	assert(attack.timer <= 0.0 and attack.fraction < 0.0)
	ops.select_unit(ops.units[2])
	await get_tree().process_frame
	assert(_action("ATTACK").title == "Scramble" and not _action("link"))
	game.hud.army.pressed.emit()
	await get_tree().process_frame
	assert(_action("ATTACK").title == "Attack" and _action("ATTACK").glyph == 1)
	game.rover.cooldown = game.rover.config.cooldown_seconds
	ops.units[1].cooldown = game.rover.cooldown
	await get_tree().process_frame
	assert(_action("ATTACK").title == "Attack" and _action("ATTACK").timer < 0)
	ops.select_group([game.rover, ops.units[1]])
	await get_tree().process_frame
	assert(_action("regroup") and not _action("link"))
	var formation: int = ops.squad.formation
	_action("formation").pressed.emit()
	assert(ops.squad.formation != formation)
	var crawler: UnitBase = ops.spawn("CrawlerHarvester", game.rover.pos + Vector2.UP * 5)
	ops.select_unit(crawler)
	await get_tree().process_frame
	assert(_action("primary").title == "Harvest" and _action("depot") and not _action("ATTACK"))
	crawler.cargo = 10
	await get_tree().process_frame
	assert(_action("primary").title == "No plant" and _action("primary").disabled)
	var dock: Vector2i = GridBuilder.HQ + Vector2i(-4, 4)
	assert(ops.grid.place("Foundation", dock) and ops.grid.place("SilicaRefinery", dock))
	ops.grid.tick(20.0)
	await get_tree().process_frame
	assert(_action("primary").title == "Unload" and not _action("primary").disabled)
	ops.select_building(ops.grid.at(GridBuilder.HQ))
	await get_tree().process_frame
	assert(_action("ops") and _action("chart") and not _action("MOVE"))
	for tier: int in [1, 2]:
		var before: int = GameState.credits
		var price: int = ops.advisor.cost()
		assert(ops.advisor.tier == tier and not _action("upgrade").disabled)
		_action("upgrade").pressed.emit()
		assert(ops.advisor.tier == tier + 1 and GameState.credits == before - price)
		await get_tree().process_frame
	assert(not _action("upgrade") and _action("advisor"))
	await _production_commands(plant)


func _production_commands(plant: BuildingBase) -> void:
	var bar: CommandBar = game.hud.bar
	assert(bar.launch[1].op == "train")
	bar.launch[1].pressed.emit()
	await get_tree().process_frame
	assert(ops.structure == plant and ops.menu == "train" and _action("RALLY"))
	assert(GameState.power_mw < 0 and _action("GeothermalTap"))
	var funds: int = GameState.credits
	var row: FieldHUD.FieldKey = game.hud.rows[game.hud.entries.find("VanguardRover")]
	assert(row.visible and not row.disabled)
	var slot: Rect2 = row.get_rect()
	for i: int in 3:
		row.pressed.emit()
		await get_tree().process_frame
		assert(row.get_rect() == slot)
	ops._industry(5.0)
	await get_tree().process_frame
	assert(ops.orders.size() == 3 and funds - GameState.credits == 1050)
	assert(bar.queue[2].visible and not bar.queue[3].visible and not bar.queue_rect.intersects(game.hud.tray))
	assert("15 s" in bar.queue[0].detail and ops.training_progress() == 0.25)
	var tail: Dictionary = ops.orders.back()
	bar.queue[1].button_down.emit()
	bar.queue[1].pressed.emit()
	await get_tree().process_frame
	assert(ops.orders.size() == 2 and is_same(ops.orders[1], tail) and funds - GameState.credits == 700)
	var front: CommandBar.Action = bar.queue[0]
	front.button_down.emit()
	ops._industry(15.0)
	await get_tree().process_frame
	assert(is_same(front.order, tail) and not is_same(front.held_order, tail))
	front.pressed.emit()
	assert(ops.orders.size() == 1 and funds - GameState.credits == 700)
	front.button_down.emit()
	front.pressed.emit()
	await get_tree().process_frame
	assert(ops.orders.is_empty() and not front.visible and row.get_rect() == slot)
	assert(GameState.credits == funds - 350 and ops.paused)
	GameState.credits = 350
	await get_tree().process_frame
	assert(not row.disabled and game.hud.rows[game.hud.entries.find("BastionTank")].disabled)
	bar.launch[1].pressed.emit()
	await get_tree().process_frame
	assert(ops.menu.is_empty() and not row.visible and ops.structure == plant)


func _autoplay() -> void:
	assert(GameState.start_game("Kinetix Corp", 173, 192, 2, 1, true, 0, [], [], true, 0))
	GameState.credits = 6000
	ops.advisor.set_priority("defense", 3)
	ops.advisor.set_autoplay(true)
	for step: int in 600:
		game.parser._process(0.25)
		game._process(0.25)
	assert(ops.units.any(func(bot: UnitBase) -> bool: return bot.code == "KestrelScout"))
	assert(ops.units.any(func(bot: UnitBase) -> bool: return bot.code == "BastionTank"))


func _ready() -> void:
	for path: String in [GameState.SAVE_PATH, PlanetRun.PROFILE]:
		if FileAccess.file_exists(path) or FileAccess.file_exists(path + ".tmp"):
			push_error("Use an empty test directory.")
			get_tree().quit(1)
			return
	AudioSynth.muted = true
	if "--capture" in OS.get_cmdline_user_args():
		for stem: AudioStreamPlayer in AudioSynth._score:
			stem.stop()
		_land(4)
		_train()
		ops.train("BastionTank")
		ops.train("KestrelScout")
		ops.train("SkyCraneDrone")
		ops._industry(22.0)
		ops.paused = true
		game.focus = (ops.units[-2].pos + ops.units[-1].pos) * 0.5
		game.zoom = 22.0
		for i: int in 4:
			await RenderingServer.frame_post_draw
		assert(game.hud.entries.size() == 6 and not game.hud.rows[5].disabled)
		assert(game.hud.bar.queue[2].visible and ops.training_progress() == 0.5)
		assert(get_viewport().get_texture().get_image().save_png("user://foundry.png") == OK)
		print("Foundry capture saved to ", OS.get_user_data_dir())
		await get_tree().create_timer(0.3).timeout
		get_tree().quit(0)
		return
	await _commands()
	get_tree().quit(1)
	for rank: int in [0, 1, 2, 3]:
		_land(rank)
		var funds: int = GameState.credits
		ops.train("BastionTank")
		assert(ops.orders.is_empty() and GameState.credits == funds)
		ops.train("KestrelScout")
		assert(ops.orders.size() == int(rank >= 2))
		var invalid: Dictionary = ops.snapshot().duplicate(true)
		assert(ops.valid(invalid))
		invalid.orders.append({"code": "BastionTank", "time": 9.0})
		assert(not ops.valid(invalid))
		invalid = ops.snapshot()
		invalid.units[1].code = "BastionTank"
		assert(not ops.valid(invalid))
		if rank == 2:
			assert(GameState.save_game().begins_with("Saved") and GameState.load_game().begins_with("Loaded"))
			assert(GameState.planets.rank == 2 and ops.orders.front().code == "KestrelScout")
	_cancel_training()
	_land(4)
	_train()
	var scout: UnitBase = ops.units[-2]
	var tank: UnitBase = ops.units[-1]
	assert(scout.code == "KestrelScout" and tank.code == "BastionTank")
	assert(ops.vision.sensor_range(scout) >= 34.0 and scout.config.speed_mps == 10)
	assert(ops.advisor._scout() == scout and tank.maximum == 960.0)
	for bot: UnitBase in [scout, tank]:
		assert(SquadOrders.fighter(bot) and bot.rig.hull and bot.rig.hull != game.rover.rig.hull)
		var tris: int = bot.rig.hull.get_faces().size() / 3
		print(bot.code, " / ", tris, " triangles / ", bot.rig.hull.get_aabb().size)
		assert(tris > 0 and tris <= bot.config.triangle_budget)
	assert(tank.rig.hull != scout.rig.hull)
	assert(not UnitBase.unlocked("BastionTank", NetworkSim.EAST))
	ops.train("BastionTank")
	ops.select_group([scout, tank])
	game.hud.arm("SCOUT")
	ops.move_selected(Vector2(15, 26))
	assert(ops.squad.orders.size() == 2)
	assert(GameState.save_game().begins_with("Saved") and GameState.load_game().begins_with("Loaded"))
	assert(ops.orders.size() == 1 and ops.orders.front().code == "BastionTank")
	tank = ops.units[-1]
	assert(ops.units[-2].state == "SCOUT" and tank.state == "SCOUT")
	tank.stop()
	var target: UnitBase = ops.spawn("VanguardRover", tank.pos + Vector2.UP * 16.0, NetworkSim.EAST)
	ops.battle.combat(tank)
	assert(target.hp == target.maximum)
	GameState.planets.open_conflict = true
	ops.battle.combat(tank)
	assert(target.hp < target.maximum and tank.cooldown == tank.config.cooldown_seconds)
	_autoplay()
	assert(DirAccess.remove_absolute(GameState.SAVE_PATH) == OK)
	print("Command bar, cooldowns, paid queue, rank gates, specialists, mesh budgets, combat, reload and Full Auto passed")
	get_tree().quit(0)
