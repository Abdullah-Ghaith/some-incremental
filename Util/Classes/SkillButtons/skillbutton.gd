@tool
class_name SkillNode extends TextureButton
## Runs in the editor only to show each skill's icon (see icon_texture);
## everything else (chains, hover, presses) only runs in the game.

@export var skill_id : String
## The skill's icon. Shown on the Icon node, live in the editor too.
@export var icon_texture : Texture2D:
	set(v):
		icon_texture = v
		_apply_icon()

@export_category("Chain Colours")
## Tint for the chain leading INTO this skill. White = the texture's own colour.
@export var chain_unavailable : Color = Color(0.22, 0.2, 0.2)       # can't be bought yet
@export var chain_available : Color = Color(1.0, 1.0, 1.0)          # can be bought (brown texture)
@export var chain_bought : Color = Color(0.996, 0.267, 0.369)       # bought at least once

@export_category("Press Feedback")
## Particle effect spawned at the button's centre on every valid press.
## Make a scene whose root is a GPUParticles2D with One Shot on; leave empty for none.
@export var press_particles : PackedScene
## Squash-and-stretch on a valid press: how far it squashes, and how long it wobbles.
@export var bounce_squash := Vector2(1.2, 0.82)
@export var bounce_time := 0.45
## Background glow when the heat reaches a newly unlocked child
## (1 = as strong as a click, 0 = none). Clicks always pulse at full strength.
@export_range(0.0, 1.0) var arrival_pulse_strength := 0.35

@onready var icon: TextureRect = $Icon
@onready var label: Label = $Icon/Label
@onready var line_2d = $Line2D        # HeatedChain (untyped so the editor copy loads cleanly)
@onready var frame: VoidFrame = $Icon/frame

const MAX_LVL := 3

var lvl : int = 0:
	set(value):
		lvl = value
		label.text = str(lvl) + "/" + str(MAX_LVL)

var _bounce_tween: Tween


func _ready():
	# Older scenes set the icon in Texture Normal: move it to icon_texture.
	# (Open and save the scene once in the editor to make this permanent.)
	if texture_normal:
		if icon_texture == null:
			icon_texture = texture_normal
		texture_normal = null
	_apply_icon()

	if Engine.is_editor_hint():
		return    # in the editor, only the icon is shown

	mouse_entered.connect(_on_hover.bind(true))
	mouse_exited.connect(_on_hover.bind(false))

	await get_tree().process_frame

	var parent_node = self.get_parent()
	if parent_node is SkillNode:
		## Chain from the parent (first point) to this skill (last point),
		## so the heat runs from parent to child.
		var parent_pos = line_2d.to_local(parent_node.global_position + parent_node.size / 2)
		var self_pos = line_2d.to_local(global_position + size / 2)
		line_2d.add_point(parent_pos)
		line_2d.add_point(self_pos)
		line_2d.update_tiles()

		## Locked until the parent has at least one rank.
		disabled = parent_node.lvl == 0
		if parent_node.lvl > 0:
			line_2d.set_unlocked_now()

	_update_chain()
	_update_frame()


## Put icon_texture on the Icon node and let the frame re-measure it.
func _apply_icon() -> void:
	var ic := get_node_or_null("Icon") as TextureRect
	if ic == null or icon_texture == null:
		return
	ic.texture = icon_texture
	var fr := ic.get_node_or_null("frame")
	if fr and fr.has_method("refit"):
		fr.refit()

func _on_pressed() -> void:
	if lvl >= MAX_LVL:
		return    # already maxed: no flash, no pulse, no bounce

	lvl += 1
	_update_frame()
	_update_chain()       # chain into this skill turns red
	frame.flash()
	_bounce()
	_spawn_particles()

	var bg := _background()
	if bg:
		bg.pulse_at_node(self, lvl >= MAX_LVL)   # ring on max rank

	# First rank opens up the children: heat runs down each chain to them.
	if lvl == 1:
		for skill in _child_skills():
			skill.disabled = false
			skill._update_chain()   # black -> brown
			skill._update_frame()   # grey -> available
			_heat_chain_to(skill)


func _on_hover(on: bool) -> void:
	# Locked skills don't react, so the hover also hints what's buyable.
	if on and disabled:
		return
	frame.set_hover(on)


## Squash, stretch, then wobble back. Only the Icon node scales, so the child
## skills (which are children of this button) stay put.
func _bounce() -> void:
	if _bounce_tween:
		_bounce_tween.kill()
	icon.pivot_offset = icon.size / 2
	var stretch := Vector2(bounce_squash.y, bounce_squash.x)   # the opposite shape
	_bounce_tween = create_tween()
	_bounce_tween.tween_property(icon, "scale", bounce_squash, 0.05)
	_bounce_tween.tween_property(icon, "scale", stretch, 0.07)
	_bounce_tween.tween_property(icon, "scale", Vector2.ONE, bounce_time) \
		.set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)


func _spawn_particles() -> void:
	if press_particles == null:
		return
	var p := press_particles.instantiate()
	add_child(p)   # added last, so it draws on top of the icon
	if p is Node2D:
		p.position = size / 2
	if p is GPUParticles2D:
		p.one_shot = true
		p.emitting = true
		p.finished.connect(p.queue_free)
	else:
		# Not a GPUParticles2D root: clean it up after a while anyway.
		get_tree().create_timer(5.0).timeout.connect(p.queue_free)


func _heat_chain_to(skill: SkillNode) -> void:
	skill.line_2d.play_unlock()
	await skill.line_2d.heat_arrived
	var bg := _background()
	if bg:
		bg.pulse_at_node(skill, false, arrival_pulse_strength)   # gentle flare where the heat arrives


## Colour of the chain leading into this skill:
## black = parent not bought yet, brown = buyable, red = bought.
func _update_chain() -> void:
	var parent_node = get_parent()
	if not parent_node is SkillNode:
		return    # root skill has no chain
	if lvl > 0:
		line_2d.default_color = chain_bought
	elif parent_node.lvl > 0:
		line_2d.default_color = chain_available
	else:
		line_2d.default_color = chain_unavailable


func _child_skills() -> Array[SkillNode]:
	var out: Array[SkillNode] = []
	for c in get_children():
		if c is SkillNode:
			out.append(c)
	return out


func _background() -> SkillTreeBackground:
	return get_tree().get_first_node_in_group("skill_tree_bg") as SkillTreeBackground


## Frame state drives the look: 0 = locked (grey, can't be bought yet),
## 1 = available to buy, 2 = bought but not maxed, 3 = max rank (gold).
func _update_frame() -> void:
	if lvl == 0:
		frame.state = 0 if disabled else 1
	elif lvl >= MAX_LVL:
		frame.state = 3
	else:
		frame.state = 2
