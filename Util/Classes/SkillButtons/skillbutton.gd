class_name SkillNode extends TextureButton

@export var skill_id : String

@export_category("Lock/Unlock Modulation")
@export var unlocked_brightness : Color = Color(0.996, 0.267, 0.369)
@export var locked_brightness : Color = Color(0.486, 0.216, 0.176)

@onready var label: Label = $Label
@onready var line_2d: Line2D = $Line2D
@onready var frame: VoidFrame = $frame

const MAX_LVL := 3

var lvl : int = 0:
	set(value):
		lvl = value
		label.text = str(lvl) + "/" + str(MAX_LVL)


func _ready():
	await get_tree().process_frame

	var parent_node = self.get_parent()
	if parent_node is SkillNode:
		## Draw lines between skill nodes
		var start_pos = line_2d.to_local(global_position + size / 2)
		var end_pos = line_2d.to_local(parent_node.global_position + parent_node.size / 2)

		line_2d.add_point(start_pos)
		line_2d.add_point(end_pos)

		## Disable if not root node by default
		disabled = true
		line_2d.default_color = locked_brightness

	if lvl != 0:
		disabled = false

		# Enable children once this one is enabled
		for skill in self.get_children():
			if skill is SkillNode:
				skill.disabled = false

	_update_frame()


func _on_pressed() -> void:
	if lvl >= MAX_LVL:
		return

	lvl += 1
	line_2d.default_color = unlocked_brightness
	_update_frame()
	frame.flash()

	# Enable children once this one is enabled
	for skill in self.get_children():
		if skill is SkillNode:
			skill.disabled = false


## Frame state drives the look: 0 = locked (icon dimmed via self_modulate,
## which doesn't spread to child skills), 1 = bought, 2 = max rank.
func _update_frame() -> void:
	if lvl == 0:
		frame.state = 0
	elif lvl >= MAX_LVL:
		frame.state = 2
	else:
		frame.state = 1
