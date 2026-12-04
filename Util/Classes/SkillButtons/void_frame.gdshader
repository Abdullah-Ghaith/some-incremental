// Wavy "void" frame drawn around a skill icon: a band of dark ink whose outer
// edge glows and slowly undulates, with faint ink wisps trailing off it.
// Flat palette steps, no dithering. Driven by void_frame.gd, which sizes the
// rect to the icon plus a margin and sets rect_px / icon_px.
shader_type canvas_item;

// Size of this rect and of the icon, in art pixels. Set by void_frame.gd.
uniform vec2 rect_px = vec2(28.0, 28.0);
uniform vec2 icon_px = vec2(16.0, 16.0);
// 0 = locked (grey), 1 = available to buy (rim breathes), 2 = bought, not max,
// 3 = max rank (gold, with a glint circling the rim).
uniform int state : hint_range(0, 3) = 1;
// How fast the "available" rim breathes.
uniform float breath_speed = 2.2;
// Lowest rim step for violet (available / bought) rims: 1 = never darker than
// avail2, 0 = allow the darkest violet.
uniform float avail_floor : hint_range(0.0, 3.0) = 1.0;
// Brief flare when a rank is bought. Animate 1 -> 0.
uniform float flash : hint_range(0.0, 1.0) = 0.0;

// Shape, in art pixels.
uniform float gap = 0.5;        // space between the icon edge and the band
uniform float band = 3.0;       // ink band thickness
uniform float corner = 4.0;     // corner rounding
uniform float wave_amp = 1.0;   // how far the outline bulges in and out
uniform float waves = 8.0;      // bumps around the whole frame
uniform float wave_speed = 0.15; // how fast the bumps travel around
// Hover (0-1, animated by void_frame.gd): the band thickens and the waves
// swirl around faster and deeper. swirl_phase is advanced by the script so the
// speed-up never makes the waves jump.
uniform float hover : hint_range(0.0, 1.0) = 0.0;
uniform float swirl_phase = 0.0;
uniform float hover_band = 1.5;  // extra band thickness at full hover, in art pixels
uniform float hover_amp = 0.6;   // extra wave depth at full hover, in art pixels
// Ink wisps trailing off the outside (0 = none).
uniform float wisps : hint_range(0.0, 1.0) = 0.0;
uniform float flicker_speed = 0.4;

uniform vec4 plate_color : source_color = vec4(0.06, 0.05, 0.05, 1.0);
uniform vec4 ink_color : source_color = vec4(0.03, 0.02, 0.03, 1.0);
// Rim palettes, darkest to brightest, one per look.
// Locked: grey.
uniform vec4 locked1 : source_color = vec4(0.18, 0.18, 0.20, 1.0);
uniform vec4 locked2 : source_color = vec4(0.32, 0.32, 0.35, 1.0);
uniform vec4 locked3 : source_color = vec4(0.48, 0.48, 0.52, 1.0);
uniform vec4 locked4 : source_color = vec4(0.62, 0.62, 0.66, 1.0);
// Available and bought: void violet (cool, so it pops against the warm background).
uniform vec4 avail1 : source_color = vec4(0.24, 0.12, 0.38, 1.0);
uniform vec4 avail2 : source_color = vec4(0.52, 0.26, 0.88, 1.0);
uniform vec4 avail3 : source_color = vec4(0.74, 0.52, 1.0, 1.0);
uniform vec4 avail4 : source_color = vec4(0.93, 0.86, 1.0, 1.0);
uniform vec4 avail_inner : source_color = vec4(0.13, 0.06, 0.22, 1.0);
// Max rank: gold.
uniform vec4 gold1 : source_color = vec4(0.42, 0.26, 0.07, 1.0);
uniform vec4 gold2 : source_color = vec4(0.86, 0.60, 0.16, 1.0);
uniform vec4 gold3 : source_color = vec4(1.0, 0.82, 0.32, 1.0);
uniform vec4 gold4 : source_color = vec4(1.0, 0.96, 0.76, 1.0);
uniform vec4 gold_inner : source_color = vec4(0.22, 0.14, 0.04, 1.0);

float rand(vec2 cell) {
	uvec2 q = uvec2(ivec2(floor(cell)) + ivec2(7919, 104729));
	q *= uvec2(1597334673u, 3812015801u);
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

// Colour i (0-3, darkest to brightest) of the rim palette for a state.
vec4 rim_color(int st, int i) {
	if (st == 3) {
		vec4 g[4] = vec4[](gold1, gold2, gold3, gold4);
		return g[i];
	}
	if (st >= 1) {
		vec4 a[4] = vec4[](avail1, avail2, avail3, avail4);
		return a[i];
	}
	vec4 l[4] = vec4[](locked1, locked2, locked3, locked4);
	return l[i];
}

float sd_round_box(vec2 p, vec2 b, float r) {
	vec2 q = abs(p) - b + r;
	return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r;
}

void fragment() {
	vec2 px = floor(UV * rect_px) + 0.5;
	vec2 p = px - rect_px * 0.5;
	float ang = atan(p.y, p.x);          // -pi..pi around the frame
	float a01 = ang / 6.2831853 + 0.5;   // 0..1 around the frame
	float t = TIME * wave_speed;

	// Wavy outline: two travelling waves around the frame.
	// On hover the bumps also twist: the outer part of the band leads the inner
	// part, which reads as a swirl.
	float twist = hover * 0.35 * (length(p) - length(icon_px * 0.5));
	float w = sin(ang * waves + t * 6.2831853 + swirl_phase + twist) * 0.65
		+ sin(ang * (waves * 0.5 + 1.0) - t * 4.0 + 1.3 - swirl_phase * 0.6) * 0.2;
	float band_now = band + hover * hover_band;
	vec2 b = icon_px * 0.5 + gap + band_now * 0.5;
	// Signed distance from the band's centre line (< 0 = inside).
	float d = sd_round_box(p, b, corner) - w * (wave_amp + hover * hover_amp);
	float half_band = band_now * 0.5;

	vec4 col = vec4(0.0);

	vec4 inner = state == 3 ? gold_inner : avail_inner;

	if (d < -half_band) {
		// Inside: dark plate behind the icon, with a solid ring once bought.
		col = plate_color;
		if (state >= 2 && d > -half_band - 1.0 - flash * 2.0) col = inner;
	} else if (d <= half_band) {
		// The band: dark ink, with a glowing outer edge.
		col = ink_color;
		// Max rank gets a second, darker gold line on the inner edge: a gilded trim.
		if (state == 3 && d < -half_band + 1.0) col = gold1;
		if (d > half_band - 1.3) {
			float n = noise(vec2(a01 * 10.0, TIME * flicker_speed));
			float base = 0.6;                                         // locked: dull
			if (state == 1) base = 1.6 + 0.5 * sin(TIME * breath_speed);    // available: breathes
			if (state == 2) base = 1.9;                               // bought: steady
			if (state == 3) base = 1.5;                               // max: gold
			// Max rank: a bright glint slowly circles the rim.
			float sweep = 0.0;
			if (state == 3) {
				float da = abs(fract(a01 - TIME * 0.15 + 0.5) - 0.5);
				sweep = (1.0 - smoothstep(0.0, 0.08, da)) * 2.2;
			}
			float noise_amt = state == 0 ? 0.4 : 1.0;
			float lv = base + (n - 0.5) * noise_amt + sweep + flash * 2.5;
			// Violet rims never drop to the darkest step: it reads muddy against the ink.
			if (state == 1 || state == 2) lv = max(lv, avail_floor);
			col = rim_color(state, clamp(int(floor(lv)), 0, 3));
		}
	} else if (wisps > 0.0) {
		// Ink wisps drifting off the outside of the frame.
		float out_d = d - half_band;
		float n = noise(vec2(a01 * 18.0, out_d * 0.6 - TIME * 0.5));
		float reach = 3.0 * wisps;
		if (n * (1.0 - out_d / max(reach, 0.01)) > 0.45) col = ink_color;
	}
	COLOR = col;
}
