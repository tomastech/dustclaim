class_name FieldTest
extends Node

@onready var game: RelayField = $RelayField


func _sound_check() -> bool:
	var mix: CassetteSynth = AudioSynth
	assert(mix._score.size() == 2 and mix._voices.size() == mix.CUES.size())
	var length: float = mix._score[0].stream.get_length()
	assert(length > 160.0 and is_equal_approx(mix._score[1].stream.get_length(), length))
	for cue: String in mix.CUES:
		assert(mix._voices[cue].stream.get_length() > 0.1)
	var gun_length: float = 0.0
	for cue: String in ["snap", "cannon", "siege"]:
		var gun: AudioStreamPlayer2D = mix._voices[cue]
		assert(gun.max_polyphony == 2)
		assert(gun.stream.resource_path.ends_with("/" + cue + ".wav"))
		assert(gun.stream.get_length() > gun_length)
		gun_length = gun.stream.get_length()
	mix.muted = false
	var saved: int = mix._levels.effects
	mix._levels.effects = 0
	for cue: String in ["snap", "cannon", "siege"]:
		mix.play_at(cue, game.focus)
		assert(mix._next_play.has(cue) and not mix._voices[cue].playing)
	mix._process(2.0)
	assert(mix._intensity == 1.0 and mix._duck == 0.0)
	mix._process(14.0)
	assert(mix._intensity == 0.0)
	mix._levels.effects = saved
	return true


func _ready() -> void:
	get_tree().quit(1)
	assert(_sound_check())
	AudioSynth.muted = true
	var terminal: TerminalOS = game.terminal
	var camera: Camera3D = game.camera
	terminal.parser.submit("new 1 173 classic confirm")
	assert(game.hud.is_visible_in_tree() and not terminal.visible and camera.current)
	assert(not terminal.entry.has_focus() and game.rover.is_visible_in_tree())
	var escape: InputEventKey = InputEventKey.new()
	escape.keycode = KEY_ESCAPE
	escape.pressed = true
	game._unhandled_input(escape)
	assert(not game.selected)
	game._click(game.screen(GameState.rover), false)
	assert(game.selected)
	game.action()
	for frame: int in range(30):
		game._process(1.0 / 60.0)
	game.stop()
	var stopped: Vector2 = GameState.rover
	game._process(0.5)
	assert(stopped != GameState.START and stopped == GameState.rover and game.route.is_empty())
	var trail: Dictionary = RiddleGenerator.generate(173)
	var obstacles: Array[Vector3] = game.terrain.obstacles()
	for site: int in [1, 3, 4]:
		assert(game.goal == site and game.sites.has(site))
		game.action()
		assert(game.destination == site and not game.route.is_empty())
		for frame: int in range(1200):
			game._process(1.0 / 60.0)
			for rock: Vector3 in obstacles:
				assert(GameState.rover.distance_to(Vector2(rock.x, rock.z)) > rock.y + 0.8)
			if game.route.is_empty():
				break
		assert(game.route.is_empty() and terminal.parser.job == "crack")
		terminal.parser._process(terminal.parser.duration)
		assert(NetworkSim.current_ip == game.ips[site])
		var view: Transform3D = camera.transform
		game.action()
		if site == 1:
			assert(not game.tape.is_empty() and game.decoded == trail.archive)
			game.action()
			assert(game.mismatch and trail.archive not in NetworkSim.known)
			game.tune(trail.archive.get_slice(".", 3).to_int() - game.channel)
			game.action()
		elif site == 3:
			game.terminal_view()
			assert(terminal.visible and terminal.entry.has_focus() and not game.hud.visible)
			assert("Ghost Trail" in terminal.log_view.get_parsed_text())
			terminal.parser.submit("decode " + trail.vault)
			terminal.parser.submit("download cracker_v3.bin")
		assert(terminal.parser.job == "download")
		terminal.parser._process(terminal.parser.duration)
		if terminal.visible:
			terminal._input(escape)
		assert(game.hud.visible and not terminal.visible and not terminal.entry.has_focus())
		assert(game.camera == camera and camera.current and camera.transform == view)
		game.action()
		assert(NetworkSim.current_ip == NetworkSim.home_ip)
	assert(game.goal == 0 and terminal.stage == 3 and "skycrane_t3.bp" in GameState.vaulted_blueprints)
	var war: CombatUnitAI = game.ops.battle
	terminal.parser.submit("trace_log")
	assert(NetworkSim.EAST in war.revealed)
	terminal.parser.submit("crack " + NetworkSim.SUNDIAL)
	terminal.parser._process(terminal.parser.duration)
	terminal.parser.submit("scan")
	terminal.parser.submit("scrub_log")
	terminal.parser.submit("disconnect")
	for ip: String in [NetworkSim.WEST, NetworkSim.EAST]:
		terminal.parser.submit("crack " + ip)
		terminal.parser._process(terminal.parser.duration)
		terminal.parser.submit("triangulate")
		var bomb: String = "radar_blind" if ip == NetworkSim.WEST else "rogue_bots"
		terminal.parser.submit("inject_bomb " + bomb)
		terminal.parser.submit("scrub_log")
		terminal.parser.submit("disconnect")
		assert(ip in war.revealed and war.rivals[ip].bomb == bomb)
		terminal.parser.submit("raid " + ip)
		for frame: int in range(2600):
			game._process(0.05)
			if war.rivals[ip].looted:
				break
		assert(war.rivals[ip].looted and war.rivals[ip].active == bomb)
	assert(war.won)
	terminal.parser.submit("crack " + NetworkSim.WEST)
	terminal.parser._process(terminal.parser.duration)
	terminal.parser.submit("disconnect")
	assert(war.retaliate.has(NetworkSim.WEST))
	var snapshot: Dictionary = JSON.parse_string(JSON.stringify(game.ops.snapshot()))
	assert(game.ops.valid(snapshot))
	game.ops.reset(snapshot)
	assert(war.retaliate.has(NetworkSim.WEST))
	war.tick(15.1)
	assert(war.retaliate.is_empty())
	print("Field integration passed")
	get_tree().quit(0)
