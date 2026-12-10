extends Control

func _ready() -> void:
	_build_menu()

func _build_menu() -> void:
	var background := ColorRect.new()
	background.color = Color(0.025, 0.045, 0.085)
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(background)

	var glow := ColorRect.new()
	glow.color = Color(0.035, 0.13, 0.17, 0.7)
	glow.anchor_left = 0.0
	glow.anchor_top = 0.72
	glow.anchor_right = 1.0
	glow.anchor_bottom = 1.0
	add_child(glow)

	var center := VBoxContainer.new()
	center.anchor_left = 0.18
	center.anchor_top = 0.12
	center.anchor_right = 0.82
	center.anchor_bottom = 0.88
	center.add_theme_constant_override("separation", 18)
	center.alignment = BoxContainer.ALIGNMENT_CENTER
	add_child(center)

	var title := Label.new()
	title.text = "GAME SELECT"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 42)
	title.add_theme_color_override("font_color", Color(0.88, 0.96, 1.0))
	center.add_child(title)

	var subtitle := Label.new()
	subtitle.text = "CHOOSE YOUR GAME"
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle.add_theme_font_size_override("font_size", 17)
	subtitle.add_theme_color_override("font_color", Color(0.42, 0.72, 0.82))
	center.add_child(subtitle)

	var city := _game_card("OPEN CITY", "3D OPEN-WORLD ACTION", Color(0.10, 0.37, 0.49))
	city.pressed.connect(func(): get_tree().change_scene_to_file("res://Main.tscn"))
	center.add_child(city)

	var arena := _game_card("ARENA STRIKE", "2D SIDE-VIEW JETPACK SHOOTER", Color(0.48, 0.20, 0.16))
	arena.pressed.connect(func(): get_tree().change_scene_to_file("res://ArenaShooter.tscn"))
	center.add_child(arena)

	var note := Label.new()
	note.text = "Two separate games • Independent gameplay"
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	note.add_theme_font_size_override("font_size", 14)
	note.add_theme_color_override("font_color", Color(0.58, 0.67, 0.75))
	center.add_child(note)

func _game_card(title_text: String, detail: String, tint: Color) -> Button:
	var button := Button.new()
	button.custom_minimum_size = Vector2(0, 112)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.text = title_text + "\\n" + detail
	button.add_theme_font_size_override("font_size", 25)
	button.add_theme_color_override("font_color", Color.WHITE)
	var normal := StyleBoxFlat.new()
	normal.bg_color = tint
	normal.set_corner_radius_all(18)
	normal.set_border_width_all(2)
	normal.border_color = tint.lightened(0.35)
	normal.content_margin_left = 20
	normal.content_margin_right = 20
	button.add_theme_stylebox_override("normal", normal)
	var hover := normal.duplicate() as StyleBoxFlat
	hover.bg_color = tint.lightened(0.15)
	button.add_theme_stylebox_override("hover", hover)
	return button
