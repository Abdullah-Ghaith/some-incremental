class_name Attack
extends Resource

var damage: float
var crit_chance: float
var crit_modifier: float
var knockback_force: float
## Where the hit came from (the attacker's hurt box).
var position: Vector3

var is_crit: bool = false

func _init(data: AttackData = null, p_position: Vector3 = Vector3.ZERO):
	if data == null:
		return
	
	crit_chance = data.crit_chance
	crit_modifier = data.crit_modifier
	knockback_force = data.knockback_force
	position = p_position
	
	# Automatically calculate crit
	is_crit = 100*randf() <= crit_chance
	
	if is_crit:
		damage = data.damage * crit_modifier
	else:
		damage = data.damage
