extends CanvasLayer

var joystick_value := Vector2.ZERO
var joystick_active := false
var joystick: Control
var foot_actions: HBoxContainer
var driving_controls: HBoxContainer
var steering_controls: HBoxContainer
var driving_mode := false

func _ready() -> void:
	joystick = Control.new()
	joystick.name = "MovementJoystick"
	joystick.anchor_left = 0.02
	joystick.anchor_top = 0.60
	joystick.anchor_right = 0.29
	joystick.anchor_bottom = 0.98
	joystick.mouse_filter = Control.MOUSE_FILTER_STOP
	joystick.draw.connect(_draw_joystick)
	joystick.gui_input.connect(_on_joystick_input)
	add_child(joystick)

	foot_actions = HBoxContainer.new()
	foot_actions.name = "FootActions"
	foot_actions.anchor_left = 0.64
	foot_actions.anchor_top = 0.82
	foot_actions.anchor_right = 0.99
	foot_actions.anchor_bottom = 0.99
	foot_actions.add_theme_constant_override("separation", 8)
	add_child(foot_actions)
	add_action_button(foot_actions, "RUN", "sprint", Vector2(78, 58))
	add_action_button(foot_actions, "JUMP", "jump", Vector2(78, 58))
	add_action_button(foot_actions, "ENTER", "interact", Vector2(78, 58))

	steering_controls = HBoxContainer.new()
	steering_controls.name = "SteeringControls"
	steering_controls.anchor_left = 0.02
	steering_controls.anchor_top = 0.82
	steering_controls.anchor_right = 0.31
	steering_controls.anchor_bottom = 0.99
	steering_controls.add_theme_constant_override("separation", 8)
	add_child(steering_controls)
	add_action_button(steering_controls, "◀", "move_left", Vector2(68, 64))
	add_action_button(steering_controls, "▶", "move_right", Vector2(68, 64))

	driving_controls = HBoxContainer.new()
	driving_controls.name = "DrivingControls"
	driving_controls.anchor_left = 0.60
	driving_controls.anchor_top = 0.78
	driving_controls.anchor_right = 0.99
	driving_controls.anchor_bottom = 0.99
	driving_controls.add_theme_constant_override("separation", 8)
	add_child(driving_controls)
	add_action_button(driving_controls, "BRAKE", "move_back", Vector2(78, 64))
	add_action_button(driving_controls, "GAS", "move_forward", Vector2(78, 64))
	add_action_button(driving_controls, "EXIT", "interact", Vector2(78, 64))

	var arena_button := Button.new()
	arena_button.name = "ArenaShooterSection"
	arena_button.text = "2D ARENA"
	arena_button.anchor_left = 0.78
	arena_button.anchor_top = 0.02
	arena_button.anchor_right = 0.98
	arena_button.anchor_bottom = 0.10
	arena_button.offset_left = 0
	arena_button.offset_top = 0
	arena_button.offset_right = 0
	arena_button.offset_bottom = 0
	arena_button.focus_mode = Control.FOCUS_NONE
	arena_button.add_theme_font_size_override("font_size", 16)
	arena_button.pressed.connect(_open_arena_shooter)
	add_child(arena_button)

	steering_controls.visible = false
	driving_controls.visible = false

func _process(_delta: float) -> void:
	var player := get_tree().get_first_node_in_group("player")
	var active_vehicle: Node = player.get("active_vehicle") if player != null else null
	var now_driving := active_vehicle != null
	if now_driving != driving_mode:
		driving_mode = now_driving
		joystick_active = false
		joystick_value = Vector2.ZERO
		_release_movement_actions()
		joystick.queue_redraw()
	joystick.visible = not driving_mode
	foot_actions.visible = not driving_mode
	steering_controls.visible = driving_mode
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

func _on_joystick_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		joystick_active = event.pressed
		if joystick_active:
			_update_joystick(event.position)
		else:
			joystick_value = Vector2.ZERO
			_apply_joystick_actions()
		joystick.queue_redraw()
	elif event is InputEventScreenDrag and joystick_active:
		_update_joystick(event.position)
		joystick.queue_redraw()
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		joystick_active = event.pressed
		if joystick_active:
			_update_joystick(event.position)
		else:
			joystick_value = Vector2.ZERO
			_apply_joystick_actions()
		joystick.queue_redraw()
	elif event is InputEventMouseMotion and joystick_active:
		_update_joystick(event.position)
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
	button.add_theme_font_size_override("font_size", 13)
	button.add_theme_color_override("font_color", Color(0.94, 0.98, 1.0))
	button.add_theme_color_override("font_hover_color", Color.WHITE)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.025, 0.075, 0.12, 0.78)
	style.set_corner_radius_all(24)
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

func _open_arena_shooter() -> void:
	get_tree().change_scene_to_file("res://ArenaShooter.tscn")
