class_name KharosBattery
extends "res://assets/models/kharos/Foundry.gd"


func _ready() -> void:
	set_process(false)
	prepare()
	skin = null
	var key := model_name + str(team)
	if _batteries.has(key):
		hull = _batteries[key][0]
		gun_mesh = _batteries[key][1]
		_weapon(_batteries[key][2])
		return
	_mount = self
	_battery(model_name == "BastionTank")
	for node: Node3D in [self, _mount]:
		Trim.merge(node)
		_finish_surface(node)
	_pivots.clear()
	hull = _take_mesh(self)
	gun_mesh = _take_mesh(_mount)
	_batteries[key] = [hull, gun_mesh, _bearing]
