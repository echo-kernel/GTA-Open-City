extends CharacterBody3D

@export var cruise_speed := 18.0
@export var vertical_speed := 8.0
@export var turn_speed := 1.25
var driver: Node = null
var gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")

func _physics_process(delta: float) -> void:
	if driver == null:
		velocity = velocity.move_toward(Vector3.ZERO, 3.0 * delta)
		velocity.y -= gravity * delta
		move_and_slide()
		return
	var input_dir := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var forward := -global_transform.basis.z
	var right := global_transform.basis.x
	var horizontal := (right * input_dir.x + forward * -input_dir.y).normalized()
	var target_horizontal := horizontal * cruise_speed
	velocity.x = move_toward(velocity.x, target_horizontal.x, 12.0 * delta)
	velocity.z = move_toward(velocity.z, target_horizontal.z, 12.0 * delta)
	var lift := Input.get_action_strength("jump") - Input.get_action_strength("sprint")
	velocity.y = move_toward(velocity.y, lift * vertical_speed, 10.0 * delta)
	if absf(input_dir.x) > 0.12:
		rotate_y(-input_dir.x * turn_speed * delta)
	move_and_slide()
	if Input.is_action_just_pressed("interact"):
		driver.call("leave_vehicle")

func set_driver(player: Node) -> void:
	driver = player
	$Camera3D.current = true

func remove_driver() -> void:
	driver = null
	$Camera3D.current = false
