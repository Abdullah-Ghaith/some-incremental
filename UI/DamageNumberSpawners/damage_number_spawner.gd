class_name DamageNumberSpawner extends Node3D

@export_group("References")
@export var font: Font
@export var font_size: int = 32
@export var health_component: HealthComponent

@export_group("Colors")
@export var normal_color: Color = Color.WHITE
@export var critical_hit_color: Color = Color(0.0, 0.5, 0.5, 1.0)

@export_group("Movement")
@export var horizontal_spread: Vector2 = Vector2(-1.5, 1.5)   # min/max X & Z drift
@export var vertical_rise: Vector2 = Vector2(1.5, 2.5)        # min/max Y rise (POSITIVE = up)

@export_group("Animation")
@export var tween_length: float = 0.92
@export var pop_scale: float = 1.35
@export var pixel_size: float = 0.005
@export var tween_transition: Tween.TransitionType = Tween.TRANS_BACK
@export var tween_ease: Tween.EaseType = Tween.EASE_OUT

func _ready() -> void:
	health_component.damaged.connect(func(attack: Attack):
		spawn_label(attack.damage, attack.is_crit))

func spawn_label(number: float, critical_hit: bool = false) -> void:
	var new_label := Label3D.new()
	new_label.render_priority = 10
	new_label.top_level = false
	new_label.text = str(number)
	new_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED   # always face camera
	new_label.no_depth_test = true
	new_label.shaded = false
	new_label.pixel_size = pixel_size
	new_label.modulate = critical_hit_color if critical_hit else normal_color
	if font:
		new_label.font = font
	new_label.font_size = font_size

	add_child(new_label)
	new_label.global_position = get_parent().global_position

	var drift := Vector3(
		randf_range(horizontal_spread.x, horizontal_spread.y),
		randf_range(vertical_rise.x, vertical_rise.y),
		randf_range(horizontal_spread.x, horizontal_spread.y)
	)
	var target_pos := new_label.global_position + drift

	var label_tween := create_tween().set_trans(tween_transition).set_ease(tween_ease)
	label_tween.tween_property(new_label, "global_position", target_pos, tween_length)
	label_tween.parallel().tween_property(new_label, "scale", Vector3.ONE * pop_scale, tween_length)
	label_tween.parallel().tween_property(new_label, "modulate:a", 0.0, tween_length)
	label_tween.parallel().tween_property(new_label, "outline_modulate:a", 0.0, tween_length)
	label_tween.finished.connect(new_label.queue_free)
