class_name Enemy extends CharacterBody3D
## Base for ground enemies. Numbers live in `stats` (a GroundEnemyStats .tres).
## States move it with move_toward_target() / stand_still(), which also handle
## gravity and knockback, so states only decide *where* to go.

@export var stats : GroundEnemyStats
## How quickly knockback wears off (higher = shorter slide).
@export var knockback_decay : float = 8.0

@onready var health: HealthComponent = $HealthComponent
@onready var state_machine: StateMachine = $StateMachine
@onready var sprite: AnimatedSprite3D = $AnimatedSprite3D
@onready var hurt_box: HurtBoxComponent = $HurtBoxComponent

var gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")
var knockback := Vector3.ZERO


func _ready() -> void:
	add_to_group("Enemy")
	if stats == null:
		push_warning("%s has no stats; using defaults." % name)
		stats = GroundEnemyStats.new()
	health.MAX_HEALTH = stats.max_health
	health.health = stats.max_health
	if hurt_box.attack_data == null:
		hurt_box.attack_data = stats.attack
	health.died.connect(func(): state_machine.force_change_state("die"))


func get_player() -> Player:
	return get_tree().get_first_node_in_group("player") as Player


func distance_to_player() -> float:
	var p : Player = get_player()
	return INF if p == null else global_position.distance_to(p.global_position)


## Walk along the ground toward `target` at `speed`.
func move_toward_target(target: Vector3, speed: float, delta: float) -> void:
	var to := target - global_position
	to.y = 0.0
	var dir := to.normalized() if to.length() > 0.05 else Vector3.ZERO
	velocity.x = dir.x * speed
	velocity.z = dir.z * speed
	_step(delta)


func stand_still(delta: float) -> void:
	velocity.x = 0.0
	velocity.z = 0.0
	_step(delta)


## Called by KnockbackComponent.
func apply_knockback(force: Vector3) -> void:
	knockback += force


## Play an animation if the sprite has it. Returns false if it doesn't.
func play_anim(anim: StringName) -> bool:
	if sprite.sprite_frames and sprite.sprite_frames.has_animation(anim):
		sprite.play(anim)
		return true
	return false


func _step(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= gravity * delta
	velocity.x += knockback.x
	velocity.z += knockback.z
	move_and_slide()
	knockback *= exp(-knockback_decay * delta)
