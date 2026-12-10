shader_type spatial;
// Stage 1: unshaded so lights don't affect it; see-through; no depth writes.
render_mode unshaded, cull_disabled, shadows_disabled, blend_mix, depth_draw_never;

// Stage 2: art-pixels across one puff.
uniform float pixels : hint_range(4.0, 32.0) = 14.0;
// Stage 3: stepped edge fade.
uniform float soft_edge : hint_range(0.0, 0.8) = 0.3;
uniform float alpha_steps : hint_range(1.0, 8.0) = 3.0;
// Stage 4: how lumpy the outline is.
uniform float lumpiness : hint_range(0.0, 0.6) = 0.18;
// Stage 5: life fraction (0-1) when the hole starts opening.
uniform float dissolve_start : hint_range(0.0, 1.0) = 0.5;
// Stage 6: brightness; above 1 lets Glow bloom it.
uniform float emission : hint_range(0.0, 8.0) = 1.6;

// Values passed from vertex() to fragment().
varying flat float seed;   // Stage 4: different random number per particle
varying float life;        // Stage 5: particle age, 0 = born, 1 = dying

// ---- Stage 4 helpers ----
// Turns any number into a random-looking 0..1 value (same input = same output).
float hash(float n) {
	uint x = uint(int(n * 7919.0) + 104729);
	x = (x ^ 61u) ^ (x >> 16u);
	x *= 9u;
	x ^= x >> 4u;
	x *= 0x27d4eb2du;
	x ^= x >> 15u;
	return float(x) / 4294967295.0;
}

// Smooth random wobble along x. `s` picks a different wobble per particle.
float vnoise(float x, float s) {
	float i = floor(x);
	float f = fract(x);
	f = f * f * (3.0 - 2.0 * f);
	return mix(hash(i + s * 13.0), hash(i + 1.0 + s * 13.0), f);
}

void vertex() {
	// ---- Stage 7: always face the camera, upright, keeping the particle's position and scale ----
	mat4 facing = mat4(
		normalize(INV_VIEW_MATRIX[0]),   // camera's right
		normalize(INV_VIEW_MATRIX[1]),   // camera's up
		normalize(INV_VIEW_MATRIX[2]),   // camera's back
		MODEL_MATRIX[3]);                // particle's position
	mat4 scale = mat4(
		vec4(length(MODEL_MATRIX[0].xyz), 0.0, 0.0, 0.0),
		vec4(0.0, length(MODEL_MATRIX[1].xyz), 0.0, 0.0),
		vec4(0.0, 0.0, length(MODEL_MATRIX[2].xyz), 0.0),
		vec4(0.0, 0.0, 0.0, 1.0));
	MODELVIEW_MATRIX = VIEW_MATRIX * facing * scale;
	MODELVIEW_NORMAL_MATRIX = mat3(MODELVIEW_MATRIX);

	// Stage 4: per-particle random seed.
	seed = float(INSTANCE_ID) + 0.37;
	// Stage 5: the particle system writes the age fraction here.
	life = INSTANCE_CUSTOM.y;
}

void fragment() {
	// ---- Stage 2: snap to the art-pixel grid ----
	vec2 cell = floor(UV * pixels);
	vec2 p = (cell + 0.5) / pixels * 2.0 - 1.0;   // -1..1, centre = 0
	float r = length(p);                           // Stage 1: distance from centre

	// ---- Stage 4: lumpy outline ----
	float ang = atan(p.y, p.x) / 6.2831853 + 0.5; // angle around centre, 0..1
	float edge = 1.0 - lumpiness * vnoise(ang * 5.0, seed);

	// ---- Stage 3: stepped fade at the outer edge ----
	float band = max(soft_edge * edge, 0.001);
	float a_out = clamp((edge - r) / band, 0.0, 1.0);

	// ---- Stage 5: donut dissolve ----
	float d = clamp((life - dissolve_start) / max(1.0 - dissolve_start, 0.001), 0.0, 1.0);
	vec2 hole_c = (vec2(hash(seed + 1.0), hash(seed + 2.0)) - 0.5) * 0.5;  // random off-centre
	float hole_r = d * (edge + 0.15);                                       // grows past the edge
	float hd = length(p - hole_c);
	float a_in = hole_r > 0.0 ? clamp((hd - hole_r) / band, 0.0, 1.0) : 1.0;

	// ---- Stage 3: combine and posterise ----
	float a = min(a_out, a_in);              // gone if outside the edge OR inside the hole
	a = ceil(a * alpha_steps) / alpha_steps; // a few hard steps, never smooth
	if (a <= 0.0) {
		discard;
	}

	// ---- Stage 6: colour from the particle's Color Ramp ----
	// Godot hands particle colours over in sRGB; convert so they look as picked.
	vec3 col = mix(COLOR.rgb / 12.92,
		pow((COLOR.rgb + 0.055) / 1.055, vec3(2.4)),
		step(0.04045, COLOR.rgb));
	ALBEDO = col * emission;
	ALPHA = a * COLOR.a;
}
