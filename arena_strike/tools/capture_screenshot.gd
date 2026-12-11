extends SceneTree

func _initialize() -> void:
	call_deferred("_capture")

func _capture() -> void:
	var session := root.get_node_or_null("ArenaSession")
	if session == null:
		push_error("SCREENSHOT_FAILED: ArenaSession autoload is missing")
		quit(1)
		return
	var packed := load("res://ArenaShooter.tscn") as PackedScene
	if packed == null:
		push_error("SCREENSHOT_FAILED: ArenaShooter.tscn could not be loaded")
		quit(1)
		return
	var workspace := OS.get_environment("GITHUB_WORKSPACE")
	if workspace.is_empty():
		workspace = ProjectSettings.globalize_path("res://..")
	var output_dir := workspace.path_join("build").path_join("screenshots")
	var dir_error := DirAccess.make_dir_recursive_absolute(output_dir)
	if dir_error != OK and dir_error != ERR_ALREADY_EXISTS:
		push_error("SCREENSHOT_FAILED: could not create screenshot directory")
		quit(1)
		return

	var maps := ["Training Base", "Desert Fort", "Jungle Ruins", "Ice Station"]
	var captured := 0
	for map_name in maps:
		session.set("selected_map", map_name)
		session.set("selected_mode", "Team Battle")
		var game := packed.instantiate()
		root.add_child(game)
		for frame in range(90):
			await process_frame
		await RenderingServer.frame_post_draw
		var screenshot := root.get_texture().get_image()
		if screenshot.is_empty():
			push_error("SCREENSHOT_FAILED: rendered image is empty for %s" % map_name)
			game.queue_free()
			quit(1)
			return
		var file_name: String = "ArenaStrike-" + map_name.to_lower().replace(" ", "-") + ".png"
		var output_path := output_dir.path_join(file_name)
		var save_error := screenshot.save_png(output_path)
		if save_error != OK:
			push_error("SCREENSHOT_FAILED: PNG save failed for %s (error %s)" % [map_name, save_error])
			game.queue_free()
			quit(1)
			return
		print("SCREENSHOT_OK: %s (%s x %s)" % [output_path, screenshot.get_width(), screenshot.get_height()])
		captured += 1
		game.queue_free()
		await process_frame
	if captured != maps.size():
		push_error("SCREENSHOT_FAILED: expected %s screenshots, captured %s" % [maps.size(), captured])
		quit(1)
		return
	print("SCREENSHOT_BATCH_OK: captured %s arena screenshots" % captured)
	quit(0)
