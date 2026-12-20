class_name ImpactTest
extends Node

const CENTER: Vector2 = Vector2(41, 42)
const STEP: float = 1.0 / 60.0
const VANGUARD: String = "VanguardRover"
const CHASSIS: Array[String] = ["KestrelScout", "SpectreSaboteur", VANGUARD, "CrawlerHarvester", "BastionTank"]
const RADII: Array[float] = [2.875, 3.125, 3.375, 3.625, 4.0]

@onready var game: RelayField = $Main
@onready var ops: FieldOperations = game.ops

var capture: bool = "--capture" in OS.get_cmdline_user_args()
var photographs: bool = false


func _deploy(code: String, offset: Vector2, side: String = "") -> UnitBase:
	var unit: UnitBase = ops.spawn(code, CENTER + offset, side)
	unit.face(Vector2.LEFT if side.is_empty() else Vector2.RIGHT, 1.0)
	return unit


func _photo(label: String) -> bool:
	if not photographs:
		return true
	for i: int in 3:
		await RenderingServer.frame_post_draw
	return get_viewport().get_texture().get_image().save_png("user://Impact-" + label + ".png") == OK


func _reaction(point: Vector2, destroyed: bool) -> bool:
	for effect: Dictionary in ops.battle.reactions:
		if effect.point == point and effect.destroyed == destroyed:
			return true
	return false


func _scar(point: Vector2) -> float:
	for mark: Vector3 in ops.history.scars:
		if Vector2(mark.x, mark.z).distance_to(point) < 0.1:
			return mark.y
	return 0.0


func _shoot(visible_kill: bool, airborne: bool, speed: int = 1) -> bool:
	assert(GameState.start_game(CommandParser.FACTIONS[0], 173, 192, 2, 1, false))
	ops.opening.reset({}, false)
	ops.advisor.set_paused(true)
	# Center the listener on both fights, so distance cannot explain silence in the fog.
	var target: UnitBase = _deploy("SkyCraneDrone" if airborne else VANGUARD, Vector2.ZERO, NetworkSim.EAST)
	for x: int in [5, 10]:
		for z: int in [-4, 0, 4]:
			_deploy(VANGUARD, Vector2(x, z), "" if visible_kill else NetworkSim.WEST)
	ops.speed = speed
	game.follow = false
	game.focus = CENTER + Vector2(2, -2) if airborne else CENTER
	if airborne:
		game.hud.folded = true
		game.zoom = 19
		game.yaw = 0.18
	game._camera(0.0)
	ops.vision.refresh()
	assert(ops.vision.sees(CENTER) == visible_kill)
	AudioSynth._next_play.erase("impact")
	AudioSynth._next_play.erase("touchdown")
	for step: int in 140:
		game._process(0.05)
		if not ops.units.has(target):
			break
		assert(not AudioSynth._next_play.has("impact"))
	assert(not ops.units.has(target) and target.hp == 0.0)
	assert(AudioSynth._next_play.has("impact") == visible_kill)
	assert(_reaction(CENTER, true) == visible_kill)
	return not AudioSynth._next_play.has("touchdown")


func _listen(visible_kill: bool, airborne: bool = false) -> bool:
	if not _shoot(visible_kill, airborne):
		return false
	if not visible_kill:
		if airborne:
			for frame: int in ceili(CombatUnitAI.AIR_END / STEP) + 1:
				game._process(STEP)
				assert(_wreck_count(0))
		assert(not ops.renderer.flash.visible)
		assert(ops.battle.reactions.is_empty() and _scar(CENTER) == 0.0)
	elif airborne:
		# The wreck must fall before the blast can mark the ground.
		assert(_scar(CENTER) == 0.0 and not ops.renderer.flash.visible)
		assert(_reload_fall())
		for frame: int in ceili(CombatUnitAI.AIR_FALL / STEP) + 1:
			game._process(STEP)
			if _scar(CENTER) > 0.0:
				break
		assert(_scar(CENTER) >= 2.9 and _reaction(CENTER, true))
		for effect: Dictionary in ops.battle.reactions:
			if effect.destroyed:
				assert(effect.age >= CombatUnitAI.AIR_FALL and effect.age < CombatUnitAI.AIR_FALL + STEP)
		game._process(0.06)
		assert(ops.renderer.flash.visible and ops.renderer.flash.position.distance_to(game.ground(CENTER) + Vector3.UP * 2.35) < 0.01)
	return not AudioSynth._next_play.has("touchdown")


func _reload_fall() -> bool:
	ops.battle._advance_shots(0.3)
	var saved: Dictionary = JSON.parse_string(JSON.stringify(ops.snapshot()))
	assert(ops.valid(saved))
	AudioSynth._next_play.erase("impact")
	# All six spotters leave before the next effects tick.
	for unit: UnitBase in ops.units:
		if unit.pos.distance_to(CENTER) < 15.0:
			unit.pos = CombatUnitAI.HOME
	ops.vision.refresh()
	assert(not ops.vision.sees(CENTER) and not ops.snapshot().history.has("drops"))
	var hidden: Dictionary = saved.duplicate(true)
	hidden.units.resize(3)
	ops.reset(hidden)
	ops.battle._advance_shots(CombatUnitAI.AIR_FALL)
	assert(ops.battle.reactions.is_empty() and _scar(CENTER) == 0.0)
	assert(not AudioSynth._next_play.has("touchdown"))
	for motion: bool in [false, true]:
		OrbitUI.motion = motion
		ops.reset(saved)
		assert(ops.battle.shots.is_empty() and not AudioSynth._next_play.has("impact"))
		assert(ops.battle.reactions.size() == 1 and _reaction(CENTER, true))
		assert(_scar(CENTER) == 0.0 and ops.battle.reactions[0].age >= 0.3)
		if not motion:
			ops.battle._advance_shots(CombatUnitAI.AIR_FALL - ops.battle.reactions[0].age + STEP)
			assert(not AudioSynth._next_play.has("touchdown"))
			var landed: Dictionary = JSON.parse_string(JSON.stringify(ops.snapshot()))
			assert(_scar(CENTER) == 4.0 and not landed.history.has("drops") and ops.valid(landed))
			ops.reset(landed)
			assert(_scar(CENTER) == 4.0 and ops.battle.reactions.is_empty())
	var bad: Dictionary = saved.history.duplicate(true)
	for entries: Variant in [null, [[1.0, NAN, 1.0]], [[0, -1, 0]], [[0, CombatUnitAI.AIR_FALL, 0]], [[10000, 0.1, 0]], [[]]]:
		bad.drops = entries
		assert(not ops.history.valid(bad, ops))
	bad.drops.resize(CombatUnitAI.REACTION_LIMIT + 1)
	bad.drops.fill([0.0, 0.1, 0.0])
	assert(not ops.history.valid(bad, ops))
	return true


func _wreck_count(parts: int) -> bool:
	return ops.renderer.rotor.multimesh.visible_instance_count == parts \
		and ops.renderer.pod.multimesh.visible_instance_count == parts \
		and ops.renderer.drop_shadow.multimesh.visible_instance_count == parts


func _touchdown(speed: int, motion: bool, mute: bool = false) -> bool:
	OrbitUI.motion = motion
	photographs = capture and speed == 1 and motion
	AudioSynth.muted = false
	if not _shoot(true, true, speed):
		return false
	assert(AudioSynth._voices["touchdown"] is AudioStreamPlayer2D)
	AudioSynth.muted = mute
	var fall: Dictionary
	for event: Dictionary in ops.battle.reactions:
		if event.destroyed and event.point == CENTER:
			fall = event
	assert(not fall.is_empty() and fall.height >= 5.0)
	var stage: int = 0
	var landed: bool = false
	var ground_before: float = game.ground(CENTER).y
	var airborne_y: float
	var settled_y: float
	for frame: int in ceili(CombatUnitAI.AIR_END / STEP) + 2:
		var since_impact: float = fall.age - CombatUnitAI.AIR_FALL
		if since_impact >= 0.0 and not landed:
			assert(game.ground(CENTER).y < ground_before - 0.02)
			assert(AudioSynth._next_play.has("touchdown") == (not mute))
			# Remove the cooldown so a duplicate trigger on a later frame cannot hide.
			AudioSynth._next_play.erase("touchdown")
			landed = true
		assert(not AudioSynth._next_play.has("touchdown"))
		assert(ops.history.scars.size() == int(landed))
		if fall.age >= CombatUnitAI.AIR_END:
			return stage == 3 and _scar(CENTER) == 4.0 and _wreck_count(0)
		assert(_wreck_count(int(motion)))
		if stage == 0 and fall.age >= 0.40:
			if motion:
				airborne_y = ops.renderer.pod.poses[0].origin.y
				assert(airborne_y > game.ground(CENTER).y + 1.0)
			if not await _photo("15-falling"):
				return false
			stage += 1
		elif stage == 1 and since_impact >= 0.055:
			if motion:
				assert(ops.renderer.pod.poses[0].origin.y < airborne_y and ops.renderer.flash.visible)
			if not await _photo("16-contact"):
				return false
			stage += 1
		elif stage == 2 and since_impact >= 0.26:
			if motion:
				settled_y = ops.renderer.pod.poses[0].origin.y
			if not await _photo("17-settled"):
				return false
			stage += 1
		elif motion and since_impact >= 0.65:
			assert(ops.renderer.pod.poses[0].origin.y < settled_y)
		game._process(STEP)
	return false


func _volley() -> bool:
	var heavy_kick: Vector3
	for first: int in [-1, 1]:
		for heading: int in 8:
			assert(GameState.start_game(CommandParser.FACTIONS[0], 173, 192, 2, 1, false))
			ops.opening.reset({}, false)
			ops.advisor.set_paused(true)
			var guard: UnitBase = _deploy(VANGUARD, Vector2.ZERO)
			guard.cooldown = 10.0
			guard.face(Vector2.RIGHT.rotated(heading * PI / 4.0), 1.0)
			for sign_x: int in [first, -first]:
				_deploy("BastionTank", Vector2.RIGHT * 8 * sign_x, NetworkSim.EAST)
			ops.vision.refresh()
			game._process(STEP)
			assert(ops.battle.reactions.size() == 1 and ops.battle.reactions[0].attacker == CENTER + Vector2.LEFT * 8)
			assert(guard._impact_axis.dot(Vector3.UP.cross(guard.basis.inverse() * Vector3.RIGHT).normalized()) > 0.999)
	for order: String in ["scout_first", "tank_first", "hidden_tank", "lethal"]:
		assert(GameState.start_game(CommandParser.FACTIONS[0], 173, 192, 2, 1, false))
		ops.opening.reset({}, false)
		ops.advisor.set_paused(true)
		var hidden: bool = order == "hidden_tank"
		var victim: UnitBase = _deploy("CrawlerHarvester" if hidden else VANGUARD, Vector2.ZERO)
		victim.cooldown = 10.0
		if order == "lethal":
			victim.hp = 75.0
		var scout: UnitBase
		if order in ["scout_first", "hidden_tank"]:
			scout = _deploy("KestrelScout", Vector2.LEFT * 8, NetworkSim.EAST)
		var tank: UnitBase = _deploy("BastionTank", Vector2.RIGHT * (16 if hidden else 8), NetworkSim.EAST)
		if not scout:
			scout = _deploy("KestrelScout", Vector2.LEFT * 8, NetworkSim.EAST)
		ops.vision.refresh()
		assert(ops.vision.sees(tank.pos) != hidden)
		game.follow = false
		game.focus = CENTER
		game._camera(0.0)
		for cue: String in ["snap", "siege", "impact"]:
			AudioSynth._next_play.erase(cue)
		game._process(STEP)
		assert(ops.battle.shots.size() == (1 if hidden else 2))
		assert(ops.battle.reactions.size() == 1)
		assert(AudioSynth._next_play.has_all(["snap", "siege"]))
		var event: Dictionary = ops.battle.reactions.back()
		if order == "lethal":
			assert(event.destroyed and victim.hp == 0 and not event.has("attacker"))
			assert(AudioSynth._next_play.has("impact"))
			continue
		var loss: float = (scout.config.damage + tank.config.damage) * ops.expedition.armor(victim)
		assert(is_equal_approx(victim.maximum - victim.hp, loss))
		assert(is_equal_approx(victim.impact_loss, loss / victim.maximum))
		assert(event.attacker == (scout.pos if hidden else tank.pos))
		if hidden:
			assert(victim._impact_axis == Vector3.RIGHT)
			assert(is_equal_approx(AudioSynth._voices["siege"].position.x, get_viewport().get_visible_rect().size.x * 0.5))
			tank.cooldown = 0.0
			game._process(STEP)
			assert(not ops.battle.reactions.back().has("attacker") and ops.battle.shots.size() == 1)
			continue
		var kick: Vector3 = victim._impact_axis * victim._impact_power
		if order == "scout_first":
			heavy_kick = kick
		else:
			assert(heavy_kick.is_equal_approx(kick))
		scout.cooldown = 0.0
		game._process(STEP)
		assert(ops.battle.reactions.back().attacker == scout.pos)
		assert(victim._impact_power < kick.length() and victim._impact_axis.dot(kick) < 0.0)
	return true


func _crossfire_limit() -> bool:
	# Overfill the shared effect pool immediately after a kill with simultaneous real shots.
	# The destruction should remain visible while older nonlethal hits make way.
	var volleys: int = ceili((CombatUnitAI.REACTION_LIMIT + 1) * 0.5)
	for lane: int in volleys:
		var point: Vector2 = Vector2(-60, (lane - volleys * 0.5) * 5.0)
		ops.spawn(VANGUARD, point)
		ops.spawn(VANGUARD, point + Vector2.RIGHT * 10.0, NetworkSim.EAST)
	ops.vision.refresh()
	game._process(STEP)
	assert(ops.battle.shots.size() > CombatUnitAI.REACTION_LIMIT)
	assert(ops.battle.reactions.size() == CombatUnitAI.REACTION_LIMIT)
	assert(_reaction(CENTER, true))
	return true


func _burst(speed: int) -> bool:
	assert(GameState.start_game(CommandParser.FACTIONS[0], 173, 192, 2, 1, false))
	ops.opening.reset({}, false)
	ops.advisor.set_paused(true)
	ops.speed = speed
	game.focus = CENTER
	game.zoom = 38.0
	game._camera(0.0)
	var guard: UnitBase = _deploy(VANGUARD, Vector2.ZERO)
	var victims: Array[UnitBase] = []
	for i: int in 12:
		victims.append(_deploy(VANGUARD, Vector2.from_angle(i * TAU / 12) * 9.0, NetworkSim.EAST))
	ops.vision.refresh()
	ops._contacts()
	ops.history.tick(ops, 0.30 * speed)
	var baseline: float = game.ground(victims[0].pos).y
	ops.battle._hit(victims[0], 60, "", CENTER)
	ops.history.tick(ops, STEP * speed)
	var surface: RegolithHistory = game.terrain._history
	assert(surface._scars.is_empty())
	for victim: UnitBase in victims:
		ops.battle._hit(victim, 2 * victim.maximum, "", guard.pos)
	assert(surface._scars.is_empty())
	game._process(STEP)
	assert(surface._scars.size() == 12 and ops.history.scars.size() == 12)
	assert(game.ground(CENTER + Vector2.RIGHT * 9.0).y < baseline - 0.06)
	var decks: UnitRenderer.Batch = ops.renderer.batches[RelayModels.wreck_part(VANGUARD, Commanders.model(NetworkSim.EAST))]
	assert(decks.multimesh.visible_instance_count == victims.size())
	assert(ops.renderer.flash.visible and ops.renderer.debris.multimesh.visible_instance_count + victims.size() == UnitRenderer.SHARD_LIMIT)
	return true


func _battle(motion: bool) -> bool:
	OrbitUI.motion = motion
	photographs = motion and capture
	assert(GameState.start_game(CommandParser.FACTIONS[0], 173, 192, 2, 1, false))
	ops.opening.reset({}, false)
	ops.advisor.set_paused(true)
	var lead: UnitBase = _deploy(VANGUARD, Vector2(-2.5, 0), NetworkSim.EAST)
	var guard: UnitBase = _deploy("BastionTank", Vector2(7, 0))
	var outrider: UnitBase
	for side: int in [-1, 1]:
		_deploy("BastionTank", Vector2(6, side * 4.9))
		outrider = _deploy(VANGUARD, Vector2(5, side * 9.6))
		_deploy(VANGUARD, Vector2(-6, side * 5), NetworkSim.EAST)
		_deploy(VANGUARD, Vector2(-5, side * 9.6), NetworkSim.EAST)
		_deploy("CrawlerHarvester", Vector2(-11, side * 3), NetworkSim.EAST)
	ops.select_unit(guard)
	# Hidden combat proceeds simultaneously, out of range of every friendly sensor.
	var foe: UnitBase = ops.spawn(VANGUARD, Vector2(120, 90), NetworkSim.WEST)
	var unseen: UnitBase = ops.spawn("CrawlerHarvester", foe.pos + Vector2.RIGHT * 8.0, NetworkSim.EAST)
	ops.vision.refresh()
	ops._contacts()
	game.focus = CENTER + Vector2(-5.0, -0.75)
	game.yaw = 0.18
	game.zoom = 28.5
	game._process(0.0)
	assert(ops.spotted(lead) and not ops.spotted(unseen))
	assert(ops.battle.shots.is_empty() and ops.battle.reactions.is_empty())
	var chassis: Transform3D = guard.transform
	var original_height: float = game.ground(lead.pos).y
	var battery: Vector3 = guard.rig._turret_head.position
	var camera: Transform3D = game.camera.global_transform
	if not await _photo("01-before"):
		return false
	for step: int in 6:
		game._process(STEP)
	assert(unseen.hp < unseen.maximum and guard.hp < guard.maximum and lead.hp < lead.maximum)
	assert(ops.battle.shots.size() >= 8)
	assert(_reaction(lead.pos, false) and _reaction(guard.pos, false) and not _reaction(unseen.pos, false))
	assert(not ops.renderer.flash.visible)
	assert(lead.impact_loss > 0.0 and guard.impact_loss > 0.0)
	assert(guard.transform == chassis)
	assert((guard.rig._turret_head.position.distance_to(battery) > 0.01) == motion)
	for unit: UnitBase in [guard, lead]:
		assert(unit.rig.transform.is_equal_approx(Transform3D.IDENTITY) == (not motion))
		var hulls: UnitRenderer.Batch = ops.renderer.batches[unit.rig.hull]
		assert(hulls.poses[0].is_equal_approx(unit.rig.global_transform))
	var dent: float = _scar(lead.pos)
	assert(dent > 0 and dent < 2.9)
	if not await _photo("02-hit"):
		return false
	var wreck: Vector2 = lead.pos
	for step: int in 480:
		game._process(STEP)
		if not ops.units.has(lead):
			break
	assert(not ops.units.has(lead) and wreck.is_equal_approx(lead.pos))
	for step: int in 6:
		game._process(STEP)
	assert(_reaction(wreck, true) and _scar(wreck) >= 2.9)
	var shards: MultiMesh = ops.renderer.debris.multimesh
	assert((shards.visible_instance_count > 0) == motion)
	assert(shards.visible_instance_count <= UnitRenderer.SHARD_LIMIT)
	var flash: OmniLight3D = ops.renderer.flash
	assert(flash.visible == motion and not flash.shadow_enabled)
	if motion:
		var energy: float = flash.light_energy
		assert(energy > 2.0 and energy <= 4.0)
		ops.paused = true
		game._process(0.25)
		assert(flash.light_energy == energy and flash.visible)
		ops.paused = false
		ops.renderer.sync(ops.units, game.camera, Vector2(320, 180), 0.0)
		assert(flash.light_energy < energy)
		ops.renderer.sync(ops.units, game.camera, game.hud.size, 0.0)
	if not await _photo("03-destruction"):
		return false
	for step: int in 73:
		game._process(STEP)
	assert(not _reaction(wreck, true) and _scar(wreck) >= 2.9)
	assert(shards.visible_instance_count == 0 and not flash.visible)
	assert(guard.rig.transform.is_equal_approx(Transform3D.IDENTITY))
	assert(game.camera.global_transform == camera)
	if not await _photo("04-after"):
		return false
	return await _crossing(outrider, wreck, original_height)


func _crossing(rover: UnitBase, wreck: Vector2, original_height: float) -> bool:
	# After the ceasefire, send the surviving flank rover through the crater.
	PactChange.set_truce(ops, "", NetworkSim.EAST, true)
	for step: int in 100:
		game._process(0.05)
	ops.select_unit(rover)
	assert(rover.travel(wreck * 2.0 - rover.pos, "MOVE"))
	game.yaw += PI * 0.5
	game.focus = wreck + Vector2(0.0, 2.4)
	game.zoom = 17.0
	game._process(0.0)
	assert(game.ground(wreck).y < original_height - 0.02)
	assert(game.project(game.screen(wreck)).distance_to(wreck) < 0.05)
	var crossed: bool = false
	for tick: int in 300:
		game._process(STEP)
		var distance: float = rover.pos.distance_to(wreck)
		if distance <= _scar(wreck):
			var foot: Vector3 = rover.position - rover.basis.y * 0.08
			assert(foot.distance_to(game.ground(rover.pos)) < 0.001)
		if distance < 0.6:
			crossed = true
		elif crossed and distance >= 1.8:
			break
	assert(crossed and rover.speed > 0.0 and rover.pos.distance_to(wreck) < _scar(wreck))
	return await _photo("05-crossing")


func _worksites() -> bool:
	OrbitUI.motion = true
	photographs = capture
	assert(GameState.start_game(CommandParser.FACTIONS[0], 173, 192, 2, 1, false))
	ops.opening.reset({}, false)
	ops.advisor.set_paused(true)
	var plant: Vector2i = Vector2i(27, 37)
	var pad: Vector2i = Vector2i(22, 32)
	assert(ops.grid.place("Foundation", plant) and ops.grid.place("SilicaRefinery", plant))
	ops.grid.tick(20.0)
	var bot: UnitBase = ops.units.back()
	ops.select_unit(bot)
	ops.vision.refresh()
	assert(bot.code == "CrawlerHarvester" and ops.seek(bot, 4))
	game.focus = Vector2(-16.1, -5.5)
	game.yaw = -2.30
	game.zoom = 18
	for tick: int in 260:
		game._process(0.05)
		if bot.cargo > 1.0:
			break
	assert(bot.state == "HARVESTING" and bot.cargo > 0.0)
	assert(ops.grid.place("Foundation", pad) and ops.grid.place("GeothermalTap", pad))
	for tick: int in 9:
		game._process(0.05)
	var chips: UnitRenderer.Batch = ops.renderer.chips
	var bedding: UnitRenderer.Batch = ops.renderer.bedding
	assert(chips.multimesh.mesh == game.terrain.get_node("AetherSilica").multimesh.mesh)
	assert(chips.multimesh.visible_instance_count == 4 and bedding.multimesh.visible_instance_count == 8)
	assert(ops.renderer.loads.multimesh.visible_instance_count == 1)
	var held: Transform3D = chips.poses[0]
	ops.paused = true
	game._process(0.05)
	assert(held == chips.poses[0])
	ops.paused = false
	game._process(0.05)
	assert(held != chips.poses[0])
	if not await _photo("06-worksites"):
		return false
	assert(bot.digging())
	bot.heading += PI
	bot.align()
	var carried: float = bot.cargo
	game._process(0.05)
	assert(not bot.digging() and chips.multimesh.visible_instance_count == 0 and bot.cargo > carried)
	for step: int in 16:
		game._process(0.05)
	assert(bot.digging() and chips.multimesh.visible_instance_count == 4)
	OrbitUI.motion = false
	game._process(0.0)
	assert(chips.multimesh.visible_instance_count == 0 and bedding.multimesh.visible_instance_count == 0)
	assert(ops.renderer.loads.multimesh.visible_instance_count == ceili(bot.cargo_ratio() * 5.0))
	OrbitUI.motion = true
	ops.select_unit(bot)
	ops.hold()
	for tick: int in 15:
		game._process(0.05)
	assert(chips.multimesh.visible_instance_count == 0 and bedding.multimesh.visible_instance_count == 0)
	return true


func _haul(speed: int) -> bool:
	assert(GameState.start_game(CommandParser.FACTIONS[0], 173, 192, 2, 1, false))
	OrbitUI.motion = speed == 1
	ops.speed = speed
	ops.opening.reset({}, false)
	ops.advisor.set_paused(true)
	var pad: Vector2i = Vector2i(27, 37)
	assert(ops.grid.place("Foundation", pad) and ops.grid.place("SilicaRefinery", pad))
	ops.grid.tick(20.0)
	var bot: UnitBase = ops.units.back()
	ops.select_unit(bot)
	ops.vision.refresh()
	assert(ops.seek(bot, 4))
	game.yaw = -2.30
	game.zoom = 18
	var stage: int = 0
	var returning: bool = false
	var unloading: bool = false
	var scooped: bool = false
	var load_mesh: MultiMesh = ops.renderer.loads.multimesh
	for tick: int in range(0, 2700, speed):
		game.focus = bot.pos
		game._process(STEP)
		var count: int = load_mesh.visible_instance_count
		assert(count == ceili(bot.cargo_ratio() * 5.0))
		if bot.state == "HARVESTING":
			var scoop: UnitRenderer.Batch = ops.renderer.batches[RelayModels.scoop_mesh]
			var local: Transform3D = bot.rig.global_transform.affine_inverse() * scoop.poses[0]
			if local.basis.get_euler().x < -0.15:
				scooped = true
			if count > stage:
				assert(count == stage + 1)
				stage = count
				if stage == 3 and speed == 1 and not await _photo("07-loading"):
					return false
		elif bot.state == "RETURN_TO_REFINERY":
			assert(stage == 5 and count == 5 and roundi(bot.cargo_ratio() * 100.0) == 100)
			if not returning and bot.speed > 1.0:
				returning = true
				if not await _photo("08-return-%dx" % speed):
					return false
		elif bot.state == "UNLOADING":
			assert(count == 5 and returning)
			unloading = true
		elif unloading and bot.cargo == 0.0:
			assert(count == 0 and GameState.raw_silica > 0 and scooped == OrbitUI.motion)
			if speed == 1 and not await _photo("09-empty"):
				return false
			var rival: UnitBase = ops.spawn("CrawlerHarvester", bot.pos, NetworkSim.EAST)
			rival.cargo = RivalIndustry.LOAD_SIZE * 0.5
			assert(is_equal_approx(rival.cargo_ratio(), 0.5))
			ops.renderer.sync([rival], game.camera, game.hud.size, 0)
			assert(load_mesh.visible_instance_count == 3)
			return true
	return false


func _material_data(bot: UnitBase, slot: int, count: int) -> Color:
	var encoded: Color
	for mesh: Mesh in [bot.rig.hull, bot.rig.gun_mesh]:
		var batch: UnitRenderer.Batch = ops.renderer.batches[mesh]
		assert(batch.multimesh.visible_instance_count == count and batch.multimesh.use_custom_data)
		var data: Color = batch.custom[slot]
		assert(Vector2(data.r, data.g).is_equal_approx(bot.wheel_phase))
		assert(is_equal_approx(data.b, 1.0 - bot.hp / bot.maximum))
		if mesh == bot.rig.hull:
			encoded = data
		else:
			assert(data == encoded)
		if capture:
			var diff: Color = batch.multimesh.get_instance_custom_data(slot) - data
			assert(maxf(Vector3(diff.r, diff.g, diff.b).length(), absf(diff.a)) < 0.01)
	return encoded


func _panel_pixels(frame: Image, fresh: Image, bot: UnitBase) -> int:
	# Inspect body paint below the health bar, in the same fixed-camera crop for each frame.
	var scale: Vector2 = Vector2(frame.get_size()) / game.hud.size
	var center: Vector2i = Vector2i(game.screen(bot.pos, 1.25) * scale)
	var radius: int = roundi(frame.get_height() / game.camera.size)
	var changed: int = 0
	var enamel: int = 0
	for x: int in range(-radius, radius):
		for y: int in range(-radius / 2, radius / 2):
			var pixel: Vector2i = center + Vector2i(x, y)
			var clean: Color = fresh.get_pixelv(pixel)
			if clean.r > 0.65 and clean.g > 0.18:
				enamel += 1
			var diff: Color = frame.get_pixelv(pixel) - clean
			if Vector3(diff.r, diff.g, diff.b).length() > 0.09:
				changed += 1
	assert(enamel > radius * radius / 10, "Vehicle lost its paint under the instance material")
	return changed


func _wear() -> bool:
	assert(GameState.start_game(CommandParser.FACTIONS[0], 173, 192, 2, 1, false))
	ops.opening.reset({}, false)
	ops.advisor.set_paused(true)
	ops.select_group([])
	OrbitUI.motion = true
	photographs = capture
	game.hud.folded = true
	game.focus = CENTER + Vector2.UP * 1.65
	game.yaw = 0.18
	game.zoom = 17
	var fleet: Array[UnitBase] = []
	for row: int in 2:
		var model: String = "BastionTank" if row == 0 else VANGUARD
		for side: int in [-1, 1]:
			fleet.append(_deploy(model, Vector2(side * 3.9, row * 5.8 - 2.9)))
	ops.vision.refresh()
	ops._contacts()
	var fresh: Image
	for view: String in ["10-fresh", "11-worn", "12-repaired"]:
		if view == "11-worn":
			for bot: UnitBase in [fleet[1], fleet[3]]:
				ops.battle._hit(bot, bot.maximum * 0.90, NetworkSim.EAST)
				assert(bot.hp > 0.0 and bot.hp < bot.maximum * 0.2)
			ops.battle._advance_shots(1.0)
			assert(ops.battle.reactions.is_empty())
		elif view == "12-repaired":
			game.dispatch._grant(FrontierDispatch.REPAIR, "Mechanics")
			assert(fleet[1].hp == fleet[1].maximum and fleet[3].hp == fleet[3].maximum)
		game._process(0.0)
		for index: int in fleet.size():
			_material_data(fleet[index], index % 2, 2)
		if not await _photo(view):
			return false
		if capture:
			var frame: Image = get_viewport().get_texture().get_image()
			if fresh == null:
				fresh = frame
			else:
				for index: int in fleet.size():
					var changed: int = _panel_pixels(frame, fresh, fleet[index])
					assert((changed > 40) == (view == "11-worn" and index % 2 == 1), "%s %d changed %d px" % [view, index, changed])
	return true


func _drive() -> bool:
	assert(GameState.start_game(CommandParser.FACTIONS[0], 173, 192, 2, 1, false))
	ops.opening.reset({}, false)
	ops.advisor.set_paused(true)
	var parked: UnitBase = _deploy(VANGUARD, Vector2(9, -3))
	var bot: UnitBase = _deploy(VANGUARD, Vector2(4, 0))
	var still: Vector2 = parked.wheel_phase
	var turn: Vector2 = bot.wheel_phase
	bot.face(Vector2.UP, STEP)
	var left: float = wrapf(bot.wheel_phase.x - turn.x, -0.5, 0.5)
	var right: float = wrapf(bot.wheel_phase.y - turn.y, -0.5, 0.5)
	assert(left * right < 0.0)
	bot.face(Vector2.LEFT, 1.0)
	assert(bot.travel(CENTER + Vector2.LEFT * 6.0, "MOVE"))
	game.focus = bot.pos + Vector2.UP * 1.5
	game.zoom = 12.0
	game.yaw = 0.0
	ops.vision.refresh()
	var start: Vector2 = bot.wheel_phase
	var origin: Vector2 = bot.pos
	game._process(0.0)
	if not await _photo("13-parked"):
		return false
	for i: int in 20:
		game._process(STEP)
	assert(bot.speed > 0 and bot.wheel_phase != start and parked.wheel_phase == still)
	var turns: float = origin.distance_to(bot.pos) / (TAU * 0.41)
	for axis: int in 2:
		assert(absf(wrapf(bot.wheel_phase[axis] - start[axis] - turns, -0.5, 0.5)) < 0.001)
	game.focus = bot.pos + Vector2.UP * 1.5
	game._process(0.0)
	if not await _photo("14-rolling"):
		return false
	_material_data(parked, 0, 2)
	var running: Color = _material_data(bot, 1, 2)
	var position_before: Vector2 = bot.pos
	ops.paused = true
	game._process(0.2)
	assert(bot.pos == position_before and _material_data(bot, 1, 2) == running)
	ops.paused = false
	OrbitUI.motion = false
	game._process(0.2)
	assert(bot.pos != position_before and _material_data(bot, 1, 2) == running)
	ops.battle._hit(bot, bot.maximum * 0.9, NetworkSim.EAST)
	ops.battle._advance_shots(1.0)
	game._process(0.0)
	var worn: Color = _material_data(bot, 1, 2)
	assert(worn.b > 0.8)
	# If the first vehicle is culled, the second keeps its own paint in slot zero.
	parked.rig.hide()
	game._process(0.0)
	assert(_material_data(bot, 0, 1) == worn)
	parked.rig.show()
	var saved: Dictionary = JSON.parse_string(JSON.stringify(ops.snapshot()))
	assert(ops.valid(saved))
	ops.reset(saved)
	bot = ops.units.back()
	game._process(0.0)
	var loaded: Color = _material_data(bot, 1, 2)
	assert(is_equal_approx(loaded.b, worn.b) and loaded.a == worn.a)
	OrbitUI.motion = true
	var crane: UnitBase = ops.spawn("SkyCraneDrone", bot.pos)
	ops.battle.airlift(crane, STEP)
	assert(crane.passenger == bot)
	var pickup: Vector2 = bot.pos
	for i: int in 30:
		game._process(STEP)
	assert(bot.pos != pickup and bot.carrier == crane)
	assert(_material_data(bot, 1, 2) == loaded)
	return true


func _liveries(code: String) -> bool:
	photographs = capture
	assert(GameState.start_game("Cipher-Vane Collective", 173, 240, 4, 1, true, 0, [], [], true, 2))
	ops.opening.reset({}, false)
	ops.advisor.set_paused(true)
	game.hud.hide()
	game.focus = CENTER
	game.yaw = 0.07
	game.zoom = 31.0
	game._camera(0.0)
	_deploy("KestrelScout", Vector2(0, 14.2))
	var victims: Array[UnitBase] = []
	var teams: Array[int] = []
	for i: int in 5:
		var bot: UnitBase = _deploy(code, Vector2((i - 2) * 9.0, 0), "" if i == 0 else Commanders.IPS[i - 1])
		victims.append(bot)
		teams.append(bot.rig.team)
	ops.vision.refresh()
	ops._contacts()
	ops.renderer.sync(ops.units, game.camera, game.hud.size, 0.0)
	if not await _photo(code + "-01-paint"):
		return false
	for bot: UnitBase in victims:
		assert(ops.spotted(bot))
		ops.destroy(bot, "Destroyed in combat")
	ops.history.tick(ops, STEP)
	ops.battle._advance_shots(0.86)
	ops.renderer.sync(ops.units, game.camera, game.hud.size, 0.0)
	for i: int in teams.size():
		var team: int = teams[i]
		var piece: Mesh = RelayModels.wreck_part(code, team)
		assert(ops.battle.reactions[i].team == team)
		assert(ops.renderer.batches[piece].multimesh.visible_instance_count == 1)
		var data: Array = piece.surface_get_arrays(0)
		var slot: int = RelayModels.ACCENTS[team] if team < 3 else 5
		var stripe: int = data[Mesh.ARRAY_TEX_UV].find(Vector2((slot + 0.5) / 16.0, 0.5))
		assert(stripe >= 0)
		assert(not data[Mesh.ARRAY_TEX_UV].has(Vector2(6.5 / 16.0, 0.5)))
		var dye: Color = data[Mesh.ARRAY_COLOR][stripe]
		var expected: Color = Color.WHITE if team < 3 else Commanders.COLORS[team - 2]
		assert(Vector3(dye.r, dye.g, dye.b).distance_to(Vector3(expected.r, expected.g, expected.b)) < 0.01)
	return await _photo(code + "-02-paint")


func _orbit_loss(movie: bool) -> bool:
	assert(GameState.start_game("Kinetix Corp", 173, 192, 2, 1, true, 0, [], [], true, KharosTerrain.NACRE))
	GameState.planets.open_conflict = true
	OrbitUI.motion = true
	ops.opening.reset({}, false)
	ops.advisor.set_autoplay(false)
	ops.advisor.set_paused(true)
	ops.speed = 1
	game.focus = CENTER
	game.follow = false
	game.zoom = 17
	game.hud.show()
	game.hud.folded = true
	game.yaw = 0.25
	var target: UnitBase = _deploy("BastionTank", Vector2.ZERO, NetworkSim.WEST)
	target.hp = 18.0
	target.holding = true
	target.cooldown = 30.0
	var gun: UnitBase = _deploy("BastionTank", Vector2(9, 0))
	gun.holding = true
	gun.cooldown = 1.1
	ops.select_group([])
	ops.vision.refresh()
	ops._contacts()
	game.notice_seconds = 0.0
	for step: int in 120:
		game._process(STEP)
		if movie:
			await RenderingServer.frame_post_draw
		if not ops.battle.reactions.is_empty() and ops.battle.reactions[0].age >= 0.105:
			break
	assert(_reaction(CENTER, true) and ops.history.scars.size() == 1)
	var event: Dictionary = ops.battle.reactions[0]
	var frozen: float = event.age
	var anchor: Vector2 = game.camera.unproject_position(event.origin)
	var first: PackedVector2Array = []
	var colors: PackedColorArray = []
	game.hud._ejecta(event, first, colors, false)
	assert(first.size() == 24 and colors.size() == 12)
	ops.paused = true
	var flames: Array[Image] = []
	var turns: int = 150 if movie else 1
	for frame: int in turns + 1:
		game.yaw = 0.25 + PI * smoothstep(0.0, turns, frame)
		game._process(STEP)
		assert(event.age == frozen and game.camera.unproject_position(event.origin).distance_to(anchor) < 0.1)
		if movie:
			await RenderingServer.frame_post_draw
		elif capture:
			var view: Image = await _view_cue()
			if view.save_png("user://Impact-Burst%d.png" % frame) != OK:
				return false
			flames.append(view)
	if not flames.is_empty():
		var scale: Vector2 = Vector2(flames[0].get_size()) / game.hud.size
		var bright: int = 0
		var both: int = 0
		for y: int in range(-80, 81, 2):
			for x: int in range(-80, 81, 2):
				var offset: Vector2 = Vector2(x, y)
				if offset.length() < 35.0 or offset.length() > 80.0:
					continue
				var pixel: Vector2i = Vector2i((anchor + offset * game.hud.size.y / 750.0) * scale)
				var a: Color = flames[0].get_pixelv(pixel)
				var b: Color = flames[1].get_pixelv(pixel)
				var hot_a: bool = a.r > 0.85 and a.g > 0.48 and a.r - a.b > 0.1
				var hot_b: bool = b.r > 0.85 and b.g > 0.48 and b.r - b.b > 0.1
				bright += int(hot_a or hot_b)
				both += int(hot_a and hot_b)
		print("Opposite blast views shared ", both, " of ", bright, " hot samples")
		if bright < 100 or both * 4 > bright * 3:
			return false
	var opposite: PackedVector2Array = []
	game.hud._ejecta(event, opposite, colors, false)
	assert(first.size() == opposite.size())
	for i: int in first.size():
		assert(absf(first[i].x + opposite[i].x - 2.0 * anchor.x) < 0.2)
	ops.paused = false
	for step: int in 96:
		game._process(STEP)
		if movie:
			await RenderingServer.frame_post_draw
	return ops.battle.reactions.is_empty() and _scar(CENTER) > 3.9


func _record_losses() -> bool:
	AudioSynth.muted = false
	OrbitUI.motion = true
	for biome: int in [2, 0]:
		assert(GameState.start_game("Kinetix Corp", 173, 192, 2, 1, true, 0, [], [], true, biome))
		var offset_z: float = -3.4 if biome == 0 else 0.0
		game.focus = CENTER + Vector2(0, 5 + offset_z)
		game.yaw = 0.06
		game.zoom = 31
		game.follow = false
		game.hud.folded = true
		GameState.planets.open_conflict = true
		ops.opening.reset({}, false)
		ops.advisor.set_paused(true)
		ops.speed = 1 if biome == 2 else 4
		for i: int in CHASSIS.size():
			var offset: Vector2 = Vector2((i - 2) * 9.0, offset_z)
			var victim: UnitBase = _deploy(CHASSIS[i], offset, NetworkSim.EAST)
			victim.hp = 18.0
			victim.holding = true
			victim.cooldown = 30.0
			var reach: float = CombatUnitAI.STEALTH_RANGE - 0.25 if victim.code == "SpectreSaboteur" else 10.0
			var gun: UnitBase = _deploy(VANGUARD, offset + Vector2.DOWN * reach)
			gun.face(Vector2.UP, 1.0)
			gun.holding = true
			gun.cooldown = (1.0 + 1.14 * i) if ops.speed == 1 else (3.0 + 1.42 * i)
		ops.select_group([])
		game.notice_seconds = 0
		ops.vision.refresh()
		ops._contacts()
		for frame: int in (440 if ops.speed == 1 else 188):
			game._process(STEP)
			await RenderingServer.frame_post_draw
		if ops.history.scars.size() != CHASSIS.size() or not ops.battle.reactions.is_empty():
			return false
		for i: int in CHASSIS.size():
			if snappedf(_scar(CENTER + Vector2((i - 2) * 9.0, offset_z)), 0.125) != RADII[i]:
				return false
		print("Five chassis at ", ops.speed, "x passed")
	return true


func _losses(biome: int) -> bool:
	photographs = capture and biome in [KharosTerrain.KHAROS, KharosTerrain.NACRE]
	assert(GameState.start_game("Kinetix Corp", 173, 192, 2, 1, true, 0, [], [], true, biome))
	assert(KharosTerrain.biome == biome)
	GameState.planets.open_conflict = true
	ops.opening.reset({}, false)
	ops.advisor.set_paused(true)
	game.follow = false
	game.hud.hide()
	game.focus = CENTER
	game.yaw = 0.07
	game.zoom = 31.0
	game._camera(0.0)
	var label: String = "Ice" if biome == 2 else "Sand"
	var victims: Array[UnitBase] = []
	for side: int in [-1, 1]:
		_deploy(VANGUARD, Vector2(side * 10, 11))
	for i: int in CHASSIS.size():
		victims.append(_deploy(CHASSIS[i], Vector2((i - 2) * 9.0, 0), NetworkSim.EAST))
	ops.vision.refresh()
	ops._contacts()
	var renderer: UnitRenderer = ops.renderer
	renderer.sync(ops.units, game.camera, game.hud.size, 0.0)
	if not await _photo(label + "-01-line"):
		return false
	for bot: UnitBase in victims:
		assert(ops.spotted(bot))
		ops.battle._hit(bot, bot.maximum * 2.0, "", CENTER)
	ops.history.tick(ops, STEP)
	var surface: RegolithHistory = game.terrain._history
	assert(surface._scars.size() == CHASSIS.size() and ops.battle.reactions.size() == CHASSIS.size())
	for i: int in CHASSIS.size():
		var scar: Vector3 = surface._scars[i]
		var point: Vector2 = Vector2(scar.x, scar.z)
		assert(scar.y == RADII[i] and _reaction(point, true))
		for bearing: int in 8:
			game.yaw = 0.07 + bearing * PI / 4.0
			for view: float in [21.0, 54.0, 86.0]:
				game.zoom = view
				game._camera(0.0)
				assert(game.project(game.screen(point)).distance_to(point) < 0.05)
	game.yaw = 0.07
	game.zoom = 31.0
	game._camera(0.0)
	var mask: PackedByteArray = surface._pixels.duplicate()
	var relief: PackedByteArray = surface.height_bytes.duplicate()
	var saved: Dictionary = JSON.parse_string(JSON.stringify(ops.snapshot()))
	assert(ops.valid(saved) and not saved.history.has("drops"))
	ops.battle._advance_shots(0.32)
	for motion: bool in [true, false, true]:
		OrbitUI.motion = motion
		renderer.sync(ops.units, game.camera, game.hud.size, 0.0)
		for code: String in CHASSIS:
			var part: Mesh = RelayModels.wreck_part(code, Commanders.model(NetworkSim.EAST))
			assert(part.get_surface_count() == 1)
			var group: UnitRenderer.Batch = renderer.batches[part]
			assert(group.multimesh.visible_instance_count == int(motion))
		assert((renderer.debris.multimesh.visible_instance_count > 0) == motion)
		assert(renderer.drop_shadow.multimesh.visible_instance_count == (CHASSIS.size() if motion else 0))
	if not await _photo(label + "-02-flight"):
		return false
	ops.battle._advance_shots(0.55)
	renderer.sync(ops.units, game.camera, game.hud.size, 0.0)
	for code: String in CHASSIS:
		var part: Mesh = RelayModels.wreck_part(code, Commanders.model(NetworkSim.EAST))
		var pose: Transform3D = renderer.batches[part].poses[0]
		var contact: Vector3 = pose * (Vector3.UP * part.get_aabb().position.y)
		var at: Vector2 = Vector2(contact.x, contact.z)
		assert(contact.distance_to(game.ground(at)) < 0.001)
	if not await _photo(label + "-03-rest"):
		return false
	ops.reset({})
	assert(surface._scars.is_empty())
	ops.reset(saved)
	renderer.sync(ops.units, game.camera, game.hud.size, 0.0)
	assert(ops.battle.reactions.is_empty() and surface.height_bytes == relief and surface._pixels == mask)
	for code: String in CHASSIS:
		assert(renderer.batches[RelayModels.wreck_part(code, Commanders.model(NetworkSim.EAST))].multimesh.visible_instance_count == 0)
	return await _photo(label + "-04-reload")


func _view_cue() -> Image:
	game.hud.queue_redraw()
	for i: int in 2:
		await RenderingServer.frame_post_draw
	return get_viewport().get_texture().get_image()


func _bearings() -> bool:
	var least: int = 100
	for variant: int in 8:
		assert(GameState.start_game(CommandParser.FACTIONS[0], 173, 192, 2, 1, false))
		ops.opening.reset({}, false)
		ops.advisor.set_paused(true)
		OrbitUI.motion = variant % 2 == 1
		var loaded: bool = variant >= 4
		var crowded: bool = variant % 4 >= 2
		var victim: UnitBase = _deploy("CrawlerHarvester" if loaded else VANGUARD, Vector2.ZERO)
		victim.cooldown = 10
		if loaded:
			victim.cargo = 70
			victim.holding = true
		_deploy(VANGUARD, Vector2.UP * 8, NetworkSim.EAST)
		if crowded:
			for offset: Vector2 in [Vector2(13, -3), Vector2(12, 4), Vector2(9, 8), Vector2(3, 12)]:
				_deploy(VANGUARD, offset).cooldown = 10
				_deploy(VANGUARD, Vector2(-offset.x, offset.y)).cooldown = 10
		ops.select_unit(victim)
		ops.vision.refresh()
		ops._contacts()
		game.follow = false
		game.focus = CENTER
		game.zoom = 30
		game._process(0.0)
		game._process(STEP)
		var event: Dictionary = ops.battle.reactions.back()
		assert(event.point == victim.pos)
		for zoom: int in [30, 34, 54, 86]:
			game.zoom = zoom
			for yaw: int in [0, 16, -16, 30, -30, 90, -90, 180]:
				game.yaw = deg_to_rad(yaw)
				game._camera(0)
				var lit: Image = await _view_cue()
				assert(game.hud._crowded == crowded)
				var source: Vector2 = event.attacker
				event.erase("attacker")
				var off: Image = await _view_cue()
				event.attacker = source
				var center: Vector2 = game.camera.unproject_position(event.origin)
				var line: Vector2 = center.direction_to(game.camera.unproject_position(event.muzzle))
				var wings: Vector2i = Vector2i.ZERO
				for y: int in range(int(center.y) - 74, int(center.y) + 74):
					for x: int in range(int(center.x) - 74, int(center.x) + 74):
						var p: Color = lit.get_pixel(x, y)
						if p.r < 0.64 or p.g < 0.48 or p.r < p.b + 0.12 or p.g < p.b + 0.05:
							continue
						var diff: Color = p - off.get_pixel(x, y)
						if absf(diff.g) > 0.085 or absf(diff.r) > 0.15 or absf(diff.b) > 0.15:
							wings[int(line.cross(Vector2(x, y) - center) > 0)] += 1
				var label: String = "Bearing-%d-%d-%d" % [variant, zoom, yaw]
				least = mini(least, mini(wings.x, wings.y))
				if least < 6 or label in ["Bearing-0-30-0", "Bearing-4-86-30", "Bearing-3-54--30"]:
					assert(lit.save_png("user://" + label + ".png") == OK)
				assert(least >= 6, "%s clipped wing %s" % [label, wings])
	print("256 incoming fire views passed, minimum gold pixels per wing ", least)
	return true


func _ready() -> void:
	AudioSynth.muted = true
	for stem: AudioStreamPlayer in AudioSynth._score:
		stem.stop()
	var bearings: bool = "--bearings" in OS.get_cmdline_user_args()
	if (capture or bearings) and DisplayServer.get_name() == "headless":
		push_error("Use a graphical display for --capture.")
		get_tree().quit(1)
		return
	game.set_process(false)
	# Don't let a pointer at the window edge pan the camera between captures.
	game.set_process_input(false)
	game.set_process_unhandled_input(false)
	if "--record" in OS.get_cmdline_user_args():
		var ok: bool = await _record_losses() and await _orbit_loss(true)
		AudioSynth.muted = true
		get_tree().quit(0 if ok else 1)
		return
	if bearings:
		get_tree().quit(0 if await _bearings() else 1)
		return
	AudioSynth.muted = false
	OrbitUI.motion = true
	var audio_ok: bool = _volley() and _listen(false) and _listen(false, true) and _listen(true, true) and _listen(true)
	AudioSynth.muted = true
	if not audio_ok or not _crossfire_limit():
		get_tree().quit(1)
		return
	var landed: bool = await _touchdown(1, true) and await _touchdown(4, true) \
		and await _touchdown(1, false) and await _touchdown(4, false, true)
	AudioSynth.muted = true
	await get_tree().process_frame
	OrbitUI.motion = true
	if not landed or not _burst(1) or not _burst(4):
		get_tree().quit(1)
		return
	for motion: bool in [true, false]:
		if not await _battle(motion):
			get_tree().quit(1)
			return
	if not await _worksites() or not await _haul(1) or not await _haul(4):
		get_tree().quit(1)
		return
	if not await _wear() or not await _drive():
		get_tree().quit(1)
		return
	for biome: int in KharosTerrain.LANDSCAPES.size():
		if not await _losses(biome):
			get_tree().quit(1)
			return
	if not await _orbit_loss(false):
		get_tree().quit(1)
		return
	if not await _liveries(VANGUARD) or not await _liveries("KestrelScout"):
		get_tree().quit(1)
		return
	if capture:
		print("Impact captures saved to ", OS.get_user_data_dir())
	print("Crossfire, orbiting blast, kill audio, fog, immediate burst scars, air crashes, five ground wrecks, 720 terrain picks, mixed liveries, construction dust, mining, wheel travel, wear, repair and reduced motion passed")
	get_tree().quit(0)
