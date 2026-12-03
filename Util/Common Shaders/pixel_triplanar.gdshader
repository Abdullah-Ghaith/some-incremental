// World-space pixel texture for static level geometry.
// Projects a pixel-art texture from X, Y and Z by position, so every mesh
// gets the same pixel size with no UV work.
shader_type spatial;

// Texture for walls and other side faces.
uniform sampler2D side_texture : source_color, filter_nearest_mipmap, repeat_enable;
// Texture for upward-facing faces (e.g. moss on top of walls).
uniform sampler2D top_texture : source_color, filter_nearest_mipmap, repeat_enable;
uniform bool use_top_texture = false;

// Texture pixels per metre of world space. Keep this the same on every material.
uniform float pixels_per_metre = 16.0;
// Width of the textures in pixels (32 for 32x32 tiles).
uniform float texture_size = 32.0;
// Project in the object's own space instead of world space, for rotated pieces.
uniform bool object_space = false;
uniform vec4 tint : source_color = vec4(1.0);

// Per-stone shading: every brick gets its own brightness, so walls never
// look stamped. Brick size and row offset must match your texture.
uniform bool stone_variation = false;
uniform vec2 brick_size_px = vec2(16.0, 8.0);
uniform float row_offset_px = 8.0;
uniform float stone_strength : hint_range(0.0, 0.6) = 0.3;
// Big pixel-crisp stains (damp, grime) that break up large walls.
uniform float stain_strength : hint_range(0.0, 0.6) = 0.0;
uniform float stain_scale_m = 3.0;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float value_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x),
		mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

varying vec3 proj_pos;
varying vec3 proj_normal;

void vertex() {
	if (object_space) {
		proj_pos = VERTEX;
		proj_normal = NORMAL;
	} else {
		proj_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
		proj_normal = (MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz;
	}
}

void fragment() {
	vec3 n = normalize(proj_normal);
	vec3 a = abs(n);
	float tiles_per_metre = pixels_per_metre / texture_size;

	// Pick one axis (hard switch keeps pixels crisp) and build UVs so that
	// texture "up" is world up on side faces.
	vec2 uv;
	vec2 dx;
	vec2 dy;
	vec3 pdx = dFdx(proj_pos);
	vec3 pdy = dFdy(proj_pos);
	bool is_top = false;
	if (a.y >= a.x && a.y >= a.z) {
		uv = proj_pos.xz;
		dx = pdx.xz;
		dy = pdy.xz;
		is_top = n.y > 0.0;
	} else if (a.x >= a.z) {
		float s = sign(n.x);
		uv = vec2(-proj_pos.z * s, -proj_pos.y);
		dx = vec2(-pdx.z * s, -pdx.y);
		dy = vec2(-pdy.z * s, -pdy.y);
	} else {
		float s = sign(n.z);
		uv = vec2(proj_pos.x * s, -proj_pos.y);
		dx = vec2(pdx.x * s, -pdx.y);
		dy = vec2(pdy.x * s, -pdy.y);
	}
	uv *= tiles_per_metre;
	// Gradients from the continuous position avoid a seam line where the axis switches.
	dx *= tiles_per_metre;
	dy *= tiles_per_metre;

	vec4 c;
	if (is_top && use_top_texture) {
		c = textureGrad(top_texture, uv, dx, dy);
	} else {
		c = textureGrad(side_texture, uv, dx, dy);
	}
	bool on_top = is_top && use_top_texture;
	// Position in texture pixels, snapped so all shading stays pixel-crisp.
	vec2 pix = floor(uv * texture_size);
	if (stone_variation && !on_top) {
		float row = floor(pix.y / brick_size_px.y);
		float off = mod(row, 2.0) * row_offset_px;
		vec2 cell = vec2(floor((pix.x + off) / brick_size_px.x), row);
		c.rgb *= 1.0 + (hash(cell) - 0.5) * 2.0 * stone_strength;
	}
	if (stain_strength > 0.0) {
		float px_per_stain = pixels_per_metre * stain_scale_m;
		float s = value_noise(pix / px_per_stain) * 0.7 + value_noise(pix / (px_per_stain * 0.35)) * 0.3;
		// Two hard steps instead of a smooth gradient, to match pixel art.
		c.rgb *= 1.0 - stain_strength * (step(0.55, s) * 0.6 + step(0.68, s) * 0.4);
	}
	ALBEDO = c.rgb * tint.rgb;
	ROUGHNESS = 1.0;
	SPECULAR = 0.2;
}
