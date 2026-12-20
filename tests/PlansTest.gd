class_name PlansTest
extends Node

@onready var game: RelayField = $TacticalWorld
@onready var ops: FieldOperations = game.ops
@onready var ai: FieldAdvisor = ops.advisor
@onready var plans: AegisPlans = ai.plans
@onready var ui: PlanOverlay = game.hud.plans


func _new() -> void:
	assert(GameState.start_game("Kinetix Corp", 173, 192, 2, 1))
	assert(plans.pending.has("build") and plans.pending.size() == 1)
	assert(plans.reviewing.is_empty() and not plans.editing)


func _alternate(code: String, origin: Vector2i) -> Vector2i:
	for x: int in range(-5, 6):
		for z: int in range(-5, 6):
			var cell: Vector2i = origin + Vector2i(x, z)
			if cell != origin and ops.opening.site_reason(code, cell).is_empty():
				return cell
	return OpeningPlan.NONE


func _opening() -> void:
	_new()
	var site: Vector2i = plans.pending.build.cell
	var code: String = plans.pending.build.code
	var other: Vector2i = _alternate(code, site)
	assert(other != OpeningPlan.NONE)
	ui.toggle()
	assert(ops.menu == "plans" and plans.reviewing == "build")
	for i: int in 32:
		game._process(0.25)
	assert(plans.pending.build.seconds == 6 and ops.grid.buildings.size() == 1)
	assert(ops.opening.link_delay == 0.0 and not ai.paused)
	ui._edit()
	assert(ui.click(game.screen(CombatUnitAI.HOME), false))
	assert(plans.editing and plans.pending.build.cell == site)
	assert(ui.click(game.screen(ops.grid.center(other)), false))
	assert(not plans.editing and plans.pending.build.cell == other)
	assert(plans.pending.build.manual and ops.opening.next_cell() == other)
	var saved: Dictionary = JSON.parse_string(JSON.stringify(ops.snapshot()))
	assert(ops.valid(saved))
	var invalid: Dictionary = saved.duplicate(true)
	invalid.advisor.plans.pending.build.cell[0] = 3.5
	assert(not ops.valid(invalid))
	invalid = saved.duplicate(true)
	invalid.advisor.plans.pending.build.seconds = -1
	assert(not ops.valid(invalid))
	ops.reset(saved)
	assert(plans.reviewing.is_empty() and plans.pending.build.cell == other)
	ui.toggle()
	ui._approve()
	assert(ops.grid.at(other).code == code and GameState.credits == 1220)
	assert(ops.menu.is_empty() and not plans.approve("build"))
	_new()
	ui.toggle()
	ui._cancel()
	assert(code not in ops.opening.queue and GameState.credits == GameState.STARTING_CREDITS)
	assert(plans.pending.build.code == "GeothermalTap" and not ai.paused)


func _stage_orders() -> void:
	_new()
	ai.set_priority("trade", 3)
	ai.set_priority("aggression", 3)
	ai.set_autoplay(true)
	ops.battle._opening = 0
	ops.battle.reveal(NetworkSim.EAST)
	ops.battle.reveal(NetworkSim.WEST)
	for i: int in 5:
		ops.spawn("VanguardRover", CombatUnitAI.RALLY + Vector2(3, i * 4), "")
	GameState.structures.SilicaRefinery = 1
	for site: Dictionary in ops.industry.sites:
		site.remaining = 0.0
	GameState.raw_silica = 40
	ops.diplomacy._invite(NetworkSim.WEST, "route", 120)
	assert(ops.diplomacy.auto_negotiate(3, 2) != "")
	ai.pilot._attack()
	assert(plans.pending.raid.ip == NetworkSim.EAST and plans.pending.trade.ip == NetworkSim.WEST)


func _concurrent() -> void:
	_stage_orders()
	ui.review("raid")
	plans.tick(5.0)
	assert(plans.pending.raid.seconds == 18.0 and plans.pending.trade.seconds == 13.0)
	ui._edit()
	ui._change(NetworkSim.WEST)
	assert(plans.editing and plans.pending.raid.ip == NetworkSim.EAST)
	ui._cancel()
	assert(ai.autoplay and not ai.paused and not plans.pending.has("raid"))
	assert(plans.blocked("raid", NetworkSim.EAST) and not plans.blocked("trade", NetworkSim.WEST))
	ai.set_paused(true)
	plans.tick(20.0)
	assert(plans.pending.trade.seconds == 13.0)
	ai.set_paused(false)
	plans.tick(13.0)
	assert(not plans.pending.has("trade") and ops.convoys.route(NetworkSim.WEST).seller == "")
	assert(ops.convoys.ships.size() == 1 and GameState.raw_silica == 0)
	plans.tick(AegisPlans.DEFER)
	assert(not plans.blocked("raid", NetworkSim.EAST))
	ai.pilot._attack()
	assert(plans.pending.has("raid"))
	ai.set_autoplay(false)
	assert(not plans.pending.has("raid") and not ai.paused)


func _outpost() -> void:
	game.parser.submit("new 1 173 classic confirm")
	ops.opening.reset({}, false)
	assert(game.rover.travel(Vector2(23, 30), "MOVE"))
	for i: int in 220:
		game._process(0.05)
	ai.set_priority("expansion", 2)
	var site: Vector2i = ops.grid.cell_at(Vector2(18, 36))
	var other: Vector2i = _alternate("Outpost", site)
	assert(other != OpeningPlan.NONE)
	assert(plans.propose("outpost", "", "Outpost", other, "Reach surveyed ore."))
	ui.review("outpost")
	ui._edit()
	ui._change("", site)
	assert(not plans.editing and plans.pending.outpost.cell == site)
	var prior: int = GameState.credits
	GameState.credits = 1
	assert(not plans.approve("outpost") and ops.grid.at(site) == null)
	GameState.credits = prior
	ui._approve()
	assert(ops.grid.at(site).outpost and GameState.credits == prior - ops.grid.cost("Outpost"))


func _ready() -> void:
	AudioSynth.muted = true
	if "--capture" in OS.get_cmdline_user_args():
		for stem: AudioStreamPlayer in AudioSynth._score:
			stem.stop()
		_stage_orders()
		ops.paused = true
		game.zoom = 58.0
		for kind: String in ["build", "raid", "trade"]:
			if kind != "build":
				ops.spawn("VanguardRover", CombatUnitAI.BASES[plans.pending[kind].ip] + Vector2.UP * 14, "")
				ops.vision.refresh()
				ops._contacts()
			ui.review(kind)
			for frame: int in 3:
				await RenderingServer.frame_post_draw
			var image: Image = get_viewport().get_texture().get_image()
			if image.save_png("user://" + kind + ".png") != OK:
				get_tree().quit(1)
				return
		await get_tree().create_timer(0.3).timeout
		print("Plan captures saved to ", OS.get_user_data_dir())
		get_tree().quit(0)
		return
	get_tree().quit(1)
	_opening()
	_concurrent()
	_outpost()
	print("AEGIS map review, independent timers, site redirects, budgets and cancellations passed")
	get_tree().quit(0)
