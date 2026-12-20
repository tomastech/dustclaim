shader_type spatial;
render_mode diffuse_lambert;

uniform sampler2D grain_map : filter_linear_mipmap, repeat_enable;
uniform sampler2D fault_map : filter_linear_mipmap, repeat_enable;
uniform sampler2D art : source_color, filter_linear, repeat_disable;
uniform vec2 offset;
uniform int biome;
uniform int climate = -1;
uniform bool basin;
uniform vec3 spectrum : source_color = vec3(1.0);
uniform vec2 wind = vec2(1.0, 0.0);
uniform vec2 velocity;
uniform float exposure;
uniform vec3 squad;
uniform int capture_count = 0;
uniform vec3 capture_lines[16];
uniform sampler2D history_map : filter_linear, repeat_disable;
uniform sampler2D relief_map : filter_nearest, repeat_disable;
uniform float history_span;
uniform bool weathered = false;
varying vec3 ground;

void vertex() {
	if (weathered) {
		vec2 uv = clamp(VERTEX.xz / history_span + 0.5, 0.0, 1.0);
		ivec2 cell = ivec2(round(uv * vec2(textureSize(relief_map, 0) - ivec2(1))));
		VERTEX.y += (texelFetch(relief_map, cell, 0).r * 255.0 - 128.0) * 0.005;
	}
	ground = VERTEX;
}

// Feather each projection before its repeat edge so neighboring planets never bleed into the map.
vec4 minerals(vec2 q) {
	vec2 tile = fract(q);
	vec2 edge = abs(tile - 0.5);
	float weight = 1.0 - smoothstep(0.30, 0.49, max(edge.x, edge.y));
	vec2 crop = fract(floor(q) * mat2(vec2(0.76, 0.57), vec2(0.45, 0.67)));
	tile = mix(tile, crop, 0.24 * crop.x);
	if (crop.y > 0.5) {
		tile.x = 1.0 - tile.x;
	}
	vec2 cell = vec2(float(biome % 3), float(biome / 3));
	vec2 atlas = (cell + 0.014 + 0.972 * tile) / vec2(3.0, 2.0);
	return vec4(texture(art, atlas).rgb * weight, weight);
}

void fragment() {
	vec2 p = ground.xz;
	vec2 dx = dFdx(p);
	vec2 dy = dFdy(p);
	float distance_per_pixel = max(length(dx), length(dy));
	float near_field = 1.0 - smoothstep(0.04, 0.20, distance_per_pixel);
	vec2 delta = p - squad.xy;
	float clear = 1.0 - smoothstep(squad.z * squad.z * 0.10, squad.z * squad.z + 0.1, dot(delta, delta));
	clear *= step(1.0, squad.z);
	float detail = 1.0 - 0.67 * clear;
	vec2 map = p + offset;
	float age = exposure;
	if (climate >= 0) {
		map = mat2(wind, vec2(-wind.y, wind.x)) * map;
	}
	float mass = texture(grain_map, map * 0.0031).r - 0.5;
	float bed = texture(grain_map, map * 0.011 + mass * 0.12).r - 0.5;
	float drift = texture(grain_map, p.yx * 0.053 + bed * 0.16).r - 0.5;
	float grit = texture(grain_map, p * 0.28 + drift * 0.27).r - 0.5;
	vec2 q = map + vec2(5.2 * mass + bed * 1.5 + drift * 0.18, bed * 2.4 + drift * 0.37);
	vec2 strata_pos = map + vec2(mass, bed) * 2.2;
	vec4 broad = minerals(mat2(vec2(0.93, 0.36), vec2(-0.36, 0.93)) * strata_pos / vec2(202.0, 242.0) + 0.5);
	vec4 fine = minerals(mat2(vec2(0.76, -0.65), vec2(0.65, 0.76)) * q / 111.0 + 0.16);
	float plate = texture(fault_map, q * 0.034).r;
	float chip = texture(fault_map, q.yx * 0.137).r;
	float split = 1.0 - smoothstep(0.012, 0.066, plate);
	float chips = (1.0 - smoothstep(0.015, 0.092, chip)) * smoothstep(0.0, 0.23, drift);
	float seam = clamp(split + chips * 0.48, 0.0, 1.0) * near_field;
	float rim = UV.x + bed * 2.0 + drift * 1.25 - mass * 3.2;
	float ground_mask = smoothstep(6.7, 9.0, rim);
	float lip = 1.0 - smoothstep(0.0, 0.95, abs(rim - 7.65));
	float wave = dot(p, vec2(2.8, 8.6)) + 9.0 * bed + 0.67 * drift;
	if (climate >= 0) {
		wave = map.x * 6.9 + 13.0 * bed + 61.0 * mass + 1.4 * drift;
	}
	float ripples = (sin(wave) + 0.22 * sin(2.0 * wave)) * smoothstep(-0.15, 0.16, bed) * near_field * 0.62;
	float strata = 0.5 + 0.5 * sin(ground.y * 19.0 + drift * 4.0 + bed * 8.0);
	float texture_gain = 0.95 + bed * 0.25 + drift * 0.19 + grit * 0.17;
	float rock = 1.0 + 0.22 * plate - 0.25 * seam - 0.21 * lip + 0.14 * grit;
	float sand = 1.0 + ripples * 0.085;
	float relief = 0.006 * grit + 0.015 * drift;
	float light = 0.5 + 0.5 * sin(age * 1.3 + bed * 12.0);
	vec3 glow = vec3(0.0);
	ROUGHNESS = 0.93;
	if (biome == 1) {
		float lava = 1.0 - smoothstep(-0.85, 0.05, ground.y + bed * 0.48);
		sand = 0.88 + 0.26 * plate - 0.32 * seam;
		glow = vec3(1.0, 0.41, 0.08) * lava * (0.12 + (0.71 + light * 0.3) * seam);
	} else if (biome == 2) {
		sand = 0.93 + 0.13 * plate - 0.19 * seam + ripples * 0.029;
		glow = vec3(0.20, 0.60, 0.92) * seam * (0.29 + light * 0.23);
		ROUGHNESS = mix(0.83, 0.36, ground_mask);
	} else if (biome == 3) {
		sand = 0.86 + 0.18 * strata + 0.11 * smoothstep(0.75, 0.97, strata) - 0.09 * seam;
		relief += ground_mask * 0.014 * strata;
	} else if (biome == 4) {
		float fault = 1.0 - smoothstep(-1.45, -0.07, ground.y + drift * 0.55);
		sand = 0.88 + 0.14 * plate - 0.11 * seam + 0.10 * strata;
		glow = vec3(0.89, 0.13, 0.69) * fault * (0.09 + max(seam, split * 0.57) * (0.46 + light * 0.48));
	} else if (biome == 5) {
		float shoal = 1.0 - smoothstep(-0.2, 0.4, ground.y + bed * 0.45);
		float tide = sin(ground.y * 17.0 + 5.0 * bed + drift * 3.0 - age * 0.88);
		float foam = smoothstep(0.76, 1.0, tide + grit * 0.42) * shoal;
		sand = 1.0 + 0.08 * tide * shoal + 0.16 * foam - 0.14 * seam;
		glow = vec3(0.09, 0.24, 0.25) * foam;
		ROUGHNESS = 0.92 - shoal * 0.48;
	} else {
		if (basin) {
			// Stretch curved slip faces across the wind. Lose the fine comb before overview.
			float crosswind = dot(p, normalize(wind * vec2(1.0, -1.0)));
			float ridge = crosswind * 0.69 + 1.65 * bed + 5.2 * mass + 0.18 * drift;
			float face = sin(ridge + 0.67 * sin(ridge + drift));
			float dust = smoothstep(-0.02, 0.27, drift + 0.42 * bed - 0.31 * mass);
			ripples = sin(11.0 * ridge + 0.91 * drift) * dust * near_field * 0.45;
			sand = 0.93 + 0.067 * face + 0.04 * dust + 0.06 * ripples;
			rock = 0.94 + 0.14 * plate - 0.18 * seam - 0.22 * lip + 0.13 * dust;
			texture_gain = 0.99 + bed * 0.22 + drift * 0.12 + grit * near_field * 0.12;
			relief += ground_mask * face * 0.032;
		}
		relief += ground_mask * ripples * 0.011;
	}
	relief += (0.051 * plate - 0.019 * seam) * (biome == 0 || biome == 5 ? 1.0 - ground_mask : 1.0);
	vec2 gradient = vec2(dFdx(relief), dFdy(relief)) / max(distance_per_pixel, 0.012);
	gradient = clamp(-gradient, vec2(-0.22), vec2(0.22)) * near_field * detail;
	vec2 sky = climate >= 0 ? map - vec2(age * 1.7 / 1.2, 0.0) : p - velocity * age;
	float cloud = texture(grain_map, sky * 0.006).r;
	float sun = 0.87 + smoothstep(0.28, 0.58, cloud) * 0.13;
	vec4 deposit = broad + fine * mix(1.0, 0.17 + 0.6 * mass, broad.a);
	vec3 mineral = deposit.rgb / max(deposit.a, 0.01);
	float coverage = smoothstep(0.03, 0.38, deposit.a);
	float mineral_mix = coverage * mix(0.48 - near_field * 0.37, 0.71 - near_field * 0.23, ground_mask);
	vec3 base = mix(COLOR.rgb, mineral, mineral_mix * (0.95 - 0.36 * clear));
	if (basin) {
		// Cool shelves stay distinct from windblown iron oxide at strategic scale.
		float ledge = 1.0 - smoothstep(7.0, 9.3, UV.x + drift * 1.7 + bed);
		base *= mix(vec3(0.97, 1.0, 1.03), vec3(0.82, 0.97, 1.15), ledge);
		base += vec3(0.10, 0.078, 0.041) * smoothstep(7.5, 8.4, rim) * (1.0 - smoothstep(8.4, 10.1, rim)) * near_field;
	}
	if (climate >= 0) {
		// Irregular mineral belts follow runoff. A second layer of moving light crosses them.
		float band = bed + mass * 0.48 + drift * 0.20 + ground.y * 0.16;
		float deposit_line = band;
		if (climate == 0 || climate == 2) {
			deposit_line += 0.15 + 0.12 * plate;
		} else if (climate == 1 || climate == 5) {
			deposit_line = ground.y * 0.53 + 0.07 + 0.31 * bed + 0.13 * drift;
		}
		float width = max(fwidth(deposit_line), 0.006);
		float belt = 1.0 - smoothstep(0.003, 0.017 + width, abs(deposit_line));
		float halo = 1.0 - smoothstep(0.015, 0.105, abs(deposit_line));
		float ion = smoothstep(0.43, 0.95, sin(map.x * 0.24 + 3.1 * mass - age * 0.86));
		float storm = smoothstep(0.43, 0.66, cloud + 0.10 * band);
		float luma = dot(base, vec3(0.25, 0.62, 0.13));
		vec3 oxide = luma * (spectrum + vec3(0.10)) / max(0.29, dot(spectrum, vec3(0.31, 0.56, 0.13)));
		base = mix(base, oxide, ground_mask * (0.20 + 0.36 * smoothstep(-0.25, 0.18, band)));
		base *= 0.86 + 0.18 * storm - 0.14 * halo;
		float energy = halo * 0.09 + belt * (0.19 + ion * 0.36) * smoothstep(-0.31, 0.24, mass + drift * 0.31);
		vec3 flare = spectrum;
		if (climate == 0) {
			// Wind sweeps bright dust off the dune crests.
			float gust = sin(map.x * 1.2 + drift * 3.0 + 5.0 * bed - age * 1.7);
			energy += 0.31 * storm * smoothstep(0.38, 1.0, gust) * smoothstep(0.0, 0.23, drift);
		} else if (climate == 1) {
			flare = mix(spectrum, vec3(1.0, 0.32, 0.04), 0.58);
			energy += (0.13 + 0.9 * split) * (0.55 + 0.45 * light) * smoothstep(0.09, 0.33, -band);
		} else if (climate == 2) {
			flare = mix(spectrum, vec3(0.49, 0.88, 1.0), 0.55);
			energy += storm * (0.37 * split + 0.52 * ion * smoothstep(0.21, 0.32, grit));
		} else if (climate == 3) {
			energy += 0.47 * (0.3 + ion) * smoothstep(0.89, 1.0, strata) * smoothstep(-0.08, 0.24, band);
		} else if (climate == 4) {
			energy += (0.45 + 0.47 * light) * ion * (split + halo * chips);
		} else {
			flare = mix(spectrum, vec3(0.11, 0.95, 0.83), 0.43);
			float surge = sin(6.7 * ground.y + 6.0 * band + 1.7 * drift - age * 1.1);
			energy += 0.37 * smoothstep(0.72, 1.0, surge) * smoothstep(-0.11, 0.19, -band);
		}
		glow = glow * 0.68 + flare * energy;
	}
	float texture_value = mix(0.96, mix(rock, sand, ground_mask) * texture_gain, detail);
	ALBEDO = base * texture_value * UV.y * sun * (0.92 - 0.16 * clear);
	EMISSION = glow * ground_mask * UV.y * (0.78 - 0.54 * clear);
	if (weathered) {
		// Red is the compacted shoulder, green the pit, blue the blast and alpha the twin ruts.
		vec4 marks = texture(history_map, p / history_span + 0.5);
		float pad = marks.r;
		vec2 shoulder = -dFdx(pad) * dx / max(dot(dx, dx), 0.00001) - dFdy(pad) * dy / max(dot(dy, dy), 0.00001);
		vec2 downhill = -dFdx(ground.y) * dx / max(dot(dx, dx), 0.00001) - dFdy(ground.y) * dy / max(dot(dy, dy), 0.00001);
		float cut = marks.g;
		float ash = marks.b;
		float rut = marks.a;
		// The sun-facing edge stays put when the tactical camera rotates.
		vec2 up_slope = dFdx(ash) * dx / max(dot(dx, dx), 0.00001) + dFdy(ash) * dy / max(dot(dy, dy), 0.00001);
		float sunny = clamp(0.5 + 2.5 * dot(up_slope, vec2(-0.766, 0.643)), 0.0, 1.0);
		float ledge = 0.0;
		if (max(max(pad, cut), max(ash, rut)) > 0.0) {
			float chip_noise = drift * 0.15 + grit * 0.16 + (plate - 0.4) * 0.086;
			float rough = mix(0.43, 1.0, near_field);
			// Material excavated at the edge reads differently on ice, sand and broken rock.
			vec3 spoil = mix(base, vec3(0.88, 0.62, 0.36), 0.69);
			if (biome == 2) {
				spoil = vec3(0.59, 0.83, 0.98) + 0.15 * split;
				chip_noise += split * 0.085;
			} else if (biome == 5) {
				spoil = vec3(0.39, 0.74, 0.67);
			} else if (biome != 0) {
				spoil = mix(base, vec3(0.73, 0.50, 0.42), 0.51) * (0.83 + 0.36 * plate);
				chip_noise -= 0.09 * chips;
			}
			float graded = smoothstep(0.01, 0.22, pad + chip_noise * 0.46) * smoothstep(0.0, 0.04, pad);
			float curb = 1.0 - smoothstep(0.016, 0.048, abs(pad - 0.25));
			float slab = smoothstep(0.30, 0.35, pad);
			vec2 joint = abs(fract((p + 1.0) * 0.5) - 0.5);
			float gap = smoothstep(0.449, 0.484, max(joint.x, joint.y));
			float stripe = smoothstep(-0.16, 0.3, sin(dot(p, vec2(5.5, 5.5))));
			vec3 fill = mix(base * 0.62, spoil, 0.36 + 0.18 * drift);
			vec3 paving = mix(vec3(0.20, 0.22, 0.25), base, 0.24) * (1.0 - 0.32 * gap * near_field);
			vec3 yard = mix(fill, paving, slab);
			if (basin && pad > 0.0) {
				// Compact the +Z service approach. Bank loose material on the low side.
				vec2 normal = shoulder / max(length(shoulder), 0.005);
				float apron = smoothstep(0.70, 0.94, normal.y);
				float fall = dot(downhill, normal) / max(length(downhill), 0.025);
				float spoil_bank = (0.43 + 0.57 * smoothstep(-0.15, 0.75, fall)) * (1.0 - apron);
				float rim_width = abs(pad + chip_noise * 0.11 - 0.122);
				float bank = (1.0 - smoothstep(0.015, 0.106, rim_width)) * spoil_bank;
				yard = mix(yard, mix(paving, fill, 0.32), apron);
				yard = mix(yard, spoil * (0.89 + 0.23 * grit), 0.67 * bank);
				ledge += bank * 0.18;
				curb *= 1.0 - apron;
			}
			yard = mix(yard, mix(vec3(0.12, 0.11, 0.11), vec3(0.94, 0.61, 0.22), stripe), curb * rough * (0.73 + 0.35 * drift));
			ALBEDO = mix(ALBEDO, yard * (0.94 + 0.28 * grit), graded);
			ledge += graded * 0.08 + curb * 0.035 - slab * gap * 0.018;
			float rim = cut + chip_noise * 0.52;
			float wall = smoothstep(0.0, 0.31, rim) * smoothstep(0.0, 0.16, cut);
			float trench = smoothstep(0.19, 0.43, rim);
			float terrace = smoothstep(0.32, 0.51, cut) * (1.0 - smoothstep(0.012, 0.054, abs(rim - 0.49)));
			float pit = smoothstep(0.49, 0.75, rim);
			vec3 strata_color = mix(base * 0.44, vec3(0.145, 0.126, 0.155) + 0.13 * base, pit);
			strata_color += terrace * spoil * 0.39;
			vec3 mine = mix(spoil * (0.92 + drift * 0.45), strata_color, trench);
			ALBEDO = mix(ALBEDO, mine * (0.87 + grit * 0.47), wall);
			ledge += wall * (0.17 - 0.48 * trench + 0.06 * terrace - 0.19 * pit);
			// Compact the loose spoil under the wheels, stopping at intact paving.
			float pressed = (1.0 - slab) * smoothstep(0.05, 0.53, rut + rut * chip_noise);
			float lip = (1.0 - slab) * (1.0 - smoothstep(0.0, 0.14, abs(rut - 0.15)));
			ALBEDO *= 1.0 - pressed * (0.52 - 0.19 * grit);
			ALBEDO += spoil * (0.16 * lip * rough);
			ledge += 0.045 * lip - 0.125 * pressed;
			float blast = ash + chip_noise + bed * 0.08;
			float cinders = smoothstep(0.01, 0.15, blast) * smoothstep(0.0, 0.08, ash);
			float crest = 1.0 - smoothstep(0.022, 0.145, abs(blast - 0.23));
			float bench = 1.0 - smoothstep(0.012, 0.067, abs(blast - 0.46));
			float bowl = smoothstep(0.34, 0.72, blast);
			float spall = smoothstep(0.48, 0.82, chip + grit * 0.39);
			vec3 carbon = mix(vec3(0.10, 0.075, 0.065), base * 0.26, 0.53);
			vec3 slag = mix(vec3(0.23, 0.18, 0.16), base * 0.48, 0.42) * (0.78 + grit * 0.61 + 0.42 * plate);
			vec3 charred = mix(carbon, slag, bowl) * (1.0 - 0.49 * seam);
			charred += spoil * (crest * (0.31 + sunny * 0.50) + bench * 0.22 + spall * 0.16 * rough);
			ALBEDO = mix(ALBEDO, charred, cinders);
			EMISSION *= 1.0 - max(max(graded, wall), cinders);
			ROUGHNESS = mix(ROUGHNESS, 0.98, max(max(graded, wall), cinders));
			ledge += cinders * (crest * 0.18 + bench * 0.045 - 0.23 * bowl + 0.048 * spall);
		}
		gradient -= clamp(vec2(dFdx(ledge), dFdy(ledge)) / max(distance_per_pixel, 0.018), vec2(-0.52), vec2(0.52));
	}
	NORMAL = normalize(NORMAL + vec3(gradient, 0.0));
	// Mark the actual ground. Roofs, vehicles and crystal facets keep their own depth.
	for (int i = 0; i < capture_count; i++) {
		vec3 post = capture_lines[2 * i];
		vec2 local = p - post.xy;
		float radius = length(local);
		vec2 radial = local / max(radius, 0.001);
		float footprint = length(vec2(dot(radial, dx), dot(radial, dy)));
		float pixels = abs(radius - post.z) / max(footprint, 0.001);
		float stroke = 1.0 - smoothstep(0.55, 1.45, pixels);
		float keyline = 1.0 - smoothstep(1.2, 2.4, pixels);
		ALBEDO *= 1.0 - 0.89 * keyline;
		EMISSION = EMISSION * (1.0 - keyline) + capture_lines[2 * i + 1] * stroke;
	}
}
