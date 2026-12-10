extends CharacterBody3D

@export var acceleration := 22.0
@export var max_speed := 27.0
@export var turn_speed := 1.8
var speed := 0.0
var driver: Node = null
var gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")

func _ready() -> void:
	pass

func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= gravity * delta
	if driver != null:
		var throttle := Input.get_action_strength("move_forward") - Input.get_action_strength("move_back")
		var steering := Input.get_action_strength("move_right") - Input.get_action_strength("move_left")
		speed = move_toward(speed, throttle * max_speed, acceleration * delta)
		if abs(speed) > 0.5:
			rotate_y(-steering * turn_speed * delta * sign(speed))
	else:
		speed = move_toward(speed, 0.0, acceleration * delta * 0.5)
	velocity.x = -global_transform.basis.z.x * speed
	velocity.z = -global_transform.basis.z.z * speed
	move_and_slide()
	if driver != null and Input.is_action_just_pressed("interact"):
		driver.call("leave_vehicle")

func set_driver(player: Node) -> void:
	driver = player
	$Camera3D.current = true

func remove_driver() -> void:
	driver = null
	$Camera3D.current = false
	speed = 0.0
