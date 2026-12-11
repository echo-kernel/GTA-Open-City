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
	await create_timer(3.0).timeout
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
	print("GAMEPLAY_SCREENSHOT_OK: %s (%dx%d)" % [output_path, image.get_width(), image.get_height()])
	quit(0)
