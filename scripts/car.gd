extends CharacterBody3D

@export var acceleration := 22.0
@export var max_speed := 27.0
@export var turn_speed := 1.8
var speed := 0.0
var driver: Node = null
var gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")
var wheel_nodes: Array[Node3D] = []
var steer_nodes: Array[Node3D] = []
var steering_wheel: Node3D
var auto_drive := false
var auto_route := PackedVector3Array()
var auto_route_index := 0

func _ready() -> void:
	var vehicle_model := get_node_or_null("DetailedVehicle")
	if vehicle_model != null:
		for part_name in ["wheel_FL", "wheel_FR", "wheel_RL", "wheel_RR"]:
			var part := vehicle_model.find_child(part_name, true, false) as Node3D
			if part != null:
				wheel_nodes.append(part)
		for part_name in ["steer_FL", "steer_FR"]:
			var part := vehicle_model.find_child(part_name, true, false) as Node3D
			if part != null:
				steer_nodes.append(part)
		steering_wheel = vehicle_model.find_child("steering_wheel", true, false) as Node3D

func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= gravity * delta
	var steering_input := 0.0
	if driver != null:
		var throttle := Input.get_action_strength("move_forward") - Input.get_action_strength("move_back")
		steering_input = Input.get_action_strength("move_right") - Input.get_action_strength("move_left")
		speed = move_toward(speed, throttle * max_speed, acceleration * delta)
		if abs(speed) > 0.5:
			rotate_y(-steering_input * turn_speed * delta * sign(speed))
	elif auto_drive and auto_route.size() > 1:
		var target := auto_route[auto_route_index]
		var offset := target - global_position
		offset.y = 0.0
		if offset.length() < 4.0:
			auto_route_index = (auto_route_index + 1) % auto_route.size()
			target = auto_route[auto_route_index]
			offset = target - global_position
			offset.y = 0.0
		var direction := offset.normalized()
		var desired_yaw := atan2(-direction.x, -direction.z)
		rotation.y = lerp_angle(rotation.y, desired_yaw, minf(1.0, turn_speed * delta))
		speed = move_toward(speed, max_speed * 0.62, acceleration * 0.55 * delta)
	else:
		speed = move_toward(speed, 0.0, acceleration * delta * 0.5)
	velocity.x = -global_transform.basis.z.x * speed
	velocity.z = -global_transform.basis.z.z * speed
	move_and_slide()
	animate_vehicle_parts(delta, steering_input)
	if driver != null and Input.is_action_just_pressed("interact"):
		driver.call("leave_vehicle")

func animate_vehicle_parts(delta: float, steering_input: float) -> void:
	var spin := speed * delta / 0.36
	for wheel in wheel_nodes:
		wheel.rotate_object_local(Vector3.RIGHT, spin)
	for steer in steer_nodes:
		steer.rotation.y = -steering_input * 0.45
	if steering_wheel != null:
		steering_wheel.rotation.z = steering_input * 0.55

func set_driver(player: Node) -> void:
	driver = player
	$Camera3D.current = true

func remove_driver() -> void:
	driver = null
	$Camera3D.current = false
	if not auto_drive:
		speed = 0.0
