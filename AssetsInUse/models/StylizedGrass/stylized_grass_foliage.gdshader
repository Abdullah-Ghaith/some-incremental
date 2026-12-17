shader_type spatial;
render_mode cull_disabled, specular_disabled, shadows_disabled;

#include "res://addons/terrabrush/Resources/Shaders/foliage_multimesh_shader_include.gdshaderinc"
#include "res://Util/Common Shaders/toon_lighting.gdshaderinc"

uniform vec4 BaseColor : source_color = vec4(0.141176, 0.156863, 0.074510, 1.0);
uniform vec4 TipColor : source_color = vec4(0.384314, 0.529412, 0.301961, 1.0);
uniform sampler2D WindNoise : hint_default_white, repeat_enable, filter_linear;
uniform vec2 WindDirection = vec2(1.0, 0.3);
uniform float WindSpeed = 0.05;   // how fast gusts travel
uniform float WindScale = 0.02;   // gust size (smaller = bigger gusts)
uniform float WindSway = 0.35;    // how far tips bend

varying flat vec3 _instancePosition;

void vertex() {
	// This clump's world grid position (same maths TerraBrush uses).
	vec3 cell = vec3(INSTANCE_CUSTOM.r - InitialCellWidth / 2.0, 0.0,
		INSTANCE_CUSTOM.b - InitialCellWidth / 2.0) - OffsetPosition;
	cell.x += roundEven(GlobalPosition.x);
	cell.z += roundEven(GlobalPosition.z);

	vec2 dir = normalize(WindDirection);
	float gust = texture(WindNoise, cell.xz * WindScale - dir * TIME * WindSpeed).r;
	float tip = clamp(1.0 - UV.y, 0.0, 1.0);   // 0 at root, 1 at tip
	vec3 bend = vec3(dir.x, 0.0, dir.y) * (gust - 0.3) * WindSway * tip * tip;

	// TerraBrush spins each clump randomly after this; undo that for the bend
	// so the whole field leans the same way.
	float r = hash_noise_range(cell).x;
	bend = rotateY(mix(0.0, radians(360.0), r)) * bend;
	VERTEX += bend;
	VERTEX.y -= length(bend) * 0.4 * tip;

	_instancePosition = vec3(0.0);
	calculateFoliageVertex(INSTANCE_ID, INSTANCE_CUSTOM, VERTEX, NORMAL, COLOR, _instancePosition);
}

void fragment() {
	ALBEDO = mix(BaseColor.rgb, TipColor.rgb, clamp(1.0 - UV.y, 0.0, 1.0));
	ROUGHNESS = 1.0;
	NORMAL = (VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz;   // lit like it faces the sky: flat stylized look
}
