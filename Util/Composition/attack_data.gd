extends Resource
class_name AttackData

@export var damage        : float
@export var crit_chance   : float
@export var crit_modifier : float
## How hard the hit pushes the target away (0 = no push).
@export var knockback_force : float = 0.0
