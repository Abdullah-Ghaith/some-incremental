extends Control
## Gives the skill tree a bigger canvas than the 640x360 game view,
## and puts the game's size back when the tree closes.

@export var view_size := Vector2i(960, 540)

var _old_size : Vector2i


func _ready() -> void:
	Wallet.add(75)   # TODO TEMPORARY: test money

func _enter_tree() -> void:
	_old_size = get_window().content_scale_size
	get_window().content_scale_size = view_size

func _exit_tree() -> void:
	get_window().content_scale_size = _old_size
