class_name KharosBatteryTest
extends Node

@onready var game: RelayField = $TacticalWorld
@onready var ops: FieldOperations = game.ops


func _ready() -> void:
	game.set_process(false)
	game.parser.set_process(false)
	AudioSynth.muted = false
	for stem: AudioStreamPlayer in AudioSynth._score:
		stem.stop()
	for speed: int in [1, 4]:
		for motion: bool in [true, false]:
			OrbitUI.motion = motion
			assert(GameState.start_game("Kinetix Corp", 173, 192, 2, 1, true, 0, [], [], true, 0))
			GameState.planets.open_conflict = true
			ops.opening.reset({}, false)
			ops.advisor.set_paused(true)
			ops.speed = speed
			game.follow = false
			var movie := "--film" in OS.get_cmdline_user_args()
			game.focus = KharosTerrain.HOME + (Vector2(10, -31) if movie else Vector2(19, -25))
			game.zoom = 34.0 if motion else 52.0
			game.yaw = 0.18 if speed == 1 else PI + 0.18
			game._camera(0.0)
			game.rover.cooldown = 100
			ops.select_group([])
			var guns: Array[UnitBase] = []
			var targets: Array[UnitBase] = []
			for i: int in 3:
				var pos := game.focus + Vector2(4.5, (i - 1) * 10)
				var gun := ops.spawn(["KestrelScout", "VanguardRover", "BastionTank"][i], pos)
				var victim := ops.spawn("SkyCraneDrone" if i == 1 else "BastionTank", pos - Vector2(9, 0), NetworkSim.EAST)
				gun.holding = true
				gun.cooldown = 0.90
				victim.cooldown = 10.0
				victim.state = "MOVE"
				victim.holding = true
				guns.append(gun)
				targets.append(victim)
			ops.vision.refresh()
			ops._contacts()
			var armed := [0, 0, 0]
			var heard := false
			var fired := false
			var frames := 100 if speed == 1 else 28
			for i: int in frames:
				if not fired:
					AudioSynth._next_play.clear()
					AudioSynth._armor_quiet_until = 0
				targets[1].pos.y += speed * 0.007
				targets[1].align()
				game._process(1.0 / 60)
				for aim: Dictionary in ops.battle.windups:
					var lane := targets.find(aim.target)
					assert(lane >= 0 and aim.rig == guns[lane].rig and aim.target.hp == aim.target.maximum)
					armed[lane] += 1
				if not fired and ops.battle.shots:
					fired = true
					assert(ops.battle.shots.size() == 3 and ops.battle.reactions.size() == 3)
					for shot: Dictionary in ops.battle.shots:
						var lane := guns.find(shot.source)
						assert(lane >= 0 and shot.target == targets[lane] and shot.target.hp < shot.target.maximum)
						assert(shot.discharge > 0 and AudioSynth._voices[shot.report].get_meta("discharge", 0) == shot.discharge)
						assert(ops.battle.reactions.any(func(hit: Dictionary) -> bool: return hit.get("victim") == shot.target and hit.discharge == shot.discharge))
						if AudioSynth._voices.armor.get_meta("discharge", 0) == shot.discharge:
							heard = true
						assert(shot.rig.muzzle().distance_to(shot.muzzle) < 0.001)
				for shot: Dictionary in ops.battle.shots:
					var point: Vector3 = game.ground(shot.target.pos) + Vector3.UP * shot.target.contact_height()
					assert(game.camera.unproject_position(point).distance_to(game.camera.unproject_position(shot.contact)) < 0.01)
				if movie:
					await get_tree().process_frame
			assert(fired and heard and armed[0] > 0 and armed[2] > armed[1] and armed[1] > armed[0])
			print("Aim frames ", speed, "x ", motion, " ", armed)
			ops.battle.windups.clear()
			ops.battle._brace(guns[0].rig, guns[0].pos, 0.06, "", 2, targets[0])
			assert(ops.battle.windups.is_empty())
			ops.battle._strike(guns[0].rig, guns[0].pos, targets[0].pos, Color.WHITE, targets[0])
			var serial: int = ops.battle.shots.back().discharge
			AudioSynth._next_play.clear()
			ops.battle._hit(targets[0], 5000.0, "", guns[0].pos)
			assert(ops.battle.reactions.back().destroyed and ops.battle.reactions.back().discharge == serial)
			assert(AudioSynth._voices.impact.get_meta("discharge", 0) == serial)
			await get_tree().process_frame
	AudioSynth.muted = true
	await get_tree().create_timer(0.25).timeout
	print("Kharos battery passed / paired muzzle, moving air contact, impact and audio at both speeds")
	get_tree().quit()
