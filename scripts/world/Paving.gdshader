shader_type spatial;
render_mode diffuse_lambert;

uniform sampler2D trim : source_color, filter_nearest;
uniform sampler2D history_map : filter_linear, repeat_disable;
uniform sampler2D grain_map : filter_linear_mipmap, repeat_enable;
uniform sampler2D fault_map : filter_linear_mipmap, repeat_enable;
uniform float span;
uniform bool survey;
varying vec2 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

void fragment() {
	vec2 cell = abs(fract(0.5 * (world + 1.0)) - 0.5) * 2.0;
	float border = max(cell.x, cell.y);
	float blur = clamp(length(fwidth(world)), 0.01, 0.25);
	vec3 marks = texture(history_map, world / span + 0.5).rgb;
	float ash = marks.b;
	float dust = texture(grain_map, world * 0.071).r - 0.5;
	float grit = texture(grain_map, world * 0.43).r - 0.5;
	float joint = texture(fault_map, world * 0.061 + dust * 0.009).r;
	float fleck = texture(fault_map, world.yx * 0.15).r;
	float heat = smoothstep(0.0, 0.14, ash) * clamp(ash + dust * 0.47 + grit * 0.30, 0.0, 1.0);
	float chip = heat * (1.0 - smoothstep(0.1, 0.52, fleck));
	float seam = smoothstep(0.964 - blur, 0.995 + blur * 0.5, border + chip * 0.2);
	float bevel = smoothstep(0.85, 0.96, border) * (1.0 - seam);
	float fracture = (1.0 - smoothstep(0.04, 0.09 + blur, joint)) * smoothstep(0.07, 0.36, heat);
	vec3 slab = texture(trim, UV).rgb * (0.90 + dust * 0.13 + grit * 0.13 + bevel * 0.14);
	if (survey) {
		// Inset brass registration marks on the paid deck. Ash paints over the inlay.
		float detail = 1.0 - smoothstep(0.06, 0.18, blur);
		float toe = smoothstep(0.37 - blur, 0.40 + blur, min(cell.x, cell.y));
		float band = 1.0 - smoothstep(0.10, 0.135 + blur, abs(border - 0.76));
		float pin = 1.0 - smoothstep(0.035, 0.065 + blur, abs(border - 0.76));
		slab = mix(slab, mix(vec3(0.084, 0.079, 0.063), vec3(0.91, 0.70, 0.35), pin),
			band * toe * detail * smoothstep(0.21, 0.36, marks.r));
	}
	vec3 burnt = mix(vec3(0.41, 0.32, 0.25), vec3(0.14, 0.135, 0.14), smoothstep(0.15, 0.65, heat));
	burnt += grit * 0.21 + chip * 0.13;
	vec3 face = mix(slab, burnt, smoothstep(0.025, 0.50, heat));
	ALBEDO = face * (1.0 - 0.58 * max(seam, fracture));
	ROUGHNESS = 0.76 + 0.23 * heat;
}
