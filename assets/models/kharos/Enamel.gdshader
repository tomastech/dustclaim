shader_type spatial;

uniform sampler2D palette : source_color, filter_nearest;
uniform vec2 turns;
uniform float loss;
uniform int load_count;
uniform bool live;
uniform float ignition;
uniform sampler2D grain_map : filter_linear_mipmap, repeat_enable;
uniform vec3 hotspot;

varying vec3 panel;

void vertex() {
	panel = VERTEX;
	if (UV2.x > 0.0) {
		float a = TAU * (VERTEX.x < 0.0 ? turns.x : turns.y);
		mat2 roll = mat2(vec2(cos(a), -sin(a)), vec2(sin(a), cos(a)));
		VERTEX.yz = UV2 + roll * (VERTEX.yz - UV2);
		NORMAL.yz = roll * NORMAL.yz;
	} else if (UV2.x < 0.0 && UV2.y > float(load_count)) {
		VERTEX = vec3(0.0, 1.33, 0.7);
	}
}

void fragment() {
	vec3 base = texture(palette, UV).rgb * COLOR.rgb;
	int stripe = int(floor(UV.x * 16.0));
	bool lamp = stripe == 10 && UV2.x >= 0.0;
	bool steel = stripe == 2 || stripe == 3;
	ROUGHNESS = stripe < 2 ? 0.98 : (steel ? 0.55 : 0.81);
	METALLIC = steel ? 0.33 : 0.0;
	if (UV2.x < 0.0) {
		ROUGHNESS = 0.32;
	} else if (lamp) {
		base *= live ? 1.0 - 0.70 * loss : 0.14;
		EMISSION = base * (live ? 0.11 + 0.65 * ignition : 0.0);
	} else if (loss > 0.0 && COLOR.a > 0.0 && UV2.x == 0.0) {
		vec2 grain = floor((panel.xz + panel.y * vec2(0.73, 1.3)) * 7.0);
		vec3 noise = fract(grain.xyx * vec3(0.107, 0.103, 0.097));
		noise += dot(noise, noise.yzx + 31.7);
		float edge = fract((noise.x + noise.y) * noise.z);
		float wear = loss * COLOR.a * (0.78 + 0.44 * edge);
		if (hotspot.y > 0.0) {
			vec2 local = panel.xz + panel.y * vec2(0.43, -0.65);
			float grit = texture(grain_map, local * 0.29).r;
			float stain = texture(grain_map, local * 0.095).r;
			float soot = 1.0 - smoothstep(0.35, 2.45, length(panel - hotspot) + 1.1 * (stain - 0.5));
			wear = loss * COLOR.a * (0.74 + 0.53 * grit + soot * 1.48);
			base *= 1.0 - 0.51 * soot * smoothstep(0.15, 0.63, wear);
		}
		base = mix(base, vec3(0.11, 0.086, 0.08), smoothstep(0.06, 0.78, wear));
		float chip = smoothstep(0.59, 0.8, wear) * smoothstep(0.73, 0.97, edge);
		base += chip * vec3(0.38, 0.36, 0.32);
		ROUGHNESS = mix(0.97, 0.51, chip);
	}
	ALBEDO = base;
}
