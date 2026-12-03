@tool
class_name VoidFrame
extends ColorRect
## Wavy void frame around a skill icon. Add it as a child of the TextureButton
## (or TextureRect) and give it a ShaderMaterial with void_frame.gdshader.
## It sizes itself to the icon plus a margin and draws behind it.
## A shader can only draw inside its own rect, which is why the frame is a
## separate, slightly larger node rather than a shader on the icon itself.

## Space around the icon for the frame, in art pixels.
@export var margin_px := 6:
	set(v):
		margin_px = v
		_fit()
## 0 = locked, 1 = bought, 2 = max rank.
@export_range(0, 2) var state := 1:
	set(v):
		state = v
		_apply_state()
## Tint applied to the icon itself while locked.
@export var locked_tint := Color(0.4, 0.37, 0.37)

var _flash_tween: Tween

func _ready() -> void:
	show_behind_parent = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	if not Engine.is_editor_hint() and material:
		material = material.duplicate()  # each icon gets its own state
	var parent := get_parent() as Control
	if parent and not parent.resized.is_connected(_fit):
		parent.resized.connect(_fit)
	_fit()
	_apply_state()

## Short flare on the frame, e.g. when a rank is bought.
func flash() -> void:
	if _flash_tween:
		_flash_tween.kill()
	_flash_tween = create_tween()
	_flash_tween.tween_method(_set_flash, 1.0, 0.0, 0.6)

func _set_flash(v: float) -> void:
	(material as ShaderMaterial).set_shader_parameter("flash", v)

func _icon_texture() -> Texture2D:
	var p := get_parent()
	if p is TextureButton:
		return p.texture_normal
	if p is TextureRect:
		return p.texture
	return null

func _fit() -> void:
	var parent := get_parent() as Control
	var tex := _icon_texture()
	if not is_inside_tree() or parent == null or tex == null or not material:
		return
	var art := Vector2(tex.get_size())
	var px_scale := parent.size.x / art.x   # screen units per art pixel
	var m := margin_px * px_scale
	position = -Vector2(m, m)
	size = parent.size + Vector2(m, m) * 2.0
	var mat := material as ShaderMaterial
	mat.set_shader_parameter("icon_px", art)
	mat.set_shader_parameter("rect_px", art + Vector2(margin_px, margin_px) * 2.0)

func _apply_state() -> void:
	if not is_inside_tree():
		return
	if material:
		(material as ShaderMaterial).set_shader_parameter("state", state)
	# Dim the icon itself (self_modulate doesn't affect this child frame).
	var parent := get_parent() as CanvasItem
	if parent:
		parent.self_modulate = locked_tint if state == 0 else Color.WHITE
