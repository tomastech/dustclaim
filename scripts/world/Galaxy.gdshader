shader_type canvas_item;
render_mode unshaded;

uniform vec3 star;
uniform vec2 viewport;
uniform int world = -1;
uniform sampler2D atlas : source_color, filter_linear, repeat_disable;
uniform float angle = 0.0;
uniform float animation = 1.0;
uniform float progress = 1.0;
uniform vec3 air : source_color;
uniform vec3 signature = vec3(0.0);
uniform bool closeup = false;
uniform bool scan = false;

float hash(vec2 p) {
	vec3 a = fract(p.xyx * vec3(0.1031, 0.1030, 0.0973));
	a += dot(a, a.yzx + 33.33);
	return fract((a.x + a.y) * a.z);
}

float dust(vec2 p) {
	vec2 a = floor(p);
	vec2 d = smoothstep(vec2(0.0), vec2(1.0), fract(p));
	return mix(mix(hash(a), hash(a + vec2(1,0)), d.x),
		mix(hash(a + vec2(0,1)), hash(a + vec2(1,1)), d.x), d.y);
}

float clouds(vec2 p) {
	float n = 0.0;
	float weight = 0.5;
	for (int i = 0; i < 5; i++) {
		n += weight * dust(p);
		p = mat2(vec2(1.72, 1.16), vec2(-1.16, 1.72)) * p + 7.8;
		weight *= 0.51;
	}
	return n;
}

vec3 space(vec2 uv) {
	vec2 p = (uv * viewport - star.xy) / star.z;
	float r = max(0.001, length(p - vec2(-0.355, -0.215)));
	float sky = clouds(p * vec2(3.0, 4.0) + vec2(19.2, 0.0));
	float band = abs(p.y + p.x * 0.56 + (sky - 0.5) * 0.31);
	vec3 sky_color = mix(air * 0.32, vec3(0.12, 0.18, 0.35), smoothstep(-0.35, 0.42, p.x));
	vec3 col = vec3(0.016, 0.029, 0.052) + sky_color * (0.18 + 1.75 * exp(-band * 6.0)) * sky * sky;
	col += (hash(floor(uv * viewport)) - 0.5) * 0.023;
	vec2 s = uv * viewport / 12.0;
	float k = hash(floor(s));
	vec2 local = fract(s) - 0.18 - 0.64 * vec2(fract(18.9*k),fract(7.5*k));
	float sparkle = smoothstep(0.71, 1.0, k) * exp(-length(local) * 20.0);
	col += vec3(1.0, 0.91, 0.76) * sparkle * (0.54 + 1.05 * sky);
	float core = 1.0 - smoothstep(0.011, 0.013, r);
	float halo = exp(-r * 16.0) + 1.2 * exp(-abs(r - 0.012) * 142.0);
	float flash = exp(-abs(p.y + 0.215) * 320.0 - abs(p.x + 0.355) * 7.0);
	col += mix(air, vec3(1.0), 0.15) * (halo + flash) + vec3(1.0, 0.92, 0.73) * core;
	return col * (1.0 - 0.88 * smoothstep(0.29, 0.67, p.x));
}

vec3 region(vec2 uv) {
	vec2 cell = vec2(float(world % 3), float(world / 3));
	return texture(atlas, (cell + 0.017 + 0.966 * clamp(uv, 0.0, 1.0)) / vec2(3.0, 2.0)).rgb;
}

vec4 globe(vec2 uv, float row) {
	vec2 xy = (uv - vec2(0.5)) * 2.64;
	float r = length(xy);
	float t = TIME * animation;
	vec3 n = vec3(xy, sqrt(max(0.0, 1.0 - r*r)));
	vec3 sun = normalize(vec3(-0.91, -0.54, 0.48));
	float light = dot(n, sun);
	float lit = smoothstep(-0.22, 0.82, light);
	vec3 haze = mix(air, vec3(1.0), 0.22);
	float halo = exp(-max(0.0, r - 1.0) * 15.0) * (1.0 - smoothstep(1.1, 1.32, r));
	bool frontier = dot(signature,signature) > 0.0;
	float tilt = frontier ? (signature.z - 0.5) * 1.72 : 0.347;
	vec2 basis = vec2(cos(tilt), sin(tilt));
	vec2 axis = mat2(basis, vec2(-basis.y, basis.x)) * n.xy;
	float belt = 0.0;
	if (signature.y > 0.48 && (axis.y > 0.0 || r >= 1.0)) {
		float orbit = length(axis * vec2(1.0, 2.4 + signature.x));
		float band = smoothstep(1.04, 1.1, orbit) * (1.0 - smoothstep(1.23, 1.29, orbit));
		float split = smoothstep(0.005, 0.02, abs(orbit - 1.17));
		belt = band * split * (0.50 + 0.16 * sin(orbit * 186.0));
	}
	vec3 ice = mix(haze, vec3(1.0, 0.91, 0.78), 0.6);
	if (r > 1.01) {
		return vec4(mix(haze, ice, belt), (0.10 + 0.64 * lit) * halo + belt);
	}
	float lon = atan(axis.x, max(n.z, 0.001)) / 6.2831853;
	float lat = asin(clamp(axis.y, -1.0, 1.0)) / 3.1415926;
	vec2 p = vec2(lon * 1.72 + angle + t * 0.009 + 0.5, 0.5 + lat);
	if (frontier) {
		float phase = p.x * 6.2831853;
		float shift = dust(vec2(cos(phase) * 2.7 + sin(phase), p.y * 6.4) + signature.xy * 31.0) - 0.5;
		p.x += signature.x + shift * 0.16;
		p.y = mix(p.y, 0.5 + shift * 0.42, 0.18 + signature.y * 0.31);
		if (signature.z < 0.5) {
			p.y = 1.0 - p.y;
		}
	}
	vec2 local = vec2(fract(p.x) * 0.90, p.y);
	vec3 surface = region(local);
	if (local.x < 0.1) {
		surface = mix(region(local + vec2(0.9, 0.0)), surface, smoothstep(0.0, 0.1, local.x));
	}
	if (frontier) {
		float mineral = dot(surface, vec3(0.4, 0.43, 0.17));
		vec3 rock = mix(air * 1.1, vec3(1.0, 0.92, 0.76), smoothstep(0.25, 0.87, mineral));
		surface = mix(surface, rock * mineral * 1.35, 0.67);
	}
	float cover = 0.0;
	if (closeup) {
		vec2 wind = p * vec2(9.0, 14.0) + vec2(t * 0.016, 0.0);
		float swirl = dust(wind + vec2(1.8, 41.0));
		cover = smoothstep(0.48, 0.80, clouds(wind + vec2(swirl * 1.7, swirl)));
	}
	float fresnel = pow(1.0 - n.z, 2.7);
	vec3 col = mix(surface, vec3(0.99, 0.97, 0.90), cover * 0.40);
	col *= 0.088 + 1.04 * lit;
	col += vec3(0.018, 0.026, 0.049) + haze * (0.03 + 0.32 * fresnel + 0.09 * lit * lit * lit);
	if (world == 1 || world == 4) {
		float molten = surface.r - surface.g;
		col += surface * smoothstep(0.22, 0.67, molten) * (0.66 + 0.11 * sin(t * 1.8));
	}
	col += haze * (0.65 + lit) * fresnel * lit;
	if (scan) {
		vec3 laser = frontier ? haze : vec3(1.0, 0.09, 0.12);
		float value = dot(col, vec3(0.34, 0.5, 0.16));
		vec2 chart = vec2(lon * 24.0 + angle * 14.0 + t * 0.126, lat * 12.0);
		vec2 grid = abs(fract(chart + 0.5) - 0.5) / max(fwidth(chart), vec2(0.0001));
		float line = 1.0 - smoothstep(0.08, 0.96, min(grid.x, grid.y));
		float beam = fract(0.9 + lat - t * 0.099);
		col = mix(col, vec3(value), frontier ? 0.22 : 0.56) * (0.91 + 0.08 * sin(row * 2.0944));
		col += vec3(0.42) * line * smoothstep(0.06, 0.50, n.z);
		col += laser * (0.23 * exp(-beam * 27.0) + 0.60 * exp(-beam * 400.0));
		col += laser * (fresnel * 0.55 + 0.18 * exp(-abs(light) * 5.0));
	}
	float edge = smoothstep(0.993, 1.008, r);
	float sweep = exp(-abs(1.48 - progress * 3.0 - n.y) * 19.0);
	vec3 planet = mix(col + haze * sweep * 0.3, haze, edge);
	return vec4(mix(planet, ice, belt), mix(1.0, min(1.0, (0.1 + 0.64 * lit) * halo + belt), edge));
}

void fragment() {
	if (world < 0) {
		COLOR = vec4(space(UV), 1.0);
	} else {
		COLOR = globe(UV, FRAGCOORD.y);
	}
}
