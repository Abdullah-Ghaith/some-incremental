// Greys out a skill icon (used by void_frame.gd for locked skills).
shader_type canvas_item;

// 0 = full colour, 1 = fully grey.
uniform float grey : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	float l = dot(COLOR.rgb, vec3(0.3, 0.59, 0.11));
	COLOR.rgb = mix(COLOR.rgb, vec3(l), grey);
}
