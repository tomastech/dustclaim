class_name FieldMeshBake
extends SceneTree

const PLANTS: Array[String] = ["GeothermalTap", "SilicaRefinery", "RadarArray", "BotFoundry", "PulseTurret"]
var models: GDScript
var frames: Dictionary = {}


func _initialize() -> void:
	_bake.call_deferred()


func _model(code: String, team: int, vehicle: bool = false, catalog: SubViewport = null) -> void:
	var rig: Variant = models.new()
	rig.model_name = code
	rig.team = team
	rig.instanced = vehicle
	if catalog:
		catalog.add_child(rig)
	var key: String = code + str(team)
	rig._generate(key)
	if vehicle:
		assert(rig.hull and models._hulls.has(key))
	else:
		var frame: Dictionary = {"body": models._take_mesh(rig)}
		assert(frame.body)
		if rig._turret_head:
			frame.weapon = rig._bearing
		if rig._joint:
			frame.joint = rig._joint.transform
			if rig._mount != rig._joint:
				frame.inner = rig._mount.transform
		if rig._mount != rig:
			frame.moving = models._take_mesh(rig._mount)
			assert(frame.moving)
		frames[("catalog_" if catalog else "") + key] = frame
		if not catalog and code in PLANTS:
			var kit: Array[Mesh] = rig.kit()
			assert(kit.size() == models.SEATS.size())
	rig.free()


func _matches(saved: Variant, made: Variant) -> bool:
	if typeof(saved) != typeof(made):
		return false
	if made is Mesh:
		if not saved is Mesh or saved.get_surface_count() != made.get_surface_count():
			return false
		for i: int in made.get_surface_count():
			if saved.surface_get_arrays(i) != made.surface_get_arrays(i):
				return false
		return true
	if made is Dictionary or made is Array:
		if saved.size() != made.size():
			return false
		for i: Variant in (made.keys() if made is Dictionary else range(made.size())):
			if (made is Dictionary and not saved.has(i)) or not _matches(saved[i], made[i]):
				printerr("Different Kharos model data at ", i)
				return false
		return true
	return saved == made


func _kharos() -> Error:
	var foundry: GDScript = load("res://assets/models/kharos/Foundry.gd")
	var weapon: GDScript = load("res://assets/models/kharos/Battery.gd")
	foundry._packed = true
	var kits: Dictionary = {}
	for team: int in 10:
		for code: String in foundry.BUDGET:
			var machine: bool = code in ["GeothermalTap", "SilicaRefinery"]
			if machine and team >= 3:
				continue
			var gun: bool = code in ["BastionTank", "VanguardRover"]
			var rig: Variant = weapon.new() if gun else foundry.new()
			rig.model_name = code
			rig.team = team
			rig.instanced = true
			rig.field_machine = machine
			if code == "CrawlerHarvester":
				rig.field_crawler(team)
			else:
				root.add_child(rig)
				if machine:
					kits[foundry.resource_path + code + str(team)] = rig.kit()
			rig.free()
	if kits.size() != 6 or foundry._machines.size() != 6 or foundry._batteries.size() != 20 or foundry._crawlers.size() != 10:
		return FAILED
	var bank := Resource.new()
	bank.set_meta("machines", foundry._machines)
	bank.set_meta("guns", foundry._batteries)
	bank.set_meta("crawlers", foundry._crawlers)
	bank.set_meta("kits", kits)
	print("Kharos IV / 6 workplaces, 6 construction kits, 10 crawlers and 20 batteries")
	if "--check" in OS.get_cmdline_user_args():
		var saved: Resource = load(foundry.BANK)
		for key: StringName in bank.get_meta_list():
			if not _matches(saved.get_meta(key), bank.get_meta(key)):
				return FAILED
		print("Kharos IV packed surface arrays and pivots match the procedural rigs")
		return OK
	return ResourceSaver.save(bank, foundry.BANK, ResourceSaver.FLAG_COMPRESS)


func _bake() -> void:
	if "--kharos" in OS.get_cmdline_user_args():
		quit(_kharos())
		return
	# A detached viewport reproduces the brighter catalog lighting without running _ready.
	var catalog: SubViewport = SubViewport.new()
	models = load("res://scripts/world/RelayModels.gd")
	var interface_script: GDScript = load("res://scripts/world/FieldHUD.gd")
	for code: String in PLANTS + interface_script.BOTS + ["CommandCore", "ConcreteSlab"]:
		_model(code, 0, false, catalog)
	catalog.free()
	for code: String in ["Sundial", "Mesa", "ColdStorage", "PrecursorVault", "SurveyCache", "ConcreteSlab"]:
		_model(code, 0)
	for team: int in 10:
		for code: String in PLANTS:
			_model(code, team)
		if team < 3:
			_model("CommandCore", team)
			_model("SkyCraneDrone", team)
		else:
			_model("RivalCore", team)
			_model("HostileTurret", team)
		for code: String in ["CrawlerHarvester", "SpectreSaboteur", "KestrelScout", "BastionTank", "VanguardRover" if team < 3 else "HostileRover"]:
			_model(code, team, true)
	if frames.size() < 89 or models._hulls.size() != 50 or models._kits.size() != 50 or not models.scoop_mesh:
		quit(1)
		return
	var bank: Resource = Resource.new()
	bank.set_meta("frames", frames)
	bank.set_meta("hulls", models._hulls)
	bank.set_meta("kits", models._kits)
	bank.set_meta("scoop", models.scoop_mesh)
	var result: Error = ResourceSaver.save(bank, models.LIBRARY, ResourceSaver.FLAG_COMPRESS)
	if result == OK:
		print("Baked ", frames.size(), " models, ", models._hulls.size(), " hulls and ", models._kits.size(), " kits.")
	quit(result)
