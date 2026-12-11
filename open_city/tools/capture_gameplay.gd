extends SceneTree

func _initialize() -> void:
	call_deferred("_capture")

func _capture() -> void:
	var packed := load("res://Main.tscn") as PackedScene
	if packed == null:
		push_error("SCREENSHOT_FAILED: Main.tscn did not load")
		quit(1)
		return
	var game := packed.instantiate()
	root.add_child(game)
	for i in range(180):
		await process_frame
	var player := game.get_node_or_null("Player") as CharacterBody3D
	if player == null:
		push_error("SCREENSHOT_FAILED: Player node was not created")
		quit(1)
		return
	var camera_pivot := player.get_node_or_null("CameraPivot") as Node3D
	if camera_pivot == null:
		push_error("SCREENSHOT_FAILED: Player camera pivot was not created")
		quit(1)
		return
	# Move the capture camera away from the deterministic spawn view so each
	# artifact shows a real, different part of the running city.
	player.global_position = Vector3(28.0, 0.15, 18.0)
	player.velocity = Vector3.ZERO
	camera_pivot.rotation = Vector3(-0.12, deg_to_rad(48.0), 0.0)
	for i in range(90):
		await process_frame
	await create_timer(1.0).timeout
	var image := root.get_viewport().get_texture().get_image()
	if image == null or image.is_empty():
		push_error("SCREENSHOT_FAILED: viewport image is empty")
		quit(1)
		return
	var output_dir := OS.get_environment("GITHUB_WORKSPACE")
	if output_dir.is_empty():
		output_dir = OS.get_system_dir(OS.SYSTEM_DIR_DOCUMENTS)
	var output_path := output_dir.path_join("open-city-gameplay.png")
	var error := image.save_png(output_path)
	if error != OK:
		push_error("SCREENSHOT_FAILED: could not save PNG, error %d" % error)
		quit(1)
		return
	print("GAMEPLAY_SCREENSHOT_OK: moved player capture at %s (%dx%d)" % [str(player.global_position), image.get_width(), image.get_height()])
	quit(0)
