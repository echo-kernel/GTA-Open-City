extends SceneTree

var game: Node3D

func _initialize() -> void:
	call_deferred("_run_gameplay_checks")

func _run_gameplay_checks() -> void:
	var packed := load("res://Main.tscn") as PackedScene
	if packed == null:
		push_error("GAMEPLAY_SMOKE_FAILED: Main.tscn did not load")
		quit(1)
		return
	game = packed.instantiate() as Node3D
	root.add_child(game)
	await process_frame

	var player := game.get("player") as Node3D
	if player == null or player.global_position.y < 0.0:
		push_error("GAMEPLAY_SMOKE_FAILED: player missing or below ground")
		quit(1)
		return

	var vehicles: Array = game.get("driveable_vehicles")
	if vehicles.size() < 7:
		push_error("GAMEPLAY_SMOKE_FAILED: expected 7 visible driveable vehicles, found %d" % vehicles.size())
		quit(1)
		return

	var bus: Node3D
	for vehicle in vehicles:
		if vehicle.name == "City_Bus":
			bus = vehicle
		if vehicle.get_node_or_null("DetailedVehicle") == null:
			push_error("GAMEPLAY_SMOKE_FAILED: vehicle model missing on %s" % vehicle.name)
			quit(1)
			return
	if bus == null or not bool(bus.get("auto_drive")):
		push_error("GAMEPLAY_SMOKE_FAILED: autonomous city bus not configured")
		quit(1)
		return

	var buildings := game.get_tree().get_nodes_in_group("city_buildings")
	var building_count := buildings.size()
	for child in buildings:
		if child.get_child_count() == 0:
			push_error("GAMEPLAY_SMOKE_FAILED: building has no model: %s" % child.name)
			quit(1)
			return
		var model := child.get_child(0) as Node3D
		if model == null:
			push_error("GAMEPLAY_SMOKE_FAILED: invalid building model: %s" % child.name)
			quit(1)
			return
		var bounds: AABB = game.call("get_model_bounds", model)
		if bounds.size.length() < 0.1 or absf(bounds.position.y) > 0.15:
			push_error("GAMEPLAY_SMOKE_FAILED: invalid or floating building %s (base y=%f)" % [child.name, bounds.position.y])
			quit(1)
			return
	if building_count < 100:
		push_error("GAMEPLAY_SMOKE_FAILED: too few city buildings spawned")
		quit(1)
		return

	var traffic_count := count_nodes_with_prefix(game, "TrafficCar_")
	var pedestrian_count := count_nodes_with_prefix(game, "Pedestrian_")
	if traffic_count < 8 or pedestrian_count < 18:
		push_error("GAMEPLAY_SMOKE_FAILED: ambient traffic/pedestrian population too low (%d/%d)" % [traffic_count, pedestrian_count])
		quit(1)
		return

	var pedestrian := game.find_child("Pedestrian_00", true, false) as Node3D
	var pedestrian_start := pedestrian.global_position
	await create_timer(1.5).timeout
	if pedestrian.global_position.distance_to(pedestrian_start) < 0.5:
		push_error("GAMEPLAY_SMOKE_FAILED: pedestrian AI did not move")
		quit(1)
		return

	var bus_start := bus.global_position
	await create_timer(5.0).timeout
	var bus_distance := Vector2(bus.global_position.x - bus_start.x, bus.global_position.z - bus_start.z).length()
	if bus_distance < 2.0:
		push_error("GAMEPLAY_SMOKE_FAILED: bus did not move; travelled %f metres" % bus_distance)
		quit(1)
		return

	var player_start := player.global_position
	Input.action_press("move_forward")
	await create_timer(1.2).timeout
	Input.action_release("move_forward")
	if player.global_position.distance_to(player_start) < 0.4:
		push_error("GAMEPLAY_SMOKE_FAILED: player movement input did not move the player")
		quit(1)
		return

	var player_car: Node3D = game.get("car")
	if player_car == null:
		push_error("GAMEPLAY_SMOKE_FAILED: player car missing")
		quit(1)
		return
	player.call("enter_vehicle", player_car)
	var car_start := player_car.global_position
	Input.action_press("move_forward")
	await create_timer(1.5).timeout
	Input.action_release("move_forward")
	player.call("leave_vehicle")
	if player_car.global_position.distance_to(car_start) < 0.5:
		push_error("GAMEPLAY_SMOKE_FAILED: player-controlled car did not move")
		quit(1)
		return

	print("GAMEPLAY_SMOKE_OK: %d grounded buildings; %d traffic cars; %d pedestrians; player, car and bus movement verified (bus %.1fm/5s)" % [building_count, traffic_count, pedestrian_count, bus_distance])
	quit(0)

func count_nodes_with_prefix(node: Node, prefix: String) -> int:
	var count := 1 if node.name.begins_with(prefix) else 0
	for child in node.get_children():
		count += count_nodes_with_prefix(child, prefix)
	return count
