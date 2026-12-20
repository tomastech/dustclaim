class_name KharosHUDTest
extends Node

@onready var game: RelayField = $TacticalWorld
@onready var ops: FieldOperations = game.ops
@onready var hud: FieldHUD = game.hud
var capture := "--capture" in OS.get_cmdline_user_args()


func _shot(label: String) -> void:
	if not capture:
		return
	game._camera(0)
	ops.renderer.sync(ops.units, game.camera, hud.size, 0)
	hud.queue_redraw()
	await RenderingServer.frame_post_draw
	var image := get_viewport().get_texture().get_image()
	assert(image.save_png("user://" + label + ".png") == OK)
	assert(hud.wheel_rect().size.x * get_window().size.x / hud.size.x >= 47.99)
	assert(not hud.tray.intersects(game.minimap))
	if game.marker.has_area() and hud.chart_key.has_area():
		assert(not game.marker.grow_side(SIDE_BOTTOM, 11).intersects(hud.chart_key.grow(3)))
	if hud.army.visible:
		for icon: BaseButton in hud.portraits:
			if icon.visible:
				assert(not hud.army.get_rect().intersects(icon.get_rect()))
				assert(not hud.wheel_rect().intersects(icon.get_rect()))
	if hud.damage_key.visible:
		assert(not hud.damage_key.get_rect().intersects(hud.tray))
		assert(not hud.next_alert.visible or not hud.damage_key.get_rect().intersects(hud.next_alert.get_rect()))
		assert(hud.covers(hud.damage_key.get_rect().get_center()))


func _production() -> void:
	var cell := GridBuilder.HQ + Vector2i.LEFT * 5
	GameState.credits = 6000
	assert(ops.grid.place("Foundation", cell) and ops.grid.place("BotFoundry", cell))
	ops.grid.tick(60)
	ops.select_building(ops.grid.at(cell))
	hud.toggle("train")
	for i: int in FieldOperations.QUEUE_LIMIT:
		ops.train("VanguardRover")
	assert(ops.orders.size() == FieldOperations.QUEUE_LIMIT)
	var head: Dictionary = ops.orders.front()
	var funds := GameState.credits
	await _shot("Production")
	if capture:
		assert(not hud.tray.intersects(hud.bar.queue_rect))
		assert(hud.bar.launch[1].active and not hud.bar.launch[0].active)
		var tail := hud.bar.queue[4]
		assert(tail.visible and hud.bar.queue_rect.has_point(tail.get_rect().get_center()))
		tail.button_down.emit()
		tail.pressed.emit()
		assert(GameState.credits == funds + 350 and ops.orders.size() == 4 and is_same(ops.orders[0], head))
		hud.bar.launch[1].pressed.emit()
		ops.select_unit(game.rover)
		await _shot("Queued")
		assert(hud.bar.queue_rect == Rect2() and hud.bar.launch[1].detail.contains("4 queued"))
		assert(hud.bar.launch[1].detail.contains(FieldOperations.LABELS[head.code]))
		assert(game.wheel.open_at(hud.size * 0.5, FieldWheel.KEYBOARD, true))
		game.wheel._focus(7)
		await _shot("AlertList")
		assert(hud.damage_key.visible and hud.next_alert.visible)
		assert(game.wheel.actions[7].op == "damage")
		assert(game.wheel.area.position.y * game.wheel.scale.y >= hud.next_alert.get_rect().end.y)
		game.end_wheel_focus()
		ops.defense.kind = "foundry"
		ops.defense.outage = 8.0
		await _shot("Outage")
		var launch := hud.bar.launch[1]
		assert(not launch.disabled and launch.title == "Queue" and launch.detail.contains("Outage 8s"))
		launch.button_down.emit()
		launch.pressed.emit()
		await _shot("OutageQueue")
		assert(ops.menu == "train" and hud.bar.queue[3].visible and ops.orders.size() == 4)
		launch.button_down.emit()
		launch.pressed.emit()
		ops.defense.outage = 0
		ops.defense.kind = ""
		hud.bar.keys[0].pressed.emit()
		assert(ops.squad.armed == "MOVE" and ops.orders.size() == 4)
		ops.cancel()
	ops.select_unit(game.rover)
	var foundry := ops.grid.at(cell)
	ops.grid.damage(foundry, foundry.max_hp)
	var count := ops.orders.size()
	funds = GameState.credits
	assert(ops.training_hold() == "Build foundry")
	await _shot("LostFoundry")
	var recover := hud.bar._choice("train")
	assert(recover.enabled and recover.op == "queue")
	if capture:
		var key := hud.bar.launch[1]
		assert(key.title == "Queue" and not key.disabled)
		key.button_down.emit()
		key.pressed.emit()
	else:
		assert(hud.bar.release_action(recover))
	await _shot("Refund")
	assert(ops.menu == "train" and ops.build == "" and GameState.credits == funds)
	assert(not ops.training_reason(head.code).is_empty())
	if capture:
		var last := hud.bar.queue[count - 1]
		assert(last.visible and hud.rows[0].disabled and hud.rows[0].text.contains("Build foundry"))
		last.button_down.emit()
		last.pressed.emit()
	else:
		hud.bar._dispatch("cancel", ops.orders.back())
	assert(ops.orders.size() == count - 1 and GameState.credits == funds + 350 and is_same(ops.orders[0], head))
	ops.cancel()


func _outpost(scout: UnitBase) -> void:
	var point := Vector2(18, -14)
	assert(ops.grid.establish_outpost(ops.grid.cell_at(point), 891.0))
	ops.forward.holds[point] = {"ip": NetworkSim.EAST, "progress": 0.3, "contested": false}
	game.zoom = 17
	game._camera(0)
	hud._prepare_field()
	hud.damage_key.size = Vector2.ZERO
	await _shot("Outpost")
	assert(hud._alert_count() == 1 and hud.bar.wheel_actions()[7].destination == point)
	if capture:
		assert(hud.damage_key.visible and hud.damage_key.get_rect().has_area() and not hud.next_alert.visible)
	hud.report_damage(scout.pos, 1.6, scout.code, scout)
	hud.damage_key.button_down.emit()
	hud.next_alert.pressed.emit()
	assert(hud._alert_count() == 2 and hud.bar.wheel_actions()[7].destination == scout.pos)
	var initial := game.focus
	hud.damage_key.pressed.emit()
	assert(game.focus == initial and hud.reports.size() == 1)
	await _shot("NextThreat")
	hud.next_alert.pressed.emit()
	hud.damage_key.button_down.emit()
	hud.damage_key.pressed.emit()
	assert(game.focus == point and hud.reports.size() == 1)
	hud.age_reports(9)
	if capture:
		game._camera(0)
		hud.bar.queue_rect = Rect2(game.screen(point, 4) - Vector2.ONE * 16, Vector2.ONE * 32)
		assert(hud._capture_risk() == point)
		await _shot("ClosedQueue")
		assert(not hud.bar.queue_rect.has_area() and not hud._capture_risk().is_finite())
		await _shot("VisiblePost")
		assert(not hud.damage_key.visible)
	ops.forward.holds.clear()
	game.focus = initial


func _ready() -> void:
	game.set_process(false)
	game.parser.set_process(false)
	AudioSynth.muted = true
	for stem: AudioStreamPlayer in AudioSynth._score:
		stem.stop()
	OrbitUI.motion = false
	assert(GameState.start_game("Kinetix Corp", 173, 192, 2, 1, true, 0, [], [], true, 0))
	GameState.planets.open_conflict = true
	hud.touch = get_window().size.x < 1000
	hud.narrow_phone = get_window().size.x < 360
	if capture and hud.touch and not hud.compact:
		hud.handheld = true
		hud._layout()
	game.follow = false
	game.focus = CombatUnitAI.HOME + Vector2(-6, 1)
	game._camera(0)
	game.notice_seconds = 0
	ops.select_group([])
	ops.vision.refresh()
	ops._contacts()
	await _shot("Idle")
	var plan: Dictionary = ops.advisor.plans.pending.build.duplicate()
	var center := ops.grid.center(plan.cell)
	var obstruction := Rect2(game.screen(center) - Vector2.ONE * 16, Vector2.ONE * 32)
	hud.tags.append(obstruction)
	assert(not hud.plans._pad(center, FieldHUD.GOLD, true))
	hud.tags.pop_back()
	assert(ops.advisor.plans.pending.build == plan)
	if capture:
		var origin := game.focus
		var span := game.zoom
		var angle := game.yaw
		game.focus = Vector2(41, 42)
		game.zoom = 52
		game.yaw = 0.37 + PI
		await _shot("Marker")
		assert(game.marker.has_area())
		game.focus = origin
		game.zoom = span
		game.yaw = angle
		game._camera(0)
	ops.select_unit(game.rover)
	ops.speed = 4
	GameState.planets.deliver("", 100)
	game.rover.cooldown = 1.1
	await _shot("Selection")
	if capture:
		assert(hud.bar.focus.detail.contains("Reload 1.1s"))
		assert(not hud.bar.launch[0].active)
		var buttons := hud.bar.keys.slice(0, hud.bar.count) + hud.bar.launch + [hud.bar.focus]
		for i: int in buttons.size():
			var bounds: Rect2 = buttons[i].get_rect()
			for j: int in i:
				assert(not bounds.grow(-1).intersects(buttons[j].get_rect()))
		assert(game.wheel.open_at(hud.size * 0.5, FieldWheel.KEYBOARD, true))
		game.wheel._focus(5)
		await _shot("Large")
		game.end_wheel_focus()
		hud.arm("PATROL")
		ops.squad.mark_patrol(game, game.rover.pos)
		ops.squad.mark_patrol(game, game.rover.pos + Vector2(8, 0))
		await _shot("Patrol")
		assert(ops.squad.armed == "PATROL" and ops.squad.draft.size() == 2)
		ops.cancel()
		game.notice_seconds = 0
	var price := ops.grid.cost("SilicaRefinery")
	GameState.credits = price - 5
	hud.toggle("build")
	await _shot("Shortage")
	if capture:
		assert(hud.bar.launch[0].active and not hud.bar.launch[1].active)
		var offer := hud.rows[hud.entries.find("SilicaRefinery")].text
		assert(offer.contains("Need 5 more CR") and offer.contains("%+d MW" % ops.grid.power_after("SilicaRefinery")))
	GameState.credits = 2000
	ops.blueprint("SilicaRefinery")
	ops.update_preview(game.screen(CombatUnitAI.HOME))
	ops.ghost.visible = not hud.touch
	ops.place(GridBuilder.HQ)
	assert(ops.ghost.visible and not ops.reason(ops.cursor).is_empty())
	var previous := game.focus
	var credits: int = GameState.credits
	var mine := ops.spawn("CrawlerHarvester", Vector2(41, 42))
	mine.cargo = 72.0
	ops.vision.refresh()
	await _shot("Placement")
	var other := ops.spawn("KestrelScout", Vector2(-60, 32))
	ops.vision.refresh()
	ops._contacts()
	var source := Vector2(90, -20)
	assert(not ops.vision.sees(source))
	ops.battle._hit(other, 28, NetworkSim.EAST, source)
	ops.battle._hit(mine, 650, NetworkSim.EAST, source)
	ops.battle._hit(mine, 2, NetworkSim.EAST, source)
	assert(hud.reports.size() == 2 and hud.reports[0].victim == mine)
	assert(not ops.vision.sees(source) and previous == game.focus)
	await _shot("Raid")
	hud.next_alert.pressed.emit()
	assert(hud.bar.wheel_actions()[7].destination == other.pos)
	await _shot("Cycle")
	hud.damage_key.pressed.emit()
	assert(game.focus == other.pos and hud.site_saved())
	await _shot("Located")
	hud.locate_damage()
	assert(game.focus == mine.pos and hud.reports.is_empty())
	hud.return_to_site()
	assert(game.focus == previous and ops.build == "SilicaRefinery" and ops.speed == 4 and ops.unit == game.rover)
	assert(GameState.credits == credits and not hud.site_saved())
	ops.cancel()
	hud.toggle("build")
	hud.report_damage(other.pos, 1.6, other.code, other)
	assert(hud.reports.size() == 1)
	await _shot("BuildAlert")
	ops.hazard.warning = 4
	ops.hazard.center = mine.pos
	assert(hud.breach_leads())
	await _shot("Breach")
	hud.next_alert.pressed.emit()
	assert(not hud.breach_leads() and hud.bar.wheel_actions()[7].destination == other.pos)
	ops.cancel()
	await _production()
	ops.hazard.warning = 0
	hud.age_reports(9)
	ops.cancel()
	await _outpost(other)
	GameState.planets.result = "Cores secured"
	game.notice_seconds = 0
	GameState.planets.award = 90
	hud._settled = true
	await _shot("Result")
	print("Kharos HUD passed. Grouping, cycling, return to preview and no spend at ", get_window().size)
	get_tree().quit(0)
