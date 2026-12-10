extends CanvasLayer

func _ready() -> void:
	var panel := PanelContainer.new()
	panel.anchor_left = 0.02
	panel.anchor_top = 0.60
	panel.anchor_right = 0.30
	panel.anchor_bottom = 0.98
	panel.offset_left = 0
	panel.offset_top = 0
	panel.offset_right = 0
	panel.offset_bottom = 0
	var panel_style := StyleBoxFlat.new()
	panel_style.bg_color = Color(0.025, 0.045, 0.075, 0.78)
	panel_style.set_corner_radius_all(18)
	panel_style.set_border_width_all(1)
	panel_style.border_color = Color(0.16, 0.34, 0.46, 0.9)
	panel.add_theme_stylebox_override("panel", panel_style)
	add_child(panel)
	var grid := GridContainer.new()
	grid.columns = 3
	panel.add_child(grid)
	add_button(grid, "↖", "move_forward", "move_left")
	add_button(grid, "▲", "move_forward")
	add_button(grid, "↗", "move_forward", "move_right")
	add_button(grid, "◀", "move_left")
	add_button(grid, "●", "jump")
	add_button(grid, "▶", "move_right")
	add_button(grid, "↙", "move_back", "move_left")
	add_button(grid, "▼", "move_back")
	add_button(grid, "↘", "move_back", "move_right")
	var actions := HBoxContainer.new()
	actions.anchor_left = 0.67
	actions.anchor_top = 0.78
	actions.anchor_right = 0.98
	actions.anchor_bottom = 0.98
	add_child(actions)
	add_button(actions, "RUN", "sprint")
	add_button(actions, "ENTER / EXIT", "interact")

func add_button(parent: Control, label_text: String, action_a: String, action_b: String = "") -> void:
	var button := Button.new()
	button.text = label_text
	button.custom_minimum_size = Vector2(72, 58)
	if parent is HBoxContainer:
		button.custom_minimum_size = Vector2(126, 62)
	button.add_theme_font_size_override("font_size", 16 if label_text.length() < 8 else 13)
	button.add_theme_color_override("font_color", Color(0.93, 0.97, 1.0))
	button.add_theme_color_override("font_hover_color", Color(1.0, 1.0, 1.0))
	button.add_theme_color_override("font_pressed_color", Color(1.0, 1.0, 1.0))
	var normal_style := StyleBoxFlat.new()
	normal_style.bg_color = Color(0.07, 0.12, 0.18, 0.94)
	normal_style.set_corner_radius_all(12)
	normal_style.set_border_width_all(1)
	normal_style.border_color = Color(0.22, 0.40, 0.52, 0.95)
	var hover_style := normal_style.duplicate() as StyleBoxFlat
	hover_style.bg_color = Color(0.10, 0.22, 0.30, 0.98)
	var pressed_style := normal_style.duplicate() as StyleBoxFlat
	pressed_style.bg_color = Color(0.02, 0.48, 0.38, 0.98)
	pressed_style.border_color = Color(0.24, 0.95, 0.72, 1.0)
	button.add_theme_stylebox_override("normal", normal_style)
	button.add_theme_stylebox_override("hover", hover_style)
	button.add_theme_stylebox_override("pressed", pressed_style)
	parent.add_child(button)
	button.button_down.connect(func():
		Input.action_press(action_a)
		if action_b != "":
			Input.action_press(action_b)
	)
	button.button_up.connect(func():
		Input.action_release(action_a)
		if action_b != "":
			Input.action_release(action_b)
	)
	button.mouse_exited.connect(func():
		Input.action_release(action_a)
		if action_b != "":
			Input.action_release(action_b)
	)
