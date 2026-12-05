extends State
#TODO make it work for any army member coming close not just the player
## Stands still until the player comes within stats.detect_range.

@onready var enemy: Enemy = owner

func enter():
	enemy.play_anim("idle")

func physics_update(delta: float):
	enemy.stand_still(delta)
	if enemy.distance_to_player() <= enemy.stats.detect_range:
		transitioned.emit(self, "chase")
