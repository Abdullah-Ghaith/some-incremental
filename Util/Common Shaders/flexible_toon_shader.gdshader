shader_type spatial;

uniform vec4 albedo : source_color = vec4(1.0);
uniform sampler2D albedo_texture : source_color, hint_default_white;

#include "res://Util/Common Shaders/toon_lighting.gdshaderinc"

void fragment() {
	ALBEDO = albedo.rgb * texture(albedo_texture, UV).rgb;
}
