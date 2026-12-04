class_name SkillTooltip
extends PanelContainer
## Hover card for a SkillNode: icon, name, level, rich-text description, and
## the player's gold vs the next rank's cost. SkillNode makes one shared copy
## on demand, so you never place this yourself. Style it by editing
## skill_tooltip.tscn (fonts, colours, panel, coin icon).

## Gold line colour when the player can afford the next rank, and when not.
@export var afford_color := Color(1, 1, 1)
@export var cant_afford_color := Color(0.95, 0.3, 0.3)
## Text shown instead of the cost once the skill is maxed (empty = hide the line).
@export var maxed_text := "MAX"
## Space between the skill and the card, in pixels.
@export var gap_px := 8.0
## Seconds to fade in / out.
@export var fade_time := 0.08
## Wrap the description in [center] so it lines up under the title.
@export var center_description := true

@onready var _icon: TextureRect = %Icon
@onready var _name: Label = %Name
@onready var _level: Label = %Level
@onready var _desc: RichTextLabel = %Description
@onready var _cost_row: Control = %Cost
@onready var _coin: TextureRect = %CoinIcon
@onready var _cost_label: Label = %CostLabel

var _target: SkillNode
var _tween: Tween


func _ready() -> void:
	visible = false
	modulate.a = 0.0
	# The card must never take the mouse, or it steals the hover from the skill
	# under it and flickers.
	_ignore_mouse(self)


func show_for(skill: SkillNode) -> void:
	_target = skill
	refresh()
	visible = true
	_fade(1.0)


func hide_for(skill: SkillNode) -> void:
	if _target != skill:
		return    # already showing another skill
	_target = null
	_fade(0.0)


## Re-read the skill (call after a buy or when gold changes).
func refresh() -> void:
	if not is_instance_valid(_target):
		return
	var s := _target
	_icon.texture = s.icon_texture
	_name.text = s.skill_name if s.skill_name != "" else s.skill_id
	_level.text = "Lv. %d / %d" % [s.lvl, s.max_lvl]
	_desc.text = ("[center]%s[/center]" % s.description) if center_description else s.description
	_desc.visible = s.description != ""

	if s.lvl >= s.max_lvl:
		_coin.visible = false
		_cost_label.text = maxed_text
		_cost_label.modulate = afford_color
		_cost_row.visible = maxed_text != ""
	else:
		var cost = s.next_cost()
		var have = SkillNode.player_gold
		_coin.visible = _coin.texture != null
		_cost_label.text = "%d / %d" % [have, cost]
		_cost_label.modulate = afford_color if have >= cost else cant_afford_color
		_cost_row.visible = true

	reset_size()          # shrink to the new content
	_place.call_deferred() # after the containers have resized


func _process(_delta: float) -> void:
	if visible and is_instance_valid(_target):
		_place()   # follow the skill if the tree moves or bounces


## Centre the card above the skill; below it if there's no room; keep it on screen.
func _place() -> void:
	if not is_instance_valid(_target):
		return
	var xf := _target.get_global_transform_with_canvas()
	var r := Rect2(xf.origin, _target.size * xf.get_scale())
	var screen := get_viewport_rect().size
	var pos := Vector2(r.get_center().x - size.x / 2.0, r.position.y - gap_px - size.y)
	if pos.y < 0.0:
		pos.y = r.end.y + gap_px
	pos.x = clampf(pos.x, 4.0, maxf(4.0, screen.x - size.x - 4.0))
	position = pos.round()


func _fade(to: float) -> void:
	if _tween:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(self, "modulate:a", to, fade_time)
	if to == 0.0:
		_tween.tween_callback(hide)


func _ignore_mouse(n: Node) -> void:
	if n is Control:
		n.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for c in n.get_children():
		_ignore_mouse(c)
