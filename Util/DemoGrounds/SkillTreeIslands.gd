class_name SkillTreeIslands
extends Node
## Puts an island under every skill and raises it when the skill is bought.

const MAX_ISLANDS := 48   # must match the shader

@export var background : ColorRect
@export var tree_root : Node
@export var island_size := 0.078   # in screen heights
@export var rise_speed := 2.5

var _heights := {}   # SkillNode -> current height


func _process(delta: float) -> void:
	var islands := PackedVector4Array()
	for skill : SkillNode in tree_root.find_children("*", "SkillNode", true, false):
		# locked = 0 (reef), available = 1 (sandbar), bought or maxed = 2 (grass)
		var target := minf(skill.frame.state, 2.0)
		var height : float = _heights.get(skill, target)
		height = lerpf(height, target, 1.0 - exp(-rise_speed * delta))
		_heights[skill] = height

		var at := skill.get_global_rect().get_center() / skill.get_viewport_rect().size
		islands.append(Vector4(at.x, at.y, island_size, height))

	var mat := background.material as ShaderMaterial
	mat.set_shader_parameter("island_count", islands.size())
	islands.resize(MAX_ISLANDS)
	mat.set_shader_parameter("islands", islands)
