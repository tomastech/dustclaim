shader_type spatial;

uniform sampler2D palette : source_color, filter_nearest;
uniform sampler2D grain_map : filter_linear_mipmap, repeat_enable;
uniform sampler2D fault_map : filter_linear_mipmap, repeat_enable;

uniform vec2 structure = vec2(0.0);

varying vec3 panel;
varying flat vec2 wear;
varying float strike;

void vertex() {
	panel = VERTEX;
	wear = structure.x > 0.0 ? structure : INSTANCE_CUSTOM.ba;
	strike = 0.0;
	// Wheel travel occupies only the fractional turns. A struck Kharos
	// hull carries its exposed side and heat in the whole turns.
	if (structure.x == 0.0 && INSTANCE_CUSTOM.g >= 2.0) {
		float angle = floor(INSTANCE_CUSTOM.r) * (TAU / 16.0);
		vec2 face = vec2(cos(angle), sin(angle));
		float side = dot(face, VERTEX.xz);
		float edge = abs(dot(vec2(-face.y, face.x), VERTEX.xz));
		strike = smoothstep(0.28, 1.28, side) * (1.0 - smoothstep(0.56, 1.55, edge))
				* (floor(INSTANCE_CUSTOM.g) - 1.0) * 0.125;
	}
	// Match SilicaTrim.vertex_color_is_srgb on linear rendering backends.
	if (!OUTPUT_IS_SRGB) {
		COLOR.rgb = mix(COLOR.rgb / 12.92, pow((COLOR.rgb + vec3(0.055)) / 1.055, vec3(2.4)),
				step(vec3(0.04045), COLOR.rgb));
	}
	// UV2 stores the wheel's local Y/Z centre. Unmarked bodywork stays rigid.
	if (structure.x == 0.0 && UV2.x > 0.0) {
		float phase = VERTEX.x < 0.0 ? INSTANCE_CUSTOM.r : INSTANCE_CUSTOM.g;
		float a = fract(phase) * TAU;
		mat2 roll = mat2(vec2(cos(a), -sin(a)), vec2(sin(a), cos(a)));
		VERTEX.yz = UV2 + roll * (VERTEX.yz - UV2);
		NORMAL.yz = roll * NORMAL.yz;
		wear.x = 0.0;
		strike = 0.0;
	}
}

void fragment() {
	vec3 paint = texture(palette, UV).rgb * COLOR.rgb;
	ALBEDO = paint;
	ROUGHNESS = 1.0;
	if (structure.x > 0.0 && UV.x > 0.625 && UV.x < 0.6875) {
		ALBEDO *= 1.0 - 0.72 * smoothstep(0.25, 0.95, wear.x);
	}
	if (wear.x > 0.0 && UV.x > 0.125 && UV.x < 0.625) {
		vec2 p = panel.xz + panel.y * vec2(0.31, -0.42);
		if (structure.x > 0.0) {
			p *= 0.54;
		}
		vec2 grain_uv = p + vec2(5.1, 13.7) * wear.y;
		float chip = texture(fault_map, grain_uv.yx * 0.21).r;
		float grit = texture(grain_map, grain_uv * vec2(0.43, 0.62)).r;
		float smoke = texture(grain_map, grain_uv * 0.12).r;
		p.x *= wear.y > 0.5 ? -1.0 : 1.0;
		float heat = 1.0 - min(length((p - vec2(-0.37, 0.94)) * vec2(0.63, 0.76)),
				length((p - vec2(1.46, -1.06)) * 1.08));
		float edge = heat + (grit - 0.5) * 0.51 + (smoke - 0.51) * 0.8 +
				(chip - 0.5) * 0.42 - (1.14 - 1.25 * wear.x);
		float soot = smoothstep(-0.28, 0.27, edge);
		float bare = smoothstep(0.22, 0.40, edge);
		// Retain the painted stripe and syndicate colours through the burn.
		float enamel = float(UV.x > 0.3125 || UV.x < 0.25);
		float mask = smoothstep(0.0, 0.43, wear.x) * (1.0 - 0.34 * enamel);
		vec3 scorched = mix(paint, paint * 0.21 + vec3(0.09, 0.041, 0.025), soot);
		vec3 steel = vec3(0.073, 0.071, 0.085) + vec3(0.24, 0.205, 0.168) * grit;
		float glint = smoothstep(0.51, 0.68, grit) * smoothstep(0.07, 0.24, edge) * smoothstep(0.53, 0.71, chip);
		ALBEDO = mix(paint, mix(scorched, steel, bare) + vec3(0.42, 0.36, 0.25) * glint, mask);
		ROUGHNESS = 1.0 - 0.47 * bare * mask;
	}
	if (strike > 0.0 && UV.x < 0.625) {
		EMISSION = vec3(0.94, 0.42, 0.13) * strike * (0.28 + 0.72 * abs(NORMAL.y));
	}
}
