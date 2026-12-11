extends Node3D

const PLAYER_SCRIPT = preload("res://scripts/player.gd")
const CAR_SCRIPT = preload("res://scripts/car.gd")
const HUD_SCRIPT = preload("res://scripts/touch_hud.gd")
const HELICOPTER_SCRIPT = preload("res://scripts/helicopter.gd")
const POLICE_SCRIPT = preload("res://scripts/police_ai.gd")
const HUMAN_MODELS = [
	"res://assets/realistic_human.glb",
	"res://assets/road_worker.glb",
	"res://assets/hiker.glb",
	"res://assets/dog_walker.glb"
]
const BUILDING_MODELS = [
	"res://assets/city_building.glb",
	"res://assets/office_tower.glb",
	"res://assets/apartment_block.glb",
	"res://assets/roadside_diner.glb",
	"res://assets/roadside_motel.glb",
	"res://assets/indian_apartment.glb",
	"res://assets/indian_market.glb",
	"res://assets/city_hospital.glb",
	"res://assets/modern_gas_station.glb"
]
const CAR_MODEL = "res://assets/city_car.glb"
const STREET_LAMP_MODEL = "res://assets/city_street_lamp.glb"
const RESERVED_CITY_LOTS = [
	Vector3(-140, 0, -140), Vector3(140, 0, -140),
	Vector3(-140, 0, 140), Vector3(140, 0, 140),
	Vector3(20, 0, -140), Vector3(20, 0, 140),
	Vector3(140, 0, -100), Vector3(60, 0, 20),
	Vector3(-60, 0, 20), Vector3(20, 0, 60),
	Vector3(100, 0, 20), Vector3(-100, 0, 20)
]
var player: CharacterBody3D
var car: CharacterBody3D
var message_label: Label
var nearby_car := false
var building_scenes: Array[PackedScene] = []
var human_scene: PackedScene
var human_scenes: Array[PackedScene] = []
var car_scene: PackedScene
var emergency_scenes: Dictionary = {}
var driveable_vehicles: Array[Node3D] = []
var nearest_vehicle: Node3D = null
var street_lamp_scene: PackedScene
var mission_targets: Array[Vector3] = [Vector3(80.0, -0.1, 80.0), Vector3(-80.0, -0.1, 80.0), Vector3(-80.0, -0.1, -80.0)]
var mission_index := 0
var mission_cash := 0
var mission_marker: Node3D
var wallet := 5000
var wanted_level := 0
var wanted_decay := 0.0
var shop_locations: Array[Dictionary] = []
var nearby_shop: Dictionary = {}
var inventory := {"ammo": 0, "food": 0, "clothing": 0, "repair_kits": 0}
var house_owned := false
var inside_house := false
var house_return_position := Vector3.ZERO
var gym_training_level := 0
var fuel_station_position := Vector3(100, 0, 60)
var house_interior: Node3D

func _ready() -> void:
	load_game_assets()
	create_environment()
	generate_city()
	create_city_services()
	create_village()
	create_helipad()
	create_house_interior()
	create_street_lights()
	create_player()
	load_progress()
	create_car()
	create_service_vehicles()
	create_police_patrol()
	create_ambient_population()
	create_hud()
	create_mission_marker()
	validate_runtime_meshes(self)

func load_game_assets() -> void:
	human_scenes.clear()
	for model_path in HUMAN_MODELS:
		var loaded_human := load(model_path) as PackedScene
		if loaded_human != null:
			human_scenes.append(loaded_human)
	human_scene = human_scenes[0] if not human_scenes.is_empty() else null
	building_scenes.clear()
	for model_path in BUILDING_MODELS:
		var loaded_building := load(model_path) as PackedScene
		if loaded_building != null:
			building_scenes.append(loaded_building)
	car_scene = load(CAR_MODEL) as PackedScene
	emergency_scenes = {"police": load("res://assets/indian_police_car.glb") as PackedScene, "ambulance": load("res://assets/ambulance.glb") as PackedScene, "helicopter": load("res://assets/police_helicopter.glb") as PackedScene, "motorcycle": load("res://assets/police_motorcycle.glb") as PackedScene, "bus": load("res://assets/city_bus.glb") as PackedScene, "military": load("res://assets/military_truck.glb") as PackedScene}
	street_lamp_scene = load(STREET_LAMP_MODEL) as PackedScene
	if street_lamp_scene == null:
		push_error("Street lamp model failed to import.")
	if human_scene == null or building_scenes.size() != BUILDING_MODELS.size() or car_scene == null:
		push_error("Required realistic GLB game assets failed to import. Check the asset download and Godot import step.")

func _process(_delta: float) -> void:
	if player == null or car == null or message_label == null:
		return
	var active_vehicle: Node3D = player.get("active_vehicle")
	var driving := active_vehicle != null
	update_city_interactions(get_process_delta_time())
	nearby_car = false
	nearest_vehicle = null
	if not driving:
		var nearest_distance := 5.5
		for vehicle in driveable_vehicles:
			if is_instance_valid(vehicle):
				var vehicle_distance := player.global_position.distance_to(vehicle.global_position)
				if vehicle_distance < nearest_distance:
					nearest_distance = vehicle_distance
					nearest_vehicle = vehicle
		nearby_car = nearest_vehicle != null
	if Input.is_action_just_pressed("interact"):
		if inside_house:
			exit_house()
		elif nearby_shop.size() > 0:
			use_nearby_shop()
		elif not driving and nearest_vehicle != null:
			if nearest_vehicle != car:
				wanted_level = mini(5, maxi(1, wanted_level + 1))
				wanted_decay = 0.0
			player.call("enter_vehicle", nearest_vehicle)
	var actor_position: Vector3 = active_vehicle.global_position if driving else player.global_position
	if mission_index < mission_targets.size() and actor_position.distance_to(mission_targets[mission_index]) < 6.0:
		mission_cash += 2500
		wallet += 2500
		save_progress()
		mission_index += 1
		if mission_index < mission_targets.size():
			update_mission_marker()
		else:
			mission_marker.visible = false
	if nearby_shop.size() > 0:
		message_label.text = "TAP INTERACT  •  %s  •  $%d  •  WALLET $%d" % [nearby_shop["title"], nearby_shop["price"], wallet]
	elif mission_index >= mission_targets.size():
		message_label.text = "DELIVERY COMPLETE  •  CASH  $%d  •  WALLET $%d" % [mission_cash, wallet]
	elif inside_house:
		message_label.text = "HOME INTERIOR  •  TAP INTERACT TO EXIT  •  WALLET $%d" % wallet
	elif driving:
		var distance := roundi(actor_position.distance_to(mission_targets[mission_index]))
		message_label.text = "DELIVERY RUN  •  CHECKPOINT %d/3  •  %dm  •  $%d" % [mission_index + 1, distance, mission_cash]
	elif nearby_car:
		var distance := roundi(player.global_position.distance_to(mission_targets[mission_index]))
		message_label.text = "TAP ENTER TO DRIVE  •  CHECKPOINT %d/3  •  %dm" % [mission_index + 1, distance]
	else:
		var distance := roundi(player.global_position.distance_to(mission_targets[mission_index]))
		message_label.text = "DELIVERY MISSION  •  GET IN THE CAR  •  %dm" % distance

	message_label.text += "  •  WANTED %d  •  $%d  •  HP %d/%d" % [wanted_level, wallet, roundi(player.get("health")), roundi(player.get("max_health"))]
	if driving and active_vehicle.get("fuel") != null:
		message_label.text += "  •  FUEL %d%%" % roundi(active_vehicle.get("fuel"))

func create_city_services() -> void:
	shop_locations.clear()
	add_landmark("POLICE DEPARTMENT", Vector3(-140, 0, -140), Vector3(25, 8, 18), Color(0.12, 0.20, 0.30))
	add_landmark("CITY HOSPITAL", Vector3(140, 0, -140), Vector3(28, 10, 20), Color(0.82, 0.84, 0.82))
	add_landmark("MILITARY BASE", Vector3(-140, 0, 140), Vector3(30, 7, 24), Color(0.28, 0.34, 0.23))
	add_landmark("AIRPORT TERMINAL", Vector3(140, 0, 140), Vector3(34, 8, 22), Color(0.58, 0.63, 0.68))
	add_landmark("SEAPORT", Vector3(20, 0, -140), Vector3(34, 6, 16), Color(0.32, 0.40, 0.46))
	add_landmark("AUTO DEALERSHIP", Vector3(20, 0, 140), Vector3(24, 6, 18), Color(0.18, 0.24, 0.30))
	add_shop("HOSPITAL PHARMACY", Vector3(140, 0, -100), 500, "health")
	add_shop("CLOTHING STORE", Vector3(60, 0, 20), 300, "clothes")
	add_shop("GUN SHOP", Vector3(-60, 0, 20), 700, "ammo")
	add_shop("SUPERMARKET", Vector3(20, 0, 60), 150, "food")
	add_shop("AUTO GARAGE", Vector3(100, 0, 20), 400, "repair")
	add_shop("DINER", Vector3(-100, 0, 20), 100, "food")
	add_shop("PETROL PUMP", fuel_station_position, 0, "fuel")
	add_shop("CITY GYM", Vector3(60, 0, -60), 350, "gym")
	add_shop("SEASIDE HOUSE", Vector3(-60, 0, -100), 10000, "property")
	create_fuel_pump_equipment()

func create_fuel_pump_equipment() -> void:
	for i in range(2):
		var pump := StaticBody3D.new()
		pump.name = "FuelDispenser_%d" % i
		pump.position = fuel_station_position + Vector3(-3.0 + float(i) * 6.0, 0.0, 5.0)
		add_child(pump)
		var base := MeshInstance3D.new()
		var base_mesh := BoxMesh.new()
		base_mesh.size = Vector3(1.25, 1.8, 0.9)
		base_mesh.material = make_material(Color(0.86, 0.88, 0.84), 0.42)
		base.mesh = base_mesh
		base.position.y = 0.9
		pump.add_child(base)
		var screen := MeshInstance3D.new()
		var screen_mesh := BoxMesh.new()
		screen_mesh.size = Vector3(0.72, 0.38, 0.04)
		screen_mesh.material = make_material(Color(0.025, 0.12, 0.14), 0.25)
		screen.mesh = screen_mesh
		screen.position = Vector3(0, 1.35, -0.47)
		pump.add_child(screen)
		var collision := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = Vector3(1.25, 1.8, 0.9)
		collision.shape = shape
		collision.position.y = 0.9
		pump.add_child(collision)

func create_village() -> void:
	var village_sign := Label3D.new()
	village_sign.text = "COASTAL VILLAGE"
	village_sign.font_size = 38
	village_sign.outline_size = 9
	village_sign.position = Vector3(-165, 4, -20)
	village_sign.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	add_child(village_sign)
	for i in range(6):
		var x := -155.0 + float(i % 3) * 12.0
		var z := -5.0 + float(i / 3) * 15.0
		var home := StaticBody3D.new()
		home.name = "VillageHome_%d" % i
		home.position = Vector3(x, 0, z)
		add_child(home)
		var village_tints: Array[Color] = [Color(0.72, 0.48, 0.30), Color(0.76, 0.68, 0.48), Color(0.52, 0.61, 0.48)]
		var tint: Color = village_tints[i % 3]
		var shell := MeshInstance3D.new()
		var shell_mesh := BoxMesh.new()
		shell_mesh.size = Vector3(8, 4.2, 7)
		shell_mesh.material = make_material(tint, 0.88)
		shell.mesh = shell_mesh
		shell.position.y = 2.1
		home.add_child(shell)
		var roof := MeshInstance3D.new()
		var roof_mesh := PrismMesh.new()
		roof_mesh.size = Vector3(9, 2.4, 8)
		roof_mesh.material = make_material(Color(0.30, 0.20, 0.16), 0.95)
		roof.mesh = roof_mesh
		roof.position.y = 5.0
		home.add_child(roof)
		var collision := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = Vector3(8, 4.2, 7)
		collision.shape = shape
		collision.position.y = 2.1
		home.add_child(collision)

func create_helipad() -> void:
	var pad := StaticBody3D.new()
	pad.name = "MilitaryHelipad"
	pad.position = Vector3(-110, 0.12, 112)
	add_child(pad)
	var disk := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = 9.0
	mesh.bottom_radius = 9.0
	mesh.height = 0.24
	mesh.material = make_material(Color(0.20, 0.23, 0.24), 0.82)
	disk.mesh = mesh
	pad.add_child(disk)
	var marking := Label3D.new()
	marking.text = "H"
	marking.font_size = 120
	marking.modulate = Color(0.94, 0.96, 0.90)
	marking.position.y = 0.2
	pad.add_child(marking)
	var collision := CollisionShape3D.new()
	var shape := CylinderShape3D.new()
	shape.radius = 9.0
	shape.height = 0.3
	collision.shape = shape
	pad.add_child(collision)

func create_house_interior() -> void:
	house_interior = Node3D.new()
	house_interior.name = "OwnedHouseInterior"
	house_interior.position = Vector3(520, 0, 520)
	add_child(house_interior)
	var floor_body := StaticBody3D.new()
	house_interior.add_child(floor_body)
	var floor_mesh := MeshInstance3D.new()
	var floor_box := BoxMesh.new()
	floor_box.size = Vector3(12, 0.3, 10)
	floor_box.material = make_material(Color(0.42, 0.31, 0.22), 0.78)
	floor_mesh.mesh = floor_box
	floor_mesh.position.y = -0.15
	floor_body.add_child(floor_mesh)
	var floor_collision := CollisionShape3D.new()
	var floor_shape := BoxShape3D.new()
	floor_shape.size = Vector3(12, 0.3, 10)
	floor_collision.shape = floor_shape
	floor_collision.position.y = -0.15
	floor_body.add_child(floor_collision)
	for wall_data in [[Vector3(0, 2, -5), Vector3(12, 4, 0.3)], [Vector3(-6, 2, 0), Vector3(0.3, 4, 10)], [Vector3(6, 2, 0), Vector3(0.3, 4, 10)], [Vector3(0, 2, 5), Vector3(12, 4, 0.3)]]:
		var wall := StaticBody3D.new()
		house_interior.add_child(wall)
		var wall_mesh := MeshInstance3D.new()
		var wall_box := BoxMesh.new()
		wall_box.size = wall_data[1]
		wall_box.material = make_material(Color(0.82, 0.78, 0.68), 0.92)
		wall_mesh.mesh = wall_box
		wall_mesh.position = wall_data[0]
		wall.add_child(wall_mesh)
		var wall_collision := CollisionShape3D.new()
		var wall_shape := BoxShape3D.new()
		wall_shape.size = wall_data[1]
		wall_collision.shape = wall_shape
		wall_collision.position = wall_data[0]
		wall.add_child(wall_collision)
	var bed := MeshInstance3D.new()
	var bed_mesh := BoxMesh.new()
	bed_mesh.size = Vector3(2.6, 0.55, 1.5)
	bed_mesh.material = make_material(Color(0.30, 0.38, 0.52), 0.9)
	bed.mesh = bed_mesh
	bed.position = Vector3(-3.2, 0.3, -2.8)
	house_interior.add_child(bed)
	house_interior.visible = false

func enter_house() -> void:
	if not house_owned or inside_house or player == null:
		return
	house_return_position = player.global_position
	inside_house = true
	player.global_position = house_interior.global_position + Vector3(0, 0.2, 0)
	player.velocity = Vector3.ZERO
	house_interior.visible = true

func exit_house() -> void:
	if not inside_house or player == null:
		return
	inside_house = false
	player.global_position = house_return_position
	player.velocity = Vector3.ZERO
	house_interior.visible = false

func save_progress() -> void:
	var save := ConfigFile.new()
	save.set_value("property", "house_owned", house_owned)
	save.set_value("player", "wallet", wallet)
	save.set_value("player", "gym_training_level", gym_training_level)
	save.save("user://open_city_save.cfg")

func load_progress() -> void:
	var save := ConfigFile.new()
	if save.load("user://open_city_save.cfg") != OK:
		return
	house_owned = bool(save.get_value("property", "house_owned", false))
	wallet = int(save.get_value("player", "wallet", wallet))
	gym_training_level = int(save.get_value("player", "gym_training_level", 0))
	if player != null:
		player.set("sprint_speed", minf(10.0, 7.2 + float(gym_training_level) * 0.5))

func attach_architecture(parent: Node3D, variant: int, target_size: Vector3, fallback_tint: Color) -> AABB:
	if variant >= 0 and variant < building_scenes.size():
		var model := building_scenes[variant].instantiate() as Node3D
		if model != null:
			parent.add_child(model)
			var source_bounds := get_model_bounds(model)
			if source_bounds.size.length() > 0.001:
				var scale_x := target_size.x / maxf(source_bounds.size.x, 0.1)
				var scale_y := target_size.y / maxf(source_bounds.size.y, 0.1)
				var scale_z := target_size.z / maxf(source_bounds.size.z, 0.1)
				var fit_scale := minf(scale_x, minf(scale_y, scale_z))
				model.scale = Vector3.ONE * fit_scale
				var fitted_bounds := place_model_on_ground(model)
				apply_visibility_range(model, 260.0)
				return fitted_bounds
			model.queue_free()
	var fallback := MeshInstance3D.new()
	var fallback_box := BoxMesh.new()
	fallback_box.size = target_size
	fallback_box.material = make_material(fallback_tint)
	fallback.mesh = fallback_box
	fallback.position.y = target_size.y * 0.5
	parent.add_child(fallback)
	return AABB(Vector3(-target_size.x * 0.5, 0.0, -target_size.z * 0.5), target_size)

func add_architecture_collision(parent: Node3D, bounds: AABB, inset: float = 0.88) -> void:
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(maxf(bounds.size.x * inset, 2.0), maxf(bounds.size.y, 2.0), maxf(bounds.size.z * inset, 2.0))
	collision.shape = shape
	collision.position = bounds.position + bounds.size * 0.5
	parent.add_child(collision)

func add_landmark(title: String, location: Vector3, dimensions: Vector3, tint: Color) -> void:
	var landmark := StaticBody3D.new()
	landmark.name = title.replace(" ", "_")
	landmark.position = location
	add_child(landmark)
	var variant := 0
	match title:
		"CITY HOSPITAL": variant = 7
		"MILITARY BASE": variant = 5
		"AIRPORT TERMINAL": variant = 1
		"SEAPORT": variant = 4
		"AUTO DEALERSHIP": variant = 8
	var bounds := attach_architecture(landmark, variant, dimensions, tint)
	add_architecture_collision(landmark, bounds)
	var sign := Label3D.new()
	sign.text = title
	sign.font_size = 30
	sign.outline_size = 8
	sign.position = bounds.position + Vector3(0, bounds.size.y + 2.0, bounds.size.z * 0.5 + 0.5)
	sign.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	landmark.add_child(sign)

func add_shop(title: String, location: Vector3, price: int, kind: String) -> void:
	var shop := StaticBody3D.new()
	shop.name = title.replace(" ", "_")
	shop.position = location
	add_child(shop)
	var variant := 6
	if kind == "repair":
		variant = 8
	elif title == "DINER":
		variant = 3
	var bounds := attach_architecture(shop, variant, Vector3(11.0, 7.5, 9.0), Color(0.20, 0.25, 0.30))
	add_architecture_collision(shop, bounds, 0.82)
	var sign := Label3D.new()
	sign.text = title
	sign.font_size = 24
	sign.outline_size = 7
	sign.position = bounds.position + Vector3(0, bounds.size.y + 1.0, bounds.size.z * 0.5 + 0.25)
	shop.add_child(sign)
	shop_locations.append({"title": title, "position": location, "price": price, "kind": kind})

func update_city_interactions(delta: float) -> void:
	nearby_shop = {}
	if inside_house:
		return
	if wanted_level > 0:
		wanted_decay += delta
		if wanted_decay >= 35.0:
			wanted_decay = 0.0
			wanted_level = maxi(0, wanted_level - 1)
	if player == null or player.get("active_vehicle") != null:
		return
	var nearest_distance := 999999.0
	for shop in shop_locations:
		var distance: float = player.global_position.distance_to(shop["position"])
		if distance < 11.0 and distance < nearest_distance:
			nearest_distance = distance
			nearby_shop = shop

func use_nearby_shop() -> void:
	var kind: String = nearby_shop["kind"]
	if kind == "fuel":
		var closest: Node3D = null
		var closest_distance := 16.0
		for vehicle in driveable_vehicles:
			if is_instance_valid(vehicle):
				var d := vehicle.global_position.distance_to(fuel_station_position)
				if d < closest_distance:
					closest_distance = d
					closest = vehicle
		if closest == null:
			message_label.text = "BRING A VEHICLE TO THE PUMP"
			return
		var current_fuel := float(closest.get("fuel")) if closest.get("fuel") != null else 100.0
		var fuel_cost := ceili((100.0 - current_fuel) * 2.0)
		if fuel_cost <= 0:
			message_label.text = "TANK ALREADY FULL"
			return
		if wallet < fuel_cost:
			message_label.text = "NOT ENOUGH CASH FOR FUEL  •  NEED $%d" % fuel_cost
			return
		wallet -= fuel_cost
		closest.set("fuel", 100.0)
		save_progress()
		message_label.text = "REFUELLED  •  $%d  •  TANK 100%%" % fuel_cost
		return
	if kind == "property":
		if not house_owned:
			var home_cost: int = nearby_shop["price"]
			if wallet < home_cost:
				message_label.text = "HOUSE COSTS $%d  •  EARN MORE CASH" % home_cost
				return
			wallet -= home_cost
			house_owned = true
			save_progress()
			enter_house()
		else:
			enter_house()
		return
	var price: int = nearby_shop["price"]
	if wallet < price:
		message_label.text = "NOT ENOUGH CASH  •  NEED $%d" % price
		return
	if kind == "health":
		wallet -= price
		player.set("health", player.get("max_health"))
	elif kind == "repair":
		wallet -= price
		inventory["repair_kits"] += 1
	elif kind == "clothes":
		wallet -= price
		inventory["clothing"] += 1
	elif kind == "food":
		wallet -= price
		inventory["food"] += 1
		player.set("health", minf(player.get("max_health"), player.get("health") + 15.0))
	elif kind == "ammo":
		wallet -= price
		inventory["ammo"] += 12
	elif kind == "gym":
		wallet -= price
		gym_training_level += 1
		player.set("sprint_speed", minf(10.0, float(player.get("sprint_speed")) + 0.5))
		save_progress()
	save_progress()
	message_label.text = "%s COMPLETE  •  CASH $%d  •  AMMO %d" % [nearby_shop["title"], wallet, inventory["ammo"]]
	nearby_shop = {}

func create_environment() -> void:
	var world_env := WorldEnvironment.new()
	var environment := Environment.new()
	environment.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sky_material := ProceduralSkyMaterial.new()
	sky_material.sky_top_color = Color(0.12, 0.22, 0.36)
	sky_material.sky_horizon_color = Color(0.72, 0.78, 0.82)
	sky_material.ground_bottom_color = Color(0.12, 0.13, 0.14)
	sky_material.ground_horizon_color = Color(0.48, 0.49, 0.47)
	sky.sky_material = sky_material
	environment.sky = sky
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	environment.ambient_light_energy = 0.66
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	environment.tonemap_exposure = 0.90
	environment.adjustment_enabled = true
	environment.adjustment_contrast = 1.04
	environment.fog_enabled = true
	environment.fog_light_color = Color(0.66, 0.75, 0.83)
	environment.fog_density = 0.00045
	environment.fog_sun_scatter = 0.08
	world_env.environment = environment
	add_child(world_env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48, -32, 0)
	sun.light_energy = 1.08
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 78.0
	add_child(sun)

func make_material(color: Color, roughness := 0.9) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = roughness
	return material

func make_surface_shader(path: String, color: Color) -> ShaderMaterial:
	var shader := load(path) as Shader
	if shader == null:
		push_warning("Surface shader unavailable: " + path)
		var fallback := ShaderMaterial.new()
		return fallback
	var material := ShaderMaterial.new()
	material.shader = shader
	if path.ends_with("concrete_detail.gdshader"):
		material.set_shader_parameter("concrete_color", color)
	elif path.ends_with("sand_detail.gdshader"):
		material.set_shader_parameter("sand_color", color)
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

func add_road_surface(pos: Vector3, size: Vector2, rotation_y := 0.0) -> void:
	var road := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = size
	plane.subdivide_width = 12
	plane.subdivide_depth = 12
	var asphalt_mat := make_surface_shader("res://shaders/asphalt_detail.gdshader", Color(0.20, 0.21, 0.22))
	var mat: Material = asphalt_mat
	var asphalt_path := "res://assets/road_color.jpg"
	var normal_path := "res://assets/road_normal.jpg"
	if asphalt_mat.shader != null:
		asphalt_mat.set_shader_parameter("asphalt_tint", Color(0.20, 0.21, 0.22, 1.0))
		asphalt_mat.set_shader_parameter("asphalt_uv_scale", Vector2(size.x / 7.5, size.y / 7.5))
		if ResourceLoader.exists(asphalt_path):
			asphalt_mat.set_shader_parameter("asphalt_texture", load(asphalt_path))
		if ResourceLoader.exists(normal_path):
			asphalt_mat.set_shader_parameter("asphalt_normal", load(normal_path))
	else:
		var fallback := StandardMaterial3D.new()
		fallback.albedo_color = Color(0.20, 0.21, 0.22)
		fallback.roughness = 0.96
		mat = fallback
	plane.material = mat
	road.mesh = plane
	road.position = pos
	road.rotation.y = rotation_y
	add_child(road)

func create_island_coast() -> void:
	var sand := make_surface_shader("res://shaders/sand_detail.gdshader", Color(0.72, 0.61, 0.42))
	var water_shader := load("res://shaders/ocean_surface.gdshader") as Shader
	var water_material := ShaderMaterial.new()
	water_material.shader = water_shader
	var ocean := MeshInstance3D.new()
	ocean.name = "SurroundingOcean"
	var ocean_mesh := PlaneMesh.new()
	ocean_mesh.size = Vector2(1100, 1100)
	ocean_mesh.subdivide_width = 128
	ocean_mesh.subdivide_depth = 128
	ocean_mesh.material = water_material
	ocean.mesh = ocean_mesh
	ocean.position = Vector3(0, -1.35, 0)
	add_child(ocean)
	var beach := StaticBody3D.new()
	beach.name = "SandyBeachPerimeter"
	add_child(beach)
	var strips := [
		[Vector3(0, -0.08, -209), Vector3(440, 0.65, 18)],
		[Vector3(0, -0.08, 209), Vector3(440, 0.65, 18)],
		[Vector3(-209, -0.08, 0), Vector3(18, 0.65, 400)],
		[Vector3(209, -0.08, 0), Vector3(18, 0.65, 400)]
	]
	for item in strips:
		var mesh := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = item[1]
		box.material = sand
		mesh.mesh = box
		mesh.position = item[0]
		beach.add_child(mesh)
		var shape := CollisionShape3D.new()
		var collision_box := BoxShape3D.new()
		collision_box.size = item[1]
		shape.shape = collision_box
		shape.position = item[0]
		beach.add_child(shape)

	# Invisible perimeter walls keep the player and vehicles on the island.
	# The visible sand remains walkable; the ocean starts beyond this safety edge.
	var boundary_specs := [
		[Vector3(0, 5.0, -221), Vector3(450, 12, 2)],
		[Vector3(0, 5.0, 221), Vector3(450, 12, 2)],
		[Vector3(-221, 5.0, 0), Vector3(2, 12, 450)],
		[Vector3(221, 5.0, 0), Vector3(2, 12, 450)]
	]
	for spec in boundary_specs:
		var boundary := StaticBody3D.new()
		boundary.name = "InvisibleIslandBoundary"
		boundary.position = spec[0]
		var boundary_shape := CollisionShape3D.new()
		var boundary_box := BoxShape3D.new()
		boundary_box.size = spec[1]
		boundary_shape.shape = boundary_box
		boundary.add_child(boundary_shape)
		add_child(boundary)

func is_reserved_city_lot(center: Vector3) -> bool:
	for reserved in RESERVED_CITY_LOTS:
		if center.distance_to(reserved) < 1.0:
			return true
	return false

func generate_city() -> void:
	var ground_mat := make_material(Color(0.20, 0.25, 0.19))
	add_box(self, Vector3(0, -1.0, 0), Vector3(400, 2.0, 400), ground_mat)
	create_island_coast()
	var concrete := make_surface_shader("res://shaders/concrete_detail.gdshader", Color(0.43, 0.44, 0.42))
	for i in range(-4, 5):
		var lane_pos := float(i * 40)
		add_road_surface(Vector3(0, 0.025, lane_pos), Vector2(400, 13))
		add_road_surface(Vector3(lane_pos, 0.025, 0), Vector2(400, 13), PI / 2.0)
		for side in [-1, 1]:
			# Raised curb and a separate sidewalk strip create a readable street edge.
			add_box(self, Vector3(0, 0.075, lane_pos + side * 7.25), Vector3(400, 0.15, 0.32), concrete, true)
			add_box(self, Vector3(lane_pos + side * 7.25, 0.075, 0), Vector3(0.32, 0.15, 400), concrete, true)
			var sidewalk_a := MeshInstance3D.new()
			var sidewalk_mesh_a := PlaneMesh.new()
			sidewalk_mesh_a.size = Vector2(400, 2.4)
			sidewalk_mesh_a.material = concrete
			sidewalk_a.mesh = sidewalk_mesh_a
			sidewalk_a.position = Vector3(0, 0.018, lane_pos + side * 8.75)
			add_child(sidewalk_a)
			var sidewalk_b := MeshInstance3D.new()
			var sidewalk_mesh_b := PlaneMesh.new()
			sidewalk_mesh_b.size = Vector2(400, 2.4)
			sidewalk_mesh_b.material = concrete
			sidewalk_b.mesh = sidewalk_mesh_b
			sidewalk_b.position = Vector3(lane_pos + side * 8.75, 0.018, 0)
			sidewalk_b.rotation.y = PI / 2.0
			add_child(sidewalk_b)
		for dash in range(-12, 13):
			var mark := MeshInstance3D.new()
			var mark_mesh := BoxMesh.new()
			mark_mesh.size = Vector3(3.2, 0.025, 0.13)
			mark_mesh.material = make_material(Color(0.88, 0.84, 0.68), 0.7)
			mark.mesh = mark_mesh
			mark.position = Vector3(dash * 16.0, 0.045, lane_pos)
			add_child(mark)
			var cross_mark := MeshInstance3D.new()
			var cross_mesh := BoxMesh.new()
			cross_mesh.size = Vector3(3.2, 0.025, 0.13)
			cross_mesh.material = mark_mesh.material
			cross_mark.mesh = cross_mesh
			cross_mark.position = Vector3(lane_pos, 0.045, dash * 16.0)
			cross_mark.rotation.y = PI / 2.0
			add_child(cross_mark)
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261210
	for x in range(-4, 4):
		for z in range(-4, 4):
			var center := Vector3(x * 40 + 20, 0, z * 40 + 20)
			# Reserve complete block interiors for civic landmarks and shops.
			if is_reserved_city_lot(center):
				continue
			for n in range(2):
				if building_scenes.is_empty():
					continue
				var district_variants: Array[int]
				if abs(x) <= 1 and abs(z) <= 1:
					district_variants = [0, 1, 1, 7]
				elif x < -1:
					district_variants = [2, 5, 5, 2]
				elif z > 1:
					district_variants = [3, 6, 6, 8]
				else:
					district_variants = [0, 4, 7, 8]
				var variant: int = district_variants[rng.randi_range(0, district_variants.size() - 1)]
				var model_scene := building_scenes[variant]
				var scale_factor := 1.0
				match variant:
					0:
						scale_factor = rng.randf_range(8.0, 10.0)
					1:
						scale_factor = rng.randf_range(8.0, 10.0)
					2:
						scale_factor = 0.45
					3:
						scale_factor = 0.68
					4:
						scale_factor = 0.30
					5:
						scale_factor = rng.randf_range(4.5, 5.5)
					6:
						scale_factor = rng.randf_range(4.5, 5.2)
					7:
						scale_factor = rng.randf_range(8.0, 9.0)
					8:
						scale_factor = rng.randf_range(8.0, 10.0)
				var structure := StaticBody3D.new()
				structure.name = "CityBuilding_%02d_%02d_%02d" % [x + 4, z + 4, n]
				structure.add_to_group("city_buildings")
				var side_offset := -8.0 if n == 0 else 8.0
				var offset := Vector3(side_offset + rng.randf_range(-1.2, 1.2), 0.0, side_offset + rng.randf_range(-1.2, 1.2))
				structure.position = center + offset
				add_child(structure)
				var model := model_scene.instantiate() as Node3D
				model.scale = Vector3.ONE * scale_factor
				model.rotation.y = float(rng.randi_range(0, 3)) * PI * 0.5
				structure.add_child(model)
				var bounds := place_model_on_ground(model)
				apply_visibility_range(model, 260.0)
				var shape := CollisionShape3D.new()
				var box_shape := BoxShape3D.new()
				box_shape.size = Vector3(maxf(bounds.size.x * 0.88, 2.0), maxf(bounds.size.y, 2.0), maxf(bounds.size.z * 0.88, 2.0))
				shape.shape = box_shape
				shape.position = bounds.position + bounds.size * 0.5
				structure.add_child(shape)

func create_player() -> void:
	player = CharacterBody3D.new()
	player.name = "Player"
	player.add_to_group("player")
	player.set_script(PLAYER_SCRIPT)
	player.position = Vector3(-5, 0.1, 0)
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.36
	capsule.height = 1.8
	var collision := CollisionShape3D.new()
	collision.shape = capsule
	collision.position.y = 0.9
	player.add_child(collision)
	var visual := Node3D.new()
	visual.name = "Visual"
	player.add_child(visual)
	var human_model: Node3D
	if human_scene != null:
		human_model = human_scene.instantiate() as Node3D
		human_model.name = "RealisticHuman"
		human_model.scale = Vector3.ONE * 0.95
		human_model.rotation.y = PI
		visual.add_child(human_model)
		apply_visibility_range(human_model, 160.0)
	var pivot := Node3D.new()
	pivot.name = "CameraPivot"
	pivot.position.y = 1.5
	player.add_child(pivot)
	var arm := SpringArm3D.new()
	arm.spring_length = 4.25
	arm.position.y = 0.2
	pivot.add_child(arm)
	var camera := Camera3D.new()
	camera.name = "PlayerCamera"
	camera.current = true
	camera.fov = 68
	arm.add_child(camera)
	player.set("camera_pivot", pivot)
	player.set("camera", camera)
	add_child(player)
	if human_model != null:
		place_model_on_ground(human_model)

func create_car() -> void:
	car = CharacterBody3D.new()
	car.name = "SportsCar"
	car.set_script(CAR_SCRIPT)
	car.position = Vector3(3, 0.12, 0)
	var body_shape := CollisionShape3D.new()
	var box_shape := BoxShape3D.new()
	box_shape.size = Vector3(2.16, 1.31, 4.9)
	body_shape.shape = box_shape
	body_shape.position.y = 0.655
	car.add_child(body_shape)
	var vehicle_model: Node3D
	if car_scene != null:
		vehicle_model = car_scene.instantiate() as Node3D
		vehicle_model.name = "DetailedVehicle"
		vehicle_model.scale = Vector3.ONE
		vehicle_model.rotation.y = PI
		car.add_child(vehicle_model)
	var cam := Camera3D.new()
	cam.name = "Camera3D"
	cam.position = Vector3(0, 3.3, 7.5)
	cam.rotation_degrees = Vector3(-16, 0, 0)
	cam.current = false
	car.add_child(cam)
	add_child(car)
	if car_scene != null:
		place_model_on_ground(vehicle_model)
	driveable_vehicles.append(car)

func create_hud() -> void:
	var hud := CanvasLayer.new()
	hud.set_script(HUD_SCRIPT)
	add_child(hud)
	var hud_backplate := PanelContainer.new()
	hud_backplate.name = "MissionHudBackplate"
	hud_backplate.anchor_left = 0.012
	hud_backplate.anchor_top = 0.015
	hud_backplate.anchor_right = 0.52
	hud_backplate.anchor_bottom = 0.105
	hud_backplate.offset_left = 12
	hud_backplate.offset_top = 8
	hud_backplate.offset_right = -8
	hud_backplate.offset_bottom = -6
	var panel_style := StyleBoxFlat.new()
	panel_style.bg_color = Color(0.018, 0.035, 0.052, 0.78)
	panel_style.set_corner_radius_all(12)
	panel_style.set_border_width_all(1)
	panel_style.border_color = Color(0.25, 0.43, 0.52, 0.72)
	hud_backplate.add_theme_stylebox_override("panel", panel_style)
	hud.add_child(hud_backplate)
	message_label = Label.new()
	message_label.name = "MissionStatus"
	message_label.text = "MOVE  •  RUN  •  JUMP"
	message_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	message_label.clip_text = true
	message_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	message_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	message_label.add_theme_font_size_override("font_size", 13)
	message_label.add_theme_color_override("font_color", Color(0.92, 0.97, 1.0))
	hud_backplate.add_child(message_label)


func create_service_vehicles() -> void:
	spawn_drivable_vehicle("police", "Indian Police SUV", Vector3(0, 0.15, -20), 2.4, Vector3(2.3, 1.35, 4.8), 30.0)
	spawn_drivable_vehicle("ambulance", "Ambulance", Vector3(0, 0.15, 20), 2.5, Vector3(2.4, 1.8, 5.5), 24.0)
	spawn_drivable_vehicle("motorcycle", "Police Motorcycle", Vector3(-40, 0.15, 0), 2.2, Vector3(0.95, 1.2, 2.5), 34.0)
	spawn_drivable_vehicle("bus", "City Bus", Vector3(40, 0.15, 80), 4.2, Vector3(2.7, 3.4, 10.0), 18.0)
	spawn_drivable_vehicle("military", "Military Utility Truck", Vector3(-40, 0.15, 40), 2.5, Vector3(2.5, 2.2, 5.6), 26.0)
	var helicopter_scene: PackedScene = emergency_scenes.get("helicopter")
	if helicopter_scene != null:
		var helicopter := CharacterBody3D.new()
		helicopter.name = "PoliceHelicopter"
		helicopter.set_script(HELICOPTER_SCRIPT)
		helicopter.position = Vector3(-110, 12.0, 112)
		var helicopter_collision := CollisionShape3D.new()
		var helicopter_shape := BoxShape3D.new()
		helicopter_shape.size = Vector3(3.5, 1.8, 7.0)
		helicopter_collision.shape = helicopter_shape
		helicopter_collision.position.y = 0.2
		helicopter.add_child(helicopter_collision)
		var helicopter_model := helicopter_scene.instantiate() as Node3D
		helicopter_model.name = "DetailedVehicle"
		helicopter_model.scale = Vector3.ONE * 2.6
		helicopter.add_child(helicopter_model)
		var helicopter_camera := Camera3D.new()
		helicopter_camera.name = "Camera3D"
		helicopter_camera.position = Vector3(0, 5.0, 10.0)
		helicopter_camera.rotation_degrees = Vector3(-18, 0, 0)
		helicopter.add_child(helicopter_camera)
		add_child(helicopter)
		place_model_on_ground(helicopter_model)
		driveable_vehicles.append(helicopter)
		apply_visibility_range(helicopter_model, 240.0)

func spawn_drivable_vehicle(asset_key: String, title: String, location: Vector3, model_scale: float, body_size: Vector3, vehicle_speed: float) -> void:
	var vehicle_scene: PackedScene = emergency_scenes.get(asset_key)
	if vehicle_scene == null:
		push_warning("Missing vehicle asset: " + asset_key)
		return
	var vehicle := CharacterBody3D.new()
	vehicle.name = title.replace(" ", "_")
	vehicle.set_script(CAR_SCRIPT)
	vehicle.position = location
	vehicle.set("max_speed", vehicle_speed)
	if asset_key == "bus":
		vehicle.set("auto_route", PackedVector3Array([
			Vector3(40, 0.15, 80), Vector3(40, 0.15, -80),
			Vector3(80, 0.15, -80), Vector3(80, 0.15, 80)
		]))
		vehicle.set("auto_drive", true)
	var model := vehicle_scene.instantiate() as Node3D
	model.name = "DetailedVehicle"
	model.scale = Vector3.ONE * model_scale
	model.rotation.y = PI
	vehicle.add_child(model)
	add_child(vehicle)
	var bounds := place_model_on_ground(model)
	var collision := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(maxf(bounds.size.x * 0.82, body_size.x * 0.8), maxf(bounds.size.y * 0.82, body_size.y * 0.8), maxf(bounds.size.z * 0.82, body_size.z * 0.8))
	collision.shape = box
	collision.position = Vector3(bounds.position.x + bounds.size.x * 0.5, box.size.y * 0.5, bounds.position.z + bounds.size.z * 0.5)
	vehicle.add_child(collision)
	var camera := Camera3D.new()
	camera.name = "Camera3D"
	camera.position = Vector3(0, maxf(bounds.size.y + 1.6, 3.0), maxf(bounds.size.z * 1.25, 6.0))
	camera.rotation_degrees = Vector3(-14, 0, 0)
	camera.current = false
	vehicle.add_child(camera)
	driveable_vehicles.append(vehicle)
	apply_visibility_range(model, 220.0)


func create_police_patrol() -> void:
	var police_scene: PackedScene = emergency_scenes.get("police")
	if police_scene == null:
		return
	var patrol := Node3D.new()
	patrol.name = "PolicePatrolAI"
	patrol.set_script(POLICE_SCRIPT)
	patrol.set("target", player)
	patrol.set("game_world", self)
	patrol.position = Vector3(-105, 0.15, -78)
	var model := police_scene.instantiate() as Node3D
	model.scale = Vector3.ONE * 2.4
	model.rotation.y = PI
	patrol.add_child(model)
	add_child(patrol)
	place_model_on_ground(model)
	apply_visibility_range(model, 260.0)

func create_ambient_population() -> void:
	var actor_script = preload("res://scripts/ambient_actor.gd")
	if human_scene != null:
		for i in range(18):
			var lane := float(i % 3)
			var row := float(i / 3)
			var start := Vector3(-17.0 + lane * 12.0, 0.25, 11.0 + row * 3.0)
			var route := PackedVector3Array([
				start,
				start + Vector3(7.0, 0.0, 0.0),
				start + Vector3(10.0, 0.0, 4.0),
				start + Vector3(2.0, 0.0, 4.0)
			])
			var pedestrian := Node3D.new()
			pedestrian.name = "Pedestrian_%02d" % i
			pedestrian.set_script(actor_script)
			pedestrian.set("movement_route", route)
			pedestrian.set("move_speed", 1.15)
			pedestrian.set("start_index", 0)
			var chosen_scene := human_scenes[i % human_scenes.size()]
			var model := chosen_scene.instantiate() as Node3D
			model.scale = Vector3.ONE * 0.95
			model.rotation.y = PI
			pedestrian.add_child(model)
			apply_visibility_range(model, 85.0)
			add_child(pedestrian)
			place_model_on_ground(model)
	if car_scene != null:
		var traffic_route := PackedVector3Array([
			Vector3(-160.0, 0.12, -80.0),
			Vector3(160.0, 0.12, -80.0),
			Vector3(160.0, 0.12, 80.0),
			Vector3(-160.0, 0.12, 80.0)
		])
		for i in range(8):
			var traffic_car := Node3D.new()
			traffic_car.name = "TrafficCar_%02d" % i
			traffic_car.set_script(actor_script)
			traffic_car.set("movement_route", traffic_route)
			traffic_car.set("move_speed", 6.0 + float(i % 2) * 1.2)
			traffic_car.set("start_index", i)
			var model := car_scene.instantiate() as Node3D
			model.scale = Vector3.ONE
			model.rotation.y = PI
			traffic_car.add_child(model)
			apply_visibility_range(model, 180.0)
			add_child(traffic_car)
			place_model_on_ground(model)

func place_model_on_ground(model: Node3D) -> AABB:
	var bounds := get_model_bounds(model)
	if bounds.size.length() > 0.001:
		model.position.y -= bounds.position.y
		bounds = get_model_bounds(model)
	return bounds

func get_model_bounds(root_node: Node3D) -> AABB:
	var bounds := AABB()
	var has_point := false
	var parent_node := root_node.get_parent() as Node3D
	if parent_node == null:
		return bounds
	var inverse := parent_node.global_transform.affine_inverse()
	var meshes: Array[Node] = []
	_collect_mesh_nodes(root_node, meshes)
	for item in meshes:
		var mesh_node := item as MeshInstance3D
		if mesh_node.mesh == null:
			continue
		var local_transform := inverse * mesh_node.global_transform
		var source := mesh_node.get_aabb()
		for ix in range(2):
			for iy in range(2):
				for iz in range(2):
					var corner := source.position + Vector3(source.size.x * ix, source.size.y * iy, source.size.z * iz)
					var point := local_transform * corner
					if not has_point:
						bounds = AABB(point, Vector3.ZERO)
						has_point = true
					else:
						bounds = bounds.expand(point)
	return bounds

func _collect_mesh_nodes(node: Node, output: Array[Node]) -> void:
	if node is MeshInstance3D:
		output.append(node)
	for child in node.get_children():
		_collect_mesh_nodes(child, output)

func apply_visibility_range(node: Node, max_distance: float) -> void:
	if node is MeshInstance3D and (node as MeshInstance3D).mesh != null:
		(node as MeshInstance3D).visibility_range_end = max_distance
	for child in node.get_children():
		apply_visibility_range(child, max_distance)

func create_street_lights() -> void:
	if street_lamp_scene == null:
		return
	for x in range(-4, 5):
		for z in range(-4, 5):
			var lamp := street_lamp_scene.instantiate() as Node3D
			lamp.name = "StreetLamp_%d_%d" % [x, z]
			lamp.position = Vector3(x * 40.0 + 8.0, 0.24, z * 40.0 + 8.0)
			lamp.rotation.y = PI * 0.5 if (x + z) % 2 == 0 else -PI * 0.5
			add_child(lamp)
			place_model_on_ground(lamp)
			apply_visibility_range(lamp, 200.0)

func create_mission_marker() -> void:
	mission_marker = Node3D.new()
	mission_marker.name = "DeliveryCheckpoint"
	add_child(mission_marker)
	var glow := StandardMaterial3D.new()
	glow.albedo_color = Color(0.04, 0.72, 0.42, 0.9)
	glow.emission_enabled = true
	glow.emission = Color(0.02, 0.85, 0.46)
	glow.emission_energy_multiplier = 2.2
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var ring_mesh := TorusMesh.new()
	ring_mesh.inner_radius = 2.4
	ring_mesh.outer_radius = 3.0
	ring_mesh.rings = 36
	ring_mesh.ring_segments = 10
	ring_mesh.material = glow
	var ring := MeshInstance3D.new()
	ring.mesh = ring_mesh
	ring.position.y = 0.25
	mission_marker.add_child(ring)
	var beam_mesh := CylinderMesh.new()
	beam_mesh.top_radius = 0.10
	beam_mesh.bottom_radius = 0.32
	beam_mesh.height = 4.5
	beam_mesh.material = glow
	var beam := MeshInstance3D.new()
	beam.mesh = beam_mesh
	beam.position.y = 2.5
	mission_marker.add_child(beam)
	var beacon_mesh := SphereMesh.new()
	beacon_mesh.radius = 0.38
	beacon_mesh.height = 0.76
	beacon_mesh.material = glow
	var beacon := MeshInstance3D.new()
	beacon.mesh = beacon_mesh
	beacon.position.y = 5.0
	mission_marker.add_child(beacon)
	update_mission_marker()

func update_mission_marker() -> void:
	if mission_marker != null and mission_index < mission_targets.size():
		mission_marker.global_position = mission_targets[mission_index]
		mission_marker.visible = true

func validate_runtime_meshes(node: Node) -> void:
	if node is MeshInstance3D and (node as MeshInstance3D).mesh == null:
		push_error("NULL_RUNTIME_MESH: " + str(node.get_path()))
	for child in node.get_children():
		validate_runtime_meshes(child)
