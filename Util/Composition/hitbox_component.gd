extends Area3D
class_name HitboxComponent

@export var health_component: HealthComponent

func take_damage(attack: Attack) -> void:
	if health_component and health_component.health > 0:
		health_component.take_damage(attack)

func _ready():
	health_component.died.connect(func():
		set_deferred("monitorable", false)
		)
	
	health_component.revived.connect(func():
		set_deferred("monitorable", true)
		)
