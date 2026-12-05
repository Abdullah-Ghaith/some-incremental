shader_type spatial;

instance uniform vec4 tint : source_color = vec4(1.0);
uniform float emission_strength = 1.2;
uniform float rim_power = 3.0;

void fragment() {
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), rim_power);
	ALBEDO = tint.rgb;
	ROUGHNESS = 0.35;
	EMISSION = tint.rgb * (emission_strength * 0.3 + rim * emission_strength);
}
