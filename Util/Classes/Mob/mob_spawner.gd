class_name MobSpawner extends Node
## Creates mobs. Asks the checker where to put them.

@export var checker: MobAreaSpawnChecker
@export var spawn_parent: Node  # where mobs live in the tree (empty = current scene)


func spawn(mob_scene: PackedScene) -> Node3D:
	var mob := mob_scene.instantiate() as Node3D
	var spot = checker.find_free_spot(MobAreaSpawnChecker.footprint_radius(mob))
	if spot == null:
		mob.free()
		return null
	var parent := spawn_parent if spawn_parent else get_tree().current_scene
	parent.add_child(mob)
	mob.global_position = spot
	return mob
	
func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and event.physical_keycode == KEY_G:
		spawn(preload("res://Objects/Enemies/Enemy1(toBeNamed)/enemy1.tscn"))
