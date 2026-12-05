extends State
## Walks at the player. Gives up once they're detect_range * give_up_factor away.

## Stops this close to the player instead of pushing into them.
@export var stop_distance := 1.0
## > 1 so it doesn't flicker between idle and chase at the edge of its range.
@export var give_up_factor := 1.5

@onready var enemy: Enemy = owner

func enter():
	enemy.play_anim("walk")

func physics_update(delta: float):
	var player = enemy.get_player()
	var dist = enemy.distance_to_player()
	if player == null or dist > enemy.stats.detect_range * give_up_factor:
		transitioned.emit(self, "idle")
		return
	if dist <= stop_distance:
		enemy.stand_still(delta)
	else:
		enemy.move_toward_target(player.global_position, enemy.stats.move_speed, delta)
