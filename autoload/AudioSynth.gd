class_name CassetteSynth
extends Node

# Minimum interval in ms and gain in dB. A long tail can overlap the next hit.
const CUES: Dictionary = {
	"select": [85, -14.0], "move": [110, -12.0], "place": [170, -10.0],
	"deposit": [450, -13.0], "ready": [600, -11.0], "hack": [400, -11.0],
	"sentry": [2400, -13.0], "danger": [2800, -8.0], "breach": [1600, -10.0], "low_power": [3100, -11.0],
	"message": [550, -12.0], "pact": [500, -9.0], "break": [500, -9.0],
	"snap": [115, -10.0], "cannon": [175, -8.0], "siege": [275, -9.0],
	"armor": [210, -13.0], "impact": [165, -9.0], "touchdown": [260, -13.0], "pulse": [210, -10.0]
}
const FIELD: Array[String] = ["snap", "cannon", "siege", "armor", "impact", "touchdown", "pulse"]
const SETTINGS: String = "user://sound.cfg"
const KharosMix := preload("res://autoload/KharosMix.gd")
var field_mix: KharosMix

var muted: bool = false:
	set(value):
		muted = value
		if muted:
			_silence()
		for player: AudioStreamPlayer in _score:
			player.stream_paused = muted
var _levels: Dictionary = {"music": 75, "effects": 100}
var _score: Array[AudioStreamPlayer] = []
var _voices: Dictionary = {}
var _next_play: Dictionary = {}
var _noise: RandomNumberGenerator = RandomNumberGenerator.new()
var _armor_quiet_until: int = 0
var _danger: float = 0.0
var _intensity: float = 0.0
var _duck: float = 0.0
var _bed: float = 0.0


func _ready() -> void:
	var cfg: ConfigFile = ConfigFile.new()
	if cfg.load(SETTINGS) == OK:
		for key: String in _levels:
			var value: Variant = cfg.get_value("mix", key, _levels[key])
			if value is int and value in [0, 25, 50, 75, 100]:
				_levels[key] = value
		muted = cfg.get_value("mix", "muted", false) == true
	for event: String in CUES:
		var voice: Variant = AudioStreamPlayer2D.new() if event in FIELD else AudioStreamPlayer.new()
		voice.stream = load("res://assets/audio/fx/" + event + ".wav")
		voice.playback_type = AudioServer.PLAYBACK_TYPE_STREAM
		if event in FIELD:
			voice.panning_strength = 2.0
		voice.max_polyphony = 2 if event in FIELD and event != "armor" else 1
		add_child(voice)
		_voices[event] = voice
	# Both stems run on the same timeline, including the silent bars of the battle stem.
	for title: String in ["traverse", "contact"]:
		var track: AudioStreamMP3 = load("res://assets/audio/" + title + ".mp3")
		track.loop = true
		var player: AudioStreamPlayer = AudioStreamPlayer.new()
		player.stream = track
		player.playback_type = AudioServer.PLAYBACK_TYPE_STREAM
		player.volume_db = -80
		add_child(player)
		_score.append(player)
		if DisplayServer.get_name() != "headless":
			player.play()
			player.stream_paused = muted


func _notification(what: int) -> void:
	if not field_mix:
		return
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		field_mix.inactive = true
		field_mix.stop()
	elif what == NOTIFICATION_APPLICATION_FOCUS_IN:
		field_mix.inactive = false


func _process(delta: float) -> void:
	if muted:
		return
	if field_mix:
		field_mix.update(delta)
	_danger = maxf(_danger - delta, 0)
	_duck = maxf(_duck - delta, 0)
	_intensity = move_toward(_intensity, 1.0 if _danger > 0 else 0.0, delta * (0.75 if _danger > 0 else 0.16))
	var target: float = _levels.music * (0.0026 if _duck > 0 else 0.0048)
	if field_mix and field_mix.focused():
		target *= 0.53
	_bed = move_toward(_bed, target, delta * (2.5 if target < _bed else 0.32))
	_score[0].volume_db = linear_to_db(maxf(0.0001, _bed * (1.0 - 0.28 * _intensity)))
	_score[1].volume_db = linear_to_db(maxf(0.0001, _bed * _intensity * 1.2))


func level(channel: String) -> String:
	if channel == "master":
		return "MUTED" if muted else "ON"
	return "%d%%" % _levels[channel]


func adjust(channel: String) -> void:
	if channel == "master":
		muted = not muted
	elif channel in _levels:
		_levels[channel] = (int(_levels[channel]) + 25) % 125
		if _levels.effects == 0:
			_silence()
	else:
		return
	var cfg: ConfigFile = ConfigFile.new()
	for key: String in _levels:
		cfg.set_value("mix", key, _levels[key])
	cfg.set_value("mix", "muted", muted)
	if cfg.save(SETTINGS) != OK:
		push_warning("Audio preferences are only available for this session.")
	play("select")


func _silence() -> void:
	if field_mix:
		field_mix.stop()
	for event: String in _voices:
		_voices[event].stop()


func field_reset(kharos: bool) -> void:
	if not kharos and not field_mix:
		return
	_silence()
	_next_play.clear()
	_armor_quiet_until = 0
	_duck = 0
	_danger = 0
	if kharos and not field_mix:
		field_mix = KharosMix.new(self)
	elif not kharos:
		field_mix.release()
		field_mix = null


func play(event: String) -> void:
	_cue(event, Vector2.INF)


func play_at(event: String, point: Vector2, discharge: int = 0) -> void:
	_cue(event, point, 0.0, discharge)


func armor_at(point: Vector2, strength: float, discharge: int = 0, contact := "") -> void:
	if _levels.effects > 0 and Time.get_ticks_msec() >= _armor_quiet_until:
		_cue("armor", point, lerpf(-3.0, 0.0, strength), discharge, contact)


func _cue(event: String, point: Vector2, gain_db: float = 0.0, discharge: int = 0, contact := "") -> void:
	if muted:
		return
	if field_mix:
		# Only a physical intake earns the two-stage refinery receipt.
		var cue := "ready" if event == "deposit" and not point.is_finite() else event
		field_mix.cue(cue, point, gain_db, discharge, contact)
		return
	if not _voices.has(event):
		return
	var now: int = Time.get_ticks_msec()
	if now < _next_play.get(event, 0):
		return
	var voice: Variant = _voices[event]
	var db: float = CUES[event][1]
	if event in FIELD:
		var ops: FieldOperations = GameState.field as FieldOperations
		var view: Vector2 = get_viewport().get_visible_rect().size
		var source: Vector2 = ops.game.screen(point, 1.0) if ops and point.is_finite() else view * 0.5
		var offset: Vector2 = source / view * 2.0 - Vector2.ONE
		if offset.length() > 2.0 and (not ops or point.distance_to(CombatUnitAI.HOME) > 32.0):
			return
		voice.position = view * Vector2(0.5 + clampf(offset.x, -1.0, 1.0) * 0.38, 0.5)
		voice.max_distance = view.x * 2.0
		voice.pitch_scale = _noise.randf_range(0.9, 1.09)
		db -= minf(offset.length() * 3.0, 10.0)
		_danger = 7.5
	elif event in ["danger", "breach"]:
		_danger = 9.0
	elif event == "move" or event == "place":
		voice.pitch_scale = _noise.randf_range(0.95, 1.04)
	_next_play[event] = now + CUES[event][0]
	if _levels.effects == 0:
		return
	if event in ["danger", "breach", "low_power", "pact", "break"]:
		_duck = 1.2
	if event in ["impact", "touchdown", "sentry", "danger", "breach", "low_power"]:
		_armor_quiet_until = now + 165
	voice.volume_db = db + gain_db + linear_to_db(_levels.effects * 0.01)
	if discharge or voice.has_meta(&"discharge"):
		voice.set_meta(&"discharge", discharge)
	voice.play()
