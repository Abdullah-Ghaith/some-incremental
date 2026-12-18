@tool
class_name VisualShaderNodePixelDither
extends VisualShaderNodeCustom
## Drop-in "pixel art" node for any visual shader (VFX, props...).
## Cuts a colour down to a few steps and hides the steps with a 4x4 Bayer
## pattern locked to screen pixels, so it matches the game's PS1 dither.
## Optional: dithers alpha too (screen-door transparency instead of smooth fades).
##
## Wire: colour -> color, then color out -> wherever the colour went (Albedo/Emission).
## For fading effects also wire alpha -> alpha, alpha out -> Alpha.


func _get_name() -> String:
	return "PixelDither"


func _get_category() -> String:
	return "Pixel"


func _get_description() -> String:
	return "Posterize + Bayer-dither a colour (and optionally alpha), locked to screen pixels."


func _get_return_icon_type() -> PortType:
	return PORT_TYPE_VECTOR_3D


func _get_input_port_count() -> int:
	return 5


func _get_input_port_name(port: int) -> String:
	return ["color", "alpha", "color_steps", "alpha_steps", "dither_size"][port]


func _get_input_port_type(port: int) -> PortType:
	return [PORT_TYPE_VECTOR_3D, PORT_TYPE_SCALAR, PORT_TYPE_SCALAR, PORT_TYPE_SCALAR, PORT_TYPE_SCALAR][port]


func _get_input_port_default_value(port: int) -> Variant:
	match port:
		0: return Vector3(1, 1, 1)
		1: return 1.0
		2: return 5.0   # colour steps per channel
		3: return 1.0   # 1 = alpha is fully on/off (screen-door), higher = softer
		4: return 1.0   # 1 = dither cell is one game pixel; 2 = chunkier
	return null


func _get_output_port_count() -> int:
	return 2


func _get_output_port_name(port: int) -> String:
	return ["color", "alpha"][port]


func _get_output_port_type(port: int) -> PortType:
	return [PORT_TYPE_VECTOR_3D, PORT_TYPE_SCALAR][port]


func _get_global_code(mode: Shader.Mode) -> String:
	return """
float pixel_dither_threshold(vec2 fragcoord, float cell) {
	const float bayer[16] = float[16](0.0, 8.0, 2.0, 10.0, 12.0, 4.0, 14.0, 6.0, 3.0, 11.0, 1.0, 9.0, 15.0, 7.0, 13.0, 5.0);
	ivec2 p = ivec2(floor(fragcoord / max(cell, 1.0))) % 4;
	return (bayer[p.y * 4 + p.x] + 0.5) / 16.0;
}
"""


func _get_code(input_vars: Array[String], output_vars: Array[String], mode: Shader.Mode, type: VisualShader.Type) -> String:
	return """
float pd_t = pixel_dither_threshold(FRAGCOORD.xy, {size});
float pd_cs = max({csteps}, 1.0);
{ocol} = floor({col} * pd_cs + pd_t) / pd_cs;
float pd_as = max({asteps}, 1.0);
{oalpha} = clamp(floor({alpha} * pd_as + pd_t) / pd_as, 0.0, 1.0);
""".format({
		"size": input_vars[4], "csteps": input_vars[2], "asteps": input_vars[3],
		"col": input_vars[0], "alpha": input_vars[1],
		"ocol": output_vars[0], "oalpha": output_vars[1],
	})
