class_name SentryTest
extends HistoryTest

const PIN: Vector2 = Vector2(41, 42)
const EAST: String = NetworkSim.EAST


func _sentry_field(speed: int) -> void:
	if not GameState.start_game("Cipher-Vane Collective", 173, 192, 2, 1, false):
		push_error("Sentry setup failed")
		get_tree().quit(1)
		return
	ops.opening.reset({}, false)
	ops.advisor.set_paused(true)
	game.hud.folded = true
	game.follow = false
	game.focus = CombatUnitAI.HOME
	game.zoom = 21
	game.yaw = 0.1
	game._camera(0)
	ops.speed = speed
	ops.alerts.clear()


func _expose_crawler(speed: int) -> UnitBase:
	_sentry_field(speed)
	var turret: Vector2 = PIN + Vector2(12, 0)
	ops.industry._build(EAST, "GeothermalTap", 0.0, turret + Vector2(0, 12))
	ops.industry._build(EAST, "PulseTurret", 0.0, turret)
	var bot: UnitBase = ops.spawn("CrawlerHarvester", PIN)
	ops.select_unit(bot)
	ops.hold()
	ops.select_unit(game.rover)
	ops.vision.refresh()
	ops._contacts()
	ops.menu = "build"
	game.notice_seconds = 0
	ops.alerts.clear()
	return bot


func _turret(speed: int) -> bool:
	var bot: UnitBase = _expose_crawler(speed)
	AudioSynth._next_play.clear()
	var hp: float = bot.hp
	var hits: int = 0
	var hud: FieldHUD = game.hud
	var ping: FieldHUD.DamageReport
	var first: int = -1
	for frame: int in 3600:
		game._process(1.0 / 60)
		if bot.hp == hp:
			continue
		hp = bot.hp
		hits += 1
		if first < 0:
			first = frame
			ping = hud.reports[0]
			assert(AudioSynth._next_play.has("sentry"))
			# Clear the mixer cooldown so a duplicate cue cannot hide behind it.
			AudioSynth._next_play.erase("sentry")
		assert(hud.reports.size() == 1 and hud.reports[0] == ping and ping.point == PIN)
		assert(not AudioSynth._next_play.has("sentry"))
		assert(ping.health == roundi(hp * 100.0 / bot.maximum))
		if hits in [1, 13] or hp <= 0:
			await _photo("UnderFire%d-%02d" % [speed, hits])
			if capture:
				assert(hud.damage_key.visible and not hud.damage_key.get_rect().intersects(hud.tray))
		if hp <= 0:
			print("Sentry %dx / %d shots over %d frames / one warning and audio cue" % [speed, hits, frame - first])
			break
	assert(hp <= 0 and hits == 27 and ping.health == 0)
	hud.age_reports(4)
	assert(hud.reports.size() == 1)
	hud.age_reports(4.1)
	assert(hud.reports.is_empty())
	return true


func _last_sensor(motion: bool) -> void:
	OrbitUI.motion = motion
	var bot: UnitBase = _expose_crawler(4)
	ops.menu = ""
	game.focus = PIN + Vector2.RIGHT * 3.0
	game._camera(0)
	bot.hp = 1.0
	game._process(1.0 / 30)
	var war: CombatUnitAI = ops.battle
	assert(bot.hp <= 0.0 and war.shots.is_empty() and not ops.vision.sees(PIN))
	assert(war.reactions.size() == 1 and war.reactions[0].own_loss and not war.reactions[0].has("attacker"))
	assert(history.scars.size() == 1 and not ops.renderer.flash.visible)
	assert(ops.renderer.debris.multimesh.visible_instance_count == 0)
	await _photo("LastSensor" if motion else "LastSensorStill")
	for i: int in 3:
		game._process(0.25)
	assert(war.reactions.is_empty() and not ops.vision.sees(PIN))

	_sentry_field(1)
	var drone: UnitBase = ops.spawn("SkyCraneDrone", PIN)
	ops.vision.refresh()
	war._hit(drone, 1000, EAST)
	ops.vision.refresh()
	war._advance_shots(0.30)
	assert(not ops.vision.sees(PIN) and history.scars.is_empty())
	var saved: Dictionary = JSON.parse_string(JSON.stringify(ops.snapshot()))
	assert(ops.valid(saved) and saved.history.drops == [[PIN.x, 0.30, PIN.y, true]])
	AudioSynth._next_play.clear()
	ops.reset(saved)
	assert(not ops.vision.sees(PIN) and war.reactions.size() == 1)
	war._advance_shots(CombatUnitAI.AIR_FALL - 0.31)
	assert(history.scars.is_empty())
	war._advance_shots(0.02)
	assert(history.scars == [Vector3(PIN.x, 4.0, PIN.y)] and not history.snapshot().has("drops"))
	assert(not AudioSynth._next_play.has("impact") and not AudioSynth._next_play.has("touchdown"))
	# Older three-value rows still require a live observer.
	saved.history.drops[0][3] = 1
	assert(not ops.valid(saved))
	saved.history.drops[0].pop_back()
	assert(ops.valid(saved))
	ops.reset(saved)
	war._advance_shots(CombatUnitAI.AIR_END)
	assert(war.reactions.is_empty() and history.scars.is_empty())


func _vault_report(speed: int) -> void:
	_sentry_field(speed)
	game.focus = Vector2(-55, 52)
	game._camera(0)
	var hud: FieldHUD = game.hud
	var before: float = ops.grid.buildings[0].hp
	var motion: bool = OrbitUI.motion
	OrbitUI.motion = speed == 1
	ops.menu = "build"
	ops.paused = true
	ops.battle.core_breach.emit(75, 0)
	ops.battle.core_breach.emit(75, 14)
	assert(hud.reports.size() == 1 and hud.reports[0].transfer == "−75 CR · −14 silica")
	var report: FieldHUD.DamageReport = hud.reports.front()
	assert(report.label == "CORE RAIDED" and report.point == CombatUnitAI.HOME)
	game._process(0.25)
	assert(report.left == 8.0 and hud._vault_time == 2.4)
	await _photo("Vault%d-Remote" % speed)
	hud.locate_damage()
	assert(hud.reports.is_empty() and game.focus == CombatUnitAI.HOME)
	assert(ops.menu == "build" and game.selected and ops.speed == speed)
	ops.menu = ""
	await _photo("Vault%d-Close" % speed)
	hud.age_reports(3.0)
	assert(hud._vault_time == 0 and ops.grid.buildings[0].hp == before and ops.history.scars.is_empty())
	game.focus = PIN
	game._camera(0)
	ops.battle.core_breach.emit(0, 0)
	assert(hud.reports.size() == 1 and hud.reports[0].label == "CORE HELD")
	assert(hud.reports[0].transfer == "No resources lost")
	OrbitUI.motion = motion


func _repair_report(speed: int) -> bool:
	_sentry_field(speed)
	var hud: FieldHUD = game.hud
	hud.folded = false
	game.focus = PIN
	game.zoom = 31
	assert(ops.grid.place("Foundation", PAD) and ops.grid.place("SilicaRefinery", PAD))
	var plant: BuildingBase = ops.grid.at(PAD)
	ops.grid.tick(plant.remaining - 0.18)
	ops.advisor.tier = 3
	ops.advisor.enabled.repair = true
	ops.advisor.set_paused(false)
	ops.select_unit(game.rover)
	game._process(0.0)
	AudioSynth._next_play.clear()
	ops.battle._damage_home(EAST, plant, plant.max_hp * 0.81)
	assert(hud.reports.size() == 1 and AudioSynth._next_play.has("sentry"))
	var card: FieldHUD.DamageReport = hud.reports[0]
	assert(card.health == 19 and card.point == plant.world_pos)
	AudioSynth._next_play.erase("sentry")
	game._process(0.0)
	await _photo("Repair%d-Before" % speed)
	for frame: int in 90:
		game._process(1.0 / 60)
	assert(plant.hp == plant.max_hp and hud.reports.size() == 1 and hud.reports[0] == card)
	assert(card.health == 100 and is_equal_approx(card.left, 6.5))
	await _photo("Repair%d-After" % speed)
	if capture and "accessibility_name" in hud.damage_key:
		var description: String = hud.damage_key.get("accessibility_name")
		assert(description.contains("100%") and description.contains("REPAIRED"))
	# A second victim at this location takes over the report. Repairing the first cannot clear it.
	ops.advisor.set_paused(true)
	ops.battle._damage_home(EAST, plant, 100)
	var bot: UnitBase = ops.spawn("CrawlerHarvester", plant.world_pos + Vector2.UP * 7.0)
	ops.battle._hit(bot, 100, EAST)
	var health: int = card.health
	assert(ops.grid.repair(plant))
	hud.age_reports(0.1)
	assert(hud.reports.size() == 1 and card.point == bot.pos and card.health == health and health < 100)
	bot.hp = bot.maximum
	hud.age_reports(0.1)
	assert(card.health == 100 and not AudioSynth._next_play.has("sentry"))
	ops.battle._hit(game.rover, 10000, EAST)
	var loss: FieldHUD.DamageReport = hud.reports.back()
	assert(loss.health == 0)
	ops.respawn = 0.01
	game._process(0.05)
	hud.age_reports(0.1)
	assert(game.rover.hp > 0 and loss.health == 0)
	return true


func _locate(auto: bool, speed: int = 4) -> bool:
	_sentry_field(speed)
	OrbitUI.motion = not auto
	ops.advisor.set_paused(false)
	ops.advisor.set_autoplay(auto)
	var hud: FieldHUD = game.hud
	assert(hud.reports.is_empty())
	var bot: UnitBase = ops.spawn("CrawlerHarvester", PIN)
	ops.select_unit(bot)
	ops.hold()
	var center: Vector2 = ops.vein(5)
	var miner: UnitBase = ops.spawn("CrawlerHarvester", center)
	miner.cargo = 25.0
	ops.select_unit(miner)
	ops.hold()
	ops.select_unit(game.rover)
	ops.vision.refresh()
	ops._contacts()
	game.focus = Vector2(-55, 52)
	ops.menu = "build"
	game._process(0.0)
	var source: Vector2 = Vector2(90, -20)
	assert(not ops.vision.sees(source))
	var core: BuildingBase = ops.grid.buildings[0]
	ops.grid.damage(core, 1)
	assert(hud.reports.is_empty())
	ops.battle._hit(bot, 123, EAST, source)
	ops.battle._hit(bot, 12, EAST, source)
	ops.battle._damage_home(EAST, core, 10)
	assert(hud.reports.size() == 2 and hud.reports[0].point == PIN and hud.reports[1].point == core.world_pos)
	assert(hud.reports[1].health < 100)
	ops.hazard.vibrate(miner, 100)
	assert(hud.breach_visible())
	ops.paused = true
	var remaining: float = hud.reports[0].left
	game._process(0.25)
	assert(hud.reports[0].left == remaining)
	await _photo("TwinAlerts" + ("Still" if auto else ""))
	if capture:
		assert(hud.damage_key.visible and hud.breach_key.visible)
		assert(not hud.damage_key.get_rect().intersects(hud.breach_key.get_rect()))
		assert(hud.covers(hud.damage_key.get_rect().get_center()))
	if OS.has_feature("web"):
		game.set_process_input(true)
		game.set_process_unhandled_input(true)
		await _browser_step("alerts")
	else:
		hud.damage_key.pressed.emit()
	assert(game.focus == PIN and ops.paused and not ops.vision.sees(source))
	ops.paused = false
	game._process(0.0)
	await _photo("Located" + ("Still" if auto else ""))
	ops.battle._hit(bot, 5, EAST, source)
	assert(hud.reports.size() == 1)
	if OS.has_feature("web"):
		await _browser_step("crawler")
	else:
		var press: InputEventKey = InputEventKey.new()
		press.keycode = KEY_COMMA
		press.pressed = true
		game._unhandled_input(press)
	assert(game.focus == core.world_pos and hud.reports.is_empty())
	if OS.has_feature("web"):
		if game.focus != core.world_pos:
			return false
		await _browser_step("core")
		await _browser_step("breach")
		return game.focus == center and bot.holding and miner.holding and game.rover in ops.squad.members and ops.speed == 4 and ops.menu == "build"
	hud.breach_key.pressed.emit()
	assert(game.focus == center and bot.holding and miner.holding and game.rover in ops.squad.members)
	assert(ops.menu == "build" and ops.speed == speed and ops.advisor.autoplay == auto and not ops.advisor.paused)
	game.focus = PIN
	game._camera(0)
	var target: BuildingBase = ops.grid._spawn("RadarArray", GridBuilder.HQ + Vector2i.RIGHT * 6, 90, 0, false)
	ops.battle._damage_home(EAST, target, 900)
	assert(hud.reports.size() == 1 and hud.reports[0].health == 0)
	return true


func _browser_step(stage: String) -> void:
	game._process(0.0)
	await RenderingServer.frame_post_draw
	var previous: Vector2 = game.focus
	print("SENTRY ", JSON.stringify({"view": stage, "x": game.focus.x, "y": game.focus.y, "reports": game.hud.reports.size()}))
	while game.focus == previous and stage != "breach":
		await get_tree().process_frame


func _frames(count: int) -> void:
	for frame: int in count:
		game._process(1.0 / 60)
		await RenderingServer.frame_post_draw


func _record() -> bool:
	OrbitUI.motion = true
	var bot: UnitBase = _expose_crawler(4)
	game.zoom = 25.0
	game.hud.folded = false
	await _frames(138)
	assert(game.hud.reports.size() == 1 and bot.hp > 0)
	game.hud.damage_key.pressed.emit()
	await _frames(65)
	assert(game.focus == PIN and bot.holding)
	ops.menu = ""
	ops.select_unit(bot)
	await _frames(50)
	ops.move_selected(PIN - Vector2(17, 0))
	await _frames(120)
	assert(bot.pos.distance_to(PIN) > 16.0 and bot.hp > 0)
	_sentry_field(1)
	game.zoom = 21
	game.yaw = 0.18
	game.focus = PIN + Vector2(2, -2)
	var drone: UnitBase = ops.spawn("SkyCraneDrone", PIN, EAST)
	for x: int in [5, 10]:
		for z: int in [-5, 0, 5]:
			ops.spawn("VanguardRover", PIN + Vector2(x, z))
	ops.select_group([])
	ops.vision.refresh()
	ops._contacts()
	game.notice_seconds = 0
	for frame: int in 490:
		await _frames(1)
		if not is_instance_valid(drone) or drone.hp <= 0.0:
			break
	await _frames(154)
	return ops.history.scars.size() == 1 and AudioSynth._next_play.has("touchdown")


func _ready() -> void:
	if FileAccess.file_exists(GameState.SAVE_PATH) or FileAccess.file_exists(GameState.SAVE_PATH + ".tmp") or FileAccess.file_exists(PlanetRun.PROFILE):
		get_tree().quit(1)
		return
	game.set_process(false)
	game.set_process_input(false)
	game.set_process_unhandled_input(false)
	if OS.has_feature("web"):
		AudioSynth.muted = true
		if await _locate(true):
			print("SENTRY done")
		return
	AudioSynth.muted = false
	if "--record" in OS.get_cmdline_user_args():
		var success: bool = await _record()
		AudioSynth.muted = true
		for player: AudioStreamPlayer in AudioSynth._score:
			player.stop()
		await get_tree().process_frame
		get_tree().quit(0 if success else 1)
		return
	for stem: AudioStreamPlayer in AudioSynth._score:
		stem.stop()
	for motion: bool in [false, true]:
		await _last_sensor(motion)
	if not await _turret(4) or not await _turret(1) or not await _repair_report(1) or not await _repair_report(4):
		get_tree().quit(1)
		return
	AudioSynth.muted = true
	for speed: int in [1, 4]:
		await _vault_report(speed)
		if not await _locate(false, speed) or not await _locate(true, speed):
			get_tree().quit(1)
			return
	await get_tree().create_timer(0.25).timeout
	print("Last sensor, silent fall recovery, incoming fire, grouping, live repairs, rover loss, Locate, breach, fog and retained commands passed")
	get_tree().quit(0)
