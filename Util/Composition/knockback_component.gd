extends Node
class_name KnockbackComponent
## Pushes character_body away from each hit its hitbox takes.

## Leave empty to use a sibling node named "HitboxComponent".
@export var hitbox_component: HitboxComponent
## Leave empty to use the scene's root.
@export var character_body: Node3D

# how much to scale the knockback force from the attack
@export var knockback_multiplier: float = 1.0  

func _ready() -> void:
	if hitbox_component == null:
		hitbox_component = get_parent().get_node_or_null("HitboxComponent") as HitboxComponent
	if character_body == null:
		character_body = owner as Node3D
	if hitbox_component:
		hitbox_component.hit_taken.connect(_apply_knockback)

func _apply_knockback(attack: Attack) -> void:
	if not character_body or attack.knockback_force <= 0.0:
		return
	var knockback_direction := character_body.global_position - attack.position
	knockback_direction.y = 0.0   # push along the ground
	var force = knockback_direction.normalized() * attack.knockback_force * knockback_multiplier
	if character_body.has_method("apply_knockback"):
		character_body.apply_knockback(force)
	elif "velocity" in character_body:
		character_body.velocity += force
