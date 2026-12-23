class_name InteractionPrompt extends Node3D
signal interact

@onready var animation_player: AnimationPlayer = $AnimationPlayer
@onready var interaction_button: Sprite3D = $InteractionButton
@onready var player_detector: PlayerDetector = $PlayerDetector


func _on_player_detector_player_detected(position: Vector3) -> void:
	animation_player.play("pulse_interaction")
	await animation_player.animation_finished
	if player_detector.player_in_area == true:
		animation_player.play("hover")


func _on_player_detector_player_exit_detected(position: Vector3) -> void:
	animation_player.stop()
	var tween = create_tween()
	tween.tween_property(interaction_button, "modulate:a", 0.0, 0.4).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
