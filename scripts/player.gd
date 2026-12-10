extends CharacterBody3D

@export var walk_speed := 2.8
@export var sprint_speed := 5.0
@export var jump_velocity := 5.8
@export var acceleration := 24.0
var gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")
var active_vehicle: Node3D = null
var animation_clock := 0.0
var character_animation: AnimationPlayer
var idle_animation := ""
var walk_animation := ""
var run_animation := ""
var active_animation := ""
@onready var camera_pivot: Node3D = $CameraPivot
@onready var camera: Camera3D = find_child("Camera3D", true, false) as Camera3D
@onready var visual: Node3D = $Visual

func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	if camera == null:
		push_error("Player camera node was not found in the generated player rig.")
	setup_character_animations()

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		rotate_camera(event.relative)
	elif event is InputEventScreenDrag:
		rotate_camera(event.relative)
	if event.is_action_pressed("ui_cancel"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func rotate_camera(relative_motion: Vector2) -> void:
	camera_pivot.rotate_y(-relative_motion.x * 0.003)
	camera_pivot.rotation.x = clamp(camera_pivot.rotation.x - relative_motion.y * 0.0025, -0.65, 0.35)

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
	update_character_animation(delta, direction.length() > 0.1)

func setup_character_animations() -> void:
	character_animation = find_animation_player(visual)
	if character_animation == null:
		return
	for clip in character_animation.get_animation_list():
		var key := clip.to_lower()
		if idle_animation == "" and "idle" in key:
			idle_animation = clip
		elif walk_animation == "" and "walk" in key:
			walk_animation = clip
		elif run_animation == "" and "run" in key:
			run_animation = clip
	play_character_animation(idle_animation)

func find_animation_player(node: Node) -> AnimationPlayer:
	if node is AnimationPlayer:
		return node as AnimationPlayer
	for child in node.get_children():
		var found := find_animation_player(child)
		if found != null:
			return found
	return null

func play_character_animation(clip: String) -> void:
	if character_animation == null or clip == "" or active_animation == clip:
		return
	character_animation.play(clip, 0.18)
	active_animation = clip

func visual_face(direction: Vector3) -> void:
	visual.look_at(global_position + direction, Vector3.UP)

func update_character_animation(delta: float, moving: bool) -> void:
	if character_animation != null:
		var desired := idle_animation
		if moving and walk_animation != "":
			desired = walk_animation
			character_animation.speed_scale = sprint_speed / 1.3 if Input.is_action_pressed("sprint") else walk_speed / 1.3
		else:
			character_animation.speed_scale = 1.0
		play_character_animation(desired)
	var blend := 1.0 if moving and is_on_floor() else 0.0
	var gait_speed := 11.0 if Input.is_action_pressed("sprint") else 7.5
	animation_clock += delta * gait_speed
	var bob := absf(sin(animation_clock * 2.0)) * 0.025 * blend
	visual.position.y = lerpf(visual.position.y, bob, delta * 12.0)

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
