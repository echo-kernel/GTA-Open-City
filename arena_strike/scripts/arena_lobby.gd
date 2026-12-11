extends Control

const MAPS := ["Training Base", "Desert Fort", "Jungle Ruins", "Ice Station"]
const MODES := ["Survival", "Free For All", "Team Battle", "Capture the Flag", "VIP Escort", "Plant the Bomb"]

var selected_map := 0
var selected_mode := 0
var map_label: Label
var mode_label: Label

func _ready() -> void:
	_build_ui()

func _build_ui() -> void:
	var bg := ColorRect.new()
	bg.color = Color(0.035, 0.065, 0.105)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	var header := VBoxContainer.new()
	header.anchor_left = 0.07
	header.anchor_top = 0.035
	header.anchor_right = 0.93
	header.anchor_bottom = 0.22
	header.add_theme_constant_override("separation", 2)
	add_child(header)

	var title := Label.new()
	title.text = "ARENA STRIKE"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 42)
	title.add_theme_color_override("font_color", Color(0.95, 0.97, 1.0))
	header.add_child(title)
	var subtitle := Label.new()
	subtitle.text = "CLASSIC 2D COMBAT  •  JETPACK  •  DUAL-STICK AIM"
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle.add_theme_font_size_override("font_size", 14)
	subtitle.add_theme_color_override("font_color", Color(0.36, 0.78, 0.84))
	header.add_child(subtitle)

	var panel := PanelContainer.new()
	panel.name = "LobbyPanel"
	panel.anchor_left = 0.12
	panel.anchor_top = 0.25
	panel.anchor_right = 0.88
	panel.anchor_bottom = 0.84
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.075, 0.12, 0.17, 0.98)
	style.set_corner_radius_all(18)
	style.set_border_width_all(2)
	style.border_color = Color(0.18, 0.48, 0.55)
	panel.add_theme_stylebox_override("panel", style)
	add_child(panel)

	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", 14)
	panel.add_child(content)

	var mode_title := _section_label("GAME MODE")
	content.add_child(mode_title)
	mode_label = _value_label(MODES[selected_mode])
	content.add_child(mode_label)
	var mode_row := GridContainer.new()
	mode_row.columns = 3
	mode_row.add_theme_constant_override("h_separation", 8)
	mode_row.add_theme_constant_override("v_separation", 8)
	content.add_child(mode_row)
	_add_choice(mode_row, "SURVIVAL", func(): _set_mode(0))
	_add_choice(mode_row, "FREE FOR ALL", func(): _set_mode(1))
	_add_choice(mode_row, "TEAM BATTLE", func(): _set_mode(2))
	_add_choice(mode_row, "CAPTURE FLAG", func(): _set_mode(3))
	_add_choice(mode_row, "VIP ESCORT", func(): _set_mode(4))
	_add_choice(mode_row, "PLANT BOMB", func(): _set_mode(5))

	content.add_child(_section_label("BATTLE MAP"))
	map_label = _value_label(MAPS[selected_map])
	content.add_child(map_label)
	var map_row := HBoxContainer.new()
	map_row.add_theme_constant_override("separation", 8)
	content.add_child(map_row)
	_add_choice(map_row, "TRAINING", func(): _set_map(0))
	_add_choice(map_row, "DESERT", func(): _set_map(1))
	_add_choice(map_row, "JUNGLE", func(): _set_map(2))
	_add_choice(map_row, "ICE", func(): _set_map(3))

	var info := Label.new()
	info.text = "OFFLINE PRACTICE  •  MOVE + AIM STICKS  •  JUMP / JETPACK / GRENADE"
	info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info.add_theme_font_size_override("font_size", 12)
	info.add_theme_color_override("font_color", Color(0.65, 0.75, 0.82))
	content.add_child(info)

	var footer := HBoxContainer.new()
	footer.anchor_left = 0.12
	footer.anchor_top = 0.87
	footer.anchor_right = 0.88
	footer.anchor_bottom = 0.98
	footer.add_theme_constant_override("separation", 12)
	add_child(footer)
	var back := _button("GAME SELECT", Color(0.20, 0.26, 0.32))
	back.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	back.pressed.connect(func(): get_tree().quit())
	footer.add_child(back)
	var start := _button("START MATCH", Color(0.12, 0.48, 0.48))
	start.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	start.pressed.connect(_start_match)
	footer.add_child(start)

func _section_label(value: String) -> Label:
	var label := Label.new()
	label.text = value
	label.add_theme_font_size_override("font_size", 14)
	label.add_theme_color_override("font_color", Color(0.35, 0.80, 0.86))
	return label

func _value_label(value: String) -> Label:
	var label := Label.new()
	label.text = value
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", 23)
	label.add_theme_color_override("font_color", Color.WHITE)
	return label

func _add_choice(parent: Control, caption: String, action: Callable) -> void:
	var button := _button(caption, Color(0.13, 0.23, 0.30))
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.custom_minimum_size.y = 48
	button.pressed.connect(action)
	parent.add_child(button)

func _button(caption: String, tint: Color) -> Button:
	var button := Button.new()
	button.text = caption
	button.custom_minimum_size.y = 54
	button.focus_mode = Control.FOCUS_NONE
	button.add_theme_font_size_override("font_size", 16)
	var normal := StyleBoxFlat.new()
	normal.bg_color = tint
	normal.set_corner_radius_all(10)
	normal.content_margin_left = 8
	normal.content_margin_right = 8
	button.add_theme_stylebox_override("normal", normal)
	var hover := normal.duplicate() as StyleBoxFlat
	hover.bg_color = tint.lightened(0.18)
	button.add_theme_stylebox_override("hover", hover)
	return button

func _set_mode(index: int) -> void:
	selected_mode = index
	mode_label.text = MODES[index]

func _set_map(index: int) -> void:
	selected_map = index
	map_label.text = MAPS[index]

func _start_match() -> void:
	get_node("/root/ArenaSession").set("selected_map", MAPS[selected_map])
	get_node("/root/ArenaSession").set("selected_mode", MODES[selected_mode])
	get_tree().change_scene_to_file("res://ArenaShooter.tscn")
