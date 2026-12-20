class_name AegisWarnings
extends RefCounted

var message: String = ""
var detail: String = ""
var key: int = -1
var _ops: FieldOperations


func _init(sim: FieldOperations) -> void:
	_ops = sim


func reset() -> void:
	message = ""
	detail = ""
	key = -1


func _show(action: String, why: String, shortcut: int) -> void:
	message = action
	detail = why
	key = shortcut


func _reserve(label: String, price: int, minimum: int) -> bool:
	var left: int = GameState.credits - price
	var floor_cr: int = _ops.advisor.standing.reserve
	if left < minimum or left >= floor_cr:
		return false
	_show("Lower reserve for " + label, "Keep %d CR or earn %d CR more." % [left - left % 100, floor_cr - left], 3)
	return true


func _spending(ai: FieldAdvisor) -> bool:
	if ai.standing.reserve == 0:
		return false
	var opening: OpeningPlan = _ops.opening
	if _ops.build.is_empty():
		for kind: String in ["build", "outpost"]:
			if kind not in ai.plans.pending or not ai.plans.active(kind):
				continue
			var plan: Dictionary = ai.plans.pending[kind]
			if _reserve(FieldOperations.LABELS[plan.code].to_lower(), opening.site_price(plan.code, plan.cell), opening.buffer(plan.code)):
				return true
		var waiting: Dictionary = opening.unfunded
		if not waiting.is_empty() and (ai.expand or waiting.code in opening.queue):
			var label: String = "AEGIS upgrade" if waiting.code == "AEGIS" else FieldOperations.LABELS[waiting.code].to_lower()
			if _reserve(label, waiting.price, waiting.minimum):
				return true
	for route: Dictionary in _ops.convoys.routes:
		if route.buyer.is_empty() and _ops.convoys._hold(route) == "CR RESERVE":
			return _reserve("silica imports", ConvoyFleet.FREIGHT, 0)
	if ai.enabled.repair and ai.tier == 3 and ai.standing.reserve > FieldAdvisor.RESERVE and ai._repair_delay <= 0.0:
		var repair: BuildingBase = ai._damaged(true, true)
		if repair:
			return _reserve("base repairs", _ops.grid.repair_cost(repair), FieldAdvisor.RESERVE)
	return false


func _raids(ai: FieldAdvisor, guards: int) -> void:
	var war: CombatUnitAI = _ops.battle
	if not ai.autoplay or _ops.game.goal != 0 or war.peace_left() > 0.0 or ai.pilot._raid > 0.0:
		return
	if war.rivals.is_empty() or _ops.units.any(func(bot: UnitBase) -> bool: return bot.faction.is_empty() and not bot.target.is_empty()):
		return
	if ai.pilot._all_excluded():
		_show("Allow a raid target in Orders", "All remaining hostile cores are excluded.", 3)
		return
	if ai.priorities.aggression == 0:
		for ip: String in war.rivals:
			if not Commanders.peaceful("", ip) and not war.rivals[ip].looted and not ai.standing.avoids(ip):
				_show("Enable Aggression for raids", "Full Auto cannot claim hostile cores.", KEY_I)
				return
		return
	if guards == 0 and ai.priorities.defense < 3:
		return
	var target: String = ai.pilot._objective()
	if target.is_empty():
		return
	var force: Array[UnitBase] = []
	var shortage: Dictionary = {}
	ai.pilot.raid_reason(target, force, shortage)
	if shortage.is_empty():
		return
	var spare: int = force.size() + shortage.assigned - shortage.minimum
	if spare < 0:
		return
	if guards > spare and ai.priorities.defense - 1 > spare:
		_show("Free more fighters for raids", "Train more or lower guard quotas and Defense.", 3)
	elif guards > spare:
		_show("Reduce base guards for raids", "Keep at most %d guards or train fighters." % spare, 3)
	else:
		_show("Lower Defense for raids", "Your reserve leaves too few raiders.", KEY_I)


func refresh() -> void:
	reset()
	var ai: FieldAdvisor = _ops.advisor
	if ai.paused or _ops.battle.won:
		return
	var d: SignalDefense = _ops.defense
	if d.auto_guard and (d.warning > 0 or d.outage > 5.0) and d.response().is_empty():
		_show("Review cyber defense", "Check Defense and your credit reserve.", 6)
		return
	if not _ops.signals.pilot.suggestion.is_empty():
		_show("Review AEGIS intercept", "Approve or skip this tape in OPS [6].", 6)
		return
	if _spending(ai):
		return
	for kind: String in ai.plans.pending:
		if ai.plans.active(kind) and ai.standing.requires(kind):
			var plan: Dictionary = ai.plans.pending[kind]
			var label: String = "raid" if kind == "raid" else "trade route"
			if plan.code != "":
				label = FieldOperations.LABELS[plan.code].to_lower()
			_show("Review " + label + " request", "Your approval is required in Plans.", 2)
			return
	var guards: int = ai.standing.guard_target()
	if not ai.enabled.defense:
		for base: BuildingBase in _ops.grid.buildings:
			if base.remaining <= 0.0 and base.hp > 0 and ai.standing.guards(base) > 0:
				_show("Enable Defense to station guards", "Guard quotas are inactive with Defense off.", KEY_I)
				return
	_raids(ai, guards)
	if key != -1 or guards == 0:
		return
	var available: int = 0
	for bot: UnitBase in _ops.units:
		if ai.garrisons.assigned(bot) or (ai._idle(bot) and bot.hp >= bot.maximum * 0.45):
			available += 1
	for order: Dictionary in _ops.orders:
		if order.code in UnitBase.FIGHTERS:
			available += 1
	if available < guards:
		_show("Train fighters or reduce guards", "%d of %d guard positions unfilled." % [guards - available, guards], 3)
