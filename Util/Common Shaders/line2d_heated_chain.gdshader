// Heated chain for a Line2D link. On unlock, a hot band runs along the chain
// from the first point (parent) to the last (child), then the chain keeps a
// faint, slowly shimmering glow. Driven by heated_chain.gd.
// Line2D needs: Texture Mode = Tile, CanvasItem > Texture > Repeat = Enabled.
shader_type canvas_item;

// Number of texture repeats along the line. Set by heated_chain.gd.
uniform float tiles = 1.0;
// Position of the hot band: 0 = at the parent, 1 = at the child. < 0 = not started.
uniform float flow = -1.0;
// 0 = cold chain, 1 = fully unlocked (resting glow on).
uniform float unlocked : hint_range(0.0, 1.0) = 0.0;
// Resting glow once unlocked, and how much it shimmers.
uniform float rest_heat : hint_range(0.0, 1.0) = 0.45;
uniform float shimmer : hint_range(0.0, 1.0) = 0.2;
uniform float shimmer_speed = 0.4;
// Length of the hot band's tail, as a fraction of the chain.
uniform float front_width = 0.4;
uniform float front_heat = 2.0;
// Texture pixels darker than this (the outline) never heat up.
uniform float dark_cutoff : hint_range(0.0, 1.0) = 0.1;
uniform float dither : hint_range(0.0, 1.0) = 1.0;

// Heat colours, from the background palette.
uniform vec4 heat1 : source_color = vec4(0.52, 0.24, 0.20, 1.0);
uniform vec4 heat2 : source_color = vec4(0.80, 0.35, 0.20, 1.0);
uniform vec4 heat3 : source_color = vec4(0.95, 0.58, 0.28, 1.0);
uniform vec4 heat4 : source_color = vec4(0.95, 0.85, 0.55, 1.0);

void fragment() {
	// COLOR already holds the texture pixel times the line colour.
	float s = UV.x / tiles;                       // 0..1 along the chain
	vec2 texel = floor(UV * vec2(textureSize(TEXTURE, 0)));
	float lum = dot(COLOR.rgb, vec3(0.3, 0.59, 0.11));

	// Hot band: crisp front at `flow`, tail fading behind it.
	float behind = flow - s;
	float front = smoothstep(-0.03, 0.0, behind) * (1.0 - smoothstep(0.0, front_width, behind));
	// Resting glow, only where the band has already passed. A slow wave runs
	// along it so the chain looks alive.
	float wave = 0.5 + 0.5 * sin((s * tiles * 0.35 - TIME * shimmer_speed) * 6.2831853);
	float rest = unlocked * smoothstep(0.0, 0.05, behind + 0.05 * unlocked) * (rest_heat + shimmer * wave);
	float heat = max(front * front_heat, rest);

	// Brighter texture pixels (the link faces) heat up first; dithered bands.
	bool checker = mod(texel.x + texel.y, 2.0) < 1.0;
	float lv = heat * (0.5 + lum * 2.0) * 3.0 + (checker ? 0.25 : -0.25) * dither;
	int idx = int(floor(lv));
	if (COLOR.a > 0.5 && lum > dark_cutoff && idx >= 1) {
		vec4 pal[4] = vec4[](heat1, heat2, heat3, heat4);
		COLOR.rgb = pal[min(idx, 4) - 1].rgb;
	}
}
