extends Node2D

const GRAVITY := 1550.0
const PLAYER_SPEED := 390.0
const JUMP_SPEED := -650.0
const BULLET_SPEED := 1050.0
const ARENA_WIDTH := 2200.0
const FLOOR_Y := 620.0

var player_pos := Vector2(180, 500)
var player_vel := Vector2.ZERO
var player_health := 100
var jet_fuel := 100.0
var facing := 1.0
var move_axis := 0.0
var aim_vector := Vector2(1, 0)
var aim_active := false
var fire_held := false
var jet_held := false
var descend_held := false
var jet_active := false
var grenade_count := 3
var grenades: Array[Dictionary] = []
var bullets: Array[Dictionary] = []
var enemies: Array[Dictionary] = []
var allies: Array[Dictionary] = []
var platforms: Array[Rect2] = []
var score := 0
var wave := 1
var fire_cooldown := 0.0
var grenade_cooldown := 0.0
var invulnerability := 0.0
var camera_x := 0.0
var status_label: Label
var health_bar: ProgressBar
var fuel_bar: ProgressBar
var left_stick: Control
var right_stick: Control
var match_over := false
var weapon_index := 2
var weapon_mag := 30
var weapon_reserve := 180
var weapon_mags: Array[int] = []
var weapon_reserves: Array[int] = []
var reloading := false
var reload_left := 0.0
var dual_wield := true
var pickup_clock := 0.0
var pickups: Array[Dictionary] = []
var hit_fx: Array[Dictionary] = []
var match_time := 180.0
var kills := 0
var deaths := 0
var weapon_label: Label
var ammo_label: Label
var timer_label: Label
var flag_pos := Vector2(2050, FLOOR_Y - 54)
var flag_carried := false
var flag_captures := 0
var vip_escort_progress := 0.0
var vip_failed := false
var bomb_planted := false
var bomb_timer := 25.0
var bomb_defuse_progress := 0.0
var bomb_position := Vector2(ARENA_WIDTH - 165.0, FLOOR_Y - 12.0)
var muzzle_flash_timer := 0.0
var recoil := 0.0
var weapon_anim_time := 0.0
const WEAPONS := [
	{"name":"PISTOL","damage":22,"cooldown":0.25,"speed":980.0,"pellets":1,"mag":12,"reserve":72,"reload":0.9},
	{"name":"SMG","damage":13,"cooldown":0.075,"speed":1080.0,"pellets":1,"mag":36,"reserve":180,"reload":1.15},
	{"name":"ASSAULT RIFLE","damage":24,"cooldown":0.12,"speed":1160.0,"pellets":1,"mag":30,"reserve":180,"reload":1.35},
	{"name":"SHOTGUN","damage":12,"cooldown":0.55,"speed":900.0,"pellets":7,"mag":8,"reserve":48,"reload":1.5},
	{"name":"SNIPER","damage":75,"cooldown":0.85,"speed":1650.0,"pellets":1,"mag":5,"reserve":25,"reload":1.8},
	{"name":"ROCKET","damage":95,"cooldown":0.9,"speed":720.0,"pellets":1,"mag":4,"reserve":16,"reload":2.0},
	{"name":"LASER","damage":32,"cooldown":0.18,"speed":1450.0,"pellets":1,"mag":24,"reserve":120,"reload":1.4}
]

func _ready() -> void:
	get_viewport().size_changed.connect(_layout_changed)
	_build_arena()
	for spec in WEAPONS:
		weapon_mags.append(int(spec.mag))
		weapon_reserves.append(int(spec.reserve))
	weapon_mag = weapon_mags[weapon_index]
	weapon_reserve = weapon_reserves[weapon_index]
	_build_ui()
	_spawn_wave()
	_layout_changed()
	queue_redraw()

func _build_arena() -> void:
	var map_name: String = str(get_node("/root/ArenaSession").get("selected_map"))
	match map_name:
		"Desert Fort":
			platforms = [Rect2(0, FLOOR_Y, ARENA_WIDTH, 100), Rect2(180, 500, 360, 22), Rect2(620, 405, 280, 22), Rect2(1030, 500, 420, 22), Rect2(1510, 390, 300, 22), Rect2(1880, 505, 220, 22)]
		"Jungle Ruins":
			platforms = [Rect2(0, FLOOR_Y, ARENA_WIDTH, 100), Rect2(220, 455, 260, 22), Rect2(520, 350, 360, 22), Rect2(940, 465, 260, 22), Rect2(1260, 330, 360, 22), Rect2(1690, 455, 300, 22)]
		"Ice Station":
			platforms = [Rect2(0, FLOOR_Y, ARENA_WIDTH, 100), Rect2(160, 480, 320, 22), Rect2(600, 370, 280, 22), Rect2(980, 475, 360, 22), Rect2(1450, 355, 300, 22), Rect2(1810, 475, 260, 22)]
		_:
			platforms = [Rect2(0, FLOOR_Y, ARENA_WIDTH, 100), Rect2(280, 485, 300, 22), Rect2(760, 390, 330, 22), Rect2(1260, 480, 320, 22), Rect2(1740, 365, 280, 22), Rect2(940, 545, 210, 18)]

func _build_ui() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var top := HBoxContainer.new()
	top.anchor_left = 0.02
	top.anchor_top = 0.02
	top.anchor_right = 0.98
	top.anchor_bottom = 0.12
	top.add_theme_constant_override("separation", 12)
	layer.add_child(top)
	status_label = Label.new()
	status_label.text = "%s • %s" % [str(get_node("/root/ArenaSession").get("selected_mode")).to_upper(), str(get_node("/root/ArenaSession").get("selected_map")).to_upper()]
	status_label.add_theme_font_size_override("font_size", 22)
	status_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(status_label)
	var back := Button.new()
	back.text = "BACK TO GAME SELECT"
	back.custom_minimum_size = Vector2(150, 48)
	back.pressed.connect(func(): get_tree().change_scene_to_file("res://ArenaLobby.tscn"))
	top.add_child(back)
	var weapon_box := VBoxContainer.new()
	weapon_label = Label.new()
	weapon_label.text = "ASSAULT RIFLE"
	weapon_label.add_theme_font_size_override("font_size", 16)
	weapon_box.add_child(weapon_label)
	ammo_label = Label.new()
	ammo_label.text = "30 / 180"
	ammo_label.add_theme_font_size_override("font_size", 13)
	weapon_box.add_child(ammo_label)
	top.add_child(weapon_box)
	timer_label = Label.new()
	timer_label.text = "03:00"
	timer_label.add_theme_font_size_override("font_size", 18)
	top.add_child(timer_label)
	var bars := HBoxContainer.new()
	bars.anchor_left = 0.02
	bars.anchor_top = 0.13
	bars.anchor_right = 0.45
	bars.anchor_bottom = 0.19
	layer.add_child(bars)
	var hp_label := Label.new()
	hp_label.text = "HP"
	bars.add_child(hp_label)
	health_bar = ProgressBar.new()
	health_bar.max_value = 100
	health_bar.value = 100
	health_bar.custom_minimum_size = Vector2(180, 18)
	bars.add_child(health_bar)
	var fuel_label := Label.new()
	fuel_label.text = "JET"
	bars.add_child(fuel_label)
	fuel_bar = ProgressBar.new()
	fuel_bar.max_value = 100
	fuel_bar.value = 100
	fuel_bar.custom_minimum_size = Vector2(130, 18)
	bars.add_child(fuel_bar)
	left_stick = _make_stick("MOVE", Vector2(0.02, 0.62), Vector2(0.30, 0.98), layer, false)
	right_stick = _make_stick("AIM / FIRE", Vector2(0.70, 0.62), Vector2(0.98, 0.98), layer, true)
	# Keep combat actions in a compact upper-right cluster, like classic
	# dual-stick shooters. This leaves the central battlefield unobstructed
	# and keeps both thumb sticks clear on landscape phones.
	var actions := GridContainer.new()
	actions.columns = 3
	actions.anchor_left = 0.775
	actions.anchor_top = 0.19
	actions.anchor_right = 0.99
	actions.anchor_bottom = 0.43
	actions.add_theme_constant_override("h_separation", 5)
	actions.add_theme_constant_override("v_separation", 5)
	layer.add_child(actions)
	_add_hold_button(actions, "JUMP", _jump_button)
	_add_hold_button(actions, "JETPACK", func(v: bool): jet_held = v)
	_add_hold_button(actions, "GRENADE", _grenade_button)
	_add_hold_button(actions, "MELEE", _melee_button)
	_add_hold_button(actions, "SWITCH", _switch_weapon_button)
	_add_hold_button(actions, "RELOAD", _reload_button)
	_add_hold_button(actions, "OBJECTIVE", _objective_button)

func _make_stick(title: String, a: Vector2, b: Vector2, layer: CanvasLayer, is_aim: bool) -> Control:
	var pad := Control.new()
	pad.name = title.replace(" ", "")
	pad.anchor_left = a.x
	pad.anchor_top = a.y
	pad.anchor_right = b.x
	pad.anchor_bottom = b.y
	pad.mouse_filter = Control.MOUSE_FILTER_STOP
	pad.draw.connect(func():
		var c: Vector2 = pad.get_meta("origin", pad.size * 0.5)
		var r := minf(pad.size.x, pad.size.y) * 0.32
		pad.draw_circle(c, r + 10, Color(0.02, 0.05, 0.09, 0.52))
		pad.draw_arc(c, r + 10, 0, TAU, 48, Color(0.2, 0.72, 0.88, 0.85), 3)
		var v := aim_vector if is_aim else Vector2(move_axis, -1.0 if jet_held else (1.0 if descend_held else 0.0))
		pad.draw_circle(c + v * r, r * 0.42, Color(0.22, 0.68, 0.84, 0.95))
	)
	pad.gui_input.connect(func(event: InputEvent):
		if event is InputEventScreenTouch:
			if event.pressed:
				pad.set_meta("active", true)
				pad.set_meta("origin", event.position)
				_update_stick(pad, event.position, is_aim)
			else:
				pad.set_meta("active", false)
				pad.set_meta("origin", pad.size * 0.5)
				if is_aim:
					aim_active = false
					fire_held = false
				else:
					move_axis = 0
					jet_held = false
					descend_held = false
		elif event is InputEventScreenDrag and bool(pad.get_meta("active", false)):
			_update_stick(pad, event.position, is_aim)
		elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
			pad.set_meta("active", event.pressed)
			if event.pressed:
				pad.set_meta("origin", event.position)
			else:
				pad.set_meta("origin", pad.size * 0.5)
			if not event.pressed:
				if is_aim:
					aim_active = false
					fire_held = false
				else:
					move_axis = 0
					jet_held = false
					descend_held = false
		elif event is InputEventMouseMotion and bool(pad.get_meta("active", false)):
			_update_stick(pad, event.position, is_aim)
		pad.queue_redraw()
	)
	layer.add_child(pad)
	return pad

func _update_stick(pad: Control, p: Vector2, is_aim: bool) -> void:
	var origin: Vector2 = pad.get_meta("origin", pad.size * 0.5)
	var v := (p - origin) / (minf(pad.size.x, pad.size.y) * 0.32)
	if v.length() > 1.0:
		v = v.normalized()
	if is_aim:
		aim_active = v.length() > 0.16
		fire_held = v.length() > 0.55
		if aim_active:
			aim_vector = v.normalized()
			if absf(aim_vector.x) > 0.25:
				facing = signf(aim_vector.x)
	else:
		move_axis = v.x
		jet_held = v.y < -0.22
		descend_held = v.y > 0.35
		if absf(move_axis) > 0.12:
			facing = signf(move_axis)
	pad.queue_redraw()

func _add_hold_button(parent: Control, caption: String, callback: Callable) -> void:
	var button := Button.new()
	button.text = caption
	button.custom_minimum_size = Vector2(58, 38)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.size_flags_vertical = Control.SIZE_EXPAND_FILL
	button.focus_mode = Control.FOCUS_NONE
	button.add_theme_font_size_override("font_size", 11)
	button.add_theme_color_override("font_color", Color(0.91, 0.97, 1.0))
	button.add_theme_color_override("font_hover_color", Color.WHITE)
	button.add_theme_color_override("font_pressed_color", Color.WHITE)
	var normal := StyleBoxFlat.new()
	normal.bg_color = Color(0.035, 0.09, 0.14, 0.78)
	normal.border_color = Color(0.25, 0.69, 0.83, 0.85)
	normal.set_border_width_all(2)
	normal.set_corner_radius_all(18)
	normal.content_margin_left = 3
	normal.content_margin_right = 3
	var pressed := StyleBoxFlat.new()
	pressed.bg_color = Color(0.08, 0.34, 0.46, 0.94)
	pressed.border_color = Color(0.54, 0.88, 0.96, 1.0)
	pressed.set_border_width_all(2)
	pressed.set_corner_radius_all(18)
	button.add_theme_stylebox_override("normal", normal)
	button.add_theme_stylebox_override("hover", normal)
	button.add_theme_stylebox_override("pressed", pressed)
	button.button_down.connect(func(): callback.call(true))
	button.button_up.connect(func(): callback.call(false))
	parent.add_child(button)

func _layout_changed() -> void:
	queue_redraw()

func _spawn_wave() -> void:
	enemies.clear()
	allies.clear()
	var count := mini(3 + wave, 10)
	if str(get_node("/root/ArenaSession").get("selected_mode")) == "Free For All":
		count = 5
	elif str(get_node("/root/ArenaSession").get("selected_mode")) == "Team Battle":
		count = 6
	elif str(get_node("/root/ArenaSession").get("selected_mode")) == "Capture the Flag" or str(get_node("/root/ArenaSession").get("selected_mode")) == "VIP Escort" or str(get_node("/root/ArenaSession").get("selected_mode")) == "Plant the Bomb":
		count = 6
	for i in range(count):
		enemies.append({"pos": Vector2(700 + i * 145, FLOOR_Y - 44), "vel": Vector2.ZERO, "hp": 60 + wave * 5, "cool": randf_range(0.4, 1.4), "facing": -1.0})
	var mode := str(get_node("/root/ArenaSession").get("selected_mode"))
	if mode == "Team Battle" or mode == "Capture the Flag" or mode == "VIP Escort":
		for i in range(3):
			var squad_member := {"pos": Vector2(90 + i * 75, FLOOR_Y - 44), "vel": Vector2.ZERO, "hp": 100, "cool": randf_range(0.3, 1.0), "facing": 1.0}
			if mode == "VIP Escort" and i == 0:
				squad_member["role"] = "VIP"
			allies.append(squad_member)

func _physics_process(delta: float) -> void:
	if match_over:
		return
	match_time = maxf(0.0, match_time - delta)
	pickup_clock += delta
	if pickup_clock >= 10.0:
		pickup_clock = 0.0
		_spawn_pickup()
	if reloading:
		reload_left -= delta
		if reload_left <= 0.0:
			var spec: Dictionary = WEAPONS[weapon_index]
			var needed: int = int(spec.mag) - weapon_mag
			var loaded: int = mini(needed, weapon_reserve)
			weapon_mag += loaded
			weapon_reserve -= loaded
			weapon_mags[weapon_index] = weapon_mag
			weapon_reserves[weapon_index] = weapon_reserve
			reloading = false
	fire_cooldown = maxf(0.0, fire_cooldown - delta)
	muzzle_flash_timer = maxf(0.0, muzzle_flash_timer - delta)
	weapon_anim_time = maxf(0.0, weapon_anim_time - delta)
	recoil = move_toward(recoil, 0.0, 18.0 * delta)
	grenade_cooldown = maxf(0.0, grenade_cooldown - delta)
	invulnerability = maxf(0.0, invulnerability - delta)
	var keyboard_axis := Input.get_axis("ui_left", "ui_right")
	var axis := move_axis if absf(move_axis) > 0.05 else keyboard_axis
	player_vel.x = axis * PLAYER_SPEED
	if absf(axis) > 0.05:
		facing = signf(axis)
	player_vel.y += GRAVITY * delta
	if descend_held:
		player_vel.y = minf(player_vel.y + 900.0 * delta, 1050.0)
	jet_active = false
	if Input.is_action_just_pressed("ui_accept") and _on_ground():
		player_vel.y = JUMP_SPEED
	if jet_held or Input.is_action_pressed("ui_up"):
		if jet_fuel > 0.0:
			jet_active = true
			player_vel.y = move_toward(player_vel.y, -440.0, 1250.0 * delta)
			jet_fuel = maxf(0.0, jet_fuel - 36.0 * delta)
	else:
		# Fuel recovers slowly in flight and faster on the ground, so releasing thrust matters.
		var recharge_rate := 24.0 if _on_ground() else 8.0
		jet_fuel = minf(100.0, jet_fuel + recharge_rate * delta)
	if not _on_ground():
		# Preserve a little horizontal momentum while airborne, with responsive air steering.
		player_vel.x = move_toward(player_vel.x, axis * PLAYER_SPEED * 0.72, 520.0 * delta)
	_move_actor(player_pos, player_vel, delta, true)
	if fire_held or Input.is_action_pressed("ui_select"):
		if fire_cooldown <= 0.0 and not reloading:
			var shot_direction: Vector2 = aim_vector.normalized() if aim_active else Vector2(facing, 0)
			var muzzle_origin := player_pos + Vector2(0, -24) + shot_direction * 31.0
			_fire_bullet(muzzle_origin, shot_direction)
			fire_cooldown = float(WEAPONS[weapon_index].cooldown)
			if weapon_mag <= 0:
				_reload_button(true)
	_update_enemies(delta)
	_update_allies(delta)
	_update_projectiles(delta)
	_update_grenades(delta)
	_update_pickups()
	_update_hit_fx(delta)
	_update_capture_flag()
	_update_vip_objective(delta)
	_update_bomb_objective(delta)
	camera_x = clampf(player_pos.x - get_viewport_rect().size.x * 0.5, 0.0, ARENA_WIDTH - get_viewport_rect().size.x)
	if enemies.is_empty() and not match_over:
		var mode_name := str(get_node("/root/ArenaSession").get("selected_mode"))
		if mode_name == "Survival":
			wave += 1
			_spawn_wave()
		elif mode_name == "Free For All" or mode_name == "Team Battle":
			match_over = true
			status_label.text = "VICTORY • KILLS %d • SCORE %d" % [kills, score]
	if match_time <= 0.0 and not match_over:
		match_over = true
		status_label.text = "TIME UP • KILLS %d • SCORE %d" % [kills, score]
	if player_health <= 0 and not match_over:
		deaths += 1
		if str(get_node("/root/ArenaSession").get("selected_mode")) == "Survival":
			match_over = true
		else:
			player_health = 100
			player_pos = Vector2(clampf(player_pos.x - 180.0, 120.0, ARENA_WIDTH - 120.0), FLOOR_Y - 44.0)
			player_vel = Vector2.ZERO
			invulnerability = 2.0
		health_bar.value = player_health
		fuel_bar.value = jet_fuel
		if match_over:
			status_label.text = "MATCH OVER • KILLS %d • DEATHS %d • SCORE %d" % [kills, deaths, score]
	else:
		health_bar.value = player_health
		fuel_bar.value = jet_fuel
		status_label.text = "%s • WAVE %d • KILLS %d • SCORE %d • GRENADES %d" % [str(get_node("/root/ArenaSession").get("selected_mode")).to_upper(), wave, kills, score, grenade_count]
		ammo_label.text = ("RELOADING %.1f" % maxf(0.0, reload_left)) if reloading else "%d / %d" % [weapon_mag, weapon_reserve]
		timer_label.text = "%02d:%02d" % [int(match_time) / 60, int(match_time) % 60]
	queue_redraw()

func _on_ground() -> bool:
	if player_vel.y < 0.0:
		return false
	if player_pos.y >= FLOOR_Y - 44.0:
		return true
	for platform in platforms:
		if player_pos.x > platform.position.x - 25 and player_pos.x < platform.end.x + 25 and absf(player_pos.y + 44.0 - platform.position.y) < 3.0:
			return true
	return false

func _move_actor(pos: Vector2, velocity: Vector2, delta: float, is_player: bool) -> void:
	pos.x = clampf(pos.x + velocity.x * delta, 32.0, ARENA_WIDTH - 32.0)
	pos.y += velocity.y * delta
	var landed := false
	for platform in platforms:
		if pos.x > platform.position.x - 25 and pos.x < platform.end.x + 25:
			if pos.y + 44 >= platform.position.y and pos.y + 44 - velocity.y * delta <= platform.position.y and velocity.y >= 0:
				pos.y = platform.position.y - 44
				velocity.y = 0
				landed = true
	if pos.y > FLOOR_Y - 44:
		pos.y = FLOOR_Y - 44
		velocity.y = 0
		landed = true
	if is_player:
		player_pos = pos
		player_vel = velocity

func _move_bot_actor(actor: Dictionary, delta: float) -> void:
	var previous: Vector2 = actor.pos
	var velocity: Vector2 = actor.vel
	var next_position := previous + velocity * delta
	next_position.x = clampf(next_position.x, 32.0, ARENA_WIDTH - 32.0)
	var landed := false
	if velocity.y >= 0.0:
		for platform in platforms:
			var crossed_top := previous.y + 44.0 <= platform.position.y + 2.0 and next_position.y + 44.0 >= platform.position.y
			var overlaps_x := next_position.x + 20.0 >= platform.position.x and next_position.x - 20.0 <= platform.end.x
			if crossed_top and overlaps_x:
				next_position.y = platform.position.y - 44.0
				velocity.y = 0.0
				landed = true
				break
	if next_position.y >= FLOOR_Y - 44.0:
		next_position.y = FLOOR_Y - 44.0
		velocity.y = 0.0
		landed = true
	actor.pos = next_position
	actor.vel = velocity
	actor["grounded"] = landed or _bot_is_grounded(next_position)

func _bot_is_grounded(position: Vector2) -> bool:
	if position.y >= FLOOR_Y - 44.0:
		return true
	for platform in platforms:
		if position.x + 20.0 >= platform.position.x and position.x - 20.0 <= platform.end.x and absf(position.y + 44.0 - platform.position.y) < 3.0:
			return true
	return false

func _update_enemies(delta: float) -> void:
	for e in enemies:
		var p: Vector2 = e.pos
		var target_pos := player_pos
		var target_distance := p.distance_to(player_pos)
		for ally in allies:
			var ally_distance: float = p.distance_to(ally.pos)
			if ally_distance < target_distance:
				target_distance = ally_distance
				target_pos = ally.pos
		if str(get_node("/root/ArenaSession").get("selected_mode")) == "Plant the Bomb" and bomb_planted:
			target_pos = bomb_position
			target_distance = p.distance_to(target_pos)
		if str(get_node("/root/ArenaSession").get("selected_mode")) == "VIP Escort" and not allies.is_empty():
			target_pos = allies[0].pos
			target_distance = p.distance_to(target_pos)
		var dir := signf(target_pos.x - p.x)
		if absf(target_pos.x - p.x) > 65:
			e.vel.x = dir * (105.0 + wave * 5.0)
		else:
			e.vel.x = 0.0
		if absf(target_pos.y - p.y) > 90.0 and bool(e.get("grounded", p.y >= FLOOR_Y - 44.0)):
			e.vel.y = -590.0
		e.vel.y += GRAVITY * delta
		var enemy_actor := {"pos": p, "vel": e.vel}
		_move_bot_actor(enemy_actor, delta)
		e.pos = enemy_actor.pos
		e.vel = enemy_actor.vel
		e.facing = dir
		e.cool -= delta
		if e.cool <= 0 and target_distance < 780:
			var direction := (target_pos - p + Vector2(0, -15)).normalized()
			bullets.append({"pos": p + Vector2(0, -20), "vel": direction * 590.0, "enemy": true, "life": 2.4})
			e.cool = randf_range(1.0, 1.8)

func _fire_bullet(origin: Vector2, direction: Vector2) -> void:
	if weapon_mag <= 0:
		return
	if direction.length() < 0.1:
		direction = Vector2(facing, 0)
	var weapon: Dictionary = WEAPONS[weapon_index]
	var base_angle := direction.normalized().angle()
	var pellets: int = int(weapon.pellets)
	for hand in range(2 if dual_wield and weapon_index < 4 else 1):
		for i in range(pellets):
			var spread := (float(i) - float(pellets - 1) * 0.5) * 0.105
			var shot_dir := Vector2.RIGHT.rotated(base_angle + spread)
			var muzzle := origin if hand == 0 else origin + Vector2(-facing * 18.0, 8.0)
			bullets.append({"pos": muzzle, "vel": shot_dir * float(weapon.speed), "enemy": false, "life": 1.7, "damage": int(weapon.damage), "rocket": weapon_index == 5})
	weapon_mag -= 1
	weapon_mags[weapon_index] = weapon_mag
	muzzle_flash_timer = 0.075
	weapon_anim_time = 0.14
	recoil = 7.0

func _update_allies(delta: float) -> void:
	for ally in allies:
		if str(ally.get("role", "")) == "VIP":
			var escort_distance := player_pos.distance_to(ally.pos)
			ally.vel.x = 95.0 if escort_distance < 145.0 else 0.0
			ally.vel.y += GRAVITY * delta
			var vip_actor := {"pos": ally.pos, "vel": ally.vel}
			_move_bot_actor(vip_actor, delta)
			ally.pos = vip_actor.pos
			ally.vel = vip_actor.vel
			continue
		if enemies.is_empty():
			continue
		var target: Dictionary = enemies[0]
		var best_distance := INF
		for enemy in enemies:
			var distance: float = ally.pos.distance_to(enemy.pos)
			if distance < best_distance:
				best_distance = distance
				target = enemy
		var direction := signf(target.pos.x - ally.pos.x)
		ally.facing = direction if direction != 0.0 else 1.0
		ally.vel.x = direction * (PLAYER_SPEED * 0.58) if best_distance > 230.0 else 0.0
		if absf(target.pos.y - ally.pos.y) > 90.0 and bool(ally.get("grounded", ally.pos.y >= FLOOR_Y - 44.0)):
			ally.vel.y = -570.0
		ally.vel.y += GRAVITY * delta
		var ally_actor := {"pos": ally.pos, "vel": ally.vel}
		_move_bot_actor(ally_actor, delta)
		ally.pos = ally_actor.pos
		ally.vel = ally_actor.vel
		ally.cool -= delta
		if ally.cool <= 0.0 and best_distance < 850.0 and str(ally.get("role", "")) != "VIP":
			var aim: Vector2 = (target.pos + Vector2(0, -18) - ally.pos + Vector2(0, -20)).normalized()
			bullets.append({"pos": ally.pos + Vector2(0, -20), "vel": aim * 900.0, "enemy": false, "life": 1.8, "damage": 18})
			ally.cool = randf_range(0.55, 0.95)

func _update_projectiles(delta: float) -> void:
	for i in range(bullets.size() - 1, -1, -1):
		var b := bullets[i]
		var previous_pos: Vector2 = b.pos
		b.pos += b.vel * delta
		b.life -= delta
		var blocked_by_platform := false
		for platform in platforms:
			if platform.has_point(b.pos) or _segment_hits_rect(previous_pos, b.pos, platform):
				blocked_by_platform = true
				break
		if blocked_by_platform:
			b.life = 0.0
		elif not b.enemy:
			var hit_radius := 90.0 if bool(b.get("rocket", false)) else 38.0
			for j in range(enemies.size() - 1, -1, -1):
				if _distance_to_segment(enemies[j].pos + Vector2(0, -15), previous_pos, b.pos) < hit_radius:
					if bool(b.get("rocket", false)):
						for k in range(enemies.size() - 1, -1, -1):
							if b.pos.distance_to(enemies[k].pos) < 145.0:
								enemies[k].hp -= int(b.get("damage", 25))
								if enemies[k].hp <= 0:
									enemies.remove_at(k)
									kills += 1
									score += 150
						hit_fx.append({"pos": b.pos, "time": 0.35, "max_time": 0.35, "radius": 145.0, "kind": "blast"})
					else:
						enemies[j].hp -= int(b.get("damage", 25))
						hit_fx.append({"pos": b.pos, "time": 0.16, "max_time": 0.16, "radius": 24.0, "kind": "spark"})
						if enemies[j].hp <= 0:
							hit_fx.append({"pos": enemies[j].pos + Vector2(0, -18), "time": 0.24, "max_time": 0.24, "radius": 34.0, "kind": "hit"})
							enemies.remove_at(j)
							kills += 1
							score += 100
					b.life = 0
					break
		elif b.enemy:
			var ally_hit := -1
			for ally_index in range(allies.size()):
				if _distance_to_segment(allies[ally_index].pos + Vector2(0, -15), previous_pos, b.pos) < 38:
					ally_hit = ally_index
					break
			if ally_hit >= 0:
				allies[ally_hit].hp -= 8
				if allies[ally_hit].hp <= 0:
					if str(allies[ally_hit].get("role", "")) == "VIP":
						vip_failed = true
						match_over = true
						status_label.text = "VIP ELIMINATED • MISSION FAILED"
					allies.remove_at(ally_hit)
				b.life = 0
			elif _distance_to_segment(player_pos + Vector2(0, -15), previous_pos, b.pos) < 38 and invulnerability <= 0:
				player_health = maxi(0, player_health - 8)
				invulnerability = 0.24
				b.life = 0
		if b.life <= 0 or b.pos.x < camera_x - 150 or b.pos.x > camera_x + get_viewport_rect().size.x + 150:
			bullets.remove_at(i)
		else:
			bullets[i] = b


func _distance_to_segment(point: Vector2, start: Vector2, finish: Vector2) -> float:
	var segment := finish - start
	var length_squared := segment.length_squared()
	if length_squared <= 0.0001:
		return point.distance_to(start)
	var along := clampf((point - start).dot(segment) / length_squared, 0.0, 1.0)
	return point.distance_to(start + segment * along)

func _segment_hits_rect(start: Vector2, finish: Vector2, rect: Rect2) -> bool:
	if rect.has_point(start) or rect.has_point(finish):
		return true
	var top_left := rect.position
	var top_right := Vector2(rect.end.x, rect.position.y)
	var bottom_left := Vector2(rect.position.x, rect.end.y)
	var bottom_right := rect.end
	return _segments_intersect(start, finish, top_left, top_right) or _segments_intersect(start, finish, top_right, bottom_right) or _segments_intersect(start, finish, bottom_right, bottom_left) or _segments_intersect(start, finish, bottom_left, top_left)

func _segments_intersect(a: Vector2, b: Vector2, c: Vector2, d: Vector2) -> bool:
	var ab := b - a
	var cd := d - c
	var denominator := ab.cross(cd)
	if absf(denominator) < 0.0001:
		return false
	var t := (c - a).cross(cd) / denominator
	var u := (c - a).cross(ab) / denominator
	return t >= 0.0 and t <= 1.0 and u >= 0.0 and u <= 1.0

func _switch_weapon_button(pressed: bool) -> void:
	if pressed:
		weapon_mags[weapon_index] = weapon_mag
		weapon_reserves[weapon_index] = weapon_reserve
		weapon_index = (weapon_index + 1) % WEAPONS.size()
		var spec: Dictionary = WEAPONS[weapon_index]
		weapon_mag = weapon_mags[weapon_index]
		weapon_reserve = weapon_reserves[weapon_index]
		reloading = false
		weapon_label.text = str(spec.name)
		ammo_label.text = "%d / %d" % [weapon_mag, weapon_reserve]

func _reload_button(pressed: bool) -> void:
	if not pressed or reloading:
		return
	var spec: Dictionary = WEAPONS[weapon_index]
	if weapon_mag >= int(spec.mag) or weapon_reserve <= 0:
		return
	reloading = true
	reload_left = float(spec.reload)

func _jump_button(pressed: bool) -> void:
	if pressed and _on_ground():
		player_vel.y = JUMP_SPEED

func _grenade_button(pressed: bool) -> void:
	if pressed:
		_throw_grenade()

func _melee_button(pressed: bool) -> void:
	if pressed:
		_melee()

func _throw_grenade() -> void:
	if grenade_count <= 0 or grenade_cooldown > 0:
		return
	grenade_count -= 1
	grenade_cooldown = 0.55
	grenades.append({"pos": player_pos + Vector2(facing * 24, -28), "vel": Vector2(facing * 430, -540), "time": 1.15})

func _update_capture_flag() -> void:
	if str(get_node("/root/ArenaSession").get("selected_mode")) != "Capture the Flag":
		return
	if not flag_carried and player_pos.distance_to(flag_pos) < 48.0:
		flag_carried = true
	if flag_carried and player_pos.distance_to(Vector2(115, FLOOR_Y - 44)) < 95.0:
		flag_carried = false
		flag_pos = Vector2(ARENA_WIDTH - 150, FLOOR_Y - 54)
		flag_captures += 1
		score += 500
		if flag_captures >= 3:
			match_over = true
			status_label.text = "VICTORY • 3 FLAGS CAPTURED"
		else:
			status_label.text = "FLAG CAPTURED!  %d / 3" % flag_captures

func _objective_button(pressed: bool) -> void:
	if not pressed or str(get_node("/root/ArenaSession").get("selected_mode")) != "Plant the Bomb" or bomb_planted:
		return
	if player_pos.distance_to(bomb_position) <= 105.0:
		bomb_planted = true
		bomb_timer = 25.0
		bomb_defuse_progress = 0.0
		status_label.text = "BOMB PLANTED • DEFEND THE SITE"
	else:
		status_label.text = "MOVE TO THE BOMB SITE TO PLANT"

func _update_bomb_objective(delta: float) -> void:
	if str(get_node("/root/ArenaSession").get("selected_mode")) != "Plant the Bomb" or not bomb_planted:
		return
	bomb_timer = maxf(0.0, bomb_timer - delta)
	var defender_near := false
	for enemy in enemies:
		if enemy.pos.distance_to(bomb_position) < 72.0:
			defender_near = true
			break
	if defender_near:
		bomb_defuse_progress += delta
	else:
		bomb_defuse_progress = maxf(0.0, bomb_defuse_progress - delta * 0.5)
	if bomb_defuse_progress >= 4.0:
		match_over = true
		status_label.text = "BOMB DEFUSED • DEFENDERS WIN"
	elif bomb_timer <= 0.0:
		match_over = true
		score += 1000
		status_label.text = "BOMB DETONATED • ATTACKERS WIN"
	else:
		status_label.text = "BOMB %02d SEC • DEFUSE %.1f / 4.0" % [int(ceil(bomb_timer)), bomb_defuse_progress]

func _update_vip_objective(delta: float) -> void:
	if str(get_node("/root/ArenaSession").get("selected_mode")) != "VIP Escort" or vip_failed or allies.is_empty():
		return
	var vip: Dictionary = allies[0]
	if str(vip.get("role", "")) != "VIP":
		return
	var escorted := player_pos.distance_to(vip.pos) < 145.0
	if escorted:
		vip_escort_progress = minf(100.0, vip_escort_progress + 8.0 * delta)
	else:
		vip_escort_progress = maxf(0.0, vip_escort_progress - 3.0 * delta)
	if vip_escort_progress >= 100.0:
		match_over = true
		status_label.text = "VIP EXTRACTED • TEAM VICTORY"
	else:
		status_label.text = "PROTECT VIP • EXTRACTION %d%%" % int(vip_escort_progress)

func _spawn_pickup() -> void:
	if pickups.size() >= 4:
		return
	var kinds := ["WEAPON", "AMMO", "HEALTH", "GRENADE"]
	var kind: String = kinds[randi() % kinds.size()]
	var x := randf_range(150.0, ARENA_WIDTH - 150.0)
	var y := FLOOR_Y - 58.0
	for platform in platforms:
		if x >= platform.position.x and x <= platform.end.x and randf() < 0.55:
			y = platform.position.y - 34.0
			break
	pickups.append({"pos": Vector2(x, y), "kind": kind, "phase": randf() * TAU})

func _update_pickups() -> void:
	for i in range(pickups.size() - 1, -1, -1):
		var item: Dictionary = pickups[i]
		item.phase = float(item.phase) + 0.06
		if player_pos.distance_to(item.pos) < 48.0:
			match str(item.kind):
				"WEAPON":
					weapon_mags[weapon_index] = weapon_mag
					weapon_reserves[weapon_index] = weapon_reserve
					weapon_index = randi_range(1, WEAPONS.size() - 1)
					var spec: Dictionary = WEAPONS[weapon_index]
					weapon_mag = weapon_mags[weapon_index]
					weapon_reserve = weapon_reserves[weapon_index]
					weapon_label.text = str(spec.name)
				"AMMO":
					weapon_reserve += 60
					weapon_reserves[weapon_index] = weapon_reserve
				"HEALTH":
					player_health = mini(100, player_health + 35)
				"GRENADE":
					grenade_count = mini(6, grenade_count + 2)
			pickups.remove_at(i)
		else:
			pickups[i] = item

func _update_hit_fx(delta: float) -> void:
	for i in range(hit_fx.size() - 1, -1, -1):
		hit_fx[i].time -= delta
		if hit_fx[i].time <= 0.0:
			hit_fx.remove_at(i)

func _update_grenades(delta: float) -> void:
	for i in range(grenades.size() - 1, -1, -1):
		var g := grenades[i]
		g.vel.y += GRAVITY * delta
		g.pos += g.vel * delta
		g.time -= delta
		if g.pos.y > FLOOR_Y - 12:
			g.pos.y = FLOOR_Y - 12
			g.vel.y *= -0.38
		for platform in platforms:
			if g.pos.x >= platform.position.x and g.pos.x <= platform.end.x and g.pos.y >= platform.position.y - 12.0 and g.pos.y - g.vel.y * delta <= platform.position.y:
				g.pos.y = platform.position.y - 12.0
				g.vel.y = -absf(g.vel.y) * 0.42
		if g.time <= 0:
			for j in range(enemies.size() - 1, -1, -1):
				if g.pos.distance_to(enemies[j].pos) < 190:
					enemies[j].hp -= 100
					if enemies[j].hp <= 0:
						enemies.remove_at(j)
						kills += 1
						score += 100
			hit_fx.append({"pos": g.pos, "time": 0.42, "max_time": 0.42, "radius": 190.0, "kind": "blast"})
			grenades.remove_at(i)
		else:
			grenades[i] = g

func _melee() -> void:
	for i in range(enemies.size() - 1, -1, -1):
		if enemies[i].pos.distance_to(player_pos + Vector2(facing * 42, 0)) < 78:
			enemies[i].hp -= 45
			if enemies[i].hp <= 0:
				enemies.remove_at(i)
				score += 100

func _draw() -> void:
	var view := get_viewport_rect().size
	draw_rect(Rect2(camera_x, 0, view.x, view.y), Color(0.055, 0.09, 0.16))
	var map_name := str(get_node("/root/ArenaSession").get("selected_map"))
	var sky_tint := Color(0.18, 0.31, 0.43)
	match map_name:
		"Desert Fort": sky_tint = Color(0.55, 0.32, 0.19)
		"Jungle Ruins": sky_tint = Color(0.12, 0.31, 0.20)
		"Ice Station": sky_tint = Color(0.27, 0.48, 0.61)
	# Multi-band sky treatment: avoid the single flat colour block and give
	# each arena a readable time-of-day atmosphere.
	draw_rect(Rect2(camera_x, 0, view.x, 430), sky_tint)
	for band in range(8):
		var band_y := float(band) * 54.0
		var fade := 0.035 + float(band) * 0.012
		draw_rect(Rect2(camera_x, band_y, view.x, 55), Color(sky_tint.r, sky_tint.g, sky_tint.b, fade))
	var horizon_glow := sky_tint.lightened(0.30)
	draw_rect(Rect2(camera_x, 360, view.x, 76), Color(horizon_glow.r, horizon_glow.g, horizon_glow.b, 0.18))
	# Large soft sun / cold moon glow is intentionally behind the terrain.
	var celestial := Vector2(camera_x + view.x * 0.76, 142.0)
	var sun_color := Color(1.0, 0.72, 0.40, 0.10) if map_name == "Desert Fort" else (Color(0.80, 0.94, 1.0, 0.12) if map_name == "Ice Station" else Color(0.88, 0.96, 0.82, 0.08))
	draw_circle(celestial, 88.0, sun_color)
	draw_circle(celestial, 58.0, Color(sun_color.r, sun_color.g, sun_color.b, 0.16))
	draw_circle(celestial, 38.0, Color(sun_color.r, sun_color.g, sun_color.b, 0.22))
	draw_set_transform(Vector2(-camera_x, 0))
	# Layered parallax scenery: silhouettes are anchored in world space and
	# deliberately vary by arena instead of repeating generic skyline blocks.
	var segment_start := int(camera_x / 260.0) - 1
	for i in range(segment_start, segment_start + int(view.x / 260.0) + 4):
		var x := float(i) * 260.0
		var ridge_height := 95.0 + absf(sin(float(i) * 1.71)) * 115.0
		var ridge_color := Color(0.075, 0.14, 0.20, 0.82)
		if map_name == "Desert Fort":
			ridge_color = Color(0.43, 0.27, 0.17, 0.88)
		elif map_name == "Jungle Ruins":
			ridge_color = Color(0.07, 0.20, 0.11, 0.90)
		elif map_name == "Ice Station":
			ridge_color = Color(0.24, 0.43, 0.55, 0.90)
		draw_colored_polygon(PackedVector2Array([Vector2(x - 35, 430), Vector2(x + 75, 430 - ridge_height), Vector2(x + 190, 430), Vector2(x + 300, 430 - ridge_height * 0.62), Vector2(x + 390, 430)]), ridge_color)
		if map_name == "Desert Fort":
			# Distant sandstone watchtowers and crenellated walls.
			draw_rect(Rect2(x + 35, 300, 62, 225), Color(0.39, 0.25, 0.16, 0.82))
			draw_rect(Rect2(x + 25, 286, 82, 18), Color(0.58, 0.39, 0.25, 0.9))
			for merlon in range(4):
				draw_rect(Rect2(x + 28 + float(merlon) * 21, 275, 12, 18), Color(0.55, 0.36, 0.23, 0.9))
		elif map_name == "Jungle Ruins":
			# Broken temple columns, broad canopy crowns and hanging vines.
			draw_rect(Rect2(x + 52, 300, 24, 225), Color(0.19, 0.25, 0.15, 0.88))
			draw_rect(Rect2(x + 35, 292, 58, 13), Color(0.28, 0.34, 0.20, 0.92))
			draw_circle(Vector2(x + 160, 285), 64, Color(0.08, 0.22, 0.11, 0.9))
			draw_circle(Vector2(x + 205, 305), 48, Color(0.10, 0.27, 0.13, 0.9))
			draw_line(Vector2(x + 170, 250), Vector2(x + 178, 355), Color(0.24, 0.34, 0.16, 0.8), 5)
		elif map_name == "Ice Station":
			# Angular ice peaks and distant industrial antenna structures.
			draw_colored_polygon(PackedVector2Array([Vector2(x + 30, 430), Vector2(x + 95, 275), Vector2(x + 155, 430)]), Color(0.42, 0.60, 0.70, 0.82))
			draw_colored_polygon(PackedVector2Array([Vector2(x + 95, 275), Vector2(x + 115, 340), Vector2(x + 82, 322)]), Color(0.76, 0.88, 0.92, 0.92))
			draw_rect(Rect2(x + 190, 305, 48, 220), Color(0.20, 0.34, 0.43, 0.9))
			draw_line(Vector2(x + 214, 260), Vector2(x + 214, 305), Color(0.62, 0.82, 0.90), 4)
		else:
			# Industrial skyline for the training arena.
			var tower_h := 90.0 + absf(sin(float(i) * 2.13)) * 150.0
			draw_rect(Rect2(x + 42, 430 - tower_h, 78, tower_h), Color(0.045, 0.075, 0.105, 0.9))
			for window_y in range(3, int(tower_h / 24.0)):
				for window_x in range(2, 6):
					var window_color := Color(0.86, 0.68, 0.36, 0.32) if (i + window_y + window_x) % 4 == 0 else Color(0.42, 0.67, 0.76, 0.20)
					draw_rect(Rect2(x + 42 + float(window_x) * 12.0, 430 - tower_h + float(window_y) * 24.0, 5, 9), window_color)
	# Atmospheric cloud bands move more slowly than the playable world.
	for cloud_index in range(8):
		var cloud_x := camera_x * 0.34 + float(cloud_index) * 310.0 + 45.0
		var cloud_y := 72.0 + sin(float(cloud_index) * 1.9) * 26.0
		var cloud_color := Color(0.72, 0.78, 0.82, 0.10) if map_name != "Ice Station" else Color(0.86, 0.94, 1.0, 0.16)
		draw_circle(Vector2(cloud_x, cloud_y), 34.0, cloud_color)
		draw_circle(Vector2(cloud_x + 30.0, cloud_y + 4.0), 27.0, cloud_color)
		draw_circle(Vector2(cloud_x - 28.0, cloud_y + 8.0), 22.0, cloud_color)
	draw_set_transform(Vector2(-camera_x, 0))
	var map_tint := Color(0.20, 0.25, 0.29)
	match str(get_node("/root/ArenaSession").get("selected_map")):
		"Desert Fort": map_tint = Color(0.42, 0.31, 0.20)
		"Jungle Ruins": map_tint = Color(0.16, 0.30, 0.20)
		"Ice Station": map_tint = Color(0.27, 0.39, 0.48)
	for platform in platforms:
		draw_rect(Rect2(platform.position + Vector2(7, 9), platform.size), Color(0.015, 0.025, 0.035, 0.38))
		draw_rect(platform, Color(0.035, 0.045, 0.055, 0.72), true)
		draw_rect(Rect2(platform.position + Vector2(0, 3), platform.size), map_tint)
		draw_rect(Rect2(platform.position + Vector2(0, 8), Vector2(platform.size.x, 3)), map_tint.lightened(0.24))
		draw_rect(Rect2(platform.position, Vector2(platform.size.x, 7)), Color(0.36, 0.78, 0.76))
		draw_line(platform.position + Vector2(0, platform.size.y - 2), platform.end - Vector2(0, 2), Color(0.62, 0.70, 0.74, 0.32), 2)
		for seam in range(int(platform.size.x / 90.0)):
			var seam_x := float(seam) * 90.0 + 8.0
			draw_line(platform.position + Vector2(seam_x, 9), platform.position + Vector2(seam_x, platform.size.y - 2), Color(0.08, 0.12, 0.15, 0.45), 2)
			draw_circle(platform.position + Vector2(seam_x + 10, 16), 2.2, Color(0.72, 0.82, 0.86, 0.75))
			draw_circle(platform.position + Vector2(seam_x + 10, 16), 0.9, Color(0.94, 0.97, 1.0, 0.9))
	
	# Arena dressing pass: themed props make each map read as a place,
	# not a row of floating rectangles. Props remain behind combatants.
	for section in range(8):
		var sx := float(section) * 285.0 + 90.0
		match map_name:
			"Desert Fort":
				draw_rect(Rect2(sx, FLOOR_Y - 74, 72, 52), Color(0.43, 0.27, 0.16))
				draw_rect(Rect2(sx - 5, FLOOR_Y - 80, 82, 9), Color(0.68, 0.46, 0.27))
				for plank in range(4):
					draw_line(Vector2(sx + 8 + plank * 17, FLOOR_Y - 68), Vector2(sx + 8 + plank * 17, FLOOR_Y - 28), Color(0.22, 0.14, 0.09, 0.75), 2.0)
				draw_circle(Vector2(sx + 62, FLOOR_Y - 56), 4.0, Color(0.82, 0.62, 0.34))
			"Jungle Ruins":
				draw_rect(Rect2(sx + 18, FLOOR_Y - 105, 12, 105), Color(0.24, 0.31, 0.16))
				draw_circle(Vector2(sx + 22, FLOOR_Y - 116), 34, Color(0.10, 0.30, 0.13))
				draw_circle(Vector2(sx + 48, FLOOR_Y - 105), 25, Color(0.14, 0.38, 0.16))
				for vine in range(3):
					draw_line(Vector2(sx + 5 + vine * 20, FLOOR_Y - 140), Vector2(sx + 12 + vine * 18, FLOOR_Y - 80), Color(0.35, 0.48, 0.20, 0.8), 3.0)
			"Ice Station":
				draw_rect(Rect2(sx, FLOOR_Y - 88, 100, 66), Color(0.22, 0.38, 0.48))
				draw_rect(Rect2(sx + 8, FLOOR_Y - 80, 84, 6), Color(0.58, 0.80, 0.88))
				for vent in range(4):
					draw_line(Vector2(sx + 14 + vent * 22, FLOOR_Y - 68), Vector2(sx + 14 + vent * 22, FLOOR_Y - 34), Color(0.09, 0.19, 0.25), 4.0)
				draw_circle(Vector2(sx + 88, FLOOR_Y - 75), 4.0, Color(0.35, 0.88, 1.0))
			_:
				draw_rect(Rect2(sx, FLOOR_Y - 92, 112, 70), Color(0.12, 0.19, 0.24))
				draw_rect(Rect2(sx + 8, FLOOR_Y - 84, 96, 7), Color(0.28, 0.52, 0.60))
				for panel in range(4):
					draw_rect(Rect2(sx + 12 + panel * 23, FLOOR_Y - 66, 15, 24), Color(0.045, 0.085, 0.11))
					draw_circle(Vector2(sx + 19 + panel * 23, FLOOR_Y - 54), 2.2, Color(0.32, 0.82, 0.90))

	# Foreground material pass: ground plates, edge wear, scattered grit and
	# arena-specific surface markings add scale and depth below the fighters.
	var floor_base := Color(0.20, 0.16, 0.12)
	var floor_edge := Color(0.56, 0.39, 0.24)
	match map_name:
		"Jungle Ruins":
			floor_base = Color(0.10, 0.18, 0.12)
			floor_edge = Color(0.28, 0.39, 0.20)
		"Ice Station":
			floor_base = Color(0.20, 0.31, 0.39)
			floor_edge = Color(0.55, 0.75, 0.82)
		"Desert Fort":
			floor_base = Color(0.29, 0.19, 0.12)
			floor_edge = Color(0.66, 0.43, 0.25)
		_:
			floor_base = Color(0.09, 0.13, 0.17)
			floor_edge = Color(0.27, 0.43, 0.49)
	draw_rect(Rect2(0, FLOOR_Y + 22, ARENA_WIDTH, 78), floor_base)
	draw_line(Vector2(0, FLOOR_Y + 24), Vector2(ARENA_WIDTH, FLOOR_Y + 24), floor_edge, 3.0)
	for tile in range(44):
		var tx := float(tile) * 52.0 + 8.0
		var seam := Color(floor_edge.r, floor_edge.g, floor_edge.b, 0.28)
		draw_line(Vector2(tx, FLOOR_Y + 30), Vector2(tx - 5.0, FLOOR_Y + 98), seam, 1.2)
		if tile % 2 == 0:
			draw_line(Vector2(tx + 8, FLOOR_Y + 42), Vector2(tx + 25, FLOOR_Y + 42), Color(0.82, 0.85, 0.80, 0.14), 1.0)
			draw_circle(Vector2(tx + 4, FLOOR_Y + 34), 1.8, Color(0.82, 0.86, 0.86, 0.55))
	# Small, deterministic debris marks; no random flicker during play.
	for debris in range(34):
		var dx := float((debris * 173) % int(ARENA_WIDTH))
		var dy := FLOOR_Y + 46.0 + float((debris * 29) % 45)
		draw_line(Vector2(dx, dy), Vector2(dx + 5.0 + float(debris % 4), dy - 1.5), Color(floor_edge.r, floor_edge.g, floor_edge.b, 0.32), 1.4)
	# Light strips and bolts on the raised platforms make their construction legible.
	for platform in platforms:
		for bolt in range(int(platform.size.x / 70.0) + 1):
			var bx := platform.position.x + minf(float(bolt) * 70.0 + 12.0, platform.size.x - 5.0)
			draw_circle(Vector2(bx, platform.position.y + 17.0), 2.4, Color(0.015, 0.025, 0.03, 0.75))
			draw_circle(Vector2(bx - 0.5, platform.position.y + 16.5), 0.9, Color(0.76, 0.84, 0.86, 0.78))

	if str(get_node("/root/ArenaSession").get("selected_mode")) == "Plant the Bomb":
		draw_circle(bomb_position, 30.0, Color(1.0, 0.36, 0.12, 0.20))
		draw_circle(bomb_position, 12.0, Color(1.0, 0.28, 0.12) if bomb_planted else Color(0.95, 0.72, 0.20))
		draw_line(bomb_position + Vector2(-20, -22), bomb_position + Vector2(20, -22), Color(0.95, 0.82, 0.55), 3)
		if bomb_planted:
			draw_arc(bomb_position, 38.0, -PI/2.0, -PI/2.0 + TAU * clampf(bomb_timer / 25.0, 0.0, 1.0), 32, Color(1.0, 0.35, 0.16), 4.0)
	if str(get_node("/root/ArenaSession").get("selected_mode")) == "Capture the Flag":
		draw_line(Vector2(115, FLOOR_Y - 48), Vector2(115, FLOOR_Y - 120), Color(0.78, 0.82, 0.9), 4)
		draw_colored_polygon(PackedVector2Array([Vector2(118,FLOOR_Y-118),Vector2(162,FLOOR_Y-104),Vector2(118,FLOOR_Y-88)]), Color(0.18,0.55,1.0))
		if not flag_carried:
			draw_line(flag_pos + Vector2(0,8), flag_pos + Vector2(0,-66), Color(0.78,0.82,0.9), 4)
			draw_colored_polygon(PackedVector2Array([flag_pos+Vector2(3,-64),flag_pos+Vector2(48,-51),flag_pos+Vector2(3,-37)]), Color(1.0,0.25,0.2))
		else:
			draw_colored_polygon(PackedVector2Array([player_pos+Vector2(-8,-72),player_pos+Vector2(32,-61),player_pos+Vector2(-8,-50)]), Color(1.0,0.25,0.2))
	for ally in allies:
		var ally_color := Color(1.0, 0.72, 0.20) if str(ally.get("role", "")) == "VIP" else Color(0.25, 0.82, 0.48)
		_draw_fighter(ally.pos, float(ally.facing), ally_color, int(ally.hp), false, Vector2(float(ally.facing), 0), false, absf(float(ally.vel.x)) > 12.0)
	for e in enemies:
		_draw_fighter(e.pos, float(e.facing), Color(0.88, 0.28, 0.24), int(e.hp), false, Vector2(float(e.facing), 0), false, absf(float(e.vel.x)) > 12.0)
	_draw_fighter(player_pos + Vector2(-facing * recoil, 0), facing, Color(0.18, 0.68, 0.95), player_health, invulnerability > 0, aim_vector if aim_active else Vector2(facing, 0), jet_active, absf(player_vel.x) > 12.0, weapon_anim_time, reloading)
	if muzzle_flash_timer > 0.0:
		var aim_dir := (aim_vector if aim_active else Vector2(facing, 0)).normalized()
		var flash_scale := muzzle_flash_timer / 0.075
		var primary_muzzle := player_pos + Vector2(0, -24) + aim_dir * 48.0
		var flash_color := Color(0.55, 0.88, 1.0, 0.92) if weapon_index == 6 else Color(1.0, 0.75, 0.25, 0.92)
		# Each hand gets its own muzzle flash; the off-hand flash is offset
		# to match the second projectile origin rather than stacking on top.
		draw_circle(primary_muzzle, (13.0 if weapon_index != 5 else 18.0) * flash_scale, flash_color)
		draw_circle(primary_muzzle + aim_dir * 5.0, 5.0 * flash_scale, Color(1.0, 0.96, 0.72, 0.95))
		if dual_wield and weapon_index < 4:
			var offhand_muzzle := primary_muzzle + Vector2(-facing * 18.0, 8.0)
			draw_circle(offhand_muzzle, 10.0 * flash_scale, flash_color)
			draw_circle(offhand_muzzle + aim_dir * 4.0, 4.0 * flash_scale, Color(1.0, 0.96, 0.72, 0.95))
	for b in bullets:
		var is_rocket := bool(b.get("rocket", false))
		var projectile_color := Color(1.0, 0.55, 0.16) if is_rocket else (Color(1.0, 0.83, 0.35) if not b.enemy else Color(1.0, 0.3, 0.25))
		var projectile_dir: Vector2 = b.vel.normalized()
		var trail_length := 34.0 if is_rocket else 17.0
		draw_line(b.pos - projectile_dir * trail_length, b.pos + projectile_dir * 3.0, projectile_color.darkened(0.12), 4.5 if is_rocket else 3.0, true)
		if is_rocket:
			draw_circle(b.pos, 9.0, Color(1.0, 0.35, 0.08, 0.22))
		draw_circle(b.pos, 6.0 if is_rocket else 4.5, projectile_color)
	for g in grenades:
		draw_circle(g.pos, 9, Color(0.35, 0.88, 0.35))
	for item in pickups:
		var bob := sin(float(item.phase)) * 5.0
		var tint := Color(0.3,0.8,1.0)
		match str(item.kind):
			"WEAPON": tint = Color(1.0,0.75,0.2)
			"AMMO": tint = Color(0.9,0.9,0.3)
			"HEALTH": tint = Color(0.25,1.0,0.45)
			"GRENADE": tint = Color(0.55,0.95,0.45)
		draw_circle(item.pos + Vector2(0,bob), 17, Color(0.03,0.06,0.09,0.75))
		draw_circle(item.pos + Vector2(0,bob), 12, tint)
	for fx in hit_fx:
		var progress := 1.0 - float(fx.time) / maxf(0.01, float(fx.get("max_time", 0.35)))
		var radius := float(fx.radius) * progress
		var effect_kind := str(fx.get("kind", "blast"))
		if effect_kind == "spark":
			for ray in range(6):
				var angle := TAU * float(ray) / 6.0
				var start: Vector2 = fx.pos + Vector2.RIGHT.rotated(angle) * radius * 0.25
				var finish: Vector2 = fx.pos + Vector2.RIGHT.rotated(angle) * (radius + 8.0)
				draw_line(start, finish, Color(1.0, 0.82, 0.38, 1.0 - progress), 2.0, true)
		elif effect_kind == "hit":
			draw_circle(fx.pos, radius * 0.45, Color(1.0, 0.48, 0.20, 0.45 * (1.0 - progress)))
			draw_arc(fx.pos, radius, 0, TAU, 24, Color(1.0, 0.76, 0.35, 0.8 * (1.0 - progress)), 3.0)
		else:
			draw_circle(fx.pos, radius * 0.55, Color(1.0, 0.34, 0.08, 0.12 * (1.0 - progress)))
			draw_arc(fx.pos, radius, 0, TAU, 36, Color(1.0,0.65,0.18,0.75 * (1.0 - progress)), 5.0)
	if match_over:
		draw_rect(Rect2(camera_x, 0, view.x, view.y), Color(0.01, 0.02, 0.04, 0.68))

func _draw_fighter(p: Vector2, direction: float, tint: Color, hp: int, flashing := false, aim: Vector2 = Vector2.RIGHT, thrusting := false, moving := false, firing_pose := 0.0, reload_pose := false) -> void:
	# Original hand-drawn military sprite: layered silhouette, gear, limbs,
	# helmet, visor, backpack, weapon and animated rocket exhaust.
	var frame := Engine.get_process_frames()
	var c := tint if not flashing or frame % 4 < 2 else Color(1.0, 0.96, 0.82)
	var side := -1.0 if direction < 0.0 else 1.0
	var airborne := p.y < FLOOR_Y - 48.0
	var run_phase := sin(float(frame) * 0.24) if moving and not airborne else 0.0
	var local_aim := Vector2(aim.x * side, aim.y)
	if local_aim.length_squared() < 0.01:
		local_aim = Vector2.RIGHT
	local_aim = local_aim.normalized()
	var gun_perp := Vector2(-local_aim.y, local_aim.x)
	var leg_a := Vector2(-7.0 + run_phase * 7.0, 12.0 if not airborne else 10.0)
	var leg_b := Vector2(7.0 - run_phase * 7.0, 12.0 if not airborne else 10.0)
	var boot := Color(0.075, 0.085, 0.095)
	var outline := Color(0.035, 0.045, 0.052)
	var cloth := c.darkened(0.22)
	var metal := Color(0.19, 0.23, 0.25)
	# Ground shadow / airborne separation.
	draw_set_transform(p, 0.0, Vector2(side * 1.22, 1.22))
	if not airborne:
		draw_circle(Vector2(0, 43), 18.0, Color(0.015, 0.025, 0.03, 0.42))
	# Backpack and rocket unit.
	draw_rect(Rect2(-20, -19, 9, 30), outline)
	draw_rect(Rect2(-19, -18, 7, 25), metal)
	draw_rect(Rect2(-21, -10, 3, 12), Color(0.42, 0.48, 0.48))
	draw_rect(Rect2(-20, 4, 8, 5), Color(0.08, 0.10, 0.11))
	draw_circle(Vector2(-16, 11), 3.0, Color(0.32, 0.38, 0.40))
	if thrusting:
		var pulse := 1.0 + sin(float(frame) * 0.72) * 0.25
		draw_colored_polygon(PackedVector2Array([Vector2(-18, 14), Vector2(-11, 14), Vector2(-14, 14 + 18 * pulse)]), Color(1.0, 0.42, 0.08, 0.95))
		draw_colored_polygon(PackedVector2Array([Vector2(-17, 14), Vector2(-12, 14), Vector2(-14, 14 + 11 * pulse)]), Color(1.0, 0.82, 0.28, 0.98))
	# Legs, knee pads and heavy boots.
	draw_line(leg_a, Vector2(-10 + run_phase * 11, 29), outline, 10.0, true)
	draw_line(leg_b, Vector2(11 - run_phase * 11, 29), outline, 10.0, true)
	draw_line(leg_a, Vector2(-10 + run_phase * 11, 28), cloth, 6.0, true)
	draw_line(leg_b, Vector2(11 - run_phase * 11, 28), cloth, 6.0, true)
	draw_circle(Vector2(-9 + run_phase * 11, 22), 4.0, metal)
	draw_circle(Vector2(10 - run_phase * 11, 22), 4.0, metal)
	draw_line(Vector2(-10 + run_phase * 11, 29), Vector2(-17 + run_phase * 11, 34), boot, 8.0, true)
	draw_line(Vector2(11 - run_phase * 11, 29), Vector2(18 - run_phase * 11, 34), boot, 8.0, true)
	draw_line(Vector2(-15 + run_phase * 11, 35), Vector2(-5 + run_phase * 11, 35), Color(0.22, 0.25, 0.26), 2.0)
	draw_line(Vector2(13 - run_phase * 11, 35), Vector2(22 - run_phase * 11, 35), Color(0.22, 0.25, 0.26), 2.0)
	draw_arc(Vector2(-9 + run_phase * 11,22), 3.5, PI, TAU, 12, Color(0.72,0.78,0.76,0.7), 1.3)
	draw_arc(Vector2(10 - run_phase * 11,22), 3.5, PI, TAU, 12, Color(0.72,0.78,0.76,0.7), 1.3)
	# Torso silhouette, armor vest and straps.
	draw_colored_polygon(PackedVector2Array([Vector2(-14, -21), Vector2(-10, -26), Vector2(9, -26), Vector2(15, -18), Vector2(12, 10), Vector2(-12, 10)]), outline)
	draw_colored_polygon(PackedVector2Array([Vector2(-11, -22), Vector2(-7, -24), Vector2(8, -23), Vector2(12, -16), Vector2(10, 7), Vector2(-10, 7)]), c)
	draw_colored_polygon(PackedVector2Array([Vector2(-8, -20), Vector2(7, -20), Vector2(10, 5), Vector2(-8, 5)]), cloth)
	draw_line(Vector2(-8, -18), Vector2(7, 5), Color(0.08, 0.10, 0.11), 3.0)
	draw_line(Vector2(8, -18), Vector2(-7, 5), Color(0.08, 0.10, 0.11), 2.0)
	draw_rect(Rect2(-11, -5, 22, 5), Color(0.07, 0.085, 0.09))
	draw_rect(Rect2(-3, -6, 7, 7), Color(0.48, 0.42, 0.25))
	# Layered chest plates, pouch stitching and edge highlights give the tiny
	# side-view fighter a readable, dimensional military silhouette.
	draw_colored_polygon(PackedVector2Array([Vector2(-8,-18),Vector2(-3,-20),Vector2(7,-18),Vector2(8,-8),Vector2(1,-5),Vector2(-8,-9)]), c.lightened(0.12))
	draw_line(Vector2(-7,-17), Vector2(-3,-18), Color(0.82,0.84,0.72,0.65), 1.5)
	draw_line(Vector2(2,-17), Vector2(7,-16), Color(0.82,0.84,0.72,0.55), 1.5)
	for pouch_x in [-7.0, 1.0, 7.0]:
		draw_rect(Rect2(pouch_x - 2.5, -3, 5, 7), outline)
		draw_rect(Rect2(pouch_x - 1.5, -2, 3, 4), metal.lightened(0.12))
	# Shoulder pads and articulated arms follow the current aim vector.
	var shoulder := Vector2(10, -17)
	var weapon_grip := Vector2(17, -14) + local_aim * 8.0
	if reload_pose:
		weapon_grip += Vector2(-4.0, -8.0 + sin(float(frame) * 0.34) * 2.0)
	elif firing_pose > 0.0:
		weapon_grip -= local_aim * (firing_pose * 24.0)
	var weapon_length := 27.0
	match weapon_index:
		0: weapon_length = 17.0
		1: weapon_length = 23.0
		2: weapon_length = 29.0
		3: weapon_length = 31.0
		4: weapon_length = 43.0
		5: weapon_length = 36.0
		6: weapon_length = 30.0
	var weapon_tip := weapon_grip + local_aim * weapon_length
	draw_circle(shoulder, 6.0, outline)
	draw_circle(shoulder, 6.0, outline)
	draw_circle(shoulder, 4.3, c.lightened(0.12))
	draw_arc(shoulder, 4.0, PI, TAU, 12, Color(0.88,0.88,0.76,0.55), 1.2)
	draw_line(shoulder, weapon_grip, outline, 8.0, true)
	draw_line(shoulder, weapon_grip, cloth, 5.0, true)
	draw_circle(weapon_grip, 3.5, Color(0.20, 0.22, 0.22))
	draw_line(Vector2(-10, -16), weapon_grip - gun_perp * 5.0, outline, 7.0, true)
	draw_line(Vector2(-10, -16), weapon_grip - gun_perp * 5.0, c.darkened(0.12), 4.0, true)
	# Helmet, brim, goggles and face.
	draw_circle(Vector2(0, -34), 12.5, Color(0.58, 0.39, 0.28))
	draw_arc(Vector2(0, -38), 13.0, PI, TAU, 24, outline, 5.0)
	draw_colored_polygon(PackedVector2Array([Vector2(-12, -37), Vector2(-8, -47), Vector2(2, -50), Vector2(11, -44), Vector2(13, -36), Vector2(7, -32), Vector2(-8, -33)]), c.darkened(0.18))
	draw_line(Vector2(-12, -36), Vector2(13, -36), outline, 4.0, true)
	draw_rect(Rect2(-8, -39, 16, 5), Color(0.045, 0.075, 0.09))
	draw_rect(Rect2(-6, -38, 6, 2), Color(0.28, 0.78, 0.88, 0.85))
	draw_circle(Vector2(9, -30), 2.2, Color(0.72, 0.52, 0.38))
	draw_arc(Vector2(0,-39), 10.5, PI + 0.2, TAU - 0.2, 18, Color(0.94,0.91,0.76,0.7), 1.6)
	draw_rect(Rect2(-5,-29,10,4), Color(0.16,0.20,0.22))
	draw_line(Vector2(-4,-27), Vector2(4,-27), Color(0.66,0.72,0.70,0.7), 1.0)
	# Rifle, stock, receiver and sight rotate toward the actual aim direction.
	var stock := weapon_grip - local_aim * 13.0
	var barrel_end := weapon_tip + local_aim * 13.0
	var weapon_width := 8.0 if weapon_index == 5 else (6.0 if weapon_index == 4 else 7.0)
	var weapon_finish := Color(0.18, 0.23, 0.26) if weapon_index != 6 else Color(0.22, 0.42, 0.52)
	draw_line(stock, barrel_end, outline, weapon_width, true)
	draw_line(stock + gun_perp, barrel_end, weapon_finish, weapon_width * 0.58, true)
	if weapon_index == 5:
		draw_rect(Rect2(weapon_grip.x - 4.0, weapon_grip.y - 5.0, 13.0, 10.0), Color(0.12, 0.15, 0.17))
	elif weapon_index == 4:
		draw_line(stock + gun_perp * 2.0, barrel_end - local_aim * 8.0 + gun_perp * 2.0, Color(0.42, 0.47, 0.49), 2.0)
	draw_line(barrel_end - gun_perp * 2.0, barrel_end + gun_perp * 2.0, Color(0.07, 0.09, 0.10), 2.5, true)
	draw_line(weapon_grip + gun_perp * 3.0, weapon_grip - local_aim * 4.0 - gun_perp * 5.0, metal, 5.0, true)
	draw_line(weapon_grip - local_aim * 2.0, weapon_grip - local_aim * 7.0 - gun_perp * 7.0, outline, 3.0, true)
	draw_circle(barrel_end, 2.0, Color(0.42, 0.48, 0.50))
	# Animated detachable magazine: lower during the first half of reload,
	# then return to the receiver before the reload timer completes.
	if reload_pose and weapon_index != 5:
		var reload_phase := fposmod(float(frame) * 0.08, 1.0)
		var mag_drop := 5.0 + sin(reload_phase * PI) * 9.0
		var mag_center := weapon_grip - local_aim * 1.0 + gun_perp * 8.0 + Vector2(0, mag_drop)
		draw_rect(Rect2(mag_center.x - 3.0, mag_center.y - 5.0, 6.0, 12.0), Color(0.035, 0.045, 0.05))
		draw_line(mag_center + Vector2(-1.0, -3.0), mag_center + Vector2(1.0, -3.0), Color(0.42, 0.48, 0.50), 1.0)
	# Classic dual-wield silhouette: a compact off-hand pistol appears for
	# the loadout that fires from both hands.
	if dual_wield and weapon_index < 4:
		var offhand_shoulder := Vector2(-9, -17)
		var offhand_grip := Vector2(-15, -13) + local_aim * 5.0
		var pistol_tip := offhand_grip + local_aim * 19.0
		draw_line(offhand_shoulder, offhand_grip, outline, 7.0, true)
		draw_line(offhand_shoulder, offhand_grip, cloth, 4.0, true)
		draw_line(offhand_grip - local_aim * 5.0, pistol_tip, outline, 6.0, true)
		draw_line(offhand_grip - local_aim * 3.0, pistol_tip, Color(0.16, 0.19, 0.21), 3.0, true)
		draw_line(offhand_grip + gun_perp * 2.0, offhand_grip - local_aim * 5.0 - gun_perp * 5.0, metal, 4.0, true)
		draw_circle(pistol_tip, 1.8, Color(0.42, 0.48, 0.50))
	# Health strip above the character.
	draw_rect(Rect2(-21, -58, 42, 5), Color(0.025, 0.035, 0.04, 0.9))
	draw_rect(Rect2(-20, -57, 40.0 * clampf(float(hp) / 100.0, 0.0, 1.0), 3), Color(0.25, 0.88, 0.48))
	draw_set_transform(Vector2(-camera_x, 0))