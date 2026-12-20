shader_type spatial;
render_mode unshaded, fog_disabled, depth_test_disabled, depth_draw_never, cull_disabled;

uniform sampler2D control_map : filter_linear, repeat_disable;
uniform sampler2D control_extra : filter_linear, repeat_disable;
uniform bool extra_control = false;
uniform vec3 banners[8];
uniform bool show_control = true;
uniform vec2 wind_offset = vec2(0.0);
uniform vec3 ink_tint;
varying vec2 haze_plane;
uniform sampler2D survey : filter_linear, repeat_disable;
uniform sampler2D depth_map : hint_depth_texture, filter_nearest, repeat_disable;
uniform sampler2D field_color : hint_screen_texture, filter_nearest, repeat_disable;

float grain(vec2 p) {
	vec3 a = fract(p.xyx * vec3(0.1031, 0.1030, 0.0973));
	a += dot(a, a.yzx + 33.33);
	return fract((a.x + a.y) * a.z);
}

float mist(vec2 p) {
	vec2 i = floor(p);
	vec2 f = smoothstep(vec2(0.0), vec2(1.0), fract(p));
	return mix(mix(grain(i), grain(i + vec2(1, 0)), f.x),
		mix(grain(i + vec2(0, 1)), grain(i + vec2(1, 1)), f.x), f.y);
}

void vertex() {
	POSITION = vec4(VERTEX.xy, 1.0, 1.0);
	// Orthographic rays meet a single plane, independent of hidden terrain and units.
	vec4 world = INV_VIEW_MATRIX * (INV_PROJECTION_MATRIX * vec4(VERTEX.xy, 0.0, 1.0));
	vec3 ray = INV_VIEW_MATRIX[2].xyz;
	haze_plane = (world.xz - ray.xz * (world.y / ray.y)) / world.w;
}

void fragment() {
	float depth = texture(depth_map, SCREEN_UV).x;
	vec3 ndc = vec3(SCREEN_UV * 2.0 - 1.0, OUTPUT_IS_SRGB ? depth * 2.0 - 1.0 : depth);
	vec4 point = INV_VIEW_MATRIX * (INV_PROJECTION_MATRIX * vec4(ndc, 1.0));
	vec2 ground = point.xz / point.w;
	vec2 drift = (ground - wind_offset) * 0.091;
	float cloud = mist(drift) * 0.68 + mist(drift * 2.65 + 4.2) * 0.32;
	float width = float(textureSize(survey, 0).x) * 2.0;
	vec2 uv = (ground + (cloud - 0.5) * vec2(2.6, -1.9)) / width + 0.5;
	// Bilinear taps soften the exact cell mask without re-blurring every sensor on the CPU.
	vec2 spread = vec2(1.728 / width);
	float shade = 0.2 * (texture(survey, uv).a + texture(survey, uv + spread).a + texture(survey, uv - spread).a
		+ texture(survey, uv + vec2(spread.x, -spread.y)).a + texture(survey, uv + vec2(-spread.x, spread.y)).a);
	shade = max(shade, smoothstep(width * 0.5 - 1.0, width * 0.5 + 8.0, max(abs(ground.x), abs(ground.y))));
	vec3 sand = texture(field_color, SCREEN_UV).rgb;
	float light = dot(sand, vec3(0.26, 0.63, 0.11));
	vec3 chart = mix(sand * 0.72, vec3(0.08, 0.052, 0.045) + light * vec3(0.69, 0.52, 0.39), 0.83);
	vec3 ink = vec3(0.0);
	if (shade > 0.49) {
		vec2 p = (haze_plane - wind_offset) * 0.091;
		float haze = mist(p) * 0.68 + mist(p * 2.65 + 4.2) * 0.32;
		ink = 0.012 + ink_tint * (0.036 + haze * 0.176);
	}
	float fog = smoothstep(0.04, 0.67, shade);
	vec3 cover = mix(chart, ink, smoothstep(0.49, 0.96, shade));
	if (show_control && fog < 0.99 && point.y / point.w < 1.05) {
		vec2 control_uv = ground / width + 0.5;
		vec4 field = texture(control_map, control_uv) * (255.0 / 14.0);
		vec4 distant = vec4(0.0);
		if (extra_control) {
			distant = texture(control_extra, control_uv) * (255.0 / 14.0);
		}
		vec4 values = max(field, distant);
		float lead = max(max(values.r, values.g), max(values.b, values.a));
		vec4 runner = min(field, distant);
		float next = max(max(runner.r, runner.g), max(runner.b, runner.a));
		next = max(next, max(min(values.r, values.g), min(values.b, values.a)));
		next = max(next, min(max(values.r, values.g), max(values.b, values.a)));
		float edge = min(lead - 2.0, (lead - next) * 0.5);
		int slot = lead == values.r ? 0 : (lead == values.g ? 1 : (lead == values.b ? 2 : 3));
		if (field[slot] < lead) {
			slot += 4;
		}
		vec3 team = banners[slot];
		float feather = clamp(fwidth(edge), 0.045, 0.12);
		float line = 1.0 - smoothstep(0.045, 0.045 + feather, abs(edge));
		float band = smoothstep(-0.02, 0.14, edge) * (1.0 - smoothstep(0.28, 1.16, edge));
		float hatch = smoothstep(0.62, 0.76, sin((ground.x + ground.y) * 5.0));
		float fill = 0.075 * smoothstep(0.04, 0.5, edge) + band * (0.13 + hatch * 0.26);
		vec3 ground_tint = mix(mix(sand, team, fill), team, line * 0.94);
		cover = mix(ground_tint, cover, fog);
		fog = 1.0;
	}
	ALBEDO = cover;
	ALPHA = fog;
}
