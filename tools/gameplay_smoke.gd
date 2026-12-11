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
		var model := child.get_node_or_null("Node3D") as Node3D
		if model == null and child.get_child_count() > 0:
			model = child.get_child(0) as Node3D
			if model == null:
				continue
			var bounds: AABB = game.call("get_model_bounds", model)
			if absf(bounds.position.y) > 0.15:
				push_error("GAMEPLAY_SMOKE_FAILED: floating building %s has base y=%f" % [child.name, bounds.position.y])
				quit(1)
				return
	if building_count < 100:
		push_error("GAMEPLAY_SMOKE_FAILED: too few city buildings spawned")
		quit(1)
		return

	var bus_start := bus.global_position
	await create_timer(5.0).timeout
	var bus_distance := Vector2(bus.global_position.x - bus_start.x, bus.global_position.z - bus_start.z).length()
	if bus_distance < 2.0:
		push_error("GAMEPLAY_SMOKE_FAILED: bus did not move; travelled %f metres" % bus_distance)
		quit(1)
		return

	print("GAMEPLAY_SMOKE_OK: player grounded; %d drivable vehicles visible; %d buildings grounded; bus moved %.1fm in 5s" % [vehicles.size(), building_count, bus_distance])
	quit(0)
