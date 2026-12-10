extends SceneTree

var game: Node

func _initialize() -> void:
	call_deferred("_start_endurance_test")

func _start_endurance_test() -> void:
	var packed := load("res://Main.tscn") as PackedScene
	if packed == null:
		push_error("ENDURANCE_FAILED: Main.tscn could not load")
		quit(1)
		return
	game = packed.instantiate()
	root.add_child(game)
	await process_frame
	var player: Node = game.get("player")
	if player == null:
		push_error("ENDURANCE_FAILED: player did not spawn")
		quit(1)
		return
	var vehicles: Array = game.get("driveable_vehicles")
	var shops: Array = game.get("shop_locations")
	if vehicles.size() < 7:
		push_error("ENDURANCE_FAILED: expected at least 7 driveable vehicles, got %d" % vehicles.size())
		quit(1)
		return
	if shops.size() < 6:
		push_error("ENDURANCE_FAILED: expected at least 6 shops, got %d" % shops.size())
		quit(1)
		return
	print("ENDURANCE_STARTED: world, player, %d vehicles and %d shops loaded" % [vehicles.size(), shops.size()])
	var started := Time.get_ticks_msec()
	var next_move := 60
	var checks := 0
	while Time.get_ticks_msec() - started < 3600000:
		await create_timer(1.0).timeout
		checks += 1
		var elapsed := int((Time.get_ticks_msec() - started) / 1000)
		if elapsed >= next_move:
			Input.action_press("move_forward")
			await create_timer(2.0).timeout
			Input.action_release("move_forward")
			next_move += 60
		if not is_instance_valid(game) or not is_instance_valid(player):
			push_error("ENDURANCE_FAILED: world or player was freed")
			quit(1)
			return
		if checks % 300 == 0:
			print("ENDURANCE_PROGRESS: %d minutes; player health=%s; y=%s" % [int(elapsed / 60), str(player.get("health")), str(player.global_position.y)])
	print("ENDURANCE_OK: one-hour world runtime completed; %d timed checks passed" % checks)
	quit(0)
