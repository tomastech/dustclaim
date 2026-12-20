class_name BuildingBase
extends StaticBody3D

const Models = preload("res://scripts/world/RelayModels.gd")
const Foundry = preload("res://assets/models/kharos/Foundry.gd")

var code: String = "CommandCore"
var cell: Vector2i
var world_pos: Vector2
var hp: float = 3000.0
var max_hp: float
var remaining: float = 0.0
var powered: bool = false
var unstable: bool = false
var outpost: bool = false
var rally: Vector2 = Vector2.INF
var model: Models
var _breaker: Node3D
var _dark: ShaderMaterial


func _ready() -> void:
	max_hp = float(GameState.units_buildings.buildings[code].max_hp)
	var core: bool = code == "CommandCore"
	var size_m: Vector3 = Vector3(10, 5, 10) if core else Vector3(6, 3.8, 6)
	var shape: BoxShape3D = BoxShape3D.new()
	shape.size = size_m
	$CollisionShape3D.shape = shape
	$CollisionShape3D.position.y = size_m.y * 0.5
	if FieldOperations.kharos() and code in ["SilicaRefinery", "GeothermalTap"] and not ResourceLoader.exists("res://assets/models/%s.glb" % code):
		var machine := Foundry.new()
		machine.field_machine = true
		model = machine
	else:
		model = Models.new()
	model.name = code
	model.model_name = code
	model.team = CommandParser.FACTIONS.find(GameState.syndicate)
	add_child(model)
	refresh()


func hp_percent() -> int:
	if hp >= max_hp or hp <= 0.0:
		return 100 if hp > 0 else 0
	return clampi(roundi(hp * 100.0 / max_hp), 1, 99)


func build_progress() -> float:
	return 1.0 - remaining / float(GameState.units_buildings.buildings[code].build_seconds)


func build_text() -> String:
	var percent: int = clampi(floori(build_progress() * 100.0 + 0.0001), 0, 99)
	return "%d%% / %d s" % [percent, maxi(1, ceili(remaining - 0.000001))]


func refresh() -> void:
	model.integrity(hp / max_hp)
	if FieldOperations.kharos():
		model.line_power(powered)
		if code in ["PulseTurret", "RadarArray"]:
			var offline := remaining <= 0.0 and (not powered or GameState.power_mw < 0)
			_switch(offline)
	model.process_mode = Node.PROCESS_MODE_INHERIT if powered else Node.PROCESS_MODE_DISABLED


func _switch(offline: bool) -> void:
	if not offline and (not _breaker or not _breaker.visible):
		return
	if not _breaker:
		_breaker = Models.open_breaker()
		_breaker.position.y = 4.25 if code == "PulseTurret" else 6.7
		_breaker.hide()
		add_child(_breaker)
		_dark = ShaderMaterial.new()
		_dark.shader = preload("res://assets/models/kharos/Enamel.gdshader")
		_dark.set_shader_parameter("palette", SilicaTrim.material().albedo_texture)
	if offline:
		_dark.set_shader_parameter("loss", 1.0 - hp / max_hp)
	if _breaker.visible != offline:
		_breaker.visible = offline
		for part: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
			part.material_override = _dark if offline else (model._wear if model._wear else SilicaTrim.material())
