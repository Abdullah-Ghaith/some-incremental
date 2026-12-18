class_name MobAreaSpawnChecker extends Area3D

@export var spawn_shape: CollisionShape3D  ## Defines the spawn area. Any shape works.
@export var player_radius: float = 0.6     ## Kept clear around the centre.
@export var tries: int = 12

# Spots handed out recently. Physics doesn't see a new mob until its next step,
# so we hold the spot ourselves until then (stops spam-stacking).
var _reserved: Array[Dictionary] = []  # { pos: Vector3, radius: float, frame: int }

func _ready() -> void:
	assert(spawn_shape != null, "%s: assign Spawn Shape in the Inspector" % name)

## Returns a free ground position for a mob of this footprint radius (and reserves it), or null if full.
func find_free_spot(mob_radius: float) -> Variant:
	var half := shape_half_extents(spawn_shape)
	var centre := spawn_shape.global_position
	var min_dist := player_radius + mob_radius
	for i in tries:
		var dir := Vector2.from_angle(randf() * TAU)
		var t := randf_range(min_dist / maxf(half.x, half.y), 1.0)
		var spot := centre + Vector3(dir.x * half.x * t, 0.0, dir.y * half.y * t)
		if free_spot(spot, mob_radius):
			_reserved.append({ pos = spot, radius = mob_radius, frame = Engine.get_physics_frames() })
			return spot
	return null


func free_spot(spot: Vector3, mob_radius: float) -> bool:
	# drop reservations once physics has had a step to register the mob
	var now := Engine.get_physics_frames()
	_reserved = _reserved.filter(func(r): return now - r.frame < 2)

	for r in _reserved:
		if _overlaps(spot, mob_radius, r.pos, r.radius):
			return false
	for body in get_overlapping_bodies():
		if _overlaps(spot, mob_radius, body.global_position, footprint_radius(body)):
			return false
	return true


func _overlaps(a: Vector3, ra: float, b: Vector3, rb: float) -> bool:
	return Vector2(a.x - b.x, a.z - b.z).length() < ra + rb


## Half-width (x) and half-depth (z) of any CollisionShape3D's footprint, including its scale.
static func shape_half_extents(cs: CollisionShape3D) -> Vector2:
	var size := cs.shape.get_debug_mesh().get_aabb().size * cs.scale
	return Vector2(size.x, size.z) * 0.5


## Footprint radius of a body, read from its first CollisionShape3D child.
static func footprint_radius(body: Node) -> float:
	for child in body.get_children():
		if child is CollisionShape3D and child.shape:
			var h := shape_half_extents(child)
			return maxf(h.x, h.y)
	return 0.5
