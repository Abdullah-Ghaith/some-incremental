@tool
class_name SoulShard extends Area3D

enum Rarity { COMMON, UNCOMMON, RARE, EPIC, LEGENDARY }

const RARITY_COLORS := {
	Rarity.COMMON: Color("#9aa0a6"),
	Rarity.UNCOMMON: Color("#4ade80"),
	Rarity.RARE: Color("#3b82f6"),
	Rarity.EPIC: Color("#a855f7"),
	Rarity.LEGENDARY: Color("#fbbf24"),
}

@export var rarity: Rarity = Rarity.COMMON:
	set(value):
		rarity = value
		_apply_rarity()

@export var spin_speed := 1.0     # radians per second
@export var bob_height := 0.12
@export var bob_speed := 2.0

@export var mesh: MeshInstance3D

var _base_y := 0.0
var _time := 0.0
var _phase := 0.0
var _spin := 0.0
var _bob := 0.0

func _ready() -> void:
	_base_y = mesh.position.y
	_apply_rarity()
	if Engine.is_editor_hint():
		return
	_phase = randf() * TAU
	_spin = spin_speed * randf_range(0.7, 1.3)
	_bob = bob_speed * randf_range(0.8, 1.2)
	mesh.rotation.y = randf() * TAU

func _process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	_time += delta
	mesh.rotate_y(_spin * delta)
	mesh.position.y = _base_y + sin(_time * _bob + _phase) * bob_height

func _apply_rarity() -> void:
	if not is_node_ready():
		return
	mesh.set_instance_shader_parameter("tint", RARITY_COLORS[rarity])
