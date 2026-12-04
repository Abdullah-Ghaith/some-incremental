// Dithered darkness inside a box. Put the box in a cave opening (sticking out
// of the cave): anything seen through it, the sky included, fades to black the
// further the view travels inside the box. Retro ordered dither, in bands.
// Use with void_volume.gd, which makes the box and keeps it 1x1x1 (scale the
// node to size it).
shader_type spatial;
// Back faces only, so it still draws when the camera is inside the box.
// Depth test off: the shader works out what's in front from the depth texture.
render_mode unshaded, cull_front, depth_draw_never, depth_test_disabled, fog_disabled, shadows_disabled;

uniform sampler2D depth_tex : hint_depth_texture, filter_nearest;

uniform vec4 color : source_color = vec4(0.0, 0.0, 0.0, 1.0);
// Metres of darkness the view must pass through to reach full black.
uniform float fade_length : hint_range(0.1, 50.0) = 6.0;
// > 1 keeps the entrance lighter for longer, < 1 darkens it sooner.
uniform float falloff : hint_range(0.2, 4.0) = 0.9;
// Screen pixels per dither cell. Bigger = chunkier.
uniform float pixel_size : hint_range(1.0, 16.0) = 3.0;
// Grey steps between clear and black. 0 = pure on/off dither (crunchiest).
uniform int bands : hint_range(0, 8) = 3;

float bayer2(vec2 a) {
	a = floor(a);
	return fract(a.x / 2.0 + a.y * a.y * 0.75);
}
float bayer4(vec2 a) { return bayer2(0.5 * a) * 0.25 + bayer2(a); }
float bayer8(vec2 a) { return bayer4(0.5 * a) * 0.25 + bayer2(a); }

void fragment() {
	// View ray from the camera to this back-face pixel, in the box's own space
	// (box spans -0.5..0.5). t = 0 at the camera, t = 1 at this pixel.
	mat4 to_box = inverse(MODEL_MATRIX);
	vec3 cam = (to_box * vec4(CAMERA_POSITION_WORLD, 1.0)).xyz;
	vec3 hit = (to_box * (INV_VIEW_MATRIX * vec4(VERTEX, 1.0))).xyz;
	vec3 dir = hit - cam;
	vec3 inv = 1.0 / dir;
	vec3 ta = (vec3(-0.5) - cam) * inv;
	vec3 tb = (vec3(0.5) - cam) * inv;
	vec3 tlo = min(ta, tb);
	vec3 thi = max(ta, tb);
	float t_in = max(max(max(tlo.x, tlo.y), tlo.z), 0.0);
	float t_out = min(min(thi.x, thi.y), thi.z);

	// Stop where the scene is (a wall, the floor, lava...). The sky has no depth,
	// so the view runs all the way through the box.
	float ray_len = length(VERTEX);
	float depth = texture(depth_tex, SCREEN_UV).r;
	if (depth > 0.000001) {
		vec4 v = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, depth, 1.0);
		t_out = min(t_out, length(v.xyz / v.w) / ray_len);
	}
	float thick = max(t_out - t_in, 0.0) * ray_len;   // metres inside the box

	float d = pow(clamp(thick / fade_length, 0.0, 1.0), falloff);
	float b = bayer8(floor(FRAGCOORD.xy / pixel_size));
	float a;
	if (bands > 0) {
		float x = d * float(bands);
		a = (floor(x) + step(b, fract(x))) / float(bands);
	} else {
		a = step(b, d) * step(0.001, d);
	}
	ALBEDO = color.rgb;
	ALPHA = a * color.a;
}
