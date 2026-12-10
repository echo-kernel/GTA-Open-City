extends CharacterBody3D

@export var walk_speed := 7.0
@export var sprint_speed := 11.0
@export var jump_velocity := 5.8
@export var acceleration := 24.0
var gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")
var active_vehicle: Node3D = null
@onready var camera_pivot: Node3D = $CameraPivot
@onready var camera: Camera3D = $CameraPivot/SpringArm3D/Camera3D

func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		camera_pivot.rotate_y(-event.relative.x * 0.003)
		camera_pivot.rotation.x = clamp(camera_pivot.rotation.x - event.relative.y * 0.0025, -0.65, 0.35)
	if event.is_action_pressed("ui_cancel"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func _physics_process(delta: float) -> void:
	if active_vehicle != null:
		return
	if not is_on_floor():
		velocity.y -= gravity * delta
	var input_dir := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var basis := camera_pivot.global_transform.basis
	var direction := (basis * Vector3(input_dir.x, 0, input_dir.y)).normalized()
	direction.y = 0
	direction = direction.normalized()
	var speed := sprint_speed if Input.is_action_pressed("sprint") else walk_speed
	if direction.length() > 0.1:
		velocity.x = move_toward(velocity.x, direction.x * speed, acceleration * delta)
		velocity.z = move_toward(velocity.z, direction.z * speed, acceleration * delta)
		visual_face(direction)
	else:
		velocity.x = move_toward(velocity.x, 0.0, acceleration * delta)
		velocity.z = move_toward(velocity.z, 0.0, acceleration * delta)
	if Input.is_action_just_pressed("jump") and is_on_floor():
		velocity.y = jump_velocity
	move_and_slide()

func visual_face(direction: Vector3) -> void:
	$Visual.look_at(global_position + direction, Vector3.UP)

func enter_vehicle(vehicle: Node3D) -> void:
	active_vehicle = vehicle
	visible = false
	set_physics_process(false)
	camera.current = false
	vehicle.call("set_driver", self)

func leave_vehicle() -> void:
	if active_vehicle == null:
		return
	var vehicle := active_vehicle
	active_vehicle = null
	global_position = vehicle.global_position + vehicle.global_transform.basis.x * 2.5 + Vector3.UP
	visible = true
	set_physics_process(true)
	camera.current = true
	vehicle.call("remove_driver")
