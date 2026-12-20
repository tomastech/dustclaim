class_name KharosSoundBank
extends RefCounted

# One live node per voice. A short queue of wall timestamps limits attacks
# independently of the simulation rate, even when four steps land together.
signal sounded(event: String, sample: String, discharge: int, pan: float, db: float)

const LIMIT := 8
const BURST := 6
const WINDOW := 85
const BANK := "res://assets/audio/kharos/"
const SHEET := {
	"bed": [2000, -31.0], "idle": [2000, -18.0], "laden": [2000, -18.0],
	"power": [2200, -18.0], "bite": [350, -15.0], "deposit": [450, -8.0],
	"received": [235, -5.0], "confirmed": [170, -9.0], "collapse": [850, -8.0],
	"warning": [2400, -6.0], "open": [230, -20.0], "focus": [108, -24.0],
	"disabled": [275, -19.0], "cancel": [200, -21.0]
}
const ALTERNATE := ["received", "confirmed", "bite", "deposit"]
const WHEEL := ["open", "focus", "disabled", "cancel"]
const LOOPS := ["idle", "laden", "bed"]
const URGENT := ["sentry", "danger", "breach", "low_power"]
const ALIASES := {"sentry": "warning", "impact": "collapse"}
const SPATIAL := ["power", "bite", "laden", "idle", "deposit"]
const PRIORITY := {"sentry": 10, "danger": 10, "breach": 10, "low_power": 9, "impact": 8,
	"touchdown": 7, "received": 7, "deposit": 6, "confirmed": 5, "power": 3,
	"bite": 2, "idle": 1, "laden": 1, "bed": 0}

var _host: Node
var _voices: Dictionary = {}
var _stock: Dictionary = {}
var _takes: Dictionary = {}
var _active: Dictionary = {}
var _times: Array[int] = []
var _alarm_until := 0
var _heavy_until := 0
var _motor_delay := 0.0
var _load := 0.0
var _last_worker: UnitBase
var _pan := 0.0
var inactive := false


func _init(host: Node) -> void:
	_host = host
	for event: String in host._voices:
		var v: Variant = host._voices[event]
		_stock[event] = [v.stream, v.max_polyphony, v]
		v.max_polyphony = 1
		_voices[event] = v
	for event: String in WHEEL + SPATIAL + ["bed"]:
		var v: Variant = AudioStreamPlayer2D.new() if event in SPATIAL else AudioStreamPlayer.new()
		v.playback_type = AudioServer.PLAYBACK_TYPE_STREAM
		if event in SPATIAL:
			v.panning_strength = 2.0
		_host.add_child(v)
		_voices[event] = v
	for sample: String in SHEET:
		var stream: AudioStreamWAV = load(BANK + sample + ".wav")
		if sample in LOOPS:
			stream.loop_begin = 0
			stream.loop_end = roundi(stream.mix_rate * stream.get_length())
			stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
		_takes[sample] = stream
		if sample in ALTERNATE:
			_takes[sample + "_b"] = load(BANK + sample + "_b.wav")


func focused() -> bool:
	return GameState.field != null and GameState.field.game.wheel_focused


func _planning() -> bool:
	var ops := GameState.field as FieldOperations
	return not ops or ops.rebuilding or ops.paused or ops.game.setup.visible or ops.game.galaxy.visible


func stop() -> void:
	for event: String in _active:
		_voices[event].stop()
	_active.clear()
	_times.clear()
	_alarm_until = 0
	_heavy_until = 0
	_last_worker = null
	_motor_delay = 0
	_load = 0


func release() -> void:
	for key: String in _voices:
		var v: Variant = _voices[key]
		if not _stock.has(key) or v != _stock[key][2]:
			v.queue_free()
		if _stock.has(key):
			var old: Variant = _stock[key][2]
			old.stream = _stock[key][0]
			old.max_polyphony = _stock[key][1]


func _quiet(event: String, now: int) -> float:
	if event in URGENT or event in WHEEL:
		return 0
	var danger := event in ["armor", "impact", "touchdown"]
	var db := -8.0 if focused() and not danger else 0.0
	if now < _alarm_until:
		db -= 6.0 if danger else 12.0
	elif now < _heavy_until and not danger:
		db -= 8.0 if event in ["snap", "cannon", "siege", "pulse"] else 4.0
	return db


func _gain(event: String, now: int, dt := 0.0) -> void:
	var v: Variant = _voices[event]
	var db: float = _active[event][0] + _quiet(event, now) + linear_to_db(_host._levels.effects * 0.01)
	if dt > 0.0 and db > v.volume_db:
		db = move_toward(v.volume_db, db, dt * 92.0)
	v.volume_db = db


func _reserve(event: String, priority: int) -> bool:
	if event in _active or _active.size() < LIMIT:
		return true
	var weakest := ""
	for key: String in _active:
		if _active[key][1] < priority:
			weakest = key
			priority = _active[key][1]
	if weakest.is_empty():
		return false
	_voices[weakest].stop()
	_active.erase(weakest)
	return true


func _place(voice: AudioStreamPlayer2D, offset: float) -> void:
	var view: Vector2 = _host.get_viewport().get_visible_rect().size
	voice.position = view * Vector2(0.5 + clampf(offset, -1.0, 1.0) * 0.38, 0.5)
	voice.max_distance = view.x * 2.0


func cue(event: String, point: Vector2, gain_db: float, discharge: int, contact: String) -> void:
	if inactive or not _voices.has(event) or _host._levels.effects == 0:
		return
	var now := Time.get_ticks_msec()
	if now < _host._next_play.get(event, 0):
		return
	var voice: Variant = _voices[event]
	var field: bool = event in _host.FIELD or event in SPATIAL
	if (field or event in URGENT or event == "ready") and _planning():
		return
	var sample: String = ALIASES.get(event, event)
	if event == "armor" and contact in ["received", "confirmed"]:
		sample = contact
	var spec: Array = SHEET[sample] if sample in SHEET else _host.CUES[event]
	var db: float = spec[1] + gain_db
	var pan := 0.0
	if field and point.is_finite():
		var ops: FieldOperations = GameState.field
		var view: Vector2 = _host.get_viewport().get_visible_rect().size
		var offset := ops.game.screen(point, 1.0) / view * 2.0 - Vector2.ONE
		pan = offset.x
		if maxf(absf(offset.x), absf(offset.y)) > 1.0:
			if event not in ["deposit", "power"]:
				return
			pan = 0.0
			db -= 6.0
		else:
			db -= offset.length() * 3.0
	var urgent := event in URGENT
	while _times and now >= _times[0] + WINDOW:
		_times.pop_front()
	# Reserve the final two transients for a major loss and urgent alarm.
	var cap := BURST if urgent else (BURST - 1 if event == "impact" else BURST - 2)
	if _times.size() >= cap:
		return
	var weight: int = PRIORITY.get(event, PRIORITY.get(sample, 5 if event in WHEEL else 4))
	if not _reserve(event, weight):
		return
	if voice is AudioStreamPlayer2D:
		_place(voice, pan)
	_times.append(now)
	if sample in ALTERNATE:
		var variation := sample + "_b"
		if voice.stream != _takes[sample]:
			voice.stream = _takes[sample]
		else:
			voice.stream = _takes[variation]
			sample = variation
	elif sample in _takes:
		voice.stream = _takes[sample]
	else:
		voice.stream = _stock[event][0]
	voice.pitch_scale = _host._noise.randf_range(0.96, 1.04) if event in ["snap", "cannon", "siege"] else 1.0
	if field and event not in SPATIAL:
		_host._danger = 7.5
	if urgent:
		_alarm_until = now + 750
		_host._danger = 9.0
		_host._duck = 1.2
	elif event in ["armor", "impact"]:
		_heavy_until = now + (470 if event == "impact" else 215)
	if urgent or event in ["impact", "touchdown"]:
		_host._armor_quiet_until = now + (470 if event == "impact" else 165)
	if urgent or event in ["armor", "impact"]:
		for key: String in _active:
			_gain(key, now)
	_host._next_play[event] = now + spec[0]
	_active[event] = [db, weight]
	_gain(event, now)
	voice.set_meta(&"discharge", discharge)
	voice.play()
	sounded.emit(event, sample, discharge, pan, voice.volume_db)


func _loop(event: String, gain: float, now: int) -> void:
	var v: Variant = _voices[event]
	if event not in _active:
		if gain <= 0.001 or not _reserve(event, PRIORITY[event]):
			return
		v.stream = _takes[event]
		v.volume_db = -70.0
		_active[event] = [-70.0, PRIORITY[event]]
		v.play()
	_active[event][0] = SHEET[event][1] + linear_to_db(maxf(gain, 0.0001))
	if v is AudioStreamPlayer2D:
		_place(v, _pan)


func _roll(ops: FieldOperations, dt: float, now: int) -> void:
	_motor_delay -= dt
	if _motor_delay <= 0:
		_motor_delay = 0.10
		_last_worker = null
		var distance := 1.0
		var view: Vector2 = _host.get_viewport().get_visible_rect().size
		for worker: UnitBase in ops.units:
			if worker.code != "CrawlerHarvester" or worker.carrier or worker.hostile() or worker.speed <= 1.0 or not ops.spotted(worker):
				continue
			var offset := ops.game.screen(worker.pos, 1.3) / view * 2.0 - Vector2.ONE
			if offset.length_squared() < distance:
				distance = offset.length_squared()
				_pan = offset.x
				_last_worker = worker
	var rolling := is_instance_valid(_last_worker) and not _last_worker.carrier and not _last_worker.hostile() and _last_worker.speed > 1.0
	if rolling:
		_load = move_toward(_load, _last_worker.cargo_ratio(), dt * 3.2)
		_loop("idle", 1.0 - _load, now)
		_loop("laden", _load, now)
	else:
		for key: String in ["idle", "laden"]:
			if _active.erase(key):
				_voices[key].stop()


func update(dt: float) -> void:
	if inactive:
		return
	var now := Time.get_ticks_msec()
	var paused := _planning()
	if paused:
		_alarm_until = 0
		_heavy_until = 0
		_host._armor_quiet_until = 0
		_last_worker = null
		_motor_delay = 0
	for key: String in _active.keys():
		var v: Variant = _voices[key]
		if paused and key not in WHEEL and key not in ["select", "move", "place"]:
			v.stop()
			_active.erase(key)
		elif not v.playing:
			_active.erase(key)
	if _host._levels.effects <= 0:
		stop()
		return
	if not paused:
		_loop("bed", 1.0, now)
		_roll(GameState.field, dt, now)
	for key: String in _active:
		_gain(key, now, dt)
