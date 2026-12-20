class_name KharosModels
extends Node3D

const Rig = preload("res://assets/models/kharos/Foundry.gd")
const SLOTS := [Vector2(-4.3, -4.5), Vector2(4.3, -4.5), Vector2(-6.7, 4), Vector2(0, 4), Vector2(6.7, 4)]
var fleet: Array[Rig] = []
var camera: Camera3D
var low: Dictionary = {}


func _build(detail: bool, faction: int) -> void:
	for rig: Rig in fleet:
		rig.free()
	fleet.clear()
	for i: int in SLOTS.size():
		var rig := Rig.new()
		rig.model_name = Rig.BUDGET.keys()[i]
		rig.simplified = detail
		rig.team = faction
		rig.position = Vector3(SLOTS[i].x, 0, SLOTS[i].y)
		rig.rotation.y = -0.65 if i >= 2 else -0.13
		add_child(rig)
		fleet.append(rig)
		var total := 0
		var parts := rig.find_children("*", "MeshInstance3D", true, false)
		assert(parts.size() == 2 and rig.has_node("Hit"))
		var bounds := AABB()
		for mesh: MeshInstance3D in parts:
			assert(mesh.mesh.get_surface_count() == 1 and mesh.material_override == rig.skin)
			total += mesh.mesh.get_faces().size() / 3
			var local := rig.global_transform.affine_inverse() * mesh.global_transform
			bounds = bounds.merge(local * mesh.mesh.get_aabb())
		print(rig.model_name, " reduced ", detail, " triangles ", total, " size ", bounds.size)
		assert(total <= Rig.BUDGET[rig.model_name])
		if detail:
			assert(total < low[rig.model_name])
		else:
			low[rig.model_name] = total
		var origin := rig.transform
		var at_rest := rig._mount.transform
		rig.pose(0.45, 0.19, 0.41, true, Vector2(0.2, 0.7))
		assert(rig.transform == origin and rig._mount.transform != at_rest)
		assert(rig.skin.get_shader_parameter("load_count") == 3)
		assert(is_equal_approx(rig.skin.get_shader_parameter("loss"), 0.81))
		if i >= 3:
			for side: int in [-1, 1]:
				var aim := rig.to_global(Vector3(side * 9, 6, 8))
				rig.fire_at(aim)
				rig.pose(0.5, 1, 0, true)
				var marker: Marker3D = rig._mount.get_node("Discharge" if i == 4 else ("Port" if rig._barrel < 0 else "Starboard"))
				assert(marker.global_position.is_equal_approx(rig.muzzle()))
				assert(marker.global_position.direction_to(aim).dot(-marker.global_basis.z) > 0.999)
			rig._mount.rotation = Vector3.ZERO
		rig.pose(0, 1, 0, false)
		assert(rig._mount.transform.is_equal_approx(at_rest))
		assert(rig.skin.get_shader_parameter("turns") == Vector2.ZERO)
		assert(rig.skin.get_shader_parameter("loss") == 0.0)
	fleet[0].pose(0.5, 0.19, 0.0, false)
	assert(fleet[0]._mount.rotation.x == 0.0 and fleet[1].skin.get_shader_parameter("loss") == 0.0)


func _light() -> void:
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-36, -50, 0)
	sun.light_energy = 0.72
	sun.light_color = Color(1, 0.85, 0.68)
	sun.light_specular = 0.42
	sun.shadow_enabled = true
	sun.shadow_bias = 0.075
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 145.0
	add_child(sun)
	var dusk := Environment.new()
	dusk.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	dusk.ambient_light_color = Color(0.73, 0.8, 0.98)
	dusk.ambient_light_energy = 0.38
	var ground := MeshInstance3D.new()
	var slab := PlaneMesh.new()
	slab.size = Vector2.ONE * 200
	ground.mesh = slab
	var sand := StandardMaterial3D.new()
	sand.albedo_color = Color("925530")
	sand.roughness = 1.0
	ground.material_override = sand
	add_child(ground)
	camera = Camera3D.new()
	camera.environment = dusk
	camera.far = 146.0
	camera.near = 1.0
	add_child(camera)
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL


func _view(size: float, yaw: float) -> void:
	camera.size = size
	camera.rotation = Vector3(deg_to_rad(-42), yaw, 0)
	camera.position = Vector3.UP * 1.9 + camera.basis.z * 68.0

func _still(key: String) -> void:
	for i: int in 2:
		await RenderingServer.frame_post_draw
	var pic := get_viewport().get_texture().get_image()
	assert(pic.save_png("user://" + key + ".png") == OK)


func _capture() -> void:
	_light()
	for style: String in ["Active", "Worn", "Reduced", "Rival"]:
		if style in ["Reduced", "Rival"]:
			_build(style == "Reduced", 3 if style == "Rival" else 0)
		for rig: Rig in fleet:
			rig.pose(0.0, 0.19 if style == "Worn" else 1.0, 1.0, false)
		for yaw: int in 2:
			for z: int in [17, 34, 86]:
				_view(z, yaw * PI)
				await _still("%s-%d-%d" % [style, yaw, z])
	_build(false, 0)
	for speed: int in [1, 4]:
		for move: bool in [true, false]:
			if "--orbit" in OS.get_cmdline_user_args() and (speed != 1 or not move):
				continue
			for i: int in range(0, 360, speed):
				var t := i / 30.0
				if "--orbit" in OS.get_cmdline_user_args():
					_view(17.0, TAU * smoothstep(0.0, 12.0, t))
				else:
					_view(34.0, PI)
				var load_fraction := clampf((t - 1.0) / 3.0, 0.0, 1.0) if t < 5.0 else 0.0
				for n: int in fleet.size():
					var rig := fleet[n]
					var phase := [clampf((t - 5) / 0.8, 0, 1), fposmod(maxf(t - 0.8, 0.0) / 2.04, 1.0), fposmod(t / 0.8, 1.0) if t < 4 else 0.0, clampf((t - 6.8) / 0.22, 0, 1), clampf((t - 7.6) / 0.42, 0, 1)]
					rig.pose(phase[n], 0.19 if t >= 8.0 and t < 10.5 else 1.0, load_fraction, move, Vector2.ZERO, t >= 0.8 or n >= 2)
				await RenderingServer.frame_post_draw
				var picture := get_viewport().get_texture().get_image()
				assert(picture.save_jpg("user://Run-%d-%d-%03d.jpg" % [speed, int(move), i / speed], 0.96) == OK)
	print("Plates in ", OS.get_user_data_dir())


func _ready() -> void:
	AudioSynth.muted = true
	for stem: AudioStreamPlayer in AudioSynth._score:
		stem.stop()
	_build(false, 0)
	_build(true, 0)
	_build(false, 0)
	if "--capture" in OS.get_cmdline_user_args():
		await _capture()
		await get_tree().process_frame
	print("Five Kharos rigs, reduced meshes, sockets, recoil, power and wear checks passed")
	get_tree().quit(0)
