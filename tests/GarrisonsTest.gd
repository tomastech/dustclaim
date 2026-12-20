class_name GarrisonsTest
extends Node

@onready var game: RelayField = $TacticalWorld
@onready var ops: FieldOperations = game.ops
@onready var ai: FieldAdvisor = ops.advisor


func _ready() -> void:
	get_tree().quit(1)
	AudioSynth.muted = true
	game.parser.submit("new 1 173 classic confirm")
	ops.opening.reset({}, false)
	var hq: BuildingBase = ops.grid.at(GridBuilder.HQ)
	var cell: Vector2i = ops.grid.cell_at(Vector2(18, 36))
	assert(ops.grid.establish_outpost(cell, 891.0))
	var post: BuildingBase = ops.grid.at(cell)
	var guard: UnitBase = ops.units[1]
	var sentry: UnitBase = ops.units[2]
	var crew: Garrisons = ai.garrisons
	ops.select_unit(game.rover)
	assert(crew.count(hq) == 0 and crew.count(post) == 0)
	ai.standing.set_guards(hq, 1)
	ai.standing.set_guards(post, 2)
	ai.tick(0.5)
	assert(crew.count(hq) == 1 and crew.count(post) == 1 and crew.arrived(post) == 0)
	assert(crew.assigned(guard) and crew.assigned(sentry) and not crew.assigned(game.rover))
	assert(guard.state == "RETURN" and guard.path[-1].distance_to(post.world_pos) <= ForwardBases.RADIUS)
	ops.hold()
	var extra: UnitBase = ops.spawn("VanguardRover", game._nearest(CombatUnitAI.HOME + Vector2.UP * 14.0))
	extra.hp = extra.maximum * 0.1
	ai.tick(0.5)
	assert(not crew.assigned(extra) and game.rover.holding)
	extra.hp = extra.maximum
	ai.tick(0.5)
	assert(crew.count(post) == 2 and crew.assigned(extra) and not extra.path.is_empty())
	assert(guard.path[-1].distance_to(extra.path[-1]) >= 3.8)
	for step: int in 360:
		for bot: UnitBase in [guard, sentry, extra]:
			bot.advance(0.05)
		if step % 8 == 0:
			ai.tick(0.4)
	assert(crew.arrived(post) == 2 and crew.arrived(hq) == 1)
	assert(guard.state == "IDLE" and not ai._idle(guard) and ai._scout() == null)

	var intruder: UnitBase = ops.spawn("VanguardRover", game._nearest(post.world_pos + Vector2.UP * 7.0), "peer")
	ops.vision.refresh()
	ops._contacts()
	ai.tick(0.5)
	assert(guard.focus_target == intruder and extra.focus_target == intruder)
	assert(ai.is_responding(guard) and sentry.focus_target == null and crew.arrived(hq) == 1)
	var attack_point: Vector2 = intruder.pos
	intruder.pos = game._nearest(CombatUnitAI.HOME + Vector2.UP * 8.0)
	ops.vision.refresh()
	ai.tick(0.5)
	assert(sentry.focus_target == intruder and guard.focus_target == null and extra.focus_target == null)
	assert(crew.arrived(post) == 2)
	intruder.pos = attack_point
	ops.vision.refresh()
	ai.tick(0.5)
	assert(guard.focus_target == intruder and sentry.focus_target == null)
	ops.select_unit(guard)
	ops.move_selected(game._nearest(CombatUnitAI.HOME + Vector2.RIGHT * 18.0))
	ai.tick(0.5)
	assert(not crew.assigned(guard) and guard.state == "MOVE" and crew.count(post) == 1)
	ai.set_paused(true)
	assert(guard.state == "MOVE" and extra.state == "IDLE" and crew.count(post) == 0 and crew.count(hq) == 0)
	ops.destroy(intruder, "")
	ai.set_paused(false)
	ai.tick(0.5)
	assert(crew.arrived(post) == 1 and crew.arrived(hq) == 1)
	ai.standing.set_guards(post, 0)
	ai.tick(0.5)
	assert(ai._idle(extra) and crew.count(post) == 0)
	ai.standing.set_guards(post, 2)
	ai.tick(0.5)
	assert(crew.assigned(extra))
	ops.destroy(extra, "")
	var recruit: UnitBase = ops.spawn("VanguardRover", game._nearest(CombatUnitAI.HOME + Vector2.UP * 14.0))
	ai.tick(0.5)
	assert(crew.assigned(recruit) and recruit.state == "RETURN" and crew.count(post) == 1)
	ops.grid.surrender(post)
	ai.tick(0.5)
	assert(ai._idle(recruit) and crew.count(post) == 0 and crew.count(hq) == 1)
	ai.toggle("defense")
	assert(not crew.assigned(sentry) and guard.state == "MOVE" and game.rover.holding)
	print("AEGIS garrisons, travel, local interception, player control, losses and replacement passed")
	get_tree().quit(0)
