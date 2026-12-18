// PS1-style colour dithering for the whole screen.
// Put it on a full-screen ColorRect inside a CanvasLayer (layer below your UI).
// With the viewport stretch mode the canvas is also 640x360, so the pattern
// lands exactly on the game's pixels.
shader_type canvas_item;

uniform sampler2D screen_tex : hint_screen_texture, filter_nearest;
uniform float color_levels = 24.0;      // steps per channel (PS1 was 32; lower = more banding)
uniform float dither_strength = 1.0;    // 0 = plain posterize, 1 = full Bayer dither

const float BAYER[16] = float[16](
	0.0, 8.0, 2.0, 10.0,
	12.0, 4.0, 14.0, 6.0,
	3.0, 11.0, 1.0, 9.0,
	15.0, 7.0, 13.0, 5.0);

void fragment() {
	vec3 c = texture(screen_tex, SCREEN_UV).rgb;
	ivec2 p = ivec2(FRAGCOORD.xy) % 4;
	float threshold = (BAYER[p.y * 4 + p.x] + 0.5) / 16.0 - 0.5;   // -0.5..0.5
	c += threshold * dither_strength / color_levels;
	c = floor(c * color_levels + 0.5) / color_levels;
	COLOR = vec4(c, 1.0);
}
