shader_type spatial;
render_mode unshaded, fog_disabled, depth_draw_never, depth_test_disabled;

uniform sampler2D depth_map : hint_depth_texture, filter_nearest, repeat_disable;
uniform sampler2D survey : filter_linear, repeat_disable;
varying flat float roof;
varying flat float turret;

void vertex() {
	roof = INSTANCE_CUSTOM.r;
	turret = INSTANCE_CUSTOM.g;
}

void fragment() {
	float depth = texture(depth_map, SCREEN_UV).x;
	vec3 ndc = vec3(SCREEN_UV * 2.0 - 1.0, OUTPUT_IS_SRGB ? depth * 2.0 - 1.0 : depth);
	vec4 hit = INV_VIEW_MATRIX * (INV_PROJECTION_MATRIX * vec4(ndc, 1.0));
	vec3 surface = hit.xyz / hit.w;
	// Our own turret and overlapping panels are below the combined roof.
	if (surface.y <= roof || depth == 0.0) {
		discard;
	}
	vec2 uv = surface.xz / (float(textureSize(survey, 0).x) * 2.0) + 0.5;
	if (texture(survey, uv).a > 0.08) {
		discard;
	}
	float stripe = step(0.5, fract(FRAGCOORD.y * 0.25));
	ALBEDO = mix(vec3(0.20, 0.91, 0.81), vec3(0.77, 1.0, 0.93), turret);
	ALPHA = (0.25 + stripe * 0.16 + turret * 0.11) * (0.55 + 0.45 * abs(NORMAL.z));
}
