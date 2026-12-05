extends Area3D
class_name HitboxComponent
## The area that gets hit. Passes each hit to the HealthComponent, then emits
## hit_taken so other components (e.g. KnockbackComponent) can react.

signal hit_taken(attack: Attack)

@export var health_component: HealthComponent

func take_damage(attack: Attack) -> void:
	if health_component and health_component.health > 0:
		health_component.take_damage(attack)
		hit_taken.emit(attack)

func _ready():
	if health_component == null:
		health_component = get_parent().get_node_or_null("HealthComponent") as HealthComponent
	if health_component == null:
		push_warning("HitboxComponent on %s has no HealthComponent." % get_parent().name)
		return
	health_component.died.connect(func():
		set_deferred("monitorable", false)
		)
	
	health_component.revived.connect(func():
		set_deferred("monitorable", true)
		)
