extends CharacterBody3D

@export var acceleration := 14.0
@export var reverse_acceleration := 8.0
@export var max_speed := 27.0
@export var max_reverse_speed := 8.0
@export var turn_speed := 1.45
@export var brake_deceleration := 34.0
@export var rolling_resistance := 2.8
@export var lateral_grip := 10.0

var speed := 0.0
var fuel := 100.0
var driver: Node = null
var gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")
var wheel_nodes: Array[Node3D] = []
var steer_nodes: Array[Node3D] = []
var steering_wheel: Node3D
var auto_drive := false
var auto_route := PackedVector3Array()
var auto_route_index := 0
var vehicle_camera_yaw := 0.0
var vehicle_camera_pitch := deg_to_rad(-16.0)
var physics_ticks := 0
var last_throttle := 0.0

func _ready() -> void:
	set_physics_process(true)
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

func _process(delta: float) -> void:
	if not auto_drive or driver != null or auto_route.size() < 2:
		return
	var target := auto_route[auto_route_index]
	var offset := target - global_position
	offset.y = 0.0
	if offset.length() < 5.0:
		auto_route_index = (auto_route_index + 1) % auto_route.size()
		target = auto_route[auto_route_index]
		offset = target - global_position
		offset.y = 0.0
	if offset.length() > 0.1:
		var direction := offset.normalized()
		var desired_yaw := atan2(-direction.x, -direction.z)
		rotation.y = lerp_angle(rotation.y, desired_yaw, minf(1.0, turn_speed * delta))
		speed = max_speed * 0.62
		global_position += -global_transform.basis.z * speed * delta
		global_position.y = 0.15

func _physics_process(delta: float) -> void:
	physics_ticks += 1
	if auto_drive and driver == null:
		velocity = Vector3.ZERO
		return
	if not is_on_floor():
		velocity.y -= gravity * delta

	var steering_input := 0.0
	var throttle := 0.0
	var automated := false

	if driver != null:
		throttle = Input.get_action_strength("move_forward") - Input.get_action_strength("move_back")
		if fuel <= 0.0:
			throttle = 0.0
		steering_input = Input.get_action_strength("move_right") - Input.get_action_strength("move_left")
	elif auto_drive and auto_route.size() > 1:
		automated = true
		var target := auto_route[auto_route_index]
		var offset := target - global_position
		offset.y = 0.0
		if offset.length() < 5.0:
			auto_route_index = (auto_route_index + 1) % auto_route.size()
			target = auto_route[auto_route_index]
			offset = target - global_position
			offset.y = 0.0
		if offset.length() > 0.1:
			var desired_yaw := atan2(-offset.normalized().x, -offset.normalized().z)
			var yaw_error := wrapf(desired_yaw - rotation.y, -PI, PI)
			steering_input = clampf(yaw_error / 0.7, -1.0, 1.0)
			rotation.y = lerp_angle(rotation.y, desired_yaw, minf(1.0, turn_speed * delta))
		throttle = 0.62
	else:
		throttle = 0.0
	last_throttle = throttle

	if driver != null and absf(speed) > 0.5 and fuel > 0.0:
		fuel = maxf(0.0, fuel - absf(speed) * delta / 900.0)
	if automated:
		speed = move_toward(speed, max_speed * throttle, acceleration * 0.65 * delta)
	elif absf(throttle) < 0.01:
		speed = move_toward(speed, 0.0, rolling_resistance * delta)
	elif signf(throttle) != signf(speed) and absf(speed) > 0.5:
		speed = move_toward(speed, 0.0, brake_deceleration * delta)
	else:
		var target_speed := max_speed * throttle if throttle > 0.0 else max_reverse_speed * throttle
		var accel_rate := acceleration if throttle > 0.0 else reverse_acceleration
		speed = move_toward(speed, target_speed, accel_rate * delta)

	if driver != null and absf(speed) > 0.4:
		var speed_factor := clampf(absf(speed) / 5.0, 0.18, 1.0)
		rotate_y(-steering_input * turn_speed * speed_factor * delta * signf(speed))

	if driver != null and Input.is_action_pressed("handbrake"):
		speed = move_toward(speed, 0.0, brake_deceleration * 1.35 * delta)
	var forward := -global_transform.basis.z
	var planar_velocity := Vector3(velocity.x, 0.0, velocity.z)
	var lateral_velocity := planar_velocity - forward * planar_velocity.dot(forward)
	var grip := lateral_grip * 0.28 if driver != null and Input.is_action_pressed("handbrake") else lateral_grip
	lateral_velocity = lateral_velocity.move_toward(Vector3.ZERO, grip * delta)
	velocity.x = forward.x * speed + lateral_velocity.x
	velocity.z = forward.z * speed + lateral_velocity.z

	move_and_slide()
	if get_slide_collision_count() > 0:
		for i in range(get_slide_collision_count()):
			var collision := get_slide_collision(i)
			if collision.get_normal().y < 0.55:
				speed *= 0.72
				break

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

func rotate_vehicle_camera(relative_motion: Vector2) -> void:
	vehicle_camera_yaw = clampf(vehicle_camera_yaw - relative_motion.x * 0.003, -1.25, 1.25)
	vehicle_camera_pitch = clampf(vehicle_camera_pitch - relative_motion.y * 0.0025, deg_to_rad(-32.0), deg_to_rad(-5.0))
	var camera_node := get_node_or_null("Camera3D") as Camera3D
	if camera_node != null:
		camera_node.position = Vector3(0.0, 3.3, 7.5).rotated(Vector3.UP, vehicle_camera_yaw)
		camera_node.rotation = Vector3(vehicle_camera_pitch, vehicle_camera_yaw, 0.0)

func set_driver(player: Node) -> void:
	driver = player
	physics_ticks = 0
	last_throttle = 0.0
	set_physics_process(true)
	$Camera3D.current = true

func remove_driver() -> void:
	driver = null
	$Camera3D.current = false
	if not auto_drive:
		speed = 0.0
