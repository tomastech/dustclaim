class_name KharosStrikeTest
extends Node

const PAD := Vector2i(97, 23)
const EAST := NetworkSim.EAST
const FRAME := 1.0 / 30.0
const CASES := ["Away", "Graze", "Return", "Lost", "Plant", "Air", "Sand", "Rock", "Vein"]
@onready var game: RelayField = $TacticalWorld
@onready var ops: FieldOperations = game.ops
@onready var renderer: UnitRenderer = game.ops.renderer
var args := OS.get_cmdline_user_args()
var record := "--film" in args
var speed := 4 if "--fast" in args else 1
var motion := not "--off" in args


func _ready() -> void:
	if FileAccess.file_exists(GameState.SAVE_PATH):
		push_error("Use an isolated test profile.")
		get_tree().quit(1)
		return
	game.set_process(false)
	game.parser.set_process(false)
	game.set_process_input(false)
	game.set_process_unhandled_input(false)
	AudioSynth.muted = true
	for channel: AudioStreamPlayer in AudioSynth._score:
		channel.stop()
	if "--prime" in args:
		_reset()
		game.open_setup(true)
		# Exercise immediate deployment between the two covered draws.
		RenderingServer.frame_post_draw.connect(_replace_rig, CONNECT_ONE_SHOT)
		await renderer.prime(ops)
		assert(renderer.kharos_primed and renderer.spall and not renderer.flash.visible)
		game.setup.destination = 1
		renderer.kharos_primed = false
		game.rover.hide()
		await renderer.prime(ops, true)
		assert(renderer.kharos_primed and not renderer.flash.visible and not game.rover.visible)
		game.rover.show()
		assert(_parts() == 0 and renderer.debris.multimesh.visible_instance_count == 0)
		assert(ops.battle.reactions.is_empty() and ops.history.scars.is_empty())
		game._close_setup()
	for label: String in CASES:
		await _lane(label)
		await get_tree().process_frame
	if not record:
		for fast: int in [1, 4]:
			speed = fast
			motion = false
			await _lane("Return")
			await _lane("Lost")
			motion = true
			await _lane("Return")
			_flood()
			await get_tree().process_frame
	print("Kharos contact passed / outgoing, incoming, air, unpaired, plant, three surfaces, fog, settling and retention")
	get_tree().quit()


func _replace_rig() -> void:
	game.rover.configure(game, "VanguardRover", GameState.START)


func _reset() -> void:
	assert(GameState.start_game("Kinetix Corp", 173, 192, 2, 1, true, 0, [], [], true, 0))
	GameState.planets.open_conflict = true
	ops.advisor.set_paused(true)
	ops.opening.reset({}, false)
	ops.select_group([])
	ops.speed = speed
	game.rover.cooldown = 50.0
	game.edge_pan = Vector2.ZERO
	game.follow = false
	game.hud.folded = true
	game.zoom = 52.0 if "--wide" in args else 34.0
	game.yaw = (PI if "--reverse" in args else 0.0) + 0.19
	OrbitUI.motion = motion


func _advance(dt: float) -> void:
	game._process(dt)
	if get_viewport().disable_3d:
		renderer.sync(ops.units, game.camera, Vector2(1200, 750), game.simulation_delta)


func _parts() -> int:
	return renderer.spall.multimesh.visible_instance_count if renderer.spall else 0


func _lane(label: String) -> void:
	_reset()
	var incoming := label in ["Plant", "Return", "Air"]
	var victim := KharosTerrain.HOME + Vector2(10, -31)
	var surface := label in ["Sand", "Rock", "Vein"]
	var site: BuildingBase
	if label == "Rock" or label == "Plant":
		victim = ops.grid.center(PAD)
	if label == "Plant":
		assert(ops.grid.place("Foundation", PAD) and ops.grid.place("SilicaRefinery", PAD))
		ops.grid.tick(20.0)
		site = ops.grid.at(PAD)
		site.hp = 332
		site.refresh()
	if label == "Vein":
		victim = ops.vein(0)
	var muzzle := victim + Vector2(10 if incoming else -10, 0)
	game.focus = (victim + muzzle) * 0.5
	var gun := ops.spawn("KestrelScout" if label == "Graze" else "BastionTank", muzzle, EAST if incoming else "")
	gun.holding = true
	gun.cooldown = 50.0
	gun.heading = PI * 0.5 if incoming else -PI * 0.5
	gun.align()
	var target: UnitBase
	if not site and not surface:
		target = ops.spawn("SkyCraneDrone" if label == "Air" else ("BastionTank" if label == "Lost" else "VanguardRover"), victim, "" if incoming else EAST)
		target.cooldown = 50.0
		target.holding = true
		target.state = "MOVE"
		target.heading = -0.5
		target.align()
		if label == "Lost":
			target.hp = 35.0
		elif label == "Return":
			target.hp = 208.0
	ops.vision.refresh()
	ops._contacts()
	game.notice_seconds = 0.0
	game._camera(0.0)
	_advance(0.0)
	var camera := game.camera.global_transform
	var target_hp := site.hp if site else (target.hp if target else 0.0)
	var strike := 7 if speed == 4 else 16
	var after := 28 if speed == 4 else 53
	var part_peak := 0
	var dust_peak := 0
	var hp := 0.0
	var bank := 0.0
	var normal := 0.0
	var rays := 0
	for frame: int in (strike + after):
		if frame == strike:
			var aim := victim + Vector2(0, -4.5) if label == "Away" else victim
			var contact := 0.18 if surface or label == "Away" else (site.model.contact_height() if site else target.contact_height())
			ops.battle._strike(gun.rig, gun.pos, aim, ops.battle._tint(gun.faction), target if not site and not surface and label != "Away" else null, "cannon", contact)
			if surface:
				ops.record_hit(aim, contact, 0.87, false)
			elif site:
				ops.battle._damage_home(EAST, site, 216.0)
			elif label != "Away":
				ops.battle._hit(target, float(gun.config.damage), gun.faction, gun.pos)
			hp = site.hp if site else (maxf(0.0, target.hp) if target else 0.0)
			assert((hp == target_hp) == (surface or label == "Away"))
			assert(ops.battle.reactions.is_empty() == (label == "Away"))
			if ops.battle.reactions:
				var hit: Dictionary = ops.battle.reactions.back()
				assert(hit.origin.is_equal_approx(ops.battle.shots.back().contact))
				assert(hit.discharge > 0 and hit.discharge == ops.battle.shots.back().discharge)
				assert(hit.get("confirmed", false) == (not incoming and not surface))
				assert((label == "Lost") == bool(hit.destroyed))
			assert((ops.history.scars.size() > 0) == (surface or label in ["Lost", "Plant", "Return"]))
		_advance(FRAME)
		assert(game.camera.global_transform.is_equal_approx(camera))
		assert(gun.pos == muzzle)
		if is_instance_valid(target) and target.hp > 0:
			assert(target.pos == victim)
			if frame >= strike and not surface and label != "Away":
				var axis := target.rig.global_basis.y - (target.basis * target._ride.basis).y
				bank = maxf(bank, Vector2(axis.x, axis.z).dot(victim.direction_to(muzzle)))
		if frame >= strike:
			part_peak = maxi(part_peak, _parts())
			dust_peak = maxi(dust_peak, renderer.dust.multimesh.visible_instance_count)
			if _parts() and ops.battle.reactions:
				var event: Dictionary = ops.battle.reactions[0]
				if not site and not surface:
					for k: int in _parts():
						var piece := renderer.spall.poses[k].origin
						normal += (Vector2(piece.x, piece.z) - victim).dot(victim.direction_to(muzzle))
						rays += 1
				if label == "Air":
					assert(ops.history.scars.is_empty())
					assert(event.height >= 5.0)
		if record:
			await RenderingServer.frame_post_draw
			var plate := get_viewport().get_texture().get_image()
			assert(plate.save_jpg("user://%s-%03d.jpg" % [label, frame], 0.96) == OK)
	if label in ["Return", "Graze", "Air"]:
		assert((bank > 0.001) == motion)
		assert((normal > 0.0) == motion)
		assert(target.rig.transform.is_equal_approx(target._ride))
	if label in ["Rock", "Vein", "Plant", "Return", "Air"]:
		assert((part_peak > 0) == motion)
	if label == "Sand":
		assert(part_peak == 0 and (dust_peak > 0) == motion)
	assert(ops.battle.reactions.is_empty() and _parts() == 0)
	print("LANE ", label, " ", speed, " ", motion, " ", target_hp, " ", hp, " ", part_peak, " ", dust_peak, " ", bank, " ", normal / maxi(1, rays))


func _flood() -> void:
	var blind := ops.vein(12)
	assert(not ops.vision.sees(blind))
	ops.record_hit(blind, 1.3, 1.0, true)
	assert(ops.battle.reactions.is_empty())
	var receiver := game.rover
	ops.battle._hit(receiver, 10.0, EAST, blind)
	assert(not ops.battle.reactions.back().has("attacker"))
	assert(not ops.battle.reactions.back().get("confirmed", false))
	_advance(FRAME)
	assert(receiver.rig.basis.is_equal_approx(receiver._ride.basis))
	_reset()
	game.rover.cooldown = 0.0
	var soil := game.terrain._history
	var seam := ops.vein(0)
	game.focus = seam
	ops.vision.refresh()
	assert(ops.vision.sees(seam))
	var old := game.terrain.height_at(seam.x, seam.y)
	for i: int in 500:
		ops.record_hit(seam, 0.12, 0.89, false)
	ops.record_hit(seam, 1.3, 1.0, true)
	for i: int in 84:
		ops.record_hit(seam + Vector2(i % 9, i / 9) * 0.17, 0.12, 0.89, false)
	assert(ops.battle.reactions.size() == CombatUnitAI.REACTION_LIMIT)
	assert(ops.battle.reactions.any(func(hit: Dictionary) -> bool: return hit.destroyed))
	_advance(FRAME)
	var parts := _parts()
	assert(parts > 0 and parts <= UnitRenderer.SPALL_LIMIT)
	assert(parts + renderer.debris.multimesh.visible_instance_count <= UnitRenderer.SHARD_LIMIT)
	var floor_y := game.terrain.height_at(seam.x, seam.y)
	assert(floor_y < old)
	var relief := soil.height_bytes.duplicate()
	ops.paused = true
	game.focus = seam - Vector2(85, 0)
	_advance(0.0)
	assert(_parts() == 0)
	game.focus = seam
	_advance(0.0)
	assert(_parts() == parts)
	game.camera.size = 144
	renderer.sync(ops.units, game.camera, Vector2(1200, 750), 0.0)
	assert(_parts() == 0)
	ops.paused = false
	for i: int in 50:
		_advance(FRAME)
	assert(ops.battle.reactions.is_empty() and game.terrain._history.height_bytes == relief)
	var saved := ops.history.snapshot()
	assert(GameState.save_game().begins_with("Saved"))
	assert(GameState.load_game().begins_with("Loaded"))
	ops.history.tick(ops, 0.35)
	assert(game.terrain._history.height_bytes == relief)
	assert(ops.history.snapshot().scars == saved.scars and ops.battle.reactions.is_empty())
	print("RETENTION ", speed, " ", parts, " ", old - floor_y, " ", saved.scars.size())
