extends Node
## The player's currency. Anything that earns or spends shards goes through here.

signal shards_changed(total: int)

var shards := 0

func add(amount: int) -> void:
	shards += amount
	shards_changed.emit(shards)

func can_afford(cost: int) -> bool:
	return shards >= cost

## Returns false (and spends nothing) if the player can't afford it.
func spend(cost: int) -> bool:
	if shards < cost:
		return false
	shards -= cost
	shards_changed.emit(shards)
	return true
