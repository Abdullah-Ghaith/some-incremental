extends CharacterBody3D

@export var walk_speed := 5.0
@export var sprint_speed := 9.0
@export var jump_velocity := 4.5
@export var mouse_sensitivity := 0.002

const FIREBALL := preload("res://VFX/PixelFireBall/PixelFireBall.tscn")


var gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")
var cam: Camera3D

func _ready() -> void:
	for c in get_children():
		if c is Camera3D:
			cam = c
			break
	cam.current = true
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		rotate_y(-event.relative.x * mouse_sensitivity)
		cam.rotate_x(-event.relative.y * mouse_sensitivity)
		cam.rotation.x = clamp(cam.rotation.x, deg_to_rad(-89), deg_to_rad(89))
	elif event is InputEventKey and event.pressed and event.physical_keycode == KEY_ESCAPE:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	elif event is InputEventKey and event.pressed and event.physical_keycode == KEY_B:
		cast_fireball()
	elif event is InputEventMouseButton and event.pressed:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= gravity * delta
	elif Input.is_physical_key_pressed(KEY_SPACE):
		await Transition.transition_in()
		get_tree().change_scene_to_file("res://Scenes/Main.tscn")
		await Transition.transition_out()
		velocity.y = jump_velocity

	var input := Vector2(
		float(Input.is_physical_key_pressed(KEY_D)) - float(Input.is_physical_key_pressed(KEY_A)),
		float(Input.is_physical_key_pressed(KEY_S)) - float(Input.is_physical_key_pressed(KEY_W))
	).normalized()
	var dir := (transform.basis * Vector3(input.x, 0, input.y)).normalized()
	var speed := sprint_speed if Input.is_physical_key_pressed(KEY_SHIFT) else walk_speed

	velocity.x = dir.x * speed
	velocity.z = dir.z * speed
	move_and_slide()


func cast_fireball() -> void:
	var fb := FIREBALL.instantiate() as FireBall
	get_tree().current_scene.add_child(fb)                 # the world, NOT the player
	var forward := -cam.global_basis.z                     # where the camera faces
	fb.launch(cam.global_position + forward * 1.0, forward)
