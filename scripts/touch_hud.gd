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
	button.add_theme_font_size_override("font_size", 16)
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
