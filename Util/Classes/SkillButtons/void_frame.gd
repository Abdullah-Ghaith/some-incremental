@tool
class_name VoidFrame
extends ColorRect


## Space around the icon for the frame, in art pixels. Leave room for the
## thicker, deeper hover outline, or it gets clipped at the edges.
@export var margin_px := 8:
	set(v):
		margin_px = v
		_fit()
## 0 = locked, 1 = bought, 2 = max rank.
@export_range(0, 2) var state := 1:
	set(v):
		state = v
		_apply_state()
## Texture pixels per art pixel. If your icon PNG is upscaled (e.g. 16 px art
## saved at 64x64), set this to 4 so the frame's pixels match the icon's.
@export var texels_per_pixel := 1:
	set(v):
		texels_per_pixel = maxi(v, 1)
		_fit()
## Tint applied to the icon itself while locked.
@export var locked_tint := Color(0.4, 0.37, 0.37)

## Seconds to ease into / out of the hover look.
@export var hover_time := 0.15
## How fast the waves swirl around at full hover (radians per second).
@export var swirl_speed := 6.0

var _flash_tween: Tween
var _hover_tween: Tween
var _hover := 0.0
var _swirl_phase := 0.0

## Thicken and swirl the frame (call with true on mouse enter, false on exit).
func set_hover(on: bool) -> void:
	if _hover_tween:
		_hover_tween.kill()
	_hover_tween = create_tween()
	_hover_tween.tween_method(_set_hover_amount, _hover, 1.0 if on else 0.0, hover_time) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)

func _set_hover_amount(v: float) -> void:
	_hover = v
	(material as ShaderMaterial).set_shader_parameter("hover", v)

func _process(delta: float) -> void:
	if Engine.is_editor_hint() or _hover <= 0.0:
		return
	# Advance the swirl here rather than in the shader, so speeding up on hover
	# continues smoothly from where the waves are instead of jumping.
	_swirl_phase = fmod(_swirl_phase + delta * swirl_speed * _hover, TAU * 100.0)
	(material as ShaderMaterial).set_shader_parameter("swirl_phase", _swirl_phase)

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
	var art := Vector2(tex.get_size()) / float(texels_per_pixel)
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
