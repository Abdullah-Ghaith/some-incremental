extends CanvasLayer

@onready var rect: ColorRect = $ColorRect
var mat: ShaderMaterial

func _ready() -> void:
	mat = rect.material
	rect.visible = false
	mat.set_shader_parameter("resolution", get_viewport().get_visible_rect().size)

# Dither circle grows until the screen is covered
func transition_in(duration := 0.8) -> void:
	rect.visible = true
	mat.set_shader_parameter("radius", 0.01)
	var t := create_tween()
	t.tween_property(mat, "shader_parameter/radius", 3.0, duration)
	await t.finished

# Circle shrinks away, revealing the new scene
func transition_out(duration := 0.8) -> void:
	var t := create_tween()
	t.tween_property(mat, "shader_parameter/radius", 0.01, duration)
	await t.finished
	rect.visible = false
