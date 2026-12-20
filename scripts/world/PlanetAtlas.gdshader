shader_type canvas_item;
render_mode unshaded;

uniform sampler2D visibility_map : filter_linear, repeat_disable;
uniform vec4 bounds;
uniform vec3 ochre : source_color;

float grain(vec2 p) {
	vec3 a = fract(p.xyx * vec3(0.1031, 0.1030, 0.0973));
	a += dot(a, a.yzx + 33.33);
	return fract((a.x + a.y) * a.z);
}

float dust(vec2 p) {
	vec2 a = floor(p);
	vec2 d = smoothstep(vec2(0.0), vec2(1.0), fract(p));
	return mix(mix(grain(a), grain(a + vec2(1,0)), d.x),
		mix(grain(a + vec2(0,1)), grain(a + vec2(1,1)), d.x), d.y);
}

void fragment() {
	vec2 p = (UV - bounds.xy) / bounds.zw;
	vec2 c = p - 0.5;
	vec2 u = 1.0 - abs(mod(p, 2.0) - 1.0);
	float speck = grain(FRAGCOORD.xy);
	float cloud = dust(u * 7.0) * 0.68 + dust(u * 15.0) * 0.32;
	float haze = texture(visibility_map, u).a;
	vec2 q = u * 35.0 + vec2(5.5, 1.2) * cloud;
	float ripple = sin(q.y * 6.0 + 1.8 * sin(q.x * 2.5) + cloud * 22.0);
	float relief = (texture(TEXTURE, u).r - 0.18) * 2.7;
	vec2 edge = 1.0 / vec2(textureSize(TEXTURE, 0));
	float slope = texture(TEXTURE, u + edge).r - texture(TEXTURE, u - edge).r;
	float field = cloud + dust(q) * 0.12 + relief * (0.25 - haze * 0.18);
	float contours = abs(fract(field * 18.0) - 0.5);
	float etching = smoothstep(0.415, 0.48, contours) * 0.105;
	float level = 0.26 + field * 0.85 + slope * (1.4 - haze) + ripple * 0.03 - etching - haze * 0.23;
	level += 0.21 * (1.0 - smoothstep(0.0, 0.30, abs(c.y - c.x * 0.29 - cloud * 0.18 + 0.1)));
	float mantle = smoothstep(0.17, 0.77, length(c)) * 0.47;
	float outside = smoothstep(0.465, 0.63, max(abs(c.x), abs(c.y)));
	vec3 paper = mix(vec3(0.105, 0.057, 0.032), ochre, clamp(level, 0.0, 1.0));
	paper += vec3(0.11, 0.06, 0.024) * smoothstep(0.62, 1.0, level);
	paper = mix(paper, vec3(0.061, 0.041, 0.032), max(mantle, outside * 0.98));
	COLOR = vec4(paper + (speck - 0.5) * 0.046, 1.0);
}
