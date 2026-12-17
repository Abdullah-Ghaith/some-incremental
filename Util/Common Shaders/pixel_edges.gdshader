// t3ssel8r-style pixel edges, as a full-screen pass.
// Put it on a MeshInstance3D with a 2x2 QuadMesh, child of the camera.
// It only touches edge pixels; everything else is left alone.
// Dark outline where an object sits in front of something further away;
// light highlight on creases where the surface normal turns (convex edges).
shader_type spatial;
render_mode unshaded, fog_disabled, blend_mix, depth_test_disabled, depth_draw_never, cull_disabled, shadows_disabled;

uniform sampler2D screen_tex : hint_screen_texture, filter_nearest;
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest;
uniform sampler2D normal_tex : hint_normal_roughness_texture, filter_nearest;

uniform float depth_threshold = 0.04;   // relative depth jump that counts as a silhouette
uniform float normal_threshold = 0.5;   // how sharp a crease must be to highlight
uniform float outline_darken = 0.5;    // outline = the pixel's own colour times this
uniform float highlight_brighten = 1.45; // crease = the pixel's own colour times this (keeps its hue)
uniform float max_distance = 30.0;     // no crease highlights beyond this: far-away detail is just noise
uniform float outline_max_distance = 300.0; // silhouettes (hills against sky, far towers) keep outlines much further
uniform float fade_distance = 8.0;     // edges fade out over this many metres before max_distance

group_uniforms far_dither;
uniform bool far_dither_enabled = false;
uniform vec3 far_dither_color : source_color = vec3(0.56, 0.6, 0.66); // match the sky near the horizon
uniform float far_dither_start = 40.0;
uniform float far_dither_end = 160.0;
uniform float far_dither_max = 0.75;   // never fully hide the distance
group_uniforms;

const float BAYER[16] = float[16](
	0.0, 8.0, 2.0, 10.0,
	12.0, 4.0, 14.0, 6.0,
	3.0, 11.0, 1.0, 9.0,
	15.0, 7.0, 13.0, 5.0);

void vertex() {
	POSITION = vec4(VERTEX.xy, 1.0, 1.0);
}

float linear_depth(vec2 uv, mat4 inv_proj) {
	float d = texture(depth_tex, uv).r;
	vec4 v = inv_proj * vec4(uv * 2.0 - 1.0, d, 1.0);
	return -v.z / v.w;
}

vec3 view_normal(vec2 uv) {
	return normalize(texture(normal_tex, uv).xyz * 2.0 - 1.0);
}

void fragment() {
	vec2 px = 1.0 / VIEWPORT_SIZE;
	vec2 uv = SCREEN_UV;
	float d0 = linear_depth(uv, INV_PROJECTION_MATRIX);
	vec3 n0 = view_normal(uv);
	vec2 offs[4] = { vec2(px.x, 0.0), vec2(-px.x, 0.0), vec2(0.0, px.y), vec2(0.0, -px.y) };

	float outline = 0.0;
	float crease = 0.0;
	for (int i = 0; i < 4; i++) {
		float dn = linear_depth(uv + offs[i], INV_PROJECTION_MATRIX);
		// Neighbour is clearly closer: we're the background pixel next to a silhouette.
		if (d0 - dn > depth_threshold * d0) {
			outline = 1.0;
		}
		// Similar depth but the normal turns: a crease. Only light the near side,
		// so each crease gets a one-pixel highlight instead of two.
		vec3 nn = view_normal(uv + offs[i]);
		// ...and only where this pixel faces more upward than its neighbour, so
		// creases get a lit top edge rather than highlights on every side.
		vec3 up = (VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz;
		if (abs(d0 - dn) < depth_threshold * d0 && dot(n0, nn) < normal_threshold && dot(n0 - nn, up) > 0.0) {
			crease = 1.0;
		}
	}

	// Only draw on edge pixels; everything else stays untouched (alpha 0),
	// so water, sprites and other transparent things still show.
	// Edge pixels take their own colour, darker or brighter, so a crease on dark
	// wood stays wood-coloured instead of turning grey.
	vec3 c = texture(screen_tex, uv).rgb;
	float near = 1.0 - smoothstep(max_distance - fade_distance, max_distance, d0);
	float near_outline = 1.0 - smoothstep(outline_max_distance - fade_distance, outline_max_distance, d0);
	outline *= near_outline;
	crease *= near;
	if (outline > 0.0) {
		ALBEDO = c * outline_darken;
		ALPHA = near_outline;
	} else if (crease > 0.0) {
		ALBEDO = c * highlight_brighten;
		ALPHA = near;
	} else {
		ALPHA = 0.0;
	}
	// Dithered haze: far pixels switch to the haze colour in a Bayer pattern
	// (all or nothing per pixel, so it never washes out transparent things like water).
	float raw = texture(depth_tex, uv).r;
	if (far_dither_enabled && raw > 0.0) {
		float amount = smoothstep(far_dither_start, far_dither_end, d0) * far_dither_max;
		ivec2 p = ivec2(FRAGCOORD.xy) % 4;
		if (amount > (BAYER[p.y * 4 + p.x] + 0.5) / 16.0) {
			ALBEDO = far_dither_color;
			ALPHA = 1.0;
		}
	}
}
