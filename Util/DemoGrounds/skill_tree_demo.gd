extends Control

@onready var bg: SkillTreeBackground = $Background

func _ready() -> void:
	#await get_tree().create_timer(1).timeout
	#bg.pulse_at_node($Skillbutton)          # normal buy
	#await get_tree().create_timer(0.15).timeout
	#bg.pulse_at_node($Skillbutton)          # stacks on the first
	#await get_tree().create_timer(0.3).timeout
	#bg.pulse_at_node($Skillbutton/Skillbutton2, true)   # max rank: glow + ring
	pass
