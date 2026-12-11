extends SceneTree

func _initialize() -> void:
	call_deferred("_capture")

func _capture() -> void:
	var session := root.get_node_or_null("ArenaSession")
	if session == null:
		push_error("SCREENSHOT_FAILED: ArenaSession autoload is missing")
		quit(1)
		return
	session.set("selected_map", "Training Base")
	session.set("selected_mode", "Team Battle")
	var packed := load("res://ArenaShooter.tscn") as PackedScene
	if packed == null:
		push_error("SCREENSHOT_FAILED: ArenaShooter.tscn could not be loaded")
		quit(1)
		return
	var game := packed.instantiate()
	root.add_child(game)
	for frame in range(90):
		await process_frame
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	if image.is_empty():
		push_error("SCREENSHOT_FAILED: rendered viewport image is empty")
		quit(1)
		return
	var workspace := OS.get_environment("GITHUB_WORKSPACE")
	if workspace.is_empty():
		workspace = ProjectSettings.globalize_path("res://..")
	var output_path := workspace.path_join("build").path_join("ArenaStrike-Gameplay.png")
	var dir_error := DirAccess.make_dir_recursive_absolute(output_path.get_base_dir())
	if dir_error != OK and dir_error != ERR_ALREADY_EXISTS:
		push_error("SCREENSHOT_FAILED: could not create output directory")
		quit(1)
		return
	var save_error := image.save_png(output_path)
	if save_error != OK:
		push_error("SCREENSHOT_FAILED: PNG save failed with error %s" % save_error)
		quit(1)
		return
	print("SCREENSHOT_OK: %s (%s x %s)" % [output_path, image.get_width(), image.get_height()])
	quit(0)
