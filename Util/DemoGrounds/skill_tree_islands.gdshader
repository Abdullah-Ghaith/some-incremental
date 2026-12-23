shader_type canvas_item;

uniform vec2 canvas_size = vec2(480.0, 270.0);  // art pixels across the screen
uniform float anim_fps = 10.0;                  // stepped, looks hand-animated
uniform float drift_speed = 0.02;
uniform float ripple_speed = 0.25;
uniform float glint_amount : hint_range(0.0, 1.0) = 0.12;

// Filled in by skill_tree_bg.gd: xy = origin, z = glow, w = ring progress.
uniform vec4 pulses[8];

group_uniforms islands;
// Filled in by skill_tree_islands.gd: xy = centre, z = size,
// w = height (0 = sunken reef, 1 = sandbar, 2 = green island).
uniform vec4 islands[48];
uniform float islet_chance_p = 0.6;
uniform int island_count = 0;
uniform float coast_rough : hint_range(0.0, 0.3) = 0.07;
uniform float variety : hint_range(0.0, 1.5) = 1.0;
uniform vec4 sand : source_color = vec4(0.906, 0.788, 0.545, 1.0);
uniform vec4 sand_wet : source_color = vec4(0.710, 0.565, 0.384, 1.0);
uniform vec4 grass : source_color = vec4(0.420, 0.612, 0.290, 1.0);
uniform vec4 grass_dark : source_color = vec4(0.231, 0.443, 0.282, 1.0);

group_uniforms palette;
uniform vec4 bg_color : source_color = vec4(0.039, 0.165, 0.263, 1.0);  // deepest
uniform vec4 c1 : source_color = vec4(0.055, 0.239, 0.345, 1.0);
uniform vec4 c2 : source_color = vec4(0.071, 0.337, 0.435, 1.0);
uniform vec4 c3 : source_color = vec4(0.110, 0.471, 0.533, 1.0);
uniform vec4 c4 : source_color = vec4(0.184, 0.651, 0.627, 1.0);
uniform vec4 c5 : source_color = vec4(0.498, 0.847, 0.769, 1.0);
uniform vec4 c6 : source_color = vec4(0.957, 0.914, 0.757, 1.0);        // foam

// Random 0-1 per grid cell.
float rand(vec2 cell) {
	uvec2 q = uvec2(ivec2(floor(cell)) + 4000) * uvec2(1597334673u, 3812015801u);
	uint n = (q.x ^ q.y) * 1597334673u;
	n ^= n >> 16u;
	n *= 2246822519u;
	n ^= n >> 13u;
	return float(n) / 4294967295.0;
}

vec2 slope(vec2 cell) {
	float a = rand(cell) * TAU;
	return vec2(cos(a), sin(a));
}

// Smooth blobs, 0-1.
float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * f * (f * (f * 6.0 - 15.0) + 10.0);
	float a = dot(slope(i), f);
	float b = dot(slope(i + vec2(1.0, 0.0)), f - vec2(1.0, 0.0));
	float c = dot(slope(i + vec2(0.0, 1.0)), f - vec2(0.0, 1.0));
	float d = dot(slope(i + vec2(1.0, 1.0)), f - vec2(1.0, 1.0));
	return clamp(mix(mix(a, b, u.x), mix(c, d, u.x), u.y) * 0.8 + 0.5, 0.0, 1.0);
}

// Blobs with smaller blobs on top.
float fbm(vec2 p) {
	return noise(p) * 0.6 + noise(p * 2.0 + 17.0) * 0.28 + noise(p * 4.0 + 31.0) * 0.12;
}

// Joins two shapes with a soft neck instead of a hard corner.
float join(float a, float b, float softness) {
	float h = clamp(0.5 + 0.5 * (b - a) / softness, 0.0, 1.0);
	return mix(b, a, h) - softness * h * (1.0 - h);
}

// Land that sticks out past the round core. Different for every island.
float add_extras(float e, vec2 off, float size, vec2 id) {
	float start = rand(id) * TAU;
	float islet_chance = rand(id + 7.0) * islet_chance_p;      // some islands get many, some none
	float headland_chance = mix(0.25, 0.7, rand(id + 11.0));
	for (int k = 0; k < 6; k++) {
		vec2 roll = id + vec2(float(k) * 17.0, 3.0);
		float a = start + (float(k) + rand(roll) * 0.9) * TAU / 6.0;
		vec2 dir = vec2(cos(a), sin(a));
		float big = rand(roll + 50.0);
		float kind = rand(roll + 90.0);
		if (kind < islet_chance) {
			// Loose islet: mostly tiny, now and then a proper little island.
			float radius = size * mix(0.07, 0.42, big * big) * variety;
			float reach = size * mix(1.35, 1.9, rand(roll + 130.0)) + radius * 0.5;
			e = min(e, length(off - dir * reach) - radius);
		} else if (rand(roll + 170.0) < headland_chance) {
			float radius = size * mix(0.2, 0.55, big) * variety;
			float reach = size * mix(0.7, 1.15, rand(roll + 130.0));
			e = join(e, length(off - dir * reach) - radius, size * 0.25);
		}
	}
	return e;
}

void fragment() {
	float t = floor(TIME * anim_fps) / anim_fps;
	vec2 px = floor(UV * canvas_size);
	vec2 aspect = vec2(canvas_size.x / canvas_size.y, 1.0);
	vec2 uv = px / canvas_size.y;
	vec2 sea = uv * vec2(1.0, 2.0);   // squashed, as if seen at an angle

	// 1. Pulses: a glow, and three ripple rings when a skill is maxed.
	float glow = 0.0;
	int ring = 0;   // how many shades the ring lightens the water
	for (int i = 0; i < 8; i++) {
		vec4 pu = pulses[i];
		float d = length((px / canvas_size - pu.xy) * aspect * vec2(1.0, 1.5));
		glow += pu.z * (1.0 - smoothstep(0.0, 0.6, d));
		d += (noise(sea * 3.5 + t * 0.2) - 0.5) * 0.04;
		for (int k = 0; k < 3; k++) {
			float r = pu.w * 1.3 - float(k) * 0.09;
			if (pu.w > 0.0 && r > 0.0 && abs(d - r) < 0.011 * (1.0 - pu.w * 0.4)) {
				ring = max(ring, pu.w < 0.6 ? 2 : 1);   // fainter as it spreads
			}
		}
	}
	glow = min(glow, 2.0);

	// 2. Depth: cloudy noise, with slow cloud shadows on top.
	float depth = fbm(sea * 2.0 + vec2(t * drift_speed, noise(sea * 3.0 + t * 0.1) * 0.25));
	float shadow = smoothstep(0.5, 0.62, fbm(sea * 0.8 + vec2(-t * drift_speed * 2.0, 40.0)));
	float level = (depth - 0.25) * 6.5 - shadow * 0.8 + glow * 1.6;
	int top_band = 3 + int(min(glow, 1.0) * 1.5);

	// Distance to the nearest coast. Noise makes the outline ragged.
	float coast = 10.0;
	float rise = 0.0;
	for (int i = 0; i < min(island_count, 48); i++) {
		vec4 isl = islands[i];
		vec2 off = (px / canvas_size - isl.xy) * aspect * vec2(1.0, 1.15);
		float e = length(off) - isl.z;
		if (e > 0.25) {
			continue;   // too far away to matter
		}
		// Same bumps on opposite sides, so the island stays centred on its icon.
		vec2 id = isl.xy * 40.0;
		e += ((fbm(off * 11.0 + id) + fbm(id - off * 11.0)) * 0.5 - 0.5) * coast_rough;
		e = add_extras(e, off, isl.z, floor(isl.xy * canvas_size));
		e += (noise(off * 30.0 + id) - 0.5) * 0.02 * variety;   // small nicks in the coast
		if (e < coast) {
			coast = e;
			rise = isl.w;
		}
	}
	// Water gets shallower (brighter) near a coast.
	float shelf = 1.0 - smoothstep(0.0, 0.11, coast);
	level = mix(level, mix(2.6, 4.9, min(rise, 1.0)), shelf * shelf);
	top_band += int(shelf * 2.0 * min(rise, 1.0));

	// 3. Cut it into flat bands. This is what makes it read as pixel art.
	int band = clamp(int(floor(level)), 0, top_band);

	// 4. Ripple lines: wherever two moving noises are nearly equal.
	vec2 rp = sea * vec2(3.85, 7.0);
	float r1 = noise(rp + vec2(t * ripple_speed, t * ripple_speed * 0.4));
	float r2 = noise(rp * 1.3 + vec2(-t * ripple_speed * 0.8, 7.0));
	if (abs(r1 - r2) < 0.045 && noise(sea * 2.2 + vec2(t * 0.05, 90.0)) > 0.5) {
		band += 1;
	}
	if (ring > 0) {
		band = min(band + ring, 5);   // 5 keeps it below foam white
	}

	// 5. Sun glints: one short dash per grid cell that grows and shrinks.
	vec2 grid = vec2(13.0, 7.0);
	vec2 cell = floor(px / grid);
	float clock = rand(cell + 200.0) * 13.0 + t * 0.35;
	float turn = floor(clock);
	if (rand(cell + turn * 31.0) < glint_amount * (0.4 + float(min(band, 3)) * 0.4)) {
		vec2 at = floor(vec2(rand(cell + turn + 300.0) * 7.0, rand(cell + turn + 400.0) * 5.0)) + vec2(3.0, 1.0);
		vec2 q = px - cell * grid - at;
		if (q.y == 0.0 && abs(q.x) < floor(sin(fract(clock) * PI) * 3.5)) {
			band = 6;
		}
	}

	vec4 pal[7] = vec4[](bg_color, c1, c2, c3, c4, c5, c6);
	vec3 col = pal[clamp(band, 0, 6)].rgb;

	// How far inland this pixel is. Low islands are still under water.
	float land = -coast - (1.0 - min(rise, 1.0)) * 0.2;
	float surf = 0.007 + 0.005 * sin(t * 1.4 + noise(uv * 6.0) * 9.0);
	if (rise > 0.5 && land > -surf) {
		col = c6.rgb;   // foam, breathing in and out
	}
	if (land > 0.0) {
		col = land < 0.008 ? sand_wet.rgb : sand.rgb;
	}
	// Grass spreads outwards as the height goes from 1 to 2.
	float green = land - mix(0.2, 0.017, clamp(rise - 1.0, 0.0, 1.0));
	if (green > 0.0) {
		col = (green < 0.006 || noise(uv * 26.0) > 0.62) ? grass_dark.rgb : grass.rgb;
	}
	COLOR = vec4(col, 1.0);
}
