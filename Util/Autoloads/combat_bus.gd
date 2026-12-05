extends Node

signal enemyDied(enemy_node : Node3D)
signal player_hit_landed(damage: float)
## The player's shard total changed (shards are the main currency).
signal shards_changed(total: int)

var shards := 0

func add_shards(amount: int) -> void:
	shards += amount
	shards_changed.emit(shards)
