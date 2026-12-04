class_name HeatedChain
extends Line2D
## A Line2D link that heats up when unlocked. Use with heated_chain.gdshader.
## The first point should be the parent node, the last point the child:
## the heat runs from first to last.
## Call play_unlock() when the link opens; await heat_arrived (or connect it)
## to react when the heat reaches the child, e.g. to pulse the background.

signal heat_arrived

## Seconds for the hot band to travel the length of the chain.
@export var flow_time := 0.6
## Start already unlocked (resting glow, no animation).
@export var start_unlocked := false

var _mat: ShaderMaterial
var _tween: Tween

func _ready() -> void:
	# Each chain needs its own copy of the material, or they all heat together.
	_mat = (material as ShaderMaterial).duplicate()
	material = _mat
	texture_mode = Line2D.LINE_TEXTURE_TILE
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	update_tiles()
	if start_unlocked:
		_mat.set_shader_parameter("flow", 2.0)
		_mat.set_shader_parameter("unlocked", 1.0)

## Call again if you change the points or width after _ready.
func update_tiles() -> void:
	if texture == null or points.size() < 2:
		return
	var length := 0.0
	for i in points.size() - 1:
		length += points[i].distance_to(points[i + 1])
	var tile_length := texture.get_width() * width / texture.get_height()
	_mat.set_shader_parameter("tiles", length / tile_length)

func play_unlock() -> void:
	if _tween:
		_tween.kill()
	var front_width: float = _mat.get_shader_parameter("front_width")
	_mat.set_shader_parameter("unlocked", 0.0)
	_tween = create_tween()
	_tween.tween_method(_set_flow, 0.0, 1.0, flow_time)
	_tween.tween_callback(heat_arrived.emit)
	# Let the tail run off the end while the resting glow fades in.
	_tween.tween_method(_set_flow, 1.0, 1.0 + front_width, flow_time * front_width)
	_tween.parallel().tween_method(_set_unlocked, 0.0, 1.0, 0.5)

func set_locked() -> void:
	if _tween:
		_tween.kill()
	_set_flow(-1.0)
	_set_unlocked(0.0)

func _set_flow(v: float) -> void:
	_mat.set_shader_parameter("flow", v)

func _set_unlocked(v: float) -> void:
	_mat.set_shader_parameter("unlocked", v)

## Show as already unlocked, no animation (e.g. when loading a save).
func set_unlocked_now() -> void:
	if _tween:
		_tween.kill()
	_set_flow(2.0)
	_set_unlocked(1.0)
