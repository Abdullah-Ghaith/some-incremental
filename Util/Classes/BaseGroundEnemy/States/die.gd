extends State
## Stops everything, drops shards, plays "die" if the sprite has it (else
## squashes away), then removes the enemy.

## Your shard pickup scene. Spawned (stats.soul_shards) times.
@export var shard_scene : PackedScene
## Pop-out speed range for dropped shards (sideways, upward).
@export var drop_spread := Vector2(1.0, 2.5)
@export var drop_lift := Vector2(3.5, 5.0)
## For shard scenes without velocity: how far around the enemy they land.
@export var scatter_radius := 1.2
## Extra seconds the body stays after the animation.
@export var linger := 0.2

@onready var enemy: Enemy = owner

func enter():
	# Can't hit, be hit, or block anyone any more (still rests on the floor).
	for c in enemy.get_children():
		if c is Area3D:
			c.set_deferred("monitoring", false)
			c.set_deferred("monitorable", false)
	enemy.set_deferred("collision_layer", 0)

	_drop_shards()
	CombatBus.enemyDied.emit(enemy)

	if enemy.play_anim("die") and not enemy.sprite.sprite_frames.get_animation_loop("die"):
		await enemy.sprite.animation_finished
	else:
		var t := create_tween()
		t.tween_property(enemy.sprite, "scale", Vector3(1.4, 0.1, 1.0), 0.15)
		await t.finished
	await get_tree().create_timer(linger).timeout
	enemy.queue_free()

func physics_update(delta: float):
	enemy.stand_still(delta)

func _drop_shards() -> void:
	if shard_scene == null:
		return
	var origin := enemy.global_position + Vector3.UP * 0.5
	for i in enemy.stats.soul_shards:
		var s := shard_scene.instantiate() as Node3D
		var a := randf() * TAU
		var v := Vector3(cos(a), 0.0, sin(a)) * randf_range(drop_spread.x, drop_spread.y) \
			+ Vector3.UP * randf_range(drop_lift.x, drop_lift.y)
		enemy.get_parent().add_child(s)
		# Give it a pop if the scene supports it; otherwise scatter it on the ground.
		if s is RigidBody3D:
			s.global_position = origin
			s.linear_velocity = v
		elif "velocity" in s:
			s.global_position = origin
			s.velocity = v
		else:
			s.global_position = enemy.global_position + Vector3(cos(a), 0.0, sin(a)) * randf_range(0.3, scatter_radius)
