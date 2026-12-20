class_name FrontierDispatch
extends Control

const ART: Texture2D = preload("res://assets/textures/landfalls.png")
const GOLD: Color = Color("ffd288")
const AUTO_DELAY: float = 20.0
const TIMES: Array[float] = [40.0, 145.0]
enum { FEE, ORE, MAP, SHARE, SELL, REPAIR, POWER }
const CREWS: Array[String] = ["Ferry pilots", "Archivists", "Stargazers", "Grid techs", "Envoys", "Mechanics"]
const SUPPORT: Array[int] = [ORE, FEE, MAP, POWER, SHARE, REPAIR]
const SIGILS: Array[int] = [5, 0, 7, 8, 9, 11]

# Each tape has an opening and two possible return messages, indexed by the first reply.
const TAPES: Array = [
	["The long whistle", "NILO  /  RAIL",
		["A freight engine keeps whistling at an empty platform. I can tow it in or follow its last route.",
			"Salvage the load", ORE, "Follow the tracks", MAP],
		["Found a union stamp on your cargo. The workers want proof their line still runs.",
			"Send a copy to every yard", SHARE, "Sell the stamp to a collector", SELL],
		["The tracks end at a machine hall. The crew can spare one shift before the night train.",
			"Hire them to patch the fleet", REPAIR, "Lease the hall", FEE]],
	["A voice on both sides", "MIRA  /  ARCHIVE",
		["This reel plays two voices at once. One gives a price. The other reads coordinates. Which track do I keep?",
			"Take the offer", FEE, "Keep the numbers", MAP],
		["The buyer returned our reel with a second recording. A strike is coming. Who gets the news?",
			"Warn every crew", SHARE, "Sell an exclusive", SELL],
		["The numbers were for a depot. Its last guard says the spare engines and cargo are ours.",
			"Fit the spares", REPAIR, "Ship the cargo", ORE]],
	["The midnight garden", "YARA  /  GROWER",
		["Our seedlings glow above buried metal. A survey team wants to buy them before the other farms find out.",
			"Give every camp a cutting", SHARE, "Accept the private bid", SELL],
		["Every cutting grew in a different direction. I can plot the roots or harvest what they found.",
			"Trace the root system", MAP, "Sort out the metal", ORE],
		["The buyers paved the garden. They left a work crew and a purse for the damage.",
			"Take the compensation", FEE, "Put the crew to work", REPAIR]],
	["Number seventeen", "THEO  /  RECOVERY",
		["A missing drill just crawled home. Seventeen years away and its hopper is still full. Shall I open it or replay the trip?",
			"Empty the hopper", ORE, "Read the odometer", MAP],
		["The ore is stamped with the names of seventeen crews. We can make their claim public or erase it.",
			"Enter the names", SHARE, "Take the hush money", SELL],
		["The drill made seventeen stops at one garage. Its owner still honors our warranty.",
			"File a cash claim", FEE, "Book the repair bay", REPAIR]],
	["The listening buoy", "ESA  /  FORECAST",
		["Our weather buoy hears voices in the static. A broker will pay for early access to every forecast.",
			"Open the channel", SHARE, "Sell private access", SELL],
		["Sixteen callers reported the same falling light. A salvage tug just answered.",
			"Take the cargo", ORE, "Sell the footage", FEE],
		["The broker missed a storm. The buoy caught its track and a call from a roving repair ship.",
			"Scan the wreck sites", MAP, "Call in the ship", REPAIR]],
	["One more passenger", "TESS  /  PILOT",
		["A tiny drone boarded our shuttle with a pouch of ore and a return ticket. It wants a ride to a place off the map.",
			"Follow it home", MAP, "Accept the fare", ORE],
		["It led us to a hangar full of retired machines. Their keeper has one last job to offer.",
			"Trade parts for repairs", REPAIR, "Record a paid interview", FEE],
		["The pouch carried a map of old landing sites. A carrier wants sole rights to the approaches.",
			"Release the map", SHARE, "Take the carrier deal", SELL]],
	["The spare sun", "ORRA  /  MIRRORS",
		["An orbital mirror has a few minutes of light left. The kiln needs heat. My scouts need a clear horizon.",
			"Light the kiln", ORE, "Sweep the flats", MAP],
		["A row of makers worked through the night. They’ve offered us a share of the workshop.",
			"Use the workshop", REPAIR, "Cash out the share", FEE],
		["Our sweep lit a route through the dark. Pilots are already calling for the bearings.",
			"Send an open beacon", SHARE, "Charge a private toll", SELL]],
	["The quiet shift", "AMI  /  DISPATCH",
		["An idle crane taps a rhythm on the roof. I know that code. It belongs to the mechanics who built our fleet.",
			"Bring them back on shift", REPAIR, "Trade their spare stock", ORE],
		["The mechanics heard a second rhythm beneath the floor. A buried vault is tapping back.",
			"Trace the signal", MAP, "Lease the dig site", FEE],
		["Inside a crate we found the first crane designs. The makers never signed away the rights.",
			"Publish with full credit", SHARE, "Sell them anonymously", SELL]]
]

const DROP_NOTES: Array[String] = [
	"The yards linked their scanners. Your stamp got us in.",
	"The collector sent a racing motor in an unmarked crate.",
	"The night shift saved you a roll of blast mesh.",
	"The new tenants paid their first rent in bearings.",
	"Every crew you warned added a lens to the array.",
	"Our buyer left a courier drive in a hollow reel.",
	"The spare engines came in armored sleeves. I kept them.",
	"Found diamond teeth under the last layer of freight.",
	"Those roots grew into a perfect antenna.",
	"A cutting split the ore clean in two. Try it on a drill.",
	"The buyers paid for a new set of field motors.",
	"The paving crew pressed petals into the armor plates.",
	"Seventeen names. Seventeen little eyes in the sky.",
	"Someone spent the hush money on a getaway engine.",
	"Your claim paid for a new gearbox. Check the seals.",
	"The garage left you the old drill’s scarred breastplate.",
	"The tug left a cutter head inside the salvage net.",
	"The film crew sent us their fastest tracking rig.",
	"Triangulated the wreck. Its long lens still works.",
	"The repair ship shed a shield panel as it lifted off.",
	"The keeper lined the hull with retired landing pads.",
	"Your interview paid for a shuttle motor. It still hums.",
	"The pilots who used your map put a relay in orbit.",
	"The carrier left a booster on the approach you sold.",
	"The makers fired a batch of ceramic armor for you.",
	"Your share bought the last motor off the line.",
	"Pilots hung a mirror over the beacon. Look up.",
	"Your toll paid for a drive that runs on reflected light.",
	"That tapping was a survey dish trying to unfold.",
	"The tenants found a flywheel turning under the dig.",
	"The mechanics signed a set of long-range optics.",
	"The buyer filed the serials off a brand-new drive."
]


static func ending(tape_id: int, first: int, second: int) -> int:
	return tape_id * 4 + first * 2 + second


static func drop_kit(route: int) -> int:
	var scene: Array = TAPES[route / 4][3 + (route / 2) % 2]
	match scene[2 + (route % 2) * 2]:
		MAP, SHARE: return Expedition.Kit.OPTICS
		ORE: return Expedition.Kit.CUTTER
		REPAIR: return Expedition.Kit.PLATE
	return Expedition.Kit.DRIVE


var game: RelayField
var run: PlanetRun:
	get: return GameState.planets
var opened: bool = false
var _header: FieldHUD.FieldKey
var _keys: Array[FieldHUD.FieldKey] = []
var _delay: float = AUTO_DELAY
var _time: float = 0.0


func setup(field: RelayField) -> void:
	game = field
	name = "FrontierDispatch"
	mouse_filter = MOUSE_FILTER_STOP
	mouse_force_pass_scroll_events = false
	for i: int in 3:
		var button: FieldHUD.FieldKey = FieldHUD.FieldKey.new()
		button.focus_mode = FOCUS_NONE
		button.mouse_default_cursor_shape = CURSOR_POINTING_HAND
		button.mouse_force_pass_scroll_events = false
		add_child(button)
		if i == 0:
			_header = button
			button.pressed.connect(_toggle)
		else:
			_keys.append(button)
			button.pressed.connect(pick.bind(i - 1))
	refresh()


func refresh() -> void:
	hide()
	opened = false
	_delay = AUTO_DELAY
	_time = 0.0


func pending() -> int:
	if not run.frontier or not run.result.is_empty() or run.choices >= 4:
		return -1
	var index: int = 0 if run.choices == 0 else 1
	return index if run.elapsed >= TIMES[index] else -1


static func _deck(cycle: int) -> Array[int]:
	# Keep the draw independent of map generation, destination, and simulation RNG.
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = (cycle + 1) * 0x9E3779B1
	var cards: Array[int] = []
	cards.assign(range(TAPES.size()))
	for i: int in range(cards.size() - 1, 0, -1):
		var j: int = rng.randi_range(0, i)
		var swap: int = cards[i]
		cards[i] = cards[j]
		cards[j] = swap
	return cards


static func deal(sector: int) -> int:
	var cycle: int = (sector - 1) / TAPES.size()
	var slot: int = (sector - 1) % TAPES.size()
	var cards: Array[int] = _deck(cycle)
	# Only swap the first two draws. The last card stays stable for the next boundary.
	if slot < 2 and cycle > 0 and cards[0] == _deck(cycle - 1)[-1]:
		slot = 1 - slot
	return cards[slot]


func _tape() -> Array:
	return TAPES[run.tape]


func _automatic() -> bool:
	return game.ops.advisor.autoplay and not game.ops.advisor.paused and not game.ops.paused


func advance(delta: float) -> void:
	if run.frontier and run.seals and run.crew < 0 and run.elapsed >= 75 and run.result.is_empty() and _automatic() and not opened and not game.hud.world.visible:
		call_crew(recommend())
	if pending() < 0 or opened or not _automatic() or delta <= 0.0:
		return
	_delay = maxf(0.0, _delay - delta)
	if _delay == 0.0 and not _header.is_pressed():
		var scene: Array = _tape()[2 + run.choices]
		pick(1 if _score(_effect(scene, 1)) > _score(_effect(scene, 0)) else 0, true)


func _effect(scene: Array, index: int, bots: int = GameState.bot_count) -> int:
	return _local_effect(scene[2 + index * 2], bots)


func _local_effect(effect: int, bots: int = GameState.bot_count) -> int:
	if bots == 0:
		if effect == SHARE:
			return MAP
		if effect == SELL:
			return FEE
	return effect


func _score(effect: int) -> int:
	var ops: FieldOperations = game.ops
	var low: bool = GameState.credits < ops.advisor.standing.reserve + 200
	match effect:
		POWER: return 340 if GameState.power_mw < 30 else 150
		SELL: return -1
		SHARE: return 130 + 50 * int(ops.advisor.priorities.trade)
		ORE: return 75 * run.ore_value if GameState.structures.get("SilicaRefinery", 0) > 0 else 80
		MAP:
			if ops.expedition._nearest_free(CombatUnitAI.HOME) < 0:
				return 100
			return 310 if run.chart.path == Frontier.Path.OBSERVATORY else 195
		REPAIR:
			for bot: UnitBase in ops.units:
				if bot.faction.is_empty() and bot.hp < bot.maximum * 0.7:
					return 320
			for site: BuildingBase in ops.grid.buildings:
				if site.unstable or site.hp < site.max_hp * 0.75:
					return 320
			return 100
	return 420 if low else 190


func _reward(effect: int, price: int = run.ore_value) -> String:
	match effect:
		POWER: return "+45 MW at HQ for this landing"
		ORE: return "+75 raw ore  /  %d CR refined" % (75 * price)
		MAP: return "+90 CR  /  Mark up to 3 hidden caches"
		SHARE: return "+100 CR  /  All crews +10 trust"
		SELL: return "+320 CR  /  All crews −8 trust"
		REPAIR: return "+80 CR  /  Full base and fleet repair"
	return "+190 CR now"


func receipt(episode: int, record: Dictionary = {}) -> Dictionary:
	var choices: int = int(record.get("choices", run.choices))
	var index: int = ((choices >> (episode * 2)) & 3) - 1
	if index < 0:
		return {}
	var story: Array = TAPES[int(record.get("tape", run.tape))]
	var scene: Array = story[2 if episode == 0 else 2 + (choices & 3)]
	var effect: int = _effect(scene, index, int(record.get("bots", GameState.bot_count)))
	var log: Dictionary = record.get("replies", run.replies)[episode]
	var author: String = "CREW" if log.is_empty() else ("AEGIS" if log.auto else "YOU")
	var outcome: String = _reward(effect, int(record.get("price", run.ore_value)))
	if effect == MAP and log:
		outcome = "+90 CR  /  %d caches marked" % log.marked
	return {"author": author, "at": int(log.get("at", TIMES[episode])), "action": scene[1 + index * 2], "outcome": outcome, "icon": SIGILS[effect], "message": scene[0]}


func pick(index: int, automatic: bool = false) -> bool:
	var episode: int = pending()
	if episode < 0 or index not in [0, 1]:
		return false
	var scene: Array = _tape()[2 + run.choices]
	var effect: int = _effect(scene, index)
	run.choices |= (index + 1) << (episode * 2)
	var marked: int = _grant(effect, scene[1 + index * 2])
	run.replies[episode] = {"auto": automatic, "at": floori(run.elapsed), "marked": marked}
	refresh()
	return true


func recommend() -> int:
	var best: int = -1
	var rating: int = -1
	for id: int in CREWS.size():
		if run.seals & (1 << id):
			var score: int = _score(_local_effect(SUPPORT[id]))
			if score > rating:
				rating = score
				best = id
	return best


func benefit(id: int) -> String:
	return _reward(_local_effect(SUPPORT[id]))


func call_crew(id: int) -> bool:
	if not run.frontier or run.result or run.crew >= 0 or id < 0 or id >= CREWS.size() or not (run.seals & (1 << id)):
		return false
	run.crew = id
	_grant(_local_effect(SUPPORT[id]), CREWS[id])
	return true


func _grant(effect: int, title: String) -> int:
	var found: int = 0
	var ops: FieldOperations = game.ops
	var report: String = _reward(effect)
	match effect:
		POWER: ops.grid._power()
		FEE: GameState.credits += 190
		ORE: GameState.raw_silica += 75
		SHARE, SELL:
			GameState.credits += 100 if effect == SHARE else 320
			for ip: String in ops.battle.rivals:
				ops.diplomacy._change(ip, "", 10 if effect == SHARE else -8)
		MAP:
			GameState.credits += 90
			for i: int in 3:
				var cache: int = ops.expedition._nearest_free(CombatUnitAI.HOME)
				if cache < 0:
					break
				ops.expedition.known.append(cache)
				found += 1
			report = "+90 CR  /  %d caches marked" % found
		REPAIR:
			GameState.credits += 80
			for bot: UnitBase in ops.units:
				if bot.faction.is_empty() and bot.hp > 0:
					bot.hp = bot.maximum
			for site: BuildingBase in ops.grid.buildings:
				site.hp = site.max_hp
				site.unstable = false
				site.refresh()
	ops.alert("%s  /  %s" % [title, report])
	AudioSynth.play("deposit")
	return found


func _available() -> bool:
	return game.hud.visible and not game.setup.visible and not game.galaxy.visible and not game.terminal.visible \
		and not game.hud.world.visible and not game.hud.expanded and not game.hud.aiming \
		and game.ops.menu.is_empty() and game.ops.build.is_empty() and game.tape.is_empty()


func open_prompt() -> void:
	if pending() >= 0 and _available():
		opened = true
		_layout()


func _toggle() -> void:
	if opened:
		opened = false
		_layout()
	else:
		open_prompt()


func _input(event: InputEvent) -> void:
	if not visible or not event is InputEventKey or not event.pressed or event.echo or event.ctrl_pressed or event.meta_pressed:
		return
	if not _available():
		return
	if event.keycode == KEY_9 or (opened and event.keycode == KEY_ESCAPE):
		_toggle()
	elif opened and event.keycode in [KEY_1, KEY_2]:
		pick(0 if event.keycode == KEY_1 else 1)
	else:
		return
	get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	if not is_instance_valid(game) or pending() < 0:
		hide()
		opened = false
		return
	if not _available():
		hide()
		return
	if OrbitUI.motion and not game.ops.paused:
		_time += delta
	_layout()


func _layout() -> void:
	var area: Vector2 = game.hud.size
	var mini: bool = game.hud.compact
	var top: int = 96 if mini else 80
	var extra: int = 18 if pending() == 1 else 0
	if opened:
		size = Vector2(minf(390, area.x - 24), 308 + extra * 2)
		position = Vector2(area.x - size.x - 12, maxf(top, (area.y - size.y) * 0.5) if mini else top)
	elif mini:
		size = Vector2(70, 72)
		position = Vector2(area.x - 80, 146)
	else:
		size = Vector2(290, 60)
		position = Vector2(area.x - size.x - 18, top)
	_header.size = Vector2(size.x, 92) if opened else size
	for i: int in 2:
		_keys[i].visible = opened
		_keys[i].position = Vector2(12, 176 + (62 + extra) * i)
		_keys[i].size = Vector2(size.x - 24, 55 + extra)
	show()
	queue_redraw()


func _signal(p: Vector2, color: Color) -> void:
	var hot: bool = _header.is_hovered()
	draw_texture_rect_region(FieldHUD.COMMAND_MARKS, Rect2(p - Vector2(19, 19), Vector2(38, 38)), Rect2(24 * 64, 0, 64, 64))
	for i: int in 9:
		var h: float = 2.0 + (9.0 - absf(i - 4.0) * 1.8) * (0.6 + 0.4 * sin(1.7 * i + _time * 4.0))
		var x: float = p.x + (i - 4) * 3.0
		draw_line(Vector2(x, p.y - h), Vector2(x, p.y + h), Color.WHITE if hot else color, 1.7, true)
	if _automatic():
		draw_arc(p, 21, -PI * 0.5, -PI * 0.5 + TAU * _delay / AUTO_DELAY, 48, FieldHUD.MINT, 1.7, true)


func _draw() -> void:
	var episode: int = pending()
	if episode < 0:
		return
	var tint: Color = run.chart.tint.lerp(GOLD, 0.35)
	var tape: Array = _tape()
	var title: String = tape[0].to_upper()
	var side: String = "A" if episode == 0 else "B"
	var timer: String = "AEGIS %ds" % ceili(_delay) if _automatic() else "RESPOND"
	_header.text = "%s  /  Tape %s  /  %s  [9]" % [title, side, "Fold" if opened else timer]
	OrbitUI.plate(self, Rect2(Vector2.ZERO, size), Color("0d1119fa"), GOLD if _header.is_hovered() else tint)
	if not opened:
		_header.tooltip_text = _header.text
		if size.x < 100:
			_signal(Vector2(35, 27), tint)
			draw_string(FieldHUD.FACE, Vector2(0, 62), "TAPE  9", HORIZONTAL_ALIGNMENT_CENTER, size.x, 13, GOLD)
			return
		_signal(Vector2(33, 30), tint)
		draw_string(FieldHUD.MONO, Vector2(68, 23), "TAPE %s   /   %s   [9]" % [side, timer], HORIZONTAL_ALIGNMENT_LEFT, -1, 12, tint)
		draw_string(FieldHUD.FACE, Vector2(68, 45), title, HORIZONTAL_ALIGNMENT_LEFT, -1, 17, OrbitUI.PALE)
		return
	_header.tooltip_text = "Fold transmission  [9]  /  Esc"
	var scene: Array = tape[2 + run.choices]
	var crop: Vector2 = Vector2((run.biome % 3) * 512 + 4, (run.biome / 3) * 512 + 186)
	var photo: Rect2 = Rect2(10, 10, size.x - 20, 80)
	draw_texture_rect_region(ART, photo, Rect2(crop, Vector2(504, 114)))
	var dark: Color = Color("090c13ed")
	var clear: Color = Color("080b134a")
	draw_polygon(PackedVector2Array([photo.position, Vector2(photo.end.x, 10), photo.end, Vector2(10, photo.end.y)]), PackedColorArray([dark, clear, clear, dark]))
	draw_string(FieldHUD.MONO, Vector2(21, 33), "%s   /   TAPE %s" % [tape[1], side], HORIZONTAL_ALIGNMENT_LEFT, -1, 13, GOLD)
	draw_string(FieldHUD.FACE, Vector2(21, 66), title, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, OrbitUI.PALE)
	if _automatic():
		draw_string(FieldHUD.MONO, Vector2(size.x - 125, 34), "AEGIS HOLD", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, FieldHUD.MINT)
	draw_circle(Vector2(size.x - 31, 31), 15, OrbitUI.NIGHT)
	draw_string(FieldHUD.FACE, Vector2(size.x - 46, 37), "×", HORIZONTAL_ALIGNMENT_CENTER, 30, 21, GOLD if _header.is_hovered() else OrbitUI.PALE)
	draw_multiline_string(FieldHUD.MONO, Vector2(17, 112), scene[0], HORIZONTAL_ALIGNMENT_LEFT, size.x - 34, 13, 4, OrbitUI.PALE)
	for i: int in 2:
		var button: FieldHUD.FieldKey = _keys[i]
		var effect: int = _effect(scene, i)
		var action: String = scene[1 + i * 2]
		var reward: String = _reward(effect)
		button.text = "%d   %s   /   %s" % [i + 1, action, reward]
		var color: Color = FieldHUD.ORANGE if effect == SELL else FieldHUD.MINT
		var drop: String = ""
		if episode == 1:
			drop = "Next planet drop  /  " + Expedition.BOOSTS[drop_kit(ending(run.tape, run.choices - 1, i))]
			button.text += "   /   " + drop
		OrbitUI.key(self, button, color, false)
		OrbitUI.glyph(self, SIGILS[effect], button.position + Vector2(22, 27), 25, color)
		draw_string(FieldHUD.FACE, button.position + Vector2(46, 22), action.to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1, 15, OrbitUI.PALE)
		draw_string(FieldHUD.MONO, button.position + Vector2(46, 42), reward, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, color)
		if drop:
			draw_string(FieldHUD.MONO, button.position + Vector2(46, 60), drop, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, GOLD)
		draw_string(FieldHUD.MONO, button.position + Vector2(button.size.x - 31, 21), "[%d]" % (i + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, 12, GOLD)
