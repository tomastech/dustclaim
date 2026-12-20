class_name KharosLessonTest
extends FieldWheelTest

@onready var lesson: KharosLesson = game.lesson
@onready var hud: FieldHUD = game.hud
var interrupted := 0


func _frame() -> void:
	game._process(0.0)
	hud.queue_redraw()
	await get_tree().process_frame
	await get_tree().process_frame


func _click(control: Control) -> void:
	assert(control.is_visible_in_tree())
	var at := control.get_global_rect().get_center()
	_mouse(at, true)
	_mouse(at, false)


func _targets(command: String) -> void:
	assert(lesson._command == command and lesson.action.visible and lesson.skip.visible)
	var plate := Rect2(0, 0, 337, 75)
	for button: BaseButton in [lesson.action, lesson.skip]:
		assert(plate.encloses(button.get_rect()))
		assert(button.size.x * 320 >= 48 * 450 and button.size.y * 320 >= 48 * 450)
	assert(not lesson.action.get_rect().intersects(lesson.skip.get_rect()))


func _start(speed: int) -> void:
	game.open_setup(true)
	game.setup.destination = 0
	await _frame()
	_click(game.setup.drill)
	await _frame()
	assert(GameState.practice and ops.advisor.paused and not ops.paused and GameState.credits == 2000)
	assert(ops.battle.relay.active() == false and GameState.planets.protected)
	assert(not is_instance_valid(lesson._probe) and lesson._share == 0 and lesson._clock == 0.0)
	ops.speed = speed


func _interrupt(heading: String) -> void:
	var cue := lesson._card(hud)
	assert(not cue.is_empty() and cue[0].begins_with(heading), str([heading, cue, hud.fold.visible]))
	var peer := ops.spawn("KestrelScout", game.rover.pos + Vector2.UP * 5, "peer")
	assert(ops.spotted(peer) and lesson._card(hud).is_empty())
	assert(not lesson.skip.visible and not lesson.action.visible)
	ops.destroy(peer, "")
	assert(lesson._card(hud) == cue)
	interrupted += 1


func _primary(label: String) -> void:
	for button: CommandBar.Action in hud.bar.keys:
		if button.visible and button.op == "primary":
			assert(button.title == label)
			_click(button)
			return
	assert(false, "Missing " + label)


func _place(paved: bool) -> void:
	var here := ops.grid.center(GridBuilder.HQ + Vector2i(-1, 4))
	for row: int in [0, 1] if paved else [1]:
		assert(ops.menu == "build" and not lesson.available(hud))
		_click(hud.rows[row])
		await _frame()
		assert(not hud.fold.visible and ops.build == ("Foundation" if row == 0 else "SilicaRefinery"))
		var at := game.screen(here)
		assert(not hud.covers(at))
		_mouse(at, true)
		_mouse(at, false)
		await _frame()
	assert(ops.structure and ops.structure.code == "SilicaRefinery" and ops.structure.remaining > 0.0)
	assert(GameState.credits == (1220 if paved else 1400))


func _collect(first: bool) -> void:
	if first:
		_interrupt("REFINERY")
	for i: int in 410 / int(ops.speed) + 1:
		game._process(0.05)
	await _frame()
	if first:
		_interrupt("FIRST HAUL")
	_primary("Crawler")
	await _frame()
	if first:
		_interrupt("CRAWLER")
	worker = ops.unit
	assert(worker and worker.code == "CrawlerHarvester")
	_primary("Harvest")
	await _frame()
	assert(worker.state == "SEEK_SILICA" and worker.mine == 2)
	if first:
		_interrupt("ON THE WAY")
	var states: Array[String] = []
	for step: int in 900:
		game._process(0.05)
		if worker.state in ["HARVESTING", "RETURN_TO_REFINERY", "UNLOADING"] and worker.state not in states:
			states.append(worker.state)
			if first:
				_interrupt("LOADING" if worker.state == "HARVESTING" else "INTAKE")
		if GameState.planets.delivered[0] > 0:
			print("Practice ", ops.speed, "x delivery after ", (step + 1) * 0.05 * ops.speed, " s from Harvest at ", worker.pos)
			break
	await _frame()
	assert(states.size() == 3 and worker.hp == 850 and worker.cargo == 0 and worker.state == "IDLE")
	assert(GameState.planets.shares[0] == 100 and GameState.planets.delivered[0] == 100)
	assert(lesson._worker == worker and lesson._command == "DRILL" and not lesson._probe)
	if first:
		_interrupt("+100 SHARE")



func _drill(outcome: String) -> void:
	var total := ops.units.size()
	if outcome == "clear":
		_key(KEY_F2)
		_key(KEY_F2, false)
	else:
		_click(lesson.action)
	await _frame()
	assert(lesson._probe and lesson._clock == 5.0 and not lesson.skip.visible and ops.units.size() == total + 1)
	assert(ops.spotted(lesson._probe) and ops.unit == worker)
	_key(KEY_P)
	game._process(0.1)
	assert(ops.paused and lesson._clock == 5.0)
	_key(KEY_P)
	for i: int in 20:
		game._process(0.05)
	assert(is_equal_approx(lesson._clock, 4.0) and worker.hp == 850)
	match outcome:
		"clear":
			_key(KEY_V)
			assert(ops.squad.armed == "MOVE")
			var at := game.screen(worker.pos + Vector2.UP * 9)
			_mouse(at, true)
			_mouse(at, false)
			assert(worker.state == "MOVE")
		"stop":
			worker.hp = 80
		"covered":
			var scout: UnitBase = lesson._probe
			var cover := ops.spawn("VanguardRover", scout.pos + Vector2.RIGHT * 4)
			cover.cooldown = 60.0
	for i: int in 79:
		game._process(0.05)
	if outcome == "hit":
		assert(worker.hp == 850 and is_equal_approx(lesson._clock, 0.05))
	game._process(0.05)
	if outcome == "hit":
		assert(is_equal_approx(worker.hp, 835.6) and is_equal_approx(lesson._repay, 14.4))
	for i: int in 17:
		game._process(0.05)
	var expected := {"hit": "Hit / Hull restored", "clear": "Crawler clear", "stop": "Drill stopped", "covered": "Crawler covered"}
	assert(lesson._outcome == expected[outcome], str([lesson._outcome, outcome]))
	assert(worker.hp == (80 if outcome == "stop" else 850) and lesson._repay == 0.0)
	assert(lesson._probe == null and lesson._clock == 0.0)
	for bot: UnitBase in ops.units:
		assert(bot.faction != "peer")
	assert(lesson._cue(ops).is_empty() and not lesson.guiding and GameState.planets.protected)
	assert(GameState.planets.shares[0] == 100)
	print("Practice ", ops.speed, "x / ", lesson._outcome, " / ", worker.hp, " HP")


func _ready() -> void:
	game.set_process(false)
	game.parser.set_process(false)
	AudioSynth.muted = true
	for layer: AudioStreamPlayer in AudioSynth._score:
		layer.stop()
	await _start(1)
	_interrupt("ORDERS")
	_toggle()
	await _frame()
	assert(not hud.fold.visible)
	_key(KEY_ESCAPE)
	var narrow := hud.narrow_phone
	hud.narrow_phone = true
	await _frame()
	_interrupt("BUILD")
	_targets("COST")
	_click(hud.fold)
	await _frame()
	assert(hud.folded and not lesson.action.visible and not lesson.skip.visible)
	_click(hud.fold)
	await _frame()
	_click(lesson.action)
	await _frame()
	_interrupt("780 CR")
	_targets("BACK")
	_click(lesson.action)
	await _frame()
	_targets("COST")
	_key(KEY_F2)
	_key(KEY_F2, false)
	await _frame()
	_targets("BACK")
	hud.narrow_phone = narrow
	_key(KEY_F2)
	_key(KEY_F2, false)
	await _frame()
	assert(lesson._command == "COST" and GameState.credits == 2000)
	_key(KEY_ASCIITILDE, true, true)
	_key(KEY_ASCIITILDE, false, true)
	for i: int in 5:
		_key(KEY_DOWN)
	assert(dial.list and dial.selected == 4)
	_key(KEY_ENTER)
	await _frame()
	await _place(true)
	await _collect(true)
	hud.narrow_phone = true
	await _frame()
	_targets("DRILL")
	_click(lesson.skip)
	hud.narrow_phone = narrow
	await _frame()
	assert(lesson._card(hud).is_empty() and not lesson.guiding and game.marker.has_area())
	_key(KEY_F2)
	_key(KEY_F2, false)
	assert(not lesson._probe)
	for speed: int in [1, 4]:
		for outcome: String in ["clear", "hit", "stop", "covered"]:
			OrbitUI.motion = speed == 1
			await _start(speed)
			assert(not lesson.guiding and lesson._card(hud).is_empty())
			_key(KEY_B)
			await _frame()
			await _place(false)
			await _collect(false)
			await _drill(outcome)
	assert(interrupted == 11)
	assert(not FileAccess.file_exists(GameState.SAVE_PATH) and not FileAccess.file_exists(PlanetRun.PROFILE))
	print("Kharos lesson passed / 11 interruptions, Skip, repeat, nine loads, eight safe drills")
	get_tree().quit()
