class_name FieldCommandsTest
extends Node

@onready var game: RelayField = $TacticalWorld
@onready var ops: FieldOperations = game.ops
@onready var bar: CommandBar = game.hud.bar


func _pick(slot: int) -> Dictionary:
	return bar.wheel_actions()[slot]


func _direct(id: String) -> void:
	bar._profile("Link")
	for key: CommandBar.Action in bar.keys + bar.launch:
		if key.visible and key.op == id:
			key.button_down.emit()
			key.pressed.emit()
			return
	assert(false, id)


func _orders() -> void:
	for slot: int in [0, 1, 2, 3, 4, 5, 6, 7]:
		var expected: Array
		var actor: UnitBase = ops.units[-1] if slot == 6 else game.rover
		for wheel: bool in [false, true]:
			ops.select_unit(actor)
			actor.stop()
			actor.holding = false
			actor.cargo = 100 if slot == 6 else 0
			game.follow = false
			game.focus = Vector2.ZERO
			var before: int = GameState.credits
			var entry := _pick(slot)
			assert(entry.enabled and entry.actors[1] == actor.get_instance_id())
			if wheel:
				assert(bar.release_action(entry))
				if entry.intent == "confirm":
					assert(not actor.holding and actor.path.is_empty() and GameState.credits == before)
					assert(bar.confirm_action(entry) and not bar.confirm_action(entry))
				assert(not bar.release_action(entry))
			elif slot in [4, 5]:
				bar.launch[slot - 4].op = entry.id
				bar.launch[slot - 4].button_down.emit()
				bar.launch[slot - 4].pressed.emit()
			elif slot == 7:
				game.hud._focus_selection()
				game._camera(10)
			else:
				_direct("primary" if slot == 6 else entry.id)
			if slot in [0, 1]:
				ops.move_selected(game.rover.pos + Vector2(5, 4), Vector2.ZERO, slot == 1)
			elif slot == 3:
				ops.map_order(game.rover.pos + Vector2(5, 4), Vector2.ZERO, false)
				ops.map_order(game.rover.pos + Vector2(10, 4), Vector2.ZERO, false)
				ops.squad.start_patrol(game)
			var result := [actor.state, actor.holding, actor.path.duplicate(), ops.squad.actor_ids(), ops.menu,
				ops.structure.get_instance_id() if ops.structure else 0, GameState.credits - before]
			if slot == 7:
				assert(game.focus == actor.pos)
			assert(result.back() == 0)
			if wheel:
				assert(result == expected)
				print(entry.label, " / direct = compass / ", result)
			else:
				expected = result


func _ready() -> void:
	get_tree().quit(1)
	AudioSynth.muted = true
	assert(GameState.start_game("Kinetix Corp", 173, 192, 2, 1, true, 0, [], [], true, 0))
	ops.paused = true
	ops.select_group([])
	for i: int in 8:
		assert(_pick(i).enabled == (i in [4, 7]))
	assert(bar.release_action(_pick(7)) and game.focus == CombatUnitAI.HOME and not ops.unit)
	GameState.credits = 6000
	var cell := GridBuilder.HQ + Vector2i.LEFT * 5
	assert(ops.grid.place("Foundation", cell) and ops.grid.place("BotFoundry", cell))
	var plant := ops.grid.at(cell)
	cell = GridBuilder.HQ + Vector2i.DOWN * 5
	assert(ops.grid.place("Foundation", cell) and ops.grid.place("SilicaRefinery", cell))
	ops.grid.tick(60)
	ops.vision.refresh()
	_orders()
	var worker: UnitBase = ops.units[-1]
	assert(worker.code == "CrawlerHarvester")
	ops.select_unit(worker)
	worker.stop()
	worker.cargo = 0
	var entry := _pick(6)
	assert(entry.label == "Harvest" and bar.release_action(entry))
	assert(ops.map_order(ops.vein(1), game.screen(ops.vein(1)), false))
	assert(worker.state == "SEEK_SILICA" and worker.mine == 1)
	worker.stop()
	entry = _pick(6)
	worker.cargo = 60
	assert(not bar.release_action(entry) and worker.path.is_empty())
	ops.blueprint("Foundation")
	entry = _pick(6)
	var funds: int = GameState.credits
	assert(bar.release_action(entry) and ops.build == "Foundation")
	worker.cargo = 0
	assert(not bar.confirm_action(entry) and ops.build == "Foundation")
	entry = _pick(0)
	assert(bar.release_action(entry) and ops.squad.armed == "MOVE")
	bar.cancel_action(entry)
	assert(ops.build == "Foundation" and GameState.credits == funds)
	ops.select_group([worker, game.rover])
	assert(not _pick(6).enabled and _pick(1).enabled)
	entry = _pick(2)
	ops.select_unit(game.rover)
	assert(not bar.release_action(entry))
	ops.select_group([worker, game.rover])
	assert(bar.release_action(_pick(1)))
	ops.destroy(worker, "")
	var saved := game.rover.state
	assert(ops.map_order(game.rover.pos, Vector2.ZERO, false))
	assert(game.rover.state == saved and ops.squad.armed.is_empty())
	var air := ops.spawn("SkyCraneDrone", game.rover.pos)
	ops.select_unit(air)
	entry = _pick(6)
	air.holding = true
	assert(entry.label == "Rescue" and bar.release_action(entry) and air.holding)
	assert(bar.confirm_action(entry) and not air.holding)
	entry = _pick(0)
	air.passenger = game.rover
	assert(not bar.release_action(entry))
	air.passenger = null
	entry = _pick(0)
	ops.destroy(air, "")
	assert(not bar.release_action(entry))
	ops.select_unit(game.rover)
	entry = _pick(1)
	assert(bar.release_action(entry))
	var rival := ops.spawn("VanguardRover", game.rover.pos + Vector2.RIGHT * 4, NetworkSim.EAST)
	rival.pos = -CombatUnitAI.HOME
	assert(not ops.spotted(rival))
	ops.squad.focus_fire(game, rival)
	assert(game.rover.focus_target == null and game.notice == "Choose a visible enemy.")
	ops.select_building(plant)
	entry = _pick(5)
	ops.defense.kind = "foundry"
	ops.defense.outage = 3.0
	assert(not bar.release_action(entry) and not _pick(5).enabled)
	ops.train("VanguardRover")
	assert(ops.orders.is_empty() and GameState.credits == funds)
	ops.defense.outage = 0
	ops.grid.damage(plant, 150)
	entry = _pick(6)
	assert(entry.label == "Repair" and bar.release_action(entry))
	GameState.credits = 0
	assert(not bar.confirm_action(entry) and plant.hp < plant.max_hp and GameState.credits == 0)
	GameState.credits = funds
	entry = _pick(6)
	assert(bar.release_action(entry))
	ops.grid.damage(plant, 150)
	assert(not bar.confirm_action(entry) and GameState.credits == funds)
	entry = _pick(6)
	assert(bar.release_action(entry) and bar.confirm_action(entry))
	assert(plant.hp == plant.max_hp and GameState.credits == funds - entry.cost)
	entry = _pick(5)
	assert(bar.release_action(entry))
	var price: int = GameState.units_buildings.units.VanguardRover.cost_credits
	GameState.credits = price - 1
	ops.train("VanguardRover")
	assert(ops.orders.is_empty() and GameState.credits == price - 1)
	GameState.credits = price
	ops.train("VanguardRover")
	assert(ops.orders.size() == 1 and GameState.credits == 0)
	entry = _pick(7)
	assert(GameState.start_game("Kinetix Corp", 173, 192, 2, 1, true, 0, [], [], true, 1))
	assert(bar.wheel_actions().is_empty() and not bar.release_action(entry))
	print("Compass parity, stale actions, ownership, fog, payment, previews and planet boundary passed")
	get_tree().quit(0)
