extends CanvasLayer

var joystick_origin := Vector2.ZERO
var joystick_value := Vector2.ZERO
var joystick_active := false
var joystick_radius := 66.0
var joystick: Control

func _ready() -> void:
	joystick = Control.new()
	joystick.name = "MovementJoystick"
	joystick.anchor_left = 0.025
	joystick.anchor_top = 0.67
	joystick.anchor_right = 0.30
	joystick.anchor_bottom = 0.98
	joystick.mouse_filter = Control.MOUSE_FILTER_STOP
	joystick.draw.connect(_draw_joystick)
	joystick.gui_input.connect(_on_joystick_input)
	add_child(joystick)
	var actions := HBoxContainer.new()
	actions.anchor_left = 0.68
	actions.anchor_top = 0.78
	actions.anchor_right = 0.98
	actions.anchor_bottom = 0.98
	actions.add_theme_constant_override("separation", 12)
	add_child(actions)
	add_action_button(actions, "RUN", "sprint", Vector2(105, 68))
	add_action_button(actions, "JUMP", "jump", Vector2(105, 68))
	add_action_button(actions, "ENTER / EXIT", "interact", Vector2(120, 68))

func _draw_joystick() -> void:
	var center := joystick.size * 0.5
	var radius := minf(joystick.size.x, joystick.size.y) * 0.34
	joystick.draw_circle(center, radius + 13.0, Color(0.025, 0.045, 0.075, 0.62))
	joystick.draw_arc(center, radius + 13.0, 0.0, TAU, 64, Color(0.32, 0.55, 0.68, 0.8), 2.0)
	joystick.draw_circle(center, radius, Color(0.12, 0.20, 0.28, 0.48))
	var knob := center + joystick_value * radius
	joystick.draw_circle(knob, radius * 0.40, Color(0.48, 0.70, 0.82, 0.92))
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
	var radius := minf(joystick.size.x, joystick.size.y) * 0.34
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
	button.add_theme_font_size_override("font_size", 13)
	button.add_theme_color_override("font_color", Color(0.94, 0.98, 1.0))
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.035, 0.075, 0.12, 0.88)
	style.set_corner_radius_all(14)
	style.set_border_width_all(1)
	style.border_color = Color(0.25, 0.48, 0.62, 0.95)
	button.add_theme_stylebox_override("normal", style)
	var pressed := style.duplicate() as StyleBoxFlat
	pressed.bg_color = Color(0.04, 0.42, 0.34, 0.96)
	button.add_theme_stylebox_override("pressed", pressed)
	parent.add_child(button)
	button.button_down.connect(func(): Input.action_press(action))
	button.button_up.connect(func(): Input.action_release(action))
	button.mouse_exited.connect(func(): Input.action_release(action))
