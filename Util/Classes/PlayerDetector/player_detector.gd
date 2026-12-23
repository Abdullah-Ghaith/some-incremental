class_name PlayerDetector extends Area3D

var player_in_area : bool = false

signal player_detected(position: Vector3)
signal player_exit_detected(position: Vector3)


func _on_body_entered(body: Node3D) -> void:
	if body is Player:
		player_in_area = true
		player_detected.emit(body.global_position)


func _on_body_exited(body: Node3D) -> void:
	if body is Player:
		player_in_area = false
		player_exit_detected.emit(body.global_position)
