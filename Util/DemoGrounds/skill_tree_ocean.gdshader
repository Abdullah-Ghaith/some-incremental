// Slow pixel-art dust clouds, in the style of Deep-Fold's PixelSpace nebula:
// fbm noise broken up by "circle noise", banded into a few palette steps,
// with a checkerboard dither at band edges. No stars or planets.
// Full-screen ColorRect. Animates on its own using TIME.
shader_type canvas_item;

// Pixel grid size. Set to your low-res resolution (or any size for chunky pixels).
uniform vec2 canvas_size = vec2(320.0, 180.0);
// 1 = normal, 0 = frozen. time_offset jumps forward or back in time.
uniform float speed = 1.0;
uniform float time_offset = 0.0;
// Cloud size: number of noise cells across the screen height. Smaller = bigger clouds.
uniform float size = 5.0;
uniform int seed = 37;
// Movement: drift = whole clouds sliding, churn = shapes slowly changing.
uniform float drift_speed = 0.006;
uniform float churn_speed = 0.012;
// How much of the cloud is lit. Higher = more bright areas.
uniform float gain = 1.2;
// How many palette steps the clouds may use (1-6). Lower it to keep the
// bright colours free for the skill nodes.
uniform int max_band : hint_range(1, 6) = 4;
// 0 = hard bands, 1 = checkerboard dither at band edges.
uniform float dither : hint_range(0.0, 1.0) = 1.0;
// Overall brightness of the layer (mixes toward bg_color).
uniform float brightness : hint_range(0.0, 1.0) = 0.85;

// Unlock pulses, filled in by skill_tree_bg.gd. Up to 8 at once, and they add up.
// Each: xy = origin (0-1 across the rect), z = glow strength (fades to 0),
// w = ring progress (0 = no ring, 0-1 = ring spreading out).
uniform vec4 pulses[8];
// How far the glow reaches, in screen heights.
uniform float pulse_radius = 0.7;
// Extra brightness per unit of glow, in palette steps.
uniform float pulse_boost = 2.5;
// Cap on stacked glow, so many quick unlocks don't white out the screen.
uniform float max_glow = 2.0;
// Max-rank wave: a brightening that rolls outward through the clouds.
// How far it travels (screen heights), how thick it is, and how bright.
uniform float ring_radius = 1.1;
uniform float ring_width = 0.18;
uniform float ring_boost = 2.2;
// How ragged the wave front is (0 = perfect circle).
uniform float ring_wobble = 0.12;
// How much the wave shows over empty space (0 = only lights up existing cloud).
uniform float ring_empty = 0.1;

// Palette, darkest to brightest (Borkfest-like).
uniform vec4 bg_color : source_color = vec4(0.10, 0.10, 0.08, 1.0);
uniform vec4 c1 : source_color = vec4(0.15, 0.15, 0.10, 1.0);
uniform vec4 c2 : source_color = vec4(0.24, 0.17, 0.06, 1.0);
uniform vec4 c3 : source_color = vec4(0.52, 0.24, 0.20, 1.0);
uniform vec4 c4 : source_color = vec4(0.80, 0.35, 0.20, 1.0);
uniform vec4 c5 : source_color = vec4(0.95, 0.58, 0.28, 1.0);
uniform vec4 c6 : source_color = vec4(0.95, 0.85, 0.55, 1.0);

// Integer hash of a grid cell. The usual fract(sin(...)) hash breaks into
// hard-edged squares on many GPUs, especially as coordinates grow over time.
float rand(vec2 cell) {
	ivec2 c = ivec2(floor(cell)) + ivec2(seed * 7919, seed * 104729);
	uvec2 q = uvec2(c) * uvec2(1597334673u, 3812015801u);
	uint n = (q.x ^ q.y) * 1597334673u;
	n ^= n >> 16u;
	n *= 2246822519u;
	n ^= n >> 13u;
	return float(n) / 4294967295.0;
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(rand(i), rand(i + vec2(1.0, 0.0)), u.x),
		mix(rand(i + vec2(0.0, 1.0)), rand(i + vec2(1.0, 1.0)), u.x), u.y);
}

float fbm(vec2 p) {
	float v = 0.0;
	float a = 0.5;
	for (int i = 0; i < 4; i++) {
		v += a * noise(p);
		p *= 2.0;
		a *= 0.5;
	}
	return v;
}

// Scattered round holes, which give the clouds their bubbly edges.
float circle_noise(vec2 uv) {
	float row = floor(uv.y);
	uv.x += row * 0.31;
	vec2 f = fract(uv);
	float h = rand(vec2(floor(uv.x), row));
	float m = length(f - 0.25 - h * 0.5);
	return smoothstep(0.0, h * 0.25, m * 0.75);
}

uniform float caustics : hint_range(0.0, 4.0) = 2.0;
uniform float caustic_size = 0.8;
uniform float caustic_speed = 0.35;

// Bright web between drifting cells, like sunlight on a shallow seabed.
float caustic_web(vec2 p, float t) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	float d1 = 8.0;
	float d2 = 8.0;
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 g = vec2(float(x), float(y));
			vec2 h = vec2(rand(i + g), rand(i + g + vec2(57.0, 113.0)));
			float d = length(g + 0.5 + 0.4 * sin(t + 6.2831853 * h) - f);
			if (d < d1) { d2 = d1; d1 = d; } else if (d < d2) { d2 = d; }
		}
	}
	return 1.0 - smoothstep(0.0, 0.16, d2 - d1);
}

void fragment() {
	vec2 px = floor(UV * canvas_size);
	vec2 uv = px / canvas_size.y * size;   // square cells
	float t = TIME * speed + time_offset;
	vec2 drift = vec2(t * drift_speed, t * drift_speed * 0.35) * size;

	// Two layers moving slightly differently, so shapes churn as they drift.
	vec2 a = uv + drift + vec2(t * churn_speed, 0.0);
	vec2 b = uv * 0.4 + drift * 0.6 - vec2(0.0, t * churn_speed * 0.7);
	float holes = circle_noise(a * 1.6) + circle_noise(a * 1.6 + vec2(3.1, 1.7));
	float dust = fbm(a + holes * 0.5);
	float shape = fbm(b + vec2(2.0));
	float v = dust * shape;
	// Most of the screen stays dark; only dense spots get bright.
	v = pow(v * 1.9 * gain, 3.0) * 6.5;
	// Sunlight web, broken up by the clouds so it comes and goes.
	vec2 warp = vec2(noise(uv * 0.7 + t * 0.05), noise(uv * 0.7 + 9.0)) * 0.8;
	v += caustic_web(uv * caustic_size + warp, t * caustic_speed) * smoothstep(0.15, 0.5, shape) * caustics;

	// Pulses: glows around each origin add up; rings spread out from max-rank unlocks.
	vec2 pc = px / canvas_size;
	vec2 aspect = vec2(canvas_size.x / canvas_size.y, 1.0);
	float glow = 0.0;
	float ring = 0.0;
	// Noise that roughens the wave front so it isn't a clean circle.
	float wobble = (fbm(uv * 1.3 + 11.0) - 0.5) * ring_wobble;
	for (int i = 0; i < 8; i++) {
		vec4 pu = pulses[i];
		float d = length((pc - pu.xy) * aspect);
		glow += pu.z * (1.0 - smoothstep(0.0, pulse_radius, d));
		if (pu.w > 0.0 && pu.w < 1.0) {
			// Distance behind the wave front: > 0 = already passed.
			float behind = pu.w * ring_radius - (d + wobble);
			// Fairly crisp leading edge, long soft fade behind it.
			float wave = smoothstep(-0.03, 0.0, behind) * (1.0 - smoothstep(0.0, ring_width, behind));
			// Fade in at the start, fade out as it spreads.
			float life = smoothstep(0.0, 0.08, pu.w) * (1.0 - pu.w);
			ring = max(ring, wave * life);
		}
	}
	glow = min(glow, max_glow);
	float p = min(max(glow, ring), 1.0);

	// Squash the range to the allowed bands (more during a pulse) so cores stay
	// graded instead of flat, then add the glow on top where there is cloud.
	// The wave mostly lights up cloud that is already there, so it reads as the
	// nebula flaring rather than a shape drawn on top.
	float top = mix(float(max_band), 6.0, p);
	float cloud = min(v * 2.0, 1.0);
	v = v * top / 6.0 + glow * pulse_boost * cloud + ring * ring_boost * mix(ring_empty, 1.0, cloud);

	bool checker = mod(px.x + px.y, 2.0) < 1.0;
	v += (checker ? 0.25 : -0.25) * dither;
	int band = clamp(int(floor(v)), 0, int(ceil(top)));

	vec4 pal[7] = vec4[](bg_color, c1, c2, c3, c4, c5, c6);
	COLOR = vec4(mix(bg_color.rgb, pal[band].rgb, mix(brightness, 1.0, p)), 1.0);
}
