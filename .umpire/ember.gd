class_name EmberSheet
extends SceneTree

const SIZE: int = 128
const DESTINATION: String = "res://assets/textures/embers.png"


func _initialize() -> void:
	_bake.call_deferred()


func _bake() -> void:
	for stem: AudioStreamPlayer in root.get_node("AudioSynth")._score:
		stem.stop()
	# Use the field's own seamless grain offline. Combat never reads back a texture.
	var terrain: Node = load("res://scripts/world/KharosTerrain.gd").new()
	root.add_child(terrain)
	var grain: Image = terrain._grain.get_image()
	var sheet: Image = Image.create(SIZE * 2, SIZE * 2, false, Image.FORMAT_RGBA8)
	for y: int in sheet.get_height():
		for x: int in sheet.get_width():
			var offset: Vector2 = (Vector2(x % SIZE, y % SIZE) + Vector2.ONE * 0.5) / (SIZE * 0.5) - Vector2.ONE
			var radius: float = offset.length()
			if radius >= 1.0:
				continue
			var swirl: float = grain.get_pixel(x, y).r - 0.5
			var grain_x: int = (2 * x + roundi(14.0 * swirl)) & 255
			var grain_y: int = (2 * y + roundi(18.0 * swirl) + 71) & 255
			var grit: float = grain.get_pixel(grain_x, grain_y).r - 0.5
			var heat: float = 0.90 - radius * 1.18 + swirl * 1.18 + grit * 0.66
			var hue: Color = Color("b12a11").lerp(Color("ff8416"), smoothstep(0.08, 0.41, heat))
			hue = hue.lerp(Color("ffec94"), smoothstep(0.37, 0.69, heat))
			hue = hue.lerp(Color("fffbe0"), smoothstep(0.63, 0.98, heat))
			hue.a = smoothstep(0.02, 0.23, heat) * (1.0 - smoothstep(0.79, 0.99, radius))
			sheet.set_pixel(x, y, hue)
	await process_frame
	quit(sheet.save_png(DESTINATION))
