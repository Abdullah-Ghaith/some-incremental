class_name HurtBoxComponent extends Area3D

@export var attack_data : AttackData = null

func _on_area_entered(area: Area3D) -> void:
	if area is HitboxComponent:
		var attack = Attack.new(attack_data, self.global_position)
		area.take_damage(attack)
