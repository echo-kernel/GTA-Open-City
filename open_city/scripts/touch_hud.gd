extends CanvasLayer

var joystick_value := Vector2.ZERO
var joystick_active := false
var joystick: Control
var steering_pad: Control
var steering_value := 0.0
var steering_active := false
var foot_actions: HBoxContainer
var driving_controls: HBoxContainer
var driving_mode := false
var camera_touch_area: Control

func _ready() -> void:
	camera_touch_area = Control.new()
	camera_touch_area.name = "CameraLookTouchArea"
	camera_touch_area.anchor_left = 0.32
	camera_touch_area.anchor_top = 0.08
	camera_touch_area.anchor_right = 0.995
	camera_touch_area.anchor_bottom = 0.80
	camera_touch_area.mouse_filter = Control.MOUSE_FILTER_STOP
	camera_touch_area.gui_input.connect(_on_camera_touch_input)
	add_child(camera_touch_area)

	joystick = Control.new()
	joystick.name = "MovementJoystick"
	joystick.anchor_left = 0.025
	joystick.anchor_top = 0.54
	joystick.anchor_right = 0.315
	joystick.anchor_bottom = 0.985
	joystick.mouse_filter = Control.MOUSE_FILTER_STOP
	joystick.draw.connect(_draw_joystick)
	joystick.gui_input.connect(_on_joystick_input)
	add_child(joystick)

	foot_actions = HBoxContainer.new()
	foot_actions.name = "FootActions"
	foot_actions.anchor_left = 0.54
	foot_actions.anchor_top = 0.81
	foot_actions.anchor_right = 0.99
	foot_actions.anchor_bottom = 0.99
	foot_actions.add_theme_constant_override("separation", 12)
	add_child(foot_actions)
	add_action_button(foot_actions, "RUN", "sprint", Vector2(92, 72))
	add_action_button(foot_actions, "JUMP", "jump", Vector2(78, 58))
	add_action_button(foot_actions, "ENTER", "interact", Vector2(78, 58))

	steering_pad = Control.new()
	steering_pad.name = "SteeringWheelTouch"
	steering_pad.anchor_left = 0.025
	steering_pad.anchor_top = 0.54
	steering_pad.anchor_right = 0.315
	steering_pad.anchor_bottom = 0.985
	steering_pad.mouse_filter = Control.MOUSE_FILTER_STOP
	steering_pad.draw.connect(_draw_steering_pad)
	steering_pad.gui_input.connect(_on_steering_input)
	add_child(steering_pad)

	driving_controls = HBoxContainer.new()
	driving_controls.name = "DrivingControls"
	driving_controls.anchor_left = 0.50
	driving_controls.anchor_top = 0.77
	driving_controls.anchor_right = 0.99
	driving_controls.anchor_bottom = 0.99
	driving_controls.add_theme_constant_override("separation", 10)
	add_child(driving_controls)
	add_action_button(driving_controls, "BRAKE", "move_back", Vector2(82, 76))
	add_action_button(driving_controls, "GAS", "move_forward", Vector2(72, 64))
	add_action_button(driving_controls, "HANDBRAKE", "handbrake", Vector2(72, 64))
	add_action_button(driving_controls, "EXIT", "interact", Vector2(72, 64))

	steering_pad.visible = false
	driving_controls.visible = false

func _process(_delta: float) -> void:
	var player := get_tree().get_first_node_in_group("player")
	var active_vehicle: Node = player.get("active_vehicle") if player != null else null
	var now_driving := active_vehicle != null
	if now_driving != driving_mode:
		driving_mode = now_driving
		joystick_active = false
		joystick_value = Vector2.ZERO
		steering_active = false
		steering_value = 0.0
		_release_movement_actions()
		joystick.queue_redraw()
		steering_pad.queue_redraw()
	joystick.visible = not driving_mode
	foot_actions.visible = not driving_mode
	steering_pad.visible = driving_mode
	driving_controls.visible = driving_mode

func _release_movement_actions() -> void:
	for action in ["move_left", "move_right", "move_forward", "move_back", "sprint", "jump"]:
		Input.action_release(action)

func _draw_joystick() -> void:
	var center := joystick.size * 0.5
	var radius := minf(joystick.size.x, joystick.size.y) * 0.31
	joystick.draw_circle(center, radius + 12.0, Color(0.025, 0.045, 0.075, 0.48))
	joystick.draw_arc(center, radius + 12.0, 0.0, TAU, 64, Color(0.34, 0.68, 0.82, 0.85), 2.5)
	joystick.draw_circle(center, radius, Color(0.12, 0.20, 0.28, 0.34))
	var knob := center + joystick_value * radius
	joystick.draw_circle(knob, radius * 0.40, Color(0.35, 0.68, 0.82, 0.92))
	joystick.draw_arc(knob, radius * 0.40, 0.0, TAU, 48, Color(0.85, 0.96, 1.0, 0.95), 2.0)

func _draw_steering_pad() -> void:
	var center := steering_pad.size * 0.5
	var radius := minf(steering_pad.size.x, steering_pad.size.y) * 0.31
	steering_pad.draw_circle(center, radius + 12.0, Color(0.025, 0.045, 0.075, 0.56))
	steering_pad.draw_arc(center, radius + 12.0, 0.0, TAU, 72, Color(0.34, 0.68, 0.82, 0.92), 3.0)
	steering_pad.draw_arc(center, radius * 0.72, 0.0, TAU, 64, Color(0.72, 0.86, 0.94, 0.9), 3.0)
	var angle := steering_value * 0.85
	var spoke_end := center + Vector2(sin(angle), -cos(angle)) * radius * 0.70
	steering_pad.draw_line(center, spoke_end, Color(0.72, 0.86, 0.94, 0.95), 5.0)
	steering_pad.draw_circle(center, radius * 0.16, Color(0.35, 0.68, 0.82, 0.95))

func _event_to_local(control: Control, event: InputEvent) -> Vector2:
	return control.get_global_transform_with_canvas().affine_inverse() * event.position

func _on_camera_touch_input(event: InputEvent) -> void:
	if event is InputEventScreenDrag:
		var player := get_tree().get_first_node_in_group("player")
		if player != null:
			var active_vehicle: Node = player.get("active_vehicle")
			if active_vehicle != null and active_vehicle.has_method("rotate_vehicle_camera"):
				active_vehicle.call("rotate_vehicle_camera", event.relative)
			elif player.has_method("rotate_camera"):
				player.call("rotate_camera", event.relative)
		camera_touch_area.accept_event()
	elif event is InputEventScreenTouch or event is InputEventMouseButton:
		camera_touch_area.accept_event()
	elif event is InputEventMouseMotion and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		var player := get_tree().get_first_node_in_group("player")
		if player != null and player.has_method("rotate_camera"):
			player.call("rotate_camera", event.relative)
		camera_touch_area.accept_event()

func _on_joystick_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		joystick_active = event.pressed
		if joystick_active:
			_update_joystick(_event_to_local(joystick, event))
		else:
			joystick_value = Vector2.ZERO
			_apply_joystick_actions()
		joystick.queue_redraw()
	elif event is InputEventScreenDrag and joystick_active:
		_update_joystick(_event_to_local(joystick, event))
		joystick.queue_redraw()
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		joystick_active = event.pressed
		if joystick_active:
			_update_joystick(_event_to_local(joystick, event))
		else:
			joystick_value = Vector2.ZERO
			_apply_joystick_actions()
		joystick.queue_redraw()
	elif event is InputEventMouseMotion and joystick_active:
		_update_joystick(_event_to_local(joystick, event))
		joystick.queue_redraw()

func _update_joystick(local_position: Vector2) -> void:
	var center := joystick.size * 0.5
	var radius := minf(joystick.size.x, joystick.size.y) * 0.31
	var offset := local_position - center
	if offset.length() > radius:
		offset = offset.normalized() * radius
	joystick_value = offset / radius
	_apply_joystick_actions()

func _apply_joystick_actions() -> void:
	_set_axis("move_left", maxf(0.0, -joystick_value.x))
	_set_axis("move_right", maxf(0.0, joystick_value.x))
	_set_axis("move_forward", maxf(0.0, -joystick_value.y))
	_set_axis("move_back", maxf(0.0, joystick_value.y))

func _on_steering_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		steering_active = event.pressed
		if steering_active:
			_update_steering(_event_to_local(steering_pad, event))
		else:
			steering_value = 0.0
			_apply_steering()
		steering_pad.queue_redraw()
	elif event is InputEventScreenDrag and steering_active:
		_update_steering(_event_to_local(steering_pad, event))
		steering_pad.queue_redraw()
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		steering_active = event.pressed
		if steering_active:
			_update_steering(_event_to_local(steering_pad, event))
		else:
			steering_value = 0.0
			_apply_steering()
		steering_pad.queue_redraw()
	elif event is InputEventMouseMotion and steering_active:
		_update_steering(_event_to_local(steering_pad, event))
		steering_pad.queue_redraw()

func _update_steering(local_position: Vector2) -> void:
	var center := steering_pad.size * 0.5
	var radius := minf(steering_pad.size.x, steering_pad.size.y) * 0.31
	steering_value = clampf((local_position.x - center.x) / maxf(radius, 1.0), -1.0, 1.0)
	_apply_steering()

func _apply_steering() -> void:
	_set_axis("move_left", maxf(0.0, -steering_value))
	_set_axis("move_right", maxf(0.0, steering_value))

func _set_axis(action_name: String, strength: float) -> void:
	Input.action_release(action_name)
	if strength > 0.05:
		Input.action_press(action_name, strength)

func add_action_button(parent: Control, title: String, action: String, button_size: Vector2) -> void:
	var button := Button.new()
	button.text = title
	button.custom_minimum_size = button_size
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.focus_mode = Control.FOCUS_NONE
	button.add_theme_font_size_override("font_size", 15)
	button.custom_minimum_size = Vector2(maxf(button_size.x, 82.0), maxf(button_size.y, 72.0))
	button.add_theme_color_override("font_color", Color(0.94, 0.98, 1.0))
	button.add_theme_color_override("font_hover_color", Color.WHITE)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.018, 0.055, 0.085, 0.88)
	style.set_corner_radius_all(20)
	style.set_border_width_all(1)
	style.border_color = Color(0.24, 0.52, 0.68, 0.88)
	button.add_theme_stylebox_override("normal", style)
	var hover := style.duplicate() as StyleBoxFlat
	hover.bg_color = Color(0.06, 0.18, 0.25, 0.94)
	button.add_theme_stylebox_override("hover", hover)
	var pressed := style.duplicate() as StyleBoxFlat
	pressed.bg_color = Color(0.04, 0.42, 0.34, 0.96)
	button.add_theme_stylebox_override("pressed", pressed)
	parent.add_child(button)
	button.button_down.connect(func(): Input.action_press(action))
	button.button_up.connect(func(): Input.action_release(action))
	button.mouse_exited.connect(func(): Input.action_release(action))
