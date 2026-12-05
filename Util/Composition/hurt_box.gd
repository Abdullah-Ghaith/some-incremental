class_name HurtBoxComponent extends Area3D
## The area that deals damage: any HitboxComponent that enters it gets hit
## with attack_data. (Enemies fill attack_data from their stats if it's empty.)

@export var attack_data : AttackData = null

func _ready() -> void:
	# Connected here so it works without wiring the signal in every scene.
	if not area_entered.is_connected(_on_area_entered):
		area_entered.connect(_on_area_entered)

func _on_area_entered(area: Area3D) -> void:
	if attack_data == null or not area is HitboxComponent:
		return
	if area.owner == owner:
		return    # don't hit yourself
	var attack = Attack.new(attack_data, self.global_position)
	area.take_damage(attack)
