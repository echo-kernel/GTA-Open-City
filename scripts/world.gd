extends Node3D

const PLAYER_SCRIPT = preload("res://scripts/player.gd")
const CAR_SCRIPT = preload("res://scripts/car.gd")
const HUD_SCRIPT = preload("res://scripts/touch_hud.gd")
var player: CharacterBody3D
var car: CharacterBody3D
var message_label: Label
var nearby_car := false

func _ready() -> void:
	create_environment()
	generate_city()
	create_player()
	create_car()
	create_hud()

func _process(_delta: float) -> void:
	if player == null or car == null:
		return
	if player.get("active_vehicle") == null and nearby_car and Input.is_action_just_pressed("interact"):
		player.call("enter_vehicle", car)
	if player.get("active_vehicle") != null:
		return
	nearby_car = player.global_position.distance_to(car.global_position) < 5.0
	if nearby_car:
		message_label.text = "Press E / ENTER to drive"
	else:
		message_label.text = "WASD move • Space jump • Shift run"

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("interact") and player != null and player.get("active_vehicle") == null and nearby_car:
		player.call("enter_vehicle", car)

func create_environment() -> void:
	var world_env := WorldEnvironment.new()
	var environment := Environment.new()
	environment.background_mode = Environment.BG_SKY
	environment.sky = Sky.new()
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.72, 0.78, 0.88)
	environment.ambient_light_energy = 0.8
	world_env.environment = environment
	add_child(world_env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-52, -28, 0)
	sun.light_energy = 1.25
	add_child(sun)

func make_material(color: Color, roughness := 0.9) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = roughness
	return material

func add_box(parent: Node3D, pos: Vector3, size: Vector3, material: Material, collision := true) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.position = pos
	parent.add_child(body)
	var mesh := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	box.material = material
	mesh.mesh = box
	body.add_child(mesh)
	if collision:
		var shape := CollisionShape3D.new()
		var box_shape := BoxShape3D.new()
		box_shape.size = size
		shape.shape = box_shape
		body.add_child(shape)
	return body

func generate_city() -> void:
	var asphalt := make_material(Color(0.105, 0.12, 0.14))
	var sidewalk := make_material(Color(0.38, 0.40, 0.42))
	var ground := add_box(self, Vector3(0, -0.7, 0), Vector3(280, 1, 280), make_material(Color(0.20, 0.34, 0.22)))
	ground.name = "Ground"
	var road_mesh := MeshInstance3D.new()
	var road := BoxMesh.new()
	road.size = Vector3(280, 0.12, 13)
	road.material = asphalt
	for i in range(-3, 4):
		var horizontal := MeshInstance3D.new()
		horizontal.mesh = road
		horizontal.position = Vector3(0, -0.12, i * 40)
		add_child(horizontal)
		var vertical := MeshInstance3D.new()
		vertical.mesh = road
		vertical.mesh = BoxMesh.new()
		vertical.mesh.size = Vector3(13, 0.12, 280)
		vertical.mesh.material = asphalt
		vertical.position = Vector3(i * 40, -0.12, 0)
		add_child(vertical)
		for lane in range(-8, 9):
			var dash := MeshInstance3D.new()
			var dash_mesh := BoxMesh.new()
			dash_mesh.size = Vector3(2.8, 0.025, 0.16)
			dash_mesh.material = make_material(Color(0.88, 0.82, 0.58))
			dash.mesh = dash_mesh
			dash.position = Vector3(lane * 16, -0.045, i * 40)
			add_child(dash)
	var palette := [Color(0.62,0.56,0.48), Color(0.48,0.55,0.62), Color(0.72,0.68,0.59), Color(0.43,0.48,0.46), Color(0.65,0.48,0.40)]
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261210
	for x in range(-2, 3):
		for z in range(-2, 3):
			var center := Vector3(x * 40 + 20, 0, z * 40 + 20)
			add_box(self, center + Vector3(0, 0.15, 0), Vector3(32, 0.3, 32), sidewalk, false)
			for n in range(rng.randi_range(2, 4)):
				var w := rng.randf_range(7, 13)
				var d := rng.randf_range(7, 13)
				var h := rng.randf_range(9, 34)
				var offset := Vector3(rng.randf_range(-9, 9), h / 2 + 0.3, rng.randf_range(-9, 9))
				var building := add_box(self, center + offset, Vector3(w, h, d), make_material(palette[rng.randi_range(0, palette.size()-1)]))
				building.name = "Building"
				add_windows(building, w, h, d, rng)

func add_windows(building: StaticBody3D, width: float, height: float, depth: float, rng: RandomNumberGenerator) -> void:
	var window_mat := make_material(Color(0.16, 0.27, 0.34), 0.35)
	for floor_index in range(1, int(height / 3.5)):
		for side in [-1, 1]:
			var window := MeshInstance3D.new()
			var pane := BoxMesh.new()
			pane.size = Vector3(1.1, 1.2, 0.08)
			pane.material = window_mat
			window.mesh = pane
			window.position = Vector3(side * width * 0.22, -height / 2 + floor_index * 3.2, depth / 2 + 0.05)
			building.add_child(window)

func create_player() -> void:
	player = CharacterBody3D.new()
	player.name = "Player"
	player.set_script(PLAYER_SCRIPT)
	player.position = Vector3(-5, 1, 0)
	add_child(player)
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.42
	capsule.height = 1.8
	var collision := CollisionShape3D.new()
	collision.shape = capsule
	collision.position.y = 0.9
	player.add_child(collision)
	var visual := MeshInstance3D.new()
	visual.name = "Visual"
	var body_mesh := CapsuleMesh.new()
	body_mesh.radius = 0.42
	body_mesh.height = 1.8
	body_mesh.material = make_material(Color(0.12, 0.34, 0.72))
	visual.mesh = body_mesh
	visual.position.y = 0.9
	player.add_child(visual)
	var pivot := Node3D.new()
	pivot.name = "CameraPivot"
	pivot.position.y = 1.5
	player.add_child(pivot)
	var arm := SpringArm3D.new()
	arm.spring_length = 5.5
	arm.position.y = 0.2
	pivot.add_child(arm)
	var camera := Camera3D.new()
	camera.current = true
	camera.fov = 72
	arm.add_child(camera)

func create_car() -> void:
	car = CharacterBody3D.new()
	car.name = "SportsCar"
	car.set_script(CAR_SCRIPT)
	car.position = Vector3(3, 0.65, 0)
	add_child(car)
	var body_shape := CollisionShape3D.new()
	var box_shape := BoxShape3D.new()
	box_shape.size = Vector3(2.1, 1.0, 4.0)
	body_shape.shape = box_shape
	car.add_child(body_shape)
	var chassis := MeshInstance3D.new()
	var chassis_mesh := BoxMesh.new()
	chassis_mesh.size = Vector3(2.1, 0.8, 4.0)
	chassis_mesh.material = make_material(Color(0.78, 0.12, 0.08), 0.35)
	chassis.mesh = chassis_mesh
	chassis.position.y = 0.1
	car.add_child(chassis)
	var cabin := MeshInstance3D.new()
	var cabin_mesh := BoxMesh.new()
	cabin_mesh.size = Vector3(1.55, 0.65, 1.9)
	cabin_mesh.material = make_material(Color(0.12, 0.18, 0.22), 0.25)
	cabin.mesh = cabin_mesh
	cabin.position = Vector3(0, 0.78, -0.2)
	car.add_child(cabin)
	var cam := Camera3D.new()
	cam.name = "Camera3D"
	cam.position = Vector3(0, 3.3, 7.5)
	cam.rotation_degrees = Vector3(-16, 180, 0)
	cam.current = false
	car.add_child(cam)

func create_hud() -> void:
	var hud := CanvasLayer.new()
	hud.set_script(HUD_SCRIPT)
	add_child(hud)
	message_label = Label.new()
	message_label.text = "WASD move • Space jump • Shift run"
	message_label.position = Vector2(18, 18)
	message_label.add_theme_font_size_override("font_size", 22)
	hud.add_child(message_label)
