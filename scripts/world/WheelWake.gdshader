shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, fog_disabled;

uniform sampler2D grain_map : repeat_enable, filter_linear_mipmap;
varying flat vec4 soil;
varying flat vec2 phase;

void vertex() {
	soil = INSTANCE_CUSTOM;
	phase = MODEL_MATRIX[3].xz * 0.09;
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float cloud = texture(grain_map, p * 0.09 + phase).r;
	float grit = texture(grain_map, p * 0.38 - phase.yx).r;
	float radius = dot(p, p);
	float density = 1.0 - smoothstep(0.02, 0.95, radius + 0.33 - cloud * 0.52 - grit * 0.22);
	ALBEDO = soil.rgb * (0.74 + cloud * 0.39 + grit * 0.17);
	ALPHA = soil.a * density * max(0.0, 1.0 - radius);
}
