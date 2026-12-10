class_name FireBall
extends Node3D

@export var speed := 18.0
@export var gravity := 6.0        # 0 = straight line; higher = drops in an arc
@export var max_life := 100.0
@export_flags_3d_physics var hit_mask := 1   # which layers it collides with

var velocity := Vector3.ZERO
var _age := 0.0


func launch(from: Vector3, direction: Vector3) -> void:
	global_position = from
	velocity = direction.normalized() * speed


func _physics_process(delta: float) -> void:
	_age += delta
	velocity.y -= gravity * delta                      # arc downward over time
	var next := global_position + velocity * delta

	# Ray from where we are to where we're going: did we pass through something?
	var query := PhysicsRayQueryParameters3D.create(global_position, next, hit_mask)
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if hit or _age > max_life:
		_explode(hit.get("position", global_position))
		return
	global_position = next


func _explode(at: Vector3) -> void:
	# Leave the trails behind so they fade out instead of vanishing.
	for trail in [$FireTrail, $SmokeTrail]:
		trail.emitting = false
		trail.reparent(get_parent())
		get_tree().create_timer(trail.lifetime + 0.2).timeout.connect(trail.queue_free)
	# TODO: spawn your explosion scene at `at` here
	queue_free()
