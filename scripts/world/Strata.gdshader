shader_type spatial;
render_mode diffuse_lambert;

uniform sampler2D grain : filter_linear_mipmap, repeat_enable;
uniform sampler2D fault : filter_linear_mipmap, repeat_enable;
varying vec3 rock;

void vertex() {
	rock = VERTEX;
}

void fragment() {
	vec2 p = rock.xz + vec2(0.61, -0.43) * rock.y;
	float metre = max(length(dFdx(rock)), length(dFdy(rock)));
	float close = 1.0 - smoothstep(0.048, 0.22, metre);
	float bed = texture(grain, p * 0.013).r - 0.5;
	float chip = texture(grain, p * 0.089).r - 0.5;
	float crack = texture(fault, p * 0.026 + bed * 0.063).r;
	float joint = 1.0 - smoothstep(0.013, 0.063 + min(0.035, metre * 0.24), crack);
	float seam = sin(rock.y * 5.2 + rock.x * 0.34 + 3.2 * bed + 0.66 * chip);
	float eroded = smoothstep(0.38, 0.98, seam) * (0.54 + bed);
	vec3 normal = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz;
	float exposure = dot(normal, vec3(-0.62, 0.59, 0.52));
	vec3 oxide = mix(COLOR.rgb, vec3(0.46, 0.28, 0.24), 0.22);
	float light = 0.91 + 0.26 * bed + close * (0.21 * chip + 0.15 * eroded - 0.27 * joint);
	float salt = smoothstep(0.12, 0.91, normal.y + 0.26 * exposure + bed + chip * 0.37);
	ALBEDO = mix(oxide, vec3(0.92, 0.61, 0.38), salt * 0.49) * light;
	ROUGHNESS = 0.95;
}
