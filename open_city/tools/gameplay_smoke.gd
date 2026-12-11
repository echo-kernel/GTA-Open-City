extends SceneTree

var game: Node3D
var failures: Array[String] = []

func _initialize() -> void:
	call_deferred("_run_gameplay_checks")

func record_check(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)
		push_error("GAMEPLAY_SMOKE_CHECK_FAILED: " + message)
	else:
		print("GAMEPLAY_SMOKE_CHECK_OK: " + message)

func _run_gameplay_checks() -> void:
	var packed := load("res://Main.tscn") as PackedScene
	if packed == null:
		record_check(false, "Main.tscn did not load")
		_finish()
		return
	game = packed.instantiate() as Node3D
	root.add_child(game)
	await process_frame
	await physics_frame

	var player := game.get("player") as Node3D
	record_check(player != null, "player node exists")
	if player == null:
		_finish()
		return
	record_check(player.global_position.y >= 0.0, "player starts above ground (y=%.3f)" % player.global_position.y)

	var vehicles: Array = game.get("driveable_vehicles")
	record_check(vehicles.size() >= 7, "at least 7 drivable vehicles (found %d)" % vehicles.size())
	var bus: Node3D
	for vehicle in vehicles:
		if vehicle.name == "City_Bus":
			bus = vehicle
		record_check(vehicle.get_node_or_null("DetailedVehicle") != null, "%s has detailed vehicle model" % vehicle.name)
	record_check(bus != null and bool(bus.get("auto_drive")), "autonomous city bus configured")
	if bus != null:
		record_check(bus.get("auto_route") is PackedVector3Array and (bus.get("auto_route") as PackedVector3Array).size() >= 2, "bus route has at least two waypoints")
	
	var buildings := game.get_tree().get_nodes_in_group("city_buildings")
	record_check(buildings.size() >= 100, "at least 100 city buildings (found %d)" % buildings.size())
	for child in buildings:
		if child.get_child_count() == 0:
			record_check(false, "%s has no model" % child.name)
			continue
		var model := child.get_child(0) as Node3D
		if model == null:
			record_check(false, "%s first child is not a Node3D model" % child.name)
			continue
		var bounds: AABB = game.call("get_model_bounds", model)
		record_check(bounds.size.length() >= 0.1 and absf(bounds.position.y) <= 0.15,
			"%s grounded bounds base_y=%.3f size=%s" % [child.name, bounds.position.y, str(bounds.size)])

	var traffic_count := count_nodes_with_prefix(game, "TrafficCar_")
	var pedestrian_count := count_nodes_with_prefix(game, "Pedestrian_")
	record_check(traffic_count >= 8, "at least 8 traffic cars (found %d)" % traffic_count)
	record_check(pedestrian_count >= 18, "at least 18 pedestrians (found %d)" % pedestrian_count)

	var pedestrian := game.find_child("Pedestrian_00", true, false) as Node3D
	if pedestrian != null:
		var pedestrian_start := pedestrian.global_position
		await create_timer(1.5).timeout
		var pedestrian_distance := pedestrian.global_position.distance_to(pedestrian_start)
		record_check(pedestrian_distance >= 0.5, "pedestrian moved %.2fm in 1.5s" % pedestrian_distance)
	else:
		record_check(false, "Pedestrian_00 exists")

	if bus != null:
		var bus_start := bus.global_position
		await create_timer(5.0).timeout
		var bus_distance := Vector2(bus.global_position.x - bus_start.x, bus.global_position.z - bus_start.z).length()
		record_check(bus_distance >= 2.0, "bus moved %.2fm in 5s (start=%s end=%s speed=%.2f ticks=%d throttle=%.2f velocity=%s collisions=%d)" % [bus_distance, str(bus_start), str(bus.global_position), float(bus.get("speed")), int(bus.get("physics_ticks")), float(bus.get("last_throttle")), str(bus.get("velocity")), bus.get_slide_collision_count()])
	else:
		record_check(false, "bus movement could be measured")

	var player_start := player.global_position
	Input.action_press("move_forward")
	record_check(Input.get_action_strength("move_forward") > 0.5, "forward input action is active in headless runtime")
	await create_timer(1.2).timeout
	Input.action_release("move_forward")
	var player_distance := player.global_position.distance_to(player_start)
	record_check(player_distance >= 0.4, "player moved %.2fm in 1.2s (start=%s end=%s)" % [player_distance, str(player_start), str(player.global_position)])

	var player_car := game.get("car") as Node3D
	record_check(player_car != null, "player sports car exists")
	if player_car != null:
		record_check(player_car.has_method("set_driver"), "player car exposes driver interaction")
	if player_car != null:
		player.call("enter_vehicle", player_car)
		await process_frame
		var car_start := player_car.global_position
		record_check(player_car.get("driver") == player, "player car driver assigned")
		Input.action_press("move_forward")
		await create_timer(1.5).timeout
		Input.action_release("move_forward")
		var car_distance := player_car.global_position.distance_to(car_start)
		record_check(car_distance >= 0.5, "player car moved %.2fm in 1.5s (start=%s end=%s speed=%.2f throttle=%.2f physics_ticks=%d velocity=%s collisions=%d)" % [car_distance, str(car_start), str(player_car.global_position), float(player_car.get("speed")), float(player_car.get("last_throttle")), int(player_car.get("physics_ticks")), str(player_car.get("velocity")), player_car.get_slide_collision_count()])
		player.call("leave_vehicle")

	_finish()

func _finish() -> void:
	if failures.is_empty():
		print("GAMEPLAY_SMOKE_OK: all gameplay checks passed")
		quit(0)
	else:
		print("GAMEPLAY_SMOKE_SUMMARY: %d check(s) failed: %s" % [failures.size(), str(failures)])
		quit(1)

func count_nodes_with_prefix(node: Node, prefix: String) -> int:
	var count := 1 if node.name.begins_with(prefix) else 0
	for child in node.get_children():
		count += count_nodes_with_prefix(child, prefix)
	return count
