class_name CombatUnitAI
extends Node3D

signal core_breach(credits: int, silica: int)

const DEFAULT_BASES: Dictionary = {"192.0.2.81": Vector2(148, -132), "192.0.2.96": Vector2(-144, 132)}
const BOMBS: Array[String] = ["turret_disable", "radar_blind", "rogue_bots"]
const BREAK_GUARD: String = "Contest outpost"
const BREAK_MINE: String = "Contest mine"
const RIVAL_RAID: String = "Raid rival"
const TACTICS: Array[String] = ["Raid core", "Flank core", "Cut power", "Silence turret", "Disrupt production", BREAK_GUARD, BREAK_MINE, RIVAL_RAID]
const AI_CAP: int = 112
const SHOT_LIFE: float = 0.26
const HIT_TIME: float = 0.40
const BLAST_TIME: float = 1.15
const AIR_FALL: float = 0.78
const AIR_END: float = AIR_FALL + 0.78
const REACTION_LIMIT: int = 64
const MOVING_ORDERS: Array[String] = ["ATTACK_MOVE", "CIRCUIT", "GUARD", "OCCUPY", "CAPTURE"]
const PERIOD: float = 65.0
const WARNING_TIME: float = 24.0
const MUSTER_TIME: float = 54.0
const FIRST_FRONT: float = 360.0
const FIRST_RAID: float = 420.0
const STAGGER: float = 150.0
const FRONT_TIMES: Array[float] = [480.0, FIRST_FRONT, 360.0]
const RAID_TIMES: Array[float] = [540.0, FIRST_RAID, 390.0]
const WAVE_GAPS: Array[float] = [210.0, STAGGER, 105.0]
const FRONT_SQUADS: Array[int] = [1, 3, 4]
const DEFAULT_HOME: Vector2 = Vector2(-10, 0)
const RAID_COST: int = 350
const STEALTH_RANGE: float = 5.5
const POSTS: int = 5
const DEFAULT_CIRCUITS: Dictionary = {
	"192.0.2.81": [Vector2(135, -144), Vector2(124, -127), Vector2(133, -121), Vector2(153, -122), Vector2(159, -141)],
	"192.0.2.96": [Vector2(-161, 131), Vector2(-155, 112), Vector2(-138, 118), Vector2(-130, 129), Vector2(-146, 140)]
}

static var HOME: Vector2 = DEFAULT_HOME
static var RALLY: Vector2 = DEFAULT_HOME + Vector2(9, 8)
static var BASES: Dictionary = DEFAULT_BASES.duplicate()
static var CIRCUITS: Dictionary = DEFAULT_CIRCUITS.duplicate(true)

var ops: FieldOperations
var rivals: Dictionary = {}
var rival_signals: RivalSignals
var revealed: Array[String] = []
var rendered: Dictionary = {}
var sentries: Dictionary = {}
var shots: Array[Dictionary] = []
var reactions: Array[Dictionary] = []
var _recent_shot: Dictionary = {}
var _discharge: int = 0
var windups: Array[Dictionary] = []
var _staggered: Array[UnitBase] = []
var turn: int = 0
var offline: int = 0
var clock: float = 0.0
var _difficulty: int = 1
var _opening: float = FIRST_RAID
var _wave_gap: float = 0.0
var _front_gap: float = 0.0
var challenge_ip: String = ""
var challenge_post: Vector2 = Vector2.ZERO
var challenge_left: float = -1.0
var _muster_left: float = 0.0
var next_sync: int = 0
var blind: float = 0
var blind_source: String = ""
var warning_delay: float = 0.0
var _survey_delay: float = 0.0
var _screen: int = -1
var _raid_contacts: Dictionary = {}
var relay: LiveRelay
var peer_state: Dictionary = {}
var advice: String = ""
var pending: bool = false
var awaiting: bool = false
var peer_loss: int = 0
var credit_floor: int = 0
var silica_floor: int = 0
var _core_hit: bool = false
var _lost_credits: int = 0
var _lost_silica: int = 0
var retaliate: Dictionary = {}
var won: bool = false


static func configure_map(home: Vector2, bases: Dictionary) -> void:
	var limit: Vector2 = Vector2.ONE * KharosTerrain.LIMIT
	HOME = home
	RALLY = (home + Vector2(9, 8)).clamp(-limit, limit)
	BASES = {}
	CIRCUITS = {}
	for ip: String in Commanders.IPS:
		if not bases.has(ip):
			continue
		var template: String = NetworkSim.EAST if Commanders.index(ip) % 2 == 1 else NetworkSim.WEST
		var origin: Vector2 = DEFAULT_BASES[template]
		var core: Vector2 = bases[ip]
		var rotation: float = origin.direction_to(DEFAULT_HOME).angle_to(core.direction_to(home))
		var points: Array[Vector2] = []
		for point: Vector2 in DEFAULT_CIRCUITS[template]:
			var shifted: Vector2 = core + (point - origin).rotated(rotation)
			points.append(shifted.round().clamp(-limit, limit))
		BASES[ip] = core
		CIRCUITS[ip] = points


func configure(sim: FieldOperations) -> void:
	ops = sim
	ops.grid.completed.connect(_fortified)
	LLMBridge.advice.connect(_advice)
	LLMBridge.decision.connect(_decision)
	relay = LiveRelay.new()
	add_child(relay)
	relay.notice.connect(ops.alert)
	relay.received.connect(_peer_event)
	relay.disconnected.connect(_clear_peer)


func _clear_peer() -> void:
	peer_state.clear()
	awaiting = false
	pending = false
	peer_loss = 0
	next_sync = 0
	for bot: UnitBase in ops.units.duplicate():
		if is_instance_valid(bot) and bot.faction == "peer":
			ops.destroy(bot, "")


func reset(data: Dictionary) -> void:
	LLMBridge.reset()
	rival_signals = RivalSignals.new(self)
	relay.leave()
	credit_floor = int(data.get("credit_floor", 0))
	silica_floor = int(data.get("silica_floor", 0))
	_core_hit = data.has("lost_credits")
	_lost_credits = int(data.get("lost_credits", 0))
	_lost_silica = int(data.get("lost_silica", 0))
	retaliate = data.get("retaliate", {}).duplicate()
	sentries.clear()
	shots.clear()
	windups.clear()
	reactions.clear()
	_recent_shot = {}
	_staggered.clear()
	advice = ""
	for model: Node3D in rendered.values():
		model.queue_free()
	rendered.clear()
	revealed.clear()
	rivals.clear()
	clock = float(data.get("clock", 0))
	_difficulty = GameState.difficulty
	_opening = float(data.get("opening", RAID_TIMES[_difficulty] if data.is_empty() and not BASES.is_empty() else 0.0))
	_wave_gap = float(data.get("wave_gap", 0.0))
	_front_gap = float(data.get("front_gap", 0.0))
	# Older saves already broadcasting must not get a surprise sortie on reload.
	var warning: Dictionary = data.get("challenge", {})
	var point: Array = warning.get("post", [0, 0])
	challenge_post = Vector2(point[0], point[1])
	challenge_ip = warning.get("ip", "")
	_muster_left = data.get("muster", 0.0)
	var legacy: bool = _muster_left == 0.0 and GameState.planets.uplink > 0 and GameState.planets.chart.get("path") == Frontier.Path.SIEGE
	challenge_left = warning.get("left", 0.0 if legacy else -1.0)
	turn = int(data.get("turn", 0))
	blind = float(data.get("blind", 0))
	blind_source = data.get("blind_source", "")
	warning_delay = 0.0
	_survey_delay = 0.0
	_screen = -1
	_raid_contacts.clear()
	won = bool(data.get("won", false))
	# An ore race must resume on the same clock for every crew.
	offline = 0 if GameState.planets.racing else clampi(int((Time.get_unix_time_from_system() - float(data.get("saved", Time.get_unix_time_from_system()))) / PERIOD), 0, 8)
	for ip: String in BASES:
		var offset: float = rivals.size() * WAVE_GAPS[_difficulty] * 2.0 / BASES.size()
		var rival: Dictionary = {"credits": 1800, "units": 1, "bomb": "", "active": "", "effect": 0.0, "fire": 0.0, "cooldown": 0.0, "looted": false,
			"raid_gap": 0.0, "front_gap": 0.0, "last": "", "priority": "", "intel": rival_signals.station(ip),
			"wave": RAID_TIMES[_difficulty] + offset, "deploy": 3.0, "train": 0.0, "expedition": FRONT_TIMES[_difficulty] + offset}
		if not data.is_empty():
			rival.merge(data.rivals[ip], true)
			rival.credits = int(rival.credits)
			rival.units = int(rival.units)
		rivals[ip] = rival
		if ip in data.get("revealed", []):
			reveal(ip)
	turn += offline


func peace_left() -> float:
	return maxf(0.0, _opening - (RAID_TIMES[_difficulty] - FRONT_TIMES[_difficulty]))


func reveal(ip: String) -> void:
	if ip not in BASES or ip in revealed:
		return
	revealed.append(ip)
	if ip not in NetworkSim.known:
		NetworkSim.known.append(ip)
	var base: Node3D = Node3D.new()
	base.position = ops.game.ground(BASES[ip])
	base.visible = ops.vision.sees(BASES[ip])
	add_child(base)
	rendered[ip] = base
	for code: String in ["RivalCore", "HostileTurret"]:
		var model: RelayModels = RelayModels.new()
		model.team = Commanders.model(ip)
		model.model_name = code
		model.name = code
		if code == "HostileTurret":
			model.position = Vector3(0, 0, 5 if Commanders.index(ip) % 2 == 1 else -5)
		base.add_child(model)


func hack(command: String, arg: String) -> String:
	var ip: String = NetworkSim.current_ip
	if ip not in BASES or Commanders.peaceful("", ip):
		return "Requires a rival core root shell."
	if command == "triangulate":
		NetworkSim.record("TRIANGULATE")
		reveal(ip)
		var coord: Vector2i = NetworkSim.coordinates(ip)
		AudioSynth.play("hack")
		return "%s located at grid (%d, %d). Open RAIDS or use raid %s." % [NetworkSim.nodes[ip].name, coord.x, coord.y, ip]
	if arg not in BOMBS:
		return "Choose turret_disable, radar_blind or rogue_bots."
	NetworkSim.record("INJECT " + arg)
	rivals[ip].bomb = arg
	return "Armed %s. Trigger on perimeter entry for 25 s." % arg


func check_trail(ip: String) -> void:
	if ip not in rivals or Commanders.peaceful("", ip):
		return
	for entry: String in NetworkSim.nodes[ip].access_log:
		if entry.get_slice(" ", 1).get_slice(">", 0) == NetworkSim.home_ip and not entry.begins_with("~"):
			retaliate[ip] = 15.0
			ops.diplomacy.aggression("", ip)
			ops.alert("Trail exposed. A retaliation force is preparing.")
			return


func raid_point(ip: String, slot: int) -> Vector2:
	if ip not in BASES:
		return RALLY
	var base: Vector2 = BASES[ip]
	return base + base.direction_to(HOME).rotated(slot * 0.43) * 8.5


func _available(bot: UnitBase) -> bool:
	return is_instance_valid(bot) and bot.visible and bot.hp > 0 and bot.carrier == null and not bot.is_queued_for_deletion()


func _owned_fighter(bot: UnitBase) -> bool:
	return SquadOrders.fighter(bot) and not bot.is_queued_for_deletion()


func raid(ip: String, force: Array[UnitBase] = [], automatic: bool = false) -> void:
	if automatic and ops.advisor.standing.avoids(ip):
		return
	if Commanders.peaceful("", ip):
		ops.game._message("Settlement charter active. See World [7]." if GameState.planets.protected else ("Ceasefire. End it in Diplomacy first." if Commanders.truce("", ip) else "Allied core. Raids disabled."))
		return
	if ip not in rivals or ip not in revealed:
		ops.game._message("Trace or triangulate this core first.")
		return
	if rivals[ip].cooldown > 0:
		ops.game._message("Vault sealed for %d s." % ceili(rivals[ip].cooldown))
		return
	var count: int = 0
	for bot: UnitBase in ops.units:
		if not _owned_fighter(bot) or (not force.is_empty() and bot not in force):
			continue
		if force.is_empty() and bot == ops.game.rover:
			ops.game.stop()
		if bot.travel(raid_point(ip, count), "RAID"):
			if bot == ops.game.rover:
				ops.game.destination = -1
			if count == 0 and force.is_empty():
				ops.select_unit(bot)
				ops.game.follow = true
			if bot.target != ip:
				bot.timer = 0.0
			bot.target = ip
			bot.auto_raid = automatic
			bot.holding = false
			count += 1
	ops.alert("%d robots ordered to %s." % [count, NetworkSim.nodes[ip].name])
	if count > 0:
		ops.diplomacy.aggression("", ip, 2)
		ops.allies.join_raid(ip)


func focus_fire(bot: UnitBase, enemy: UnitBase, offset: Vector2 = Vector2.ZERO) -> bool:
	if not _owned_fighter(bot) or bot not in ops.units:
		return false
	if not _available(enemy) or not enemy.enemy() or enemy not in ops.units or not ops.spotted(enemy):
		return false
	bot.stop()
	bot.target = ""
	bot.holding = false
	bot.focus_target = enemy
	bot.focus_offset = offset
	bot.state = "FOCUS"
	_track(bot, 0.0)
	return bot.state == "FOCUS"


func _track(bot: UnitBase, delta: float) -> UnitBase:
	var enemy: UnitBase = bot.focus_target
	if not _owned_fighter(bot) or not is_instance_valid(enemy) or not _available(enemy) or not enemy.enemy() or not ops.spotted(enemy):
		bot.stop()
		return null
	var reach: float = STEALTH_RANGE if enemy.code == "SpectreSaboteur" else float(bot.config.range_m)
	if bot.pos.distance_to(enemy.pos) <= reach:
		if not bot.path.is_empty():
			bot.path.clear()
			bot.brake()
		bot.face(enemy.pos - bot.pos, delta)
		return enemy
	if bot.path.is_empty() or bot.focus_position.distance_to(enemy.pos) >= 2.0:
		bot.focus_position = enemy.pos
		var point: Vector2 = enemy.pos + bot.focus_offset.limit_length(reach - 1.0)
		for goal: Vector2 in [point, enemy.pos]:
			if bot.travel(goal, "FOCUS") and not bot.path.is_empty() and bot.path[-1].distance_to(enemy.pos) <= reach:
				bot.focus_target = enemy
				return null
			if goal == enemy.pos:
				break
		bot.stop()
	return null


func _trigger(ip: String) -> void:
	if ip not in rivals or Commanders.peaceful("", ip):
		return
	var enemy: Dictionary = rivals[ip]
	if enemy.bomb.is_empty():
		return
	enemy.active = enemy.bomb
	enemy.effect_source = ""
	enemy.bomb = ""
	enemy.effect = 25.0
	ops.diplomacy.aggression("", ip, 2)
	ops.alert("Logic bomb triggered / " + enemy.active)
	AudioSynth.play("hack")
	if enemy.active == "rogue_bots":
		if enemy.units > 0 and ops.units.size() < AI_CAP:
			var reserve: UnitBase = ops.spawn("VanguardRover", ops.industry.depot(ip), ip)
			reserve.patrol = 0
			enemy.units -= 1
		for bot: UnitBase in ops.units:
			if bot.faction == ip and bot.code == "VanguardRover":
				bot.stop()
				bot.flipped = 25.0
				bot.target = ip
				bot.travel(raid_point(ip, 3), "RAID")


func _strike(rig: RelayModels, a: Vector2, b: Vector2, tint: Color, target: Node3D = null, effect: String = "cannon", elevation: float = 2.4) -> void:
	_recent_shot = {}
	var source_seen: bool = ops.vision.sees(a)
	var target_seen: bool = ops.vision.sees(b)
	var report: String = effect
	var duration: float = SHOT_LIFE
	if rig and effect == "cannon":
		match rig.model_name:
			"KestrelScout":
				report = "snap"
				duration *= 0.5
			"BastionTank":
				report = "siege"
				duration *= 1.5
	var serial := 0
	if rig and source_seen and target_seen and FieldOperations.kharos():
		_discharge += 1
		serial = _discharge
	if source_seen or target_seen:
		AudioSynth.play_at(report, a if source_seen else b, serial)
	if not rig or not source_seen or not target_seen:
		return
	var lift: float = target.contact_height() if target is UnitBase else (1.3 if target is FreightConvoy else elevation)
	var contact: Vector3 = ops.game.ground(b) + Vector3.UP * lift
	rig.fire_at(contact)
	shots.append({"a": a, "b": b, "color": tint, "life": duration, "duration": duration, "report": report, "rig": rig, "target": target,
		"discharge": serial, "convert": rig.model_name == "SpectreSaboteur" and effect == "pulse",
		"muzzle": rig.muzzle(), "contact": contact, "lift": lift, "source": rig.get_parent() as UnitBase})
	if not shots[-1].convert:
		_recent_shot = shots[-1]


func _advance_shots(delta: float) -> void:
	_recent_shot = {}
	# Slow only the effects at high speed. Damage and reloads stay on simulation time.
	var visual_delta: float = delta / ops.game.presentation_divisor
	for i: int in range(_staggered.size() - 1, -1, -1):
		var bot: UnitBase = _staggered[i]
		if not is_instance_valid(bot) or not bot.advance_impact(visual_delta):
			_staggered.remove_at(i)
	for i: int in range(reactions.size() - 1, -1, -1):
		var event: Dictionary = reactions[i]
		var before: float = event.age
		event.age += visual_delta
		if event.has("victim"):
			if not is_instance_valid(event.victim) or event.victim.hp <= 0.0:
				reactions.remove_at(i)
				continue
			event.point = event.victim.pos
			if event.victim is UnitBase and event.victim.air:
				event.height = event.victim.contact_height()
			event.origin = ops.game.ground(event.point) + Vector3.UP * float(event.height)
		var visible: bool = ops.vision.sees(event.point)
		if not visible and not event.own_loss:
			reactions.remove_at(i)
			continue
		var lifetime: float = BLAST_TIME if event.destroyed else HIT_TIME
		if event.destroyed and event.height >= 5.0:
			lifetime = AIR_END
			if before < AIR_FALL and event.age >= AIR_FALL:
				ops.history.impact(event.point, 1.0, true)
				if visible and not event.has("restored"):
					AudioSynth.play_at("touchdown", event.point, event.get("discharge", 0))
		if event.age >= lifetime:
			reactions.remove_at(i)
	for i: int in range(shots.size() - 1, -1, -1):
		var shot: Dictionary = shots[i]
		shot.life -= visual_delta
		if is_instance_valid(shot.source):
			shot.a = shot.source.pos
		if is_instance_valid(shot.target) and shot.target.hp > 0:
			shot.b = shot.target.pos
			if shot.target is UnitBase and shot.target.air:
				shot.lift = shot.target.contact_height()
		if shot.life <= 0.0 or not ops.vision.sees(shot.a) or not ops.vision.sees(shot.b):
			if is_instance_valid(shot.rig):
				shot.rig.recoil(0.0)
			shots.remove_at(i)
			continue
		_anchor(shot)


func _anchor(shot: Dictionary) -> void:
	shot.contact = ops.game.ground(shot.b) + Vector3.UP * float(shot.lift)
	if is_instance_valid(shot.rig):
		shot.rig.track(shot.contact)
		shot.rig.recoil(shot.life / shot.duration)
		shot.muzzle = shot.rig.muzzle()


func reanchor() -> void:
	# Terrain can settle after the last combat step of a display frame.
	for shot: Dictionary in shots:
		if is_instance_valid(shot.target) and shot.target is UnitBase and shot.target.air and shot.target.hp > 0.0:
			shot.lift = shot.target.contact_height()
		_anchor(shot)
	for hit: Dictionary in reactions:
		if hit.has("victim") and is_instance_valid(hit.victim):
			if hit.victim is UnitBase and hit.victim.air:
				hit.height = hit.victim.contact_height()
			hit.origin = ops.game.ground(hit.point) + Vector3.UP * float(hit.height)


func release_freight(ship: FreightConvoy) -> void:
	for i: int in range(reactions.size() - 1, -1, -1):
		if reactions[i].get("victim") == ship:
			reactions.remove_at(i)
	for shot: Dictionary in shots:
		if shot.target == ship:
			shot.target = null
			if ship.hp > 0.0:
				shot.life = 0.0


func react(point: Vector2, height: float, intensity: float, destroyed: bool, resume_age: float = -1.0, structure_model: RelayModels = null, victim: Node3D = null, own_drop: bool = false) -> void:
	# Only a previously witnessed loss of our own aircraft can resume behind the veil.
	var returning: bool = own_drop and resume_age >= 0.0 and destroyed and height >= 5.0
	if not returning and not ops.vision.sees(point):
		return
	var shot: Dictionary = _recent_shot
	_recent_shot = {}
	var origin: Vector3 = ops.game.ground(point) + Vector3.UP * height
	var visible_shot: bool = not shot.is_empty() and shot.b == point and not destroyed
	var serial: int = shot.get("discharge", 0) if shot.get("b") == point and resume_age < 0.0 else 0
	if not destroyed:
		for i: int in range(reactions.size() - 1, -1, -1):
			var hit: Dictionary = reactions[i]
			if hit.age > 0.0:
				break
			if hit.destroyed or hit.get("victim") != victim or (not victim and hit.origin != origin):
				continue
			hit.intensity = maxf(hit.intensity, intensity)
			if visible_shot:
				_set_bearing(hit, shot, intensity)
			return
	if destroyed and resume_age < 0.0:
		AudioSynth.play_at("impact", point, serial)
	if reactions.size() >= REACTION_LIMIT:
		# Preserve visible kills when concentrated fire produces several hits per frame.
		var oldest: int = 0
		while oldest < reactions.size() and reactions[oldest].destroyed:
			oldest += 1
		if oldest == reactions.size() and not destroyed:
			return
		reactions.remove_at(oldest % reactions.size())
	reactions.append({"point": point, "origin": origin, "height": height, "intensity": clampf(intensity, 0.0, 1.0),
		"discharge": serial, "own_loss": returning or (destroyed and victim is UnitBase and victim.faction.is_empty() and not victim.hostile()),
		"destroyed": destroyed, "age": maxf(0.0, resume_age), "angle": fposmod(point.x * 2.3 + point.y * 1.7, TAU)})
	if resume_age >= 0.0:
		reactions[-1].restored = true
	if structure_model and structure_model.construction_stage > 0 and OrbitUI.motion:
		reactions[-1].housing = structure_model.kit()[1]
	if victim and not destroyed:
		reactions[-1].victim = victim
		reactions[-1].contact_pending = true
	elif not destroyed and FieldOperations.kharos():
		reactions[-1].contact_pending = true
	elif victim is UnitBase and victim.code in FieldOperations.WRECK_MASS:
		# The unit can be freed or respawn before its debris settles.
		reactions[-1].wreck = victim.code
		reactions[-1].team = victim.rig.team
		reactions[-1].heading = victim.heading
		if FieldOperations.kharos() and OrbitUI.motion and victim.code in ["BastionTank", "VanguardRover"] and victim.rig.hull:
			# Retain the struck shell briefly, never the dead unit or its references.
			reactions[-1].shell = victim.rig.hull
			reactions[-1].pose = victim.rig.global_transform
	if visible_shot:
		_set_bearing(reactions[-1], shot, intensity)
	elif destroyed and serial > 0:
		reactions[-1].confirmed = _our_shot(shot)


# Resolve once per display frame, after all simulation steps have discarded lethal hits.
func play_contact() -> void:
	var serial := 0
	var cue := ""
	var point: Vector2 = Vector2.INF
	var priority: float = 0.0
	var strength: float = 0.0
	for hit: Dictionary in reactions:
		if not hit.erase("contact_pending"):
			continue
		if not ops.vision.sees(hit.point):
			continue
		if not Rect2(Vector2.ZERO, ops.game.hud.size).has_point(ops.game.screen(hit.point, hit.height)):
			continue
		# A convoy may have left the field on a later substep. Check validity
		# before assigning the stored reference to any typed node.
		var victim: Variant = hit.get("victim")
		var friendly: bool
		if not hit.has("victim"):
			var b := ops.grid.at(ops.grid.cell_at(hit.point))
			friendly = b and b.world_pos == hit.point and b.hp > 0.0
			if not friendly and not hit.get("confirmed", false):
				continue
		elif not is_instance_valid(victim) or victim.is_queued_for_deletion():
			continue
		elif victim is FreightConvoy:
			if not victim.visible or victim.hp <= 0.0:
				continue
			friendly = victim.sender.is_empty() or victim.receiver.is_empty()
		elif victim is UnitBase and ops.spotted(victim):
			friendly = victim.faction.is_empty() and not victim.hostile()
		else:
			continue
		var weight: float = hit.intensity
		if friendly:
			weight += 0.32
		if UnitBase.stronger_hit(weight, hit.point, priority, point):
			point = hit.point
			priority = weight
			strength = hit.intensity
			serial = hit.get("discharge", 0)
			cue = "received" if friendly else ("confirmed" if hit.get("confirmed", false) else "")
	if point.is_finite():
		AudioSynth.armor_at(point, strength, serial, cue)


func _set_bearing(hit: Dictionary, shot: Dictionary, strength: float) -> void:
	if hit.has("attacker") and not UnitBase.stronger_hit(strength, shot.a, hit.strength, hit.attacker):
		return
	hit.strength = strength
	hit.discharge = shot.get("discharge", 0)
	hit.attacker = shot.a
	hit.muzzle = shot.muzzle
	if FieldOperations.kharos():
		hit.confirmed = _our_shot(shot) and (hit.has("victim") or ops.industry.sites.any(
			func(site: Dictionary) -> bool: return site.pos == hit.point))


func _our_shot(shot: Dictionary) -> bool:
	# A paired report records the owner without retaining a shooter on deaths.
	var gun := shot.get("source") as UnitBase
	return (gun.faction.is_empty() and not gun.hostile()) if gun else (is_instance_valid(shot.rig) and shot.rig.get_parent() is BuildingBase)


func _team(bot: UnitBase) -> String:
	if not bot.hostile():
		return ""
	return "peer" if bot.faction.is_empty() else bot.faction


func _tint(side: String) -> Color:
	return Color("ff6846") if side == "peer" else Commanders.color(side)


func _target(pos: Vector2, reach: float, side: String, see_stealth: bool, fighters_only: bool = false) -> UnitBase:
	var target: UnitBase
	var radius: float = reach * reach
	var nearest: float = radius
	var strategy: String = Commanders.strategy(side) if side in BASES else ""
	for bot: UnitBase in ops.units:
		var distance: float = pos.distance_squared_to(bot.pos)
		if distance > radius or (fighters_only and (bot.air or bot.code == "CrawlerHarvester")):
			continue
		var other: String = _team(bot)
		if Commanders.peaceful(side, other) or not _available(bot) or ops.convoys.protected_guard(bot, side):
			continue
		if not side.is_empty() and not other.is_empty() and (side == "peer" or other == "peer"):
			continue
		if bot.code == "SpectreSaboteur" and not see_stealth and distance > STEALTH_RANGE * STEALTH_RANGE:
			continue
		if strategy == "Raider" and bot.code == "CrawlerHarvester":
			distance *= 0.3
		elif strategy == "Hunter":
			distance *= 0.1 + 0.9 * bot.hp / bot.maximum
		if distance > nearest:
			continue
		nearest = distance
		target = bot
	return target


func _hit(target: UnitBase, damage: float, side: String, source: Vector2 = Vector2.INF) -> void:
	if Commanders.peaceful(side, _team(target)):
		return
	var loss: float = damage * ops.expedition.armor(target)
	target.hp -= loss
	if loss > 0.0 and target.faction.is_empty() and not target.hostile():
		ops.game.hud.report_damage(target.pos, target.contact_height(), target.code, target)
	if target.hp <= 0:
		if side in BASES and target.faction in BASES and side != target.faction and target.cargo > 0.0 and ops.industry.has(side, "SilicaRefinery"):
			if GameState.planets.racing:
				ops.industry.sell_ore(side, target.cargo)
			else:
				ops.industry._deliver(side, target.cargo)
			if ops.vision.sees(target.pos):
				ops.alert("%s intercepted %.1f silica." % [NetworkSim.nodes[side].name, target.cargo])
			target.cargo = 0.0
		ops.destroy(target, "Destroyed in combat")
	elif loss > 0.0 and ops.vision.sees(target.pos):
		var intensity: float = clampf(loss / target.maximum * 3.0 + loss / 180.0, 0.18, 1.0)
		ops.record_hit(target.pos, target.contact_height(), intensity, false, null, target)
		var seen: bool = source.is_finite() and ops.vision.sees(source)
		target.impact(source if seen else Vector2.INF, intensity, loss)
		if target not in _staggered:
			_staggered.append(target)


func _scout(bot: UnitBase) -> void:
	var contact: bool = false
	for enemy: UnitBase in ops.units:
		if enemy.enemy() and ops.spotted(enemy) and bot.pos.distance_to(enemy.pos) < 17.0:
			contact = true
			break
	for ip: String in BASES:
		var point: Vector2 = BASES[ip]
		if not Commanders.peaceful("", ip) and ops.vision.sees(point) and bot.pos.distance_to(point) < 19.0:
			contact = true
	if not contact and not bot.path.is_empty():
		return
	if not contact and ops.advisor.autoplay and ops.advisor.is_responding(bot):
		bot.stop()
		return
	var origin: Vector2 = bot.scout_origin
	bot.stop()
	if bot.pos.distance_to(origin) > 1.0:
		bot.travel(origin, "RETURN")
	ops.game._message("Contact / scout withdrawing." if contact else "Sector surveyed / returning.")


func _brace(rig: RelayModels, point: Vector2, cooldown: float, side: String, reach: float, enemy: UnitBase = null, radar_on: bool = false, fighters: bool = false) -> void:
	if cooldown > 0.65 or not rig or not FieldOperations.kharos() or not ops.vision.sees(point):
		return
	var window := 0.32
	match rig.model_name:
		"BastionTank": window = 0.65
		"KestrelScout": window = 0.14
		"PulseTurret", "HostileTurret": window = 0.23
		"SpectreSaboteur": return
	if cooldown >= window or not Rect2(Vector2.ZERO, ops.game.hud.size).grow(48).has_point(ops.game.screen(point, 2)):
		return
	if not enemy:
		enemy = _target(point, reach, side, radar_on, fighters)
	if not enemy or not ops.spotted(enemy) or not ops.vision.sees(enemy.pos) or point.distance_squared_to(enemy.pos) > reach * reach:
		return
	var progress := 1.0 - cooldown / window
	rig.track(ops.game.ground(enemy.pos) + Vector3.UP * enemy.contact_height(), progress)
	windups.append({"rig": rig, "a": point, "target": enemy, "progress": progress, "color": _tint(side)})


func _siege(bot: UnitBase, delta: float) -> void:
	var site: Dictionary = bot.siege
	if site.is_empty() or site.hp <= 0 or not _owned_fighter(bot) or Commanders.peaceful("", site.ip):
		bot.stop()
		return
	if bot.pos.distance_to(site.pos) > float(bot.config.get("range_m", 10.0)):
		if bot.path.is_empty():
			bot.stop()
			ops.game._message("No firing line. Approach from another side.")
		return
	if not bot.path.is_empty():
		bot.path.clear()
		bot.brake()
	if not bot.face(site.pos - bot.pos, delta) or bot.cooldown > 0.0:
		return
	bot.cooldown = bot.config.get("cooldown_seconds", 1.5)
	_strike(bot.rig, bot.pos, site.pos, Color("8dfce9"), null, "cannon", site.model.contact_height())
	ops.industry.damage(site, float(bot.config.get("damage", 14)) * 3.0)
	if site.hp <= 0:
		ops.alert("Enemy " + FieldOperations.LABELS[site.code].to_lower() + " destroyed.")
		bot.stop()


func combat(bot: UnitBase, delta: float = 0.0) -> void:
	if bot.target != "" and (bot.hostile() or bot.target not in rivals or Commanders.peaceful("", bot.target)):
		bot.target = ""
		bot.stop()
	elif bot.faction.is_empty():
		for ip: String in BASES:
			if rivals[ip].bomb != "" and bot.pos.distance_to(BASES[ip]) < 17.0:
				reveal(ip)
				_trigger(ip)
	var spec: Dictionary = bot.config
	var enemy: UnitBase
	if bot.state == "SCOUT":
		_scout(bot)
		return
	if bot.state == "SIEGE":
		_siege(bot, delta)
		return
	var side: String = _team(bot)
	if ops.convoys.assigned(bot):
		ops.convoys.fight(bot, delta)
		return
	var hostile: bool = not side.is_empty()
	var guarding: bool = bot.patrol >= 0 and hostile
	if not guarding and hostile and bot.faction in BASES and bot.state == "IDLE":
		patrol(bot)
		guarding = true
	var assault: bool = hostile and bot.state == "ATTACK" and bot.faction in BASES
	var contest: bool = assault and _contesting(bot)
	var rival_raid: bool = assault and bot.tactic == RIVAL_RAID
	if rival_raid and bot.pos.distance_squared_to(bot.objective) <= RivalSignals.APPROACH * RivalSignals.APPROACH:
		rival_signals.jam(bot.faction, bot.siege.get("ip", ""), "turret_disable")
	if assault and not contest and not rival_raid and Commanders.peaceful("", bot.faction):
		patrol(bot)
		return
	if assault and not contest and not rival_raid and warning_delay <= 0.0 and ops.spotted(bot) and bot.pos.distance_to(HOME) < 33.0:
		warning_delay = 20.0
		ops.alert("Raid spotted / " + NetworkSim.nodes[bot.faction].name + " / H to defend")
		AudioSynth.play("danger")
	if guarding and bot.path.is_empty() and not bot.engaging:
		patrol(bot)
	if bot.state == "FOCUS":
		enemy = _track(bot, delta)
		if not enemy and bot.state == "FOCUS" and bot.focus_target.code != "SpectreSaboteur":
			return
	var engage: bool = bot.state in MOVING_ORDERS or guarding or assault
	var reach: float = spec.get("range_m", 8.0)
	if contest and bot.siege.is_empty():
		resume_attack(bot)
		return
	if contest and bot.tactic == BREAK_GUARD and bot.pos.distance_squared_to(bot.siege.pos) <= reach * reach:
		bot.engaging = false
		_bombard(bot, delta)
		return
	if not enemy and (bot.cooldown <= 0 or engage):
		enemy = _target(bot.pos, reach, side, false, contest)
	if engage:
		if enemy and not bot.engaging:
			bot.brake()
		bot.engaging = enemy != null
		if enemy:
			bot.face(enemy.pos - bot.pos, delta)
		elif contest:
			return
		elif assault and not rival_raid and bot.tactic != "" and bot.objective != HOME and bot.pos.distance_squared_to(bot.objective) <= reach * reach:
			_bombard(bot, delta)
			return
	if bot.cooldown > 0:
		_brace(bot.rig, bot.pos, bot.cooldown, side, reach, enemy, false, contest)
		return
	if is_instance_valid(enemy):
		bot.cooldown = float(spec.get("cooldown_seconds", 1.5))
		# Turrets, local guards and units repelling an assault are defending.
		var offensive: bool = bot.state in ["ATTACK", "RAID", "CAPTURE"]
		var counter: bool = enemy.state in ["ATTACK", "RAID", "CAPTURE", "SIEGE"]
		var directed: bool = bot.state == "ATTACK_MOVE" or (bot.state == "FOCUS" and not ops.advisor.is_responding(bot))
		var opponent: String = _team(enemy)
		if side != "peer" and opponent != "peer" and (offensive or (directed and not counter)):
			ops.diplomacy.aggression(side, opponent)
		if bot.code == "SpectreSaboteur" and not enemy.air and enemy.code != "CrawlerHarvester":
			enemy.stop()
			enemy.flipped = float(spec.scramble_seconds) * (1.5 if GameState.syndicate == "Cipher-Vane Collective" else 1.0)
			_strike(bot.rig, bot.pos, enemy.pos, Color("d692ff"), enemy, "pulse")
		else:
			_strike(bot.rig, bot.pos, enemy.pos, _tint(side), enemy)
			_hit(enemy, float(spec.get("damage", 12)), side, bot.pos)
		if bot.focus_target == enemy and (enemy.hp <= 0 or not enemy.enemy()):
			bot.focus_target = null
			bot.state = "IDLE"
		return
	if rival_raid:
		_strike_rival(bot)
	elif assault or (hostile and bot.faction == "peer"):
		_attack_home(bot)
	elif bot.target in rivals and bot.pos.distance_to(BASES[bot.target]) < 11.5:
		var rival: Dictionary = rivals[bot.target]
		if rival.cooldown > 0:
			bot.target = ""
			return
		_strike(bot.rig, bot.pos, BASES[bot.target], Color("ffe486"))
		bot.cooldown = 1.0
		bot.timer += 1.0
		if bot.timer >= 3.0:
			_loot(bot.target)


func _loot(ip: String) -> void:
	if ip not in rivals or Commanders.peaceful("", ip):
		return
	var enemy: Dictionary = rivals[ip]
	var loot: int = mini(600, floori(enemy.credits * 0.75))
	enemy.credits -= loot
	GameState.credits += loot
	enemy.looted = true
	ops.diplomacy.aggression("", ip, 3)
	enemy.cooldown = 100.0
	var returning: Array[UnitBase] = []
	for bot: UnitBase in ops.units:
		if bot.target == ip:
			bot.target = ""
			bot.timer = 0
			if _available(bot) and not bot.hostile():
				returning.append(bot)
	var slots: PackedVector2Array = ops.squad.destinations(ops.game, RALLY, BASES[ip].direction_to(HOME), returning)
	for i: int in range(returning.size()):
		if not slots[i].is_finite() or not returning[i].travel(slots[i], "RETURN"):
			returning[i].travel(RALLY, "RETURN")
	ops.alert("Raid successful / +%d CR. Returning home." % loot)
	AudioSynth.play("deposit")


func _survey() -> void:
	var sectors: int = 0
	var local: bool = FieldOperations.kharos()
	var raiding: bool = false
	for bot: UnitBase in ops.units:
		if _contesting(bot) and bot.hostile():
			_check_front(bot)
			continue
		if local:
			raiding = raiding or (bot.state == "ATTACK" and bot.hostile() and bot.tactic != RIVAL_RAID)
			continue
		if not RaidPlan.defender(bot):
			continue
		var bearing: float = (bot.pos - HOME).angle()
		sectors |= 1 << (roundi(bearing * 4.0 / PI) & 7)
	if raiding or (_screen >= 0 and sectors != _screen):
		_replan(true)
	_screen = sectors


func _fortified(_building: BuildingBase) -> void:
	_replan(false)


func _contesting(bot: UnitBase) -> bool:
	return bot.tactic == BREAK_GUARD or bot.tactic == BREAK_MINE


func claim_point(bot: UnitBase) -> Vector2:
	if _available(bot) and bot.hostile() and bot.state == "ATTACK" and bot.faction in BASES and _contesting(bot):
		return bot.objective
	return Vector2.INF


func occupying(bot: UnitBase) -> bool:
	var point: Vector2 = claim_point(bot)
	return point.is_finite() and bot.tactic == BREAK_MINE and bot.pos.distance_to(point) <= ForwardBases.RADIUS


func _check_front(bot: UnitBase) -> void:
	var point: Vector2 = claim_point(bot)
	if not point.is_finite():
		return
	var guard: Vector2 = bot.siege.get("pos", Vector2.INF) if bot.tactic == BREAK_GUARD else Vector2.INF
	var owner: String = ops.industry.outpost_at(point).get("ip", "")
	if not ops.forward.claimable(bot.faction, point) or owner != bot.siege.get("ip", owner) or guard != ops.forward.guard(bot.faction, point):
		resume_attack(bot)
		return
	if not occupying(bot) or not bot.path.is_empty() or bot.engaging:
		return
	var defender: UnitBase = _target(point, ForwardBases.CONTEST, bot.faction, true, true)
	if defender:
		var flank: Vector2 = point + point.direction_to(defender.pos) * 7.0
		var route: PackedVector2Array = ops.game.find_route(bot.pos, flank, false)
		if not route.is_empty() and route[-1].distance_to(point) <= ForwardBases.RADIUS:
			bot.path = route


func _field_route(bot: UnitBase, destination: Vector2, order: String) -> bool:
	if bot.pos.distance_squared_to(HOME) > 48.0 * 48.0 and destination.distance_squared_to(HOME) > 48.0 * 48.0:
		var closest: Vector2 = Geometry2D.get_closest_point_to_segment(HOME, bot.pos, destination)
		if closest.distance_squared_to(HOME) < 44.0 * 44.0:
			var normal: Vector2 = bot.pos.direction_to(destination).orthogonal()
			if normal.dot(closest - HOME) < 0.0:
				normal = -normal
			var bend: Vector2 = HOME + normal * 68.0
			if maxf(absf(bend.x), absf(bend.y)) > KharosTerrain.LIMIT:
				bend = HOME - normal * 68.0
			bend = ops.game._nearest(bend)
			if bot.travel(bend, order) and not bot.path.is_empty():
				var last_leg: PackedVector2Array = ops.game.find_route(bot.path[-1], destination, true)
				if not last_leg.is_empty():
					bot.path.append_array(last_leg)
					return true
	return bot.travel(destination, order)


func _raid_rival(bot: UnitBase, point: Vector2, slot: int) -> bool:
	var target: Variant = BASES.find_key(point)
	if target == null or Commanders.peaceful(bot.faction, target):
		patrol(bot)
		return false
	var hits: float = bot.timer if bot.tactic == RIVAL_RAID else 0.0
	var joint: bool = bot.siege.get("joint", false)
	var angle: float = RaidPlan.SPREAD[slot % RaidPlan.SPREAD.size()]
	if Commanders.strategy(bot.faction) == "Flanker":
		angle += 1.15
	var direction: Vector2 = point.direction_to(bot.pos).rotated(angle)
	bot.stop()
	if bot.pos.distance_to(point) > 11.4:
		var approach: Vector2 = ops.game._nearest(point + direction * 9.0)
		if approach.distance_to(point) > 11.4:
			approach = ops.forward._staging(bot, point, PackedVector2Array())
		if not approach.is_finite() or not _field_route(bot, approach, "ATTACK"):
			patrol(bot)
			return false
	bot.state = "ATTACK"
	bot.patrol = -1
	bot.tactic = RIVAL_RAID
	bot.objective = point
	bot.siege = {"ip": target}
	if joint:
		ops.allies.coordinate(bot)
	bot.timer = hits
	return true


func _strike_rival(bot: UnitBase) -> void:
	var victim: String = bot.siege.get("ip", "")
	if victim not in rivals or Commanders.peaceful(bot.faction, victim):
		patrol(bot)
		return
	if bot.pos.distance_to(bot.objective) >= 11.5:
		if bot.path.is_empty():
			patrol(bot)
		return
	_strike(bot.rig, bot.pos, bot.objective, _tint(bot.faction))
	bot.cooldown = 1.0
	bot.timer += 1.0
	if bot.timer < 3.0:
		return
	var source: Dictionary = rivals[victim]
	var attacker: Dictionary = rivals[bot.faction]
	var stolen: int = mini(400, floori(source.credits * 0.75))
	source.credits -= stolen
	attacker.credits += stolen
	ops.diplomacy.aggression(bot.faction, victim, 3)
	if ops.vision.sees(bot.objective):
		ops.alert("%s raided %s / %d CR." % [Commanders.name_of(bot.faction), Commanders.name_of(victim), stolen])
	var destination: Vector2 = bot.objective
	for unit: UnitBase in ops.units:
		if unit.faction == bot.faction and unit.tactic == RIVAL_RAID and unit.objective == destination:
			patrol(unit)


func _advance_front(bot: UnitBase, point: Vector2) -> bool:
	var owner: String = ops.industry.outpost_at(point).get("ip", "")
	if not ops.forward.claimable(bot.faction, point) or bot.siege.get("ip", owner) != owner:
		patrol(bot)
		return false
	var guard: Vector2 = ops.forward.guard(bot.faction, point)
	var destination: Vector2 = guard if guard.is_finite() else point
	var taken: PackedVector2Array = []
	for other: UnitBase in ops.units:
		if other != bot and other.faction == bot.faction and other.objective == point and _contesting(other):
			taken.append(other.pos if other.path.is_empty() else other.path[-1])
	var slot: Vector2 = ops.forward._staging(bot, destination, taken)
	bot.stop()
	if not slot.is_finite() or (slot != bot.pos and not _field_route(bot, slot, "ATTACK")):
		patrol(bot)
		return false
	bot.state = "ATTACK"
	bot.patrol = -1
	bot.siege = {"ip": owner, "pos": destination}
	bot.objective = point
	bot.tactic = BREAK_GUARD if guard.is_finite() else BREAK_MINE
	bot.face_on_arrival = slot.direction_to(destination)
	return true


func challenge_status() -> String:
	if challenge_ip.is_empty():
		return ""
	var name_tag: String = Commanders.name_of(challenge_ip)
	if challenge_left > 0:
		return "%s launches in %ds" % [name_tag, ceili(challenge_left)]
	for bot: UnitBase in ops.units:
		if bot.faction == challenge_ip and ops.spotted(bot) and claim_point(bot) == challenge_post and bot.siege.get("ip") == "":
			return name_tag + " advancing"
	return ""


func _under_attack() -> bool:
	if _front_gap > 0 or _wave_gap > 0:
		return true
	for bot: UnitBase in ops.units:
		if bot.state == "ATTACK" and bot.enemy() and bot.tactic != RIVAL_RAID and bot.siege.get("ip", "") == "":
			return true
	return false


func _challenge(delta: float) -> void:
	if challenge_left < 0:
		# A fast build can broadcast before a rival has paid for its second guard.
		var retry: bool = _muster_left > 0.0
		if retry:
			var before: int = ceili(_muster_left)
			_muster_left = maxf(0.0, _muster_left - delta)
			if _muster_left <= 0.0:
				challenge_left = 0.0
				return
			if ceili(_muster_left) == before:
				return
		if not Frontier.power_ready(ops, true):
			return
		challenge_post = Frontier.uplink_site(ops).world_pos
		var ready: float = INF
		var waiting: float = INF
		var candidate: String = ""
		var rover: Dictionary = GameState.units_buildings.units.VanguardRover
		if not _under_attack():
			for ip: String in rivals:
				if rivals[ip].looted or Commanders.peaceful("", ip) or ops.signals.blocks(ip, "orders"):
					continue
				var guards: Array[UnitBase] = _guards(ip)
				if guards.size() < 2:
					waiting = minf(waiting, challenge_post.distance_to(BASES[ip]) / rover.speed_mps)
					continue
				for guard: UnitBase in guards:
					if guard.engaging:
						continue
					var travel: float = guard.pos.distance_to(challenge_post) / guard.config.speed_mps
					if travel < ready:
						ready = travel
						candidate = ip
		# Allow one training cycle for a quicker patrol. Keep the final cycle open to any ready crew.
		var run: PlanetRun = GameState.planets
		var window: float = minf(run.hold_target() - run.uplink, run.effective_left) - WARNING_TIME
		var cycle: float = rover.build_seconds
		var late: bool = ready + ForwardBases.HOLD > window
		if waiting < INF and (not candidate or (retry and _muster_left > cycle and late and waiting + cycle < ready)):
			if not retry:
				_muster_left = MUSTER_TIME
			return
		challenge_ip = candidate
		_muster_left = 0.0
		challenge_left = 0.0
		if challenge_ip:
			challenge_left = WARNING_TIME
			ops.alert("%s challenges your uplink. Reinforce or seek a truce." % Commanders.name_of(challenge_ip))
			AudioSynth.play("danger")
		return
	challenge_left = maxf(0.0, challenge_left - delta)
	if challenge_left < 0.000001:
		challenge_left = 0.0
	var ip: String = challenge_ip
	if not Commanders.peaceful("", ip) and not rivals[ip].looted and ops.forward._plant(challenge_post):
		if challenge_left > 0:
			return
		if not _under_attack() and not ops.signals.blocks(ip, "orders") and _send_front(ip, {"pos":challenge_post, "owner":""}, 1):
			ops.alert(Commanders.name_of(ip) + " deployed. Reinforce the uplink.")
			return
	ops.alert(Commanders.name_of(ip) + " stood down. Uplink challenge withdrawn.")
	challenge_left = 0.0
	challenge_ip = ""


func _expedition(ip: String) -> bool:
	if ip not in rivals or peace_left() > 0.0:
		return false
	var site: Dictionary = ops.forward.objective(ip)
	return not site.is_empty() and _send_front(ip, site, 2)


func _send_front(ip: String, site: Dictionary, reserve: int) -> bool:
	var guards: Array[UnitBase] = _guards(ip)
	var spare: int = mini(_front_size(ip), guards.size() - reserve)
	if spare <= 0:
		return false
	guards.sort_custom(func(a: UnitBase, b: UnitBase) -> bool: return a.pos.distance_squared_to(site.pos) < b.pos.distance_squared_to(site.pos))
	var sent: int = 0
	for guard: UnitBase in guards:
		if not guard.engaging and _advance_front(guard, site.pos):
			sent += 1
			if sent == spare:
				break
	if sent > 0:
		ops.diplomacy.aggression(ip, site.owner, 2)
		if site.owner.is_empty():
			_front_gap = WAVE_GAPS[_difficulty]
		else:
			rivals[site.owner].front_gap = WAVE_GAPS[_difficulty]
	return sent > 0


func front_available(owner: String) -> bool:
	return _front_gap <= 0.0 and challenge_left <= 0.0 if owner.is_empty() else owner in rivals and rivals[owner].front_gap <= 0.0


func _front_size(ip: String) -> int:
	return FRONT_SQUADS[_difficulty] + (1 if Commanders.strategy(ip) in ["Prospector", "Pioneer"] else 0)


func _blocked(bot: UnitBase) -> bool:
	var position_2d: Vector2 = bot.pos
	for waypoint: Vector2 in bot.path:
		if ops.game.navigation.is_point_solid(Vector2i(waypoint.round())) or not ops.game._clear(position_2d, waypoint):
			return true
		position_2d = waypoint
	return false


func _replan(distant: bool) -> void:
	var plans: Dictionary = {}
	var local: bool = FieldOperations.kharos()
	for i: int in ops.units.size():
		var bot: UnitBase = ops.units[i]
		if bot.state != "ATTACK" or bot.faction not in BASES or not bot.hostile():
			continue
		if _contesting(bot) or bot.tactic == RIVAL_RAID:
			if distant:
				continue
			if bot.siege.is_empty() or _blocked(bot):
				resume_attack(bot)
			elif _contesting(bot):
				_check_front(bot)
			continue
		if Commanders.peaceful("", bot.faction):
			patrol(bot)
			continue
		# A direct attack has a destination of its own. Seeing a new contact
		# must not turn it into a raid on the core.
		if local and bot.tactic.is_empty():
			if not distant and _blocked(bot):
				bot.path = ops.game.find_route(bot.pos, bot.path[-1], false)
			continue
		if not local and distant and (bot.engaging or bot.pos.distance_squared_to(HOME) < 625.0):
			continue
		var plan: RaidPlan = plans.get(bot.faction)
		if not plan:
			plan = RaidPlan.new(ops, bot.faction)
			plans[bot.faction] = plan
		if local:
			# A hidden build can block a path, but must not redirect an unobstructed raid.
			var blocked: bool = not distant and _blocked(bot)
			if bot.holding or (not blocked and (bot.engaging or bot.pos.distance_to(bot.objective) < 11.5)):
				continue
			var lost_target: bool = bot.objective != HOME and plan.contacts.is_empty()
			if not blocked and not lost_target and plan.contacts == _raid_contacts.get(bot.faction, []):
				continue
		plan.order(bot, i)
	if local:
		for ip: String in plans:
			_raid_contacts[ip] = plans[ip].contacts


func resume_attack(bot: UnitBase) -> void:
	if _contesting(bot):
		_advance_front(bot, bot.objective)
	elif bot.tactic == RIVAL_RAID:
		_raid_rival(bot, bot.objective, ops.units.find(bot))
	elif Commanders.peaceful("", bot.faction) or (bot.tactic.is_empty() and _opening > 0.0):
		patrol(bot)
	else:
		RaidPlan.new(ops, bot.faction).order(bot, ops.units.find(bot))


func _bombard(bot: UnitBase, delta: float) -> void:
	var expedition: bool = _contesting(bot)
	var point: Vector2 = bot.siege.pos if expedition else bot.objective
	if not bot.path.is_empty():
		bot.path.clear()
		bot.brake()
	if not bot.face(point - bot.pos, delta) or bot.cooldown > 0.0:
		return
	var site: Dictionary = {}
	var b: BuildingBase
	if expedition:
		if bot.tactic != BREAK_GUARD or point != ops.forward.guard(bot.faction, bot.objective):
			resume_attack(bot)
			return
		site = ops.industry.guard_site(ops.industry.outpost_at(bot.objective))
	if site.is_empty():
		b = ops.grid.at(ops.grid.cell_at(point))
		if not b or b.world_pos != point or (expedition and b.code != "PulseTurret"):
			resume_attack(bot)
			return
	bot.cooldown = bot.config.cooldown_seconds
	var height: float = b.model.contact_height() if b else site.model.contact_height()
	_strike(bot.rig, bot.pos, point, _tint(bot.faction), null, "cannon", height)
	var amount: float = float(bot.config.damage) * 3.0
	if b:
		_damage_home(bot.faction, b, amount)
	else:
		ops.industry.damage(site, amount, bot.faction)
		if site.hp <= 0.0 and ops.vision.sees(site.pos):
			ops.alert("%s destroyed %s's %s." % [NetworkSim.nodes[bot.faction].name, NetworkSim.nodes[site.ip].name, FieldOperations.LABELS[site.code]])


func _damage_home(ip: String, building: BuildingBase, amount: float) -> void:
	if Commanders.peaceful("", ip):
		return
	var before: float = building.hp
	ops.grid.damage(building, amount)
	if building.hp < before:
		ops.game.hud.report_damage(building.world_pos, building.model.contact_height(), "Outpost" if building.outpost else building.code, building)
	if building.hp > 0.0 and building.hp < before:
		ops.record_hit(building.world_pos, building.model.contact_height(), minf(1.0, (before - building.hp) / 160.0), false)
	if ip in rivals and building.hp < before:
		ops.diplomacy.aggression(ip, "", 3 if building.hp <= 0.0 else 2)


static func core_loss(credits: int, silica: int) -> String:
	var loss: PackedStringArray = []
	if credits:
		loss.append("−%d CR" % credits)
	if silica:
		loss.append("−%d silica" % silica)
	return " · ".join(loss) if loss else "No resources lost"


func _attack_home(bot: UnitBase) -> void:
	if Commanders.peaceful("", bot.faction):
		return
	if bot.tactic != "" and bot.objective != HOME:
		if bot.path.is_empty():
			patrol(bot)
		return
	var distance: float = bot.pos.distance_to(HOME)
	if distance < 11.5:
		_core_hit = true
		if bot.faction != "peer":
			bot.state = "ATTACK"
			_strike(bot.rig, bot.pos, HOME, _tint(bot.faction))
			bot.cooldown = 1.0
			bot.timer += 1.0
			if bot.timer < 3.0:
				return
		credit_floor = maxi(credit_floor, GameState.protected_credits)
		silica_floor = maxi(silica_floor, GameState.protected_silica)
		var stolen: int = clampi(GameState.credits - credit_floor, 0, 160)
		var raw: int = clampi(GameState.raw_silica - silica_floor, 0, 20)
		GameState.raw_silica -= raw
		GameState.credits -= stolen
		if bot.faction == "peer":
			peer_loss += stolen
			ops.destroy(bot, "")
		else:
			rivals[bot.faction].credits = mini(4000, int(rivals[bot.faction].credits) + stolen + raw * 3)
			ops.diplomacy.aggression(bot.faction, "", 3)
			patrol(bot)
		if stolen or raw:
			_lost_credits += stolen
			_lost_silica += raw
			ops.alert("Core raided / %s. Vault intact." % core_loss(_lost_credits, _lost_silica))
			core_breach.emit(_lost_credits, _lost_silica)
		return
	if bot.tactic != "":
		if bot.path.is_empty() and not bot.holding:
			patrol(bot)
		return
	if bot.path.is_empty() and not bot.holding:
		bot.travel(HOME + HOME.direction_to(bot.pos) * 9.0, "ATTACK")
	for building: BuildingBase in ops.grid.buildings:
		if building.world_pos.distance_to(bot.pos) < 11.0:
			bot.cooldown = 1.5
			_strike(bot.rig, bot.pos, building.world_pos, _tint(bot.faction), null, "cannon", building.model.contact_height())
			_damage_home(bot.faction, building, 28.0)
			return


func _defenses(delta: float) -> void:
	var gun_spec: Dictionary = GameState.units_buildings.buildings.PulseTurret
	for b: BuildingBase in ops.grid.buildings:
		if not is_instance_valid(b) or b.code != "PulseTurret" or not ops.turret_ready(b):
			continue
		sentries[b] = maxf(0, float(sentries.get(b, 0)) - delta)
		if sentries[b] > 0:
			_brace(b.model, b.world_pos, sentries[b], "", gun_spec.range_m, null, radar())
			continue
		var enemy: UnitBase = _target(b.world_pos, gun_spec.range_m, "", radar())
		if enemy:
			_strike(b.model, b.world_pos, enemy.pos, Color("8dfce9"), enemy, "pulse")
			sentries[b] = gun_spec.cooldown_seconds
			_hit(enemy, float(gun_spec.damage), "", b.world_pos)
	for site: Dictionary in ops.industry.sites:
		if site.code != "PulseTurret" or site.remaining > 0.0:
			continue
		site.fire = maxf(0, site.fire - delta)
		var owner: Dictionary = rivals[site.ip]
		if site.fire > 0.23 or owner.active == "turret_disable" or ops.signals.blocks(site.ip, "grid") or not ops.industry.has(site.ip, "GeothermalTap"):
			continue
		var spec: Dictionary = GameState.units_buildings.buildings.PulseTurret
		if site.fire > 0:
			_brace(site.model, site.pos, site.fire, site.ip, 8.0 if owner.active == "radar_blind" else float(spec.range_m), null, owner.active != "radar_blind")
			continue
		var target: UnitBase = _target(site.pos, 8.0 if owner.active == "radar_blind" else float(spec.range_m), site.ip, owner.active != "radar_blind")
		if target != null:
			site.fire = spec.cooldown_seconds
			_strike(site.model, site.pos, target.pos, _tint(site.ip), target, "pulse")
			_hit(target, float(spec.damage), site.ip, site.pos)
	for ip: String in BASES:
		var r: Dictionary = rivals[ip]
		if r.fire > 0 or r.active == "turret_disable" or r.cooldown > 0 or ops.signals.blocks(ip, "grid"):
			continue
		var target: UnitBase = _target(BASES[ip], 8.0 if r.active == "radar_blind" else 17.0, ip, r.active != "radar_blind")
		if target != null:
			var turret: RelayModels
			if ip in rendered:
				turret = rendered[ip].get_node("HostileTurret")
			r.fire = 1.3
			_strike(turret, BASES[ip], target.pos, _tint(ip), target, "pulse")
			_hit(target, 40.0, ip, BASES[ip])


func radar() -> bool:
	return GameState.radar_online and blind <= 0 and not ops.defense.offline("radar")


func airlift(drone: UnitBase, delta: float) -> void:
	if drone.holding or not drone.path.is_empty():
		return
	if drone.passenger != null:
		var cargo: UnitBase = ops.release_passenger(drone)
		var repair: float = 0.6 if GameState.syndicate == "Aether-Dynamics" else 0.35
		cargo.hp = minf(cargo.maximum, cargo.hp + cargo.maximum * repair)
		drone.timer = 3.0
		ops.alert("SkyCrane delivered " + FieldOperations.LABELS[cargo.code])
		return
	drone.timer -= delta
	if drone.timer > 0:
		return
	var candidate: UnitBase
	for bot: UnitBase in ops.units:
		if bot.air or bot.carrier != null or bot.hostile() or bot.hp <= 0 or not bot.faction.is_empty():
			continue
		if ops.hazard.danger(bot):
			candidate = bot
			break
		if GameState.planets.racing and (bot.holding or bot.state == "UNLOADING"):
			continue
		if (bot.code == "CrawlerHarvester" and bot.cargo >= float(bot.config.cargo_capacity) - 0.01) or bot.hp < bot.maximum * 0.5:
			candidate = bot
	if candidate == null:
		return
	if drone.pos.distance_to(candidate.pos) > 3.0:
		drone.travel(candidate.pos, "INTERCEPT")
		return
	if candidate == ops.game.rover:
		ops.game.stop()
	candidate.stop()
	candidate.target = ""
	candidate.carrier = drone
	candidate.state = "AIRLIFT"
	drone.passenger = candidate
	drone.lift_origin = candidate.pos
	var plant: BuildingBase = ops.closest_plant(candidate.pos)
	var drop: Vector2 = HOME + Vector2(8, 0) if not plant else plant.world_pos + Vector2(0, 6)
	drone.travel(ops.game._nearest(drop), "LIFT")


func _opponents(ip: String) -> Array[String]:
	var result: Array[String] = []
	if not Commanders.peaceful(ip, ""):
		result.append(NetworkSim.home_ip)
	for other: String in rivals:
		if not Commanders.peaceful(ip, other):
			result.append(other)
	return result


func _context(ip: String) -> Dictionary:
	var home: bool = ip == NetworkSim.home_ip
	return {"credits": GameState.credits if home else rivals[ip].credits, "turn": turn,
		"power_mw": GameState.power_mw if home else 50, "known_ips": NetworkSim.known if home else _opponents(ip),
		"access_log": NetworkSim.nodes[ip].access_log.slice(-6), "alerts": ops.alerts.slice(-4) if home else [],
		"units": ops.owned_count() if home else _guard_count(ip) + int(rivals[ip].units)}


func consult() -> void:
	LLMBridge.request_advice(_context(NetworkSim.home_ip))


func _advice(text: String) -> void:
	advice = text
	ops.alert("AEGIS / " + text)
	AudioSynth.play("message")


func _decision(ip: String, action: Dictionary) -> void:
	if ip not in rivals or action.target_ip not in _opponents(ip):
		return
	var r: Dictionary = rivals[ip]
	var target: String = action.target_ip
	match action.action:
		"build_unit":
			_train(ip)
		"launch_raid":
			if _opening <= 0.0:
				r.priority = target
				var wait: float = _wave_gap if target == NetworkSim.home_ip else rivals[target].raid_gap
				if r.wave < WAVE_GAPS[_difficulty] * 0.5:
					r.wave = minf(r.wave, maxf(1.0, wait))
		"hack_and_scrub":
			if _opening > 0.0:
				return
			if target == NetworkSim.home_ip:
				ops.defense.request(ip)
			else:
				r.priority = target
		"send_diplomacy_msg":
			if target == NetworkSim.home_ip:
				ops.alert(Commanders.name_of(ip) + " / " + action.message)


func patrol(bot: UnitBase) -> void:
	if bot.faction not in BASES:
		bot.stop()
		return
	if bot.patrol < 0:
		bot.patrol = _guard_count(bot.faction) % POSTS
	elif bot.state == "PATROL":
		bot.patrol = (bot.patrol + 1) % POSTS
	bot.tactic = ""
	bot.objective = Vector2.ZERO
	var point: Vector2 = CIRCUITS[bot.faction][bot.patrol]
	if bot.patrol == 2:
		var outpost: Dictionary = ops.industry.outpost(bot.faction)
		if not outpost.is_empty():
			point = outpost.pos + outpost.pos.direction_to(HOME) * 7.0
	if not _field_route(bot, point, "PATROL"):
		bot.patrol = (bot.patrol + 1) % POSTS


func _guard_count(ip: String) -> int:
	return _guards(ip).size()


func _guards(ip: String, include_freight: bool = false) -> Array[UnitBase]:
	var result: Array[UnitBase] = []
	for bot: UnitBase in ops.units:
		if bot.faction == ip and bot.patrol >= 0 and bot.state != "EXPLORE" and bot.hostile() and _available(bot) and (include_freight or not ops.convoys.assigned(bot)):
			result.append(bot)
	return result


func _train(ip: String) -> void:
	var r: Dictionary = rivals[ip]
	if r.train > 0 or r.credits < RAID_COST + ops.industry.reserve(ip) or not ops.industry.has(ip, "BotFoundry"):
		return
	var capacity: int = 2 + _difficulty
	if GameState.generated and Commanders.strategy(ip) == "Warden":
		capacity += 1
	if r.expedition < 38.0 and not ops.forward.objective(ip).is_empty():
		capacity = 2 + _front_size(ip)
	if challenge_left > 0.0 and challenge_ip == ip:
		capacity = maxi(capacity, 1 + _front_size(ip))
	if ops.convoys.partners(ip) > 0:
		capacity = maxi(capacity, 4)
	if _guards(ip, true).size() + r.units >= capacity:
		return
	r.credits -= RAID_COST
	r.train = float(GameState.units_buildings.units.VanguardRover.build_seconds)


func _objective(ip: String) -> String:
	var r: Dictionary = rivals[ip]
	var strategy: String = Commanders.strategy(ip)
	var best: String = ""
	var cost: float = INF
	for target: String in _opponents(ip):
		var home: bool = target == NetworkSim.home_ip
		if (_wave_gap if home else rivals[target].raid_gap) > 0.0:
			continue
		if home and rivals.size() <= 2 and r.last.is_empty():
			return target
		var point: Vector2 = HOME if home else BASES[target]
		var score: float = BASES[ip].distance_to(point) - rival_signals.advantage(ip, target)
		if target == r.last:
			score += KharosTerrain.EXTENT * 3.0
		if target == r.priority:
			score -= 35.0
		if strategy == "Hunter":
			score += 32.0 * (ops.owned_count() if home else _guard_count(target))
		elif strategy == "Raider":
			score -= minf(4000.0, GameState.credits if home else rivals[target].credits) * 0.015
		if score < cost:
			best = target
			cost = score
	return best


func _mobilize(ip: String, delta: float) -> void:
	if ops.signals.blocks(ip, "orders"):
		return
	var r: Dictionary = rivals[ip]
	r.deploy = maxf(0.0, r.deploy - delta)
	if r.units > 0 and r.deploy <= 0.0 and ops.units.size() < AI_CAP:
		var point: Vector2 = ops.industry.depot(ip)
		var guard: UnitBase = ops.spawn("VanguardRover", point, ip)
		guard.patrol = (_guard_count(ip) * 2) % POSTS
		patrol(guard)
		r.units -= 1
		r.deploy = 4.0
	if r.train > 0:
		if ops.industry.has(ip, "BotFoundry"):
			var speed: float = 1.0 if ops.industry.has(ip, "GeothermalTap") else 0.5
			r.train = maxf(0.0, r.train - delta * speed)
			if r.train == 0.0:
				r.units += 1
	elif r.units == 0 and r.deploy <= 0.0:
		_train(ip)
		if r.train <= 0.0:
			r.deploy = 0.5
	r.wave = maxf(0.0, r.wave - delta)
	if is_zero_approx(r.wave) and is_zero_approx(_opening):
		_dispatch(ip)
	r.expedition = maxf(0.0, r.expedition - delta)
	if is_zero_approx(r.expedition) and is_zero_approx(peace_left()):
		var pace: float = 1.5 if Commanders.strategy(ip) in ["Prospector", "Pioneer"] else 2.0
		r.expedition = pace * WAVE_GAPS[_difficulty] if _expedition(ip) else 15.0


func _dispatch(ip: String) -> void:
	var r: Dictionary = rivals[ip]
	var target: String = _objective(ip)
	r.wave = 6.0
	if target.is_empty():
		return
	var home: bool = target == NetworkSim.home_ip
	var plan: RaidPlan = RaidPlan.new(ops, ip) if home else null
	var fortified: bool = plan.strength >= 4 if home else _guard_count(target) >= 2
	var count: int = _difficulty + (2 if fortified else 1)
	var available: int = _guard_count(ip) + int(r.units)
	if GameState.generated and Commanders.strategy(ip) == "Warden" and available > 1:
		available -= 1
	if available <= 0:
		return
	if fortified and available < count and r.train > 0.0 and ops.industry.has(ip, "BotFoundry"):
		r.wave = minf(12.0, r.train + 0.2)
		return
	if not _incoming(ip, mini(count, available), plan, "" if home else target):
		return
	r.last = target
	r.priority = ""
	r.wave = 2.0 * WAVE_GAPS[_difficulty]
	if home:
		_wave_gap = WAVE_GAPS[_difficulty]
	else:
		rivals[target].raid_gap = WAVE_GAPS[_difficulty]


func _incoming(ip: String, count: int, plan: RaidPlan = null, victim: String = "") -> bool:
	if GameState.planets.protected or (ip != "peer" and (ip not in rivals or Commanders.peaceful(ip, victim))):
		return false
	if not victim.is_empty() and victim not in rivals:
		return false
	var target: Vector2 = HOME if victim.is_empty() else BASES[victim]
	var origin: Vector2 = HOME + Vector2(54, 18) if ip == "peer" else BASES[ip]
	if ip == "peer" and maxf(absf(origin.x), absf(origin.y)) > KharosTerrain.LIMIT:
		origin = HOME + HOME.direction_to(Vector2.ZERO) * 57.0
	var force: Array[UnitBase] = _guards(ip)
	if ip != "peer" and not plan and victim.is_empty():
		plan = RaidPlan.new(ops, ip)
	var sent: int = 0
	for i: int in range(count):
		var bot: UnitBase
		if i < force.size():
			bot = force[i]
		elif ops.units.size() < AI_CAP and (ip == "peer" or rivals[ip].units > 0):
			var point: Vector2 = origin + origin.direction_to(target).rotated(i * 0.5) * 9.0
			bot = ops.spawn("VanguardRover", ops.game._nearest(point), ip)
			if ip != "peer":
				rivals[ip].units -= 1
		else:
			break
		if ip == "peer":
			bot.travel(HOME + HOME.direction_to(origin).rotated(i * 0.5) * 9, "ATTACK")
		elif not victim.is_empty():
			if not _raid_rival(bot, target, i):
				continue
		else:
			plan.order(bot, i)
		sent += 1
	if sent > 0 and ip != "peer":
		if plan and FieldOperations.kharos():
			_raid_contacts[ip] = plan.contacts
		ops.diplomacy.aggression(ip, victim, 2)
	if victim.is_empty() and sent > 0 and radar() and (ip == "peer" or rivals[ip].active != "rogue_bots"):
		ops.alert("Radar / %d inbound raiders." % sent)
		AudioSynth.play("danger")
		consult()
	return sent > 0


func send_raid() -> String:
	if GameState.planets.protected:
		return "Settlement charter. Open conflict in World [7]."
	var count: int = 0
	for bot: UnitBase in ops.units:
		if bot.code == "VanguardRover" and bot.visible and bot.faction.is_empty() and not bot.hostile():
			count += 1
	if awaiting or count == 0 or not relay.send_event({"type":"raid", "units": mini(4, count)}):
		return "Pair with another operator, prepare a rover and wait for pending raids."
	awaiting = true
	return "Raid dispatched to linked world."


func _peer_event(event: Dictionary) -> void:
	match event.type:
		"state": peer_state = event
		"message": ops.alert("Peer / " + event.text)
		"raid":
			pending = true
			peer_loss = 0
			_incoming("peer", int(event.units))
		"loot":
			if awaiting:
				awaiting = false
				GameState.credits += int(event.credits)
				ops.alert("Peer raid returned %d CR." % event.credits)


func _secured() -> bool:
	for ip: String in rivals:
		if not Commanders.allied("", ip) and not rivals[ip].looted:
			return false
	return true


func tick(delta: float) -> void:
	_opening = maxf(0.0, _opening - delta)
	_wave_gap = maxf(0.0, _wave_gap - delta)
	_front_gap = maxf(0.0, _front_gap - delta)
	warning_delay = maxf(0.0, warning_delay - delta)
	_survey_delay -= delta
	if _survey_delay <= 0.0:
		_survey_delay = 1.5
		_survey()
	if (_core_hit or credit_floor > 0 or silica_floor > 0) and not ops.units.any(func(bot: UnitBase) -> bool: return bot.enemy() and bot.state == "ATTACK" and bot.tactic != RIVAL_RAID and not _contesting(bot)):
		if _core_hit and not _lost_credits and not _lost_silica:
			ops.alert("Core defended / %s." % core_loss(0, 0))
			core_breach.emit(0, 0)
		_core_hit = false
		_lost_credits = 0
		_lost_silica = 0
		credit_floor = 0
		silica_floor = 0
	blind = maxf(blind - delta, 0.0)
	if blind <= 0.0:
		blind_source = ""
	for ip: String in rivals:
		var r: Dictionary = rivals[ip]
		for key: String in ["fire", "cooldown", "effect", "raid_gap", "front_gap"]:
			r[key] = maxf(0, r[key] - delta)
		r.intel.ward = maxf(0.0, r.intel.ward - delta)
		if r.effect <= 0.0:
			r.active = ""
			r.erase("effect_source")
	for ip: String in rivals:
		rival_signals.tick(ip, delta)
		_mobilize(ip, delta)
		if ip in retaliate:
			retaliate[ip] -= delta
			if retaliate[ip] <= 0:
				retaliate.erase(ip)
				_incoming(ip, 1)
	if challenge_left != 0.0 and GameState.planets.chart.get("path") == Frontier.Path.SIEGE and not GameState.planets.result:
		_challenge(delta)
	_defenses(delta)
	_advance_shots(delta)
	clock += delta
	if clock >= PERIOD:
		turn += floori(clock / PERIOD)
		clock = fmod(clock, PERIOD)
		for ip: String in rivals:
			LLMBridge.request_turn(ip, _context(ip))
	if not GameState.campaign and not won and ops.game.terminal.stage == 3 and _secured():
		won = true
		ops.alert("Kharos secured. Vault captured." if Commanders.enemy_count() == 0 else "Kharos secured. Vault and all hostile claims captured.")
		AudioSynth.play("ready")
	if relay.paired:
		var now: int = Time.get_ticks_msec()
		if now >= next_sync:
			next_sync = now + 2000
			relay.send_event({"type":"state", "credits":GameState.credits, "power_mw":GameState.power_mw, "units":ops.owned_count()})
		if pending and not ops.units.any(func(bot: UnitBase) -> bool: return bot.faction == "peer"):
			if relay.send_event({"type":"loot", "credits":mini(500, peer_loss)}):
				pending = false


func snapshot() -> Dictionary:
	var data: Dictionary = {"clock":clock, "opening":_opening, "wave_gap":_wave_gap, "front_gap":_front_gap, "turn":turn, "saved":int(Time.get_unix_time_from_system()), "rivals":rivals,
		"revealed":revealed, "retaliate":retaliate, "blind":blind, "blind_source":blind_source, "won":won, "credit_floor":credit_floor, "silica_floor":silica_floor}
	if _muster_left > 0.0:
		data.muster = _muster_left
	elif challenge_left >= 0.0:
		data.challenge = {"post":[challenge_post.x, challenge_post.y], "ip":challenge_ip, "left":challenge_left}
	if _core_hit:
		data.lost_credits = _lost_credits
		data.lost_silica = _lost_silica
	return data


func valid(data: Dictionary) -> bool:
	if not data.get("rivals") is Dictionary or not data.get("revealed") is Array or not data.get("won") is bool:
		return false
	if (data.has("muster") or data.has("challenge")) and GameState.planets.chart.get("path") != Frontier.Path.SIEGE:
		return false
	if data.has("muster") and (data.has("challenge") or not ops._number(data.muster, 0.0, MUSTER_TIME) or data.muster <= 0):
		return false
	if data.has("challenge"):
		var warning: Variant = data.challenge
		var limit: int = int(KharosTerrain.BUILD_LIMIT)
		if not warning is Dictionary or not ops._pair(warning.get("post"), -limit, limit) or not ops._number(warning.get("left"), 0.0, WARNING_TIME):
			return false
		if not warning.get("ip") is String or (warning.ip not in BASES and (warning.ip != "" or warning.left != 0.0)):
			return false
		if warning.ip:
			var point: Vector2 = Vector2(warning.post[0], warning.post[1])
			if ops.grid.center(ops.grid.cell_at(point)) != point:
				return false
	if data.rivals.size() != BASES.size():
		return false
	var level: int = GameState.difficulty
	var gap: float = WAVE_GAPS[level]
	if not ops._number(data.get("opening", 0), 0, RAID_TIMES[level]) or not ops._number(data.get("wave_gap", 0), 0, gap):
		return false
	if not ops._number(data.get("front_gap", 0), 0, gap):
		return false
	if BASES.is_empty() and (data.get("opening", 0) != 0 or data.get("wave_gap", 0) != 0 or data.get("front_gap", 0) != 0):
		return false
	for key: String in ["clock", "turn", "saved", "blind"]:
		if not ops._number(data.get(key), 0, 5000000000.0):
			return false
	if data.has("lost_credits") != data.has("lost_silica"):
		return false
	for key: String in ["credit_floor", "silica_floor", "lost_credits", "lost_silica"]:
		var amount: Variant = data.get(key, 0)
		if not ops._number(amount, 0, 2147483647) or amount != int(amount):
			return false
	if not data.get("retaliate", {}) is Dictionary or data.clock >= PERIOD or data.blind > 12:
		return false
	var jammer: Variant = data.get("blind_source", "")
	if not jammer is String or (jammer != "" and (data.blind <= 0.0 or jammer not in BASES or Commanders.allied("", jammer))):
		return false
	for ip: Variant in data.get("retaliate", {}):
		if not BASES.has(ip) or Commanders.allied("", ip) or not ops._number(data.retaliate[ip], 0, 15):
			return false
	for ip: Variant in data.revealed:
		if not BASES.has(ip) or data.revealed.count(ip) != 1:
			return false
	for ip: String in BASES:
		var r: Variant = data.rivals.get(ip)
		if not r is Dictionary or not r.get("looted") is bool:
			return false
		if r.has("intel") and not rival_signals.valid(ip, r.intel):
			return false
		for k: String in ["credits", "units", "effect", "cooldown", "fire"]:
			if not ops._number(r.get(k), 0, 100000):
				return false
		if r.units != int(r.units) or r.units > 6:
			return false
		if not ops._number(r.get("expedition", 0), 0, FRONT_TIMES[level] + 2.0 * gap) or not ops._number(r.get("wave", 0), 0, RAID_TIMES[level] + 2.0 * gap):
			return false
		for key: String in ["raid_gap", "front_gap"]:
			if not ops._number(r.get(key, 0), 0, gap):
				return false
		for key: String in ["last", "priority"]:
			var destination: Variant = r.get(key, "")
			if destination == "":
				continue
			if destination != NetworkSim.home_ip and destination not in BASES:
				return false
			if Commanders.allied(ip, destination):
				return false
		for k: String in ["train", "deploy"]:
			if not ops._number(r.get(k, 0), 0, 120):
				return false
		var source: Variant = r.get("effect_source", "")
		if not source is String or (r.get("active") != "" and Commanders.allied(ip, source)):
			return false
		if r.get("bomb") != "" and r.get("bomb") not in BOMBS:
			return false
		if source == "" and r.get("active") != "" and r.get("active") not in BOMBS:
			return false
		if source != "" and (source not in BASES or r.get("active") not in ["radar_blind", "turret_disable", "industry"] or r.effect <= 0.0 or r.effect > RivalSignals.OUTAGE):
			return false
		if Commanders.allied("", ip) and r.bomb != "":
			return false
	return true
