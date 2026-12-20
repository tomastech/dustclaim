class_name SilicaTrim
extends RefCounted

static var _material: StandardMaterial3D


static func material() -> StandardMaterial3D:
	if _material == null:
		_material = StandardMaterial3D.new()
		_material.albedo_texture = preload("res://assets/textures/trim_palette.png")
		_material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		_material.vertex_color_use_as_albedo = true
		_material.vertex_color_is_srgb = true
	return _material


static func weathered() -> ShaderMaterial:
	var skin: ShaderMaterial = ShaderMaterial.new()
	skin.shader = preload("res://scripts/world/Vehicle.gdshader")
	skin.set_shader_parameter("palette", material().albedo_texture)
	skin.set_shader_parameter("grain_map", KharosTerrain._grain)
	skin.set_shader_parameter("fault_map", KharosTerrain._joints)
	return skin


static func apply(part: MeshInstance3D, swatch: int, tint: Color = Color.WHITE) -> void:
	part.mesh = paint(part.mesh, swatch, tint)
	part.material_override = material()


static func paint(mesh: Mesh, swatch: int, tint: Color = Color.WHITE) -> ArrayMesh:
	var arrays: Array = mesh.surface_get_arrays(0)
	var uvs: PackedVector2Array = PackedVector2Array()
	uvs.resize(arrays[Mesh.ARRAY_VERTEX].size())
	uvs.fill(Vector2((swatch + 0.5) / 16.0, 0.5))
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	var colors: PackedColorArray = []
	colors.resize(uvs.size())
	colors.fill(tint)
	arrays[Mesh.ARRAY_COLOR] = colors
	var painted: ArrayMesh = ArrayMesh.new()
	painted.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return painted


static func merge(parent: Node3D) -> void:
	var surface: SurfaceTool = SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var count: int = 0
	for part: Node in parent.get_children():
		if part is MeshInstance3D and part.material_override == material():
			surface.append_from(part.mesh, 0, part.transform)
			parent.remove_child(part)
			part.free()
			count += 1
	if count > 0:
		var batch: MeshInstance3D = MeshInstance3D.new()
		batch.mesh = surface.commit()
		batch.material_override = material()
		parent.add_child(batch)
