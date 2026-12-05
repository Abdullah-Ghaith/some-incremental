extends Node
class_name HealthComponent

@export var MAX_HEALTH : float = 10.0 :
	set(value):
		if value > MAX_HEALTH:
			health += value
		MAX_HEALTH = value

@export var revive_on_death : bool = false
@export var revive_time : float = 0.3

var health             : float
var half_hp_triggered  : bool = false


signal damaged(attack: Attack)
signal half_hp
signal died
signal revived

func _ready():
	health = MAX_HEALTH

func take_damage(attack: Attack) -> void:
	if self.get_parent().is_in_group("Enemy"):
		CombatBus.player_hit_landed.emit(attack.damage)

	# Take Damage
	health -= attack.damage
	damaged.emit(attack)
	
	if health <= MAX_HEALTH/2 and not half_hp_triggered:
		half_hp.emit()
		half_hp_triggered = true
	
	if health <= 0:
		_die()

func revive() -> void:
	health = MAX_HEALTH
	half_hp_triggered = false
	revived.emit()

func _die() -> void:
	died.emit()
	if revive_on_death:
		await get_tree().create_timer(revive_time).timeout
		revive()
