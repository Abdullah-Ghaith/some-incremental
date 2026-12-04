// Wavy "void" frame drawn around a skill icon: a band of dark ink whose outer
// edge glows and slowly undulates, with faint ink wisps trailing off it.
// Flat palette steps, no dithering. Driven by void_frame.gd, which sizes the
// rect to the icon plus a margin and sets rect_px / icon_px.
shader_type canvas_item;

// Size of this rect and of the icon, in art pixels. Set by void_frame.gd.
uniform vec2 rect_px = vec2(28.0, 28.0);
uniform vec2 icon_px = vec2(16.0, 16.0);
// 0 = locked, 1 = bought (not max), 2 = max rank (a hot spot circles the rim).
uniform int state : hint_range(0, 2) = 1;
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
uniform vec4 inner_glow_color : source_color = vec4(0.14, 0.07, 0.05, 1.0);
// Rim colours, coolest to hottest.
uniform vec4 rim1 : source_color = vec4(0.28, 0.15, 0.10, 1.0);
uniform vec4 rim2 : source_color = vec4(0.80, 0.35, 0.20, 1.0);
uniform vec4 rim3 : source_color = vec4(0.95, 0.58, 0.28, 1.0);
uniform vec4 rim4 : source_color = vec4(0.95, 0.85, 0.55, 1.0);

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

	if (d < -half_band) {
		// Inside: dark plate behind the icon, with a solid warm ring when owned.
		col = plate_color;
		if (state > 0 && d > -half_band - 1.0 - flash * 2.0) col = inner_glow_color;
	} else if (d <= half_band) {
		// The band: dark ink, with a glowing outer edge.
		col = ink_color;
		if (d > half_band - 1.3) {
			float n = noise(vec2(a01 * 10.0, TIME * flicker_speed));
			float base = state == 0 ? 0.4 : (state == 1 ? 1.4 : 2.0);
			// Max rank: a hot spot slowly circles the rim.
			float sweep = 0.0;
			if (state == 2) {
				float da = abs(fract(a01 - TIME * 0.12 + 0.5) - 0.5);
				sweep = (1.0 - smoothstep(0.0, 0.12, da)) * 1.6;
			}
			float lv = base + (n - 0.5) * 1.0 + sweep + flash * 2.5;
			vec4 pal[4] = vec4[](rim1, rim2, rim3, rim4);
			col = pal[clamp(int(floor(lv)), 0, 3)];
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
