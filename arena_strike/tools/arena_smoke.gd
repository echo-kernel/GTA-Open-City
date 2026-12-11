extends SceneTree

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var lobby := load("res://ArenaLobby.tscn") as PackedScene
	var arena := load("res://ArenaShooter.tscn") as PackedScene
	if lobby == null or arena == null:
		push_error("ARENA_SMOKE_FAILED: lobby or match scene missing")
		quit(1)
		return
	var session_script := load("res://scripts/arena_session.gd") as Script
	var session: Node = session_script.new()
	session.name = "ArenaSession"
	root.add_child(session)
	var lobby_node := lobby.instantiate()
	root.add_child(lobby_node)
	await process_frame
	await process_frame
	var lobby_panels := lobby_node.find_children("*", "PanelContainer", true, false)
	if lobby_panels.is_empty():
		push_error("ARENA_SMOKE_FAILED: lobby UI panel was not created; children=%s" % [lobby_node.get_children().map(func(n): return n.name)])
		quit(1)
		return
	lobby_node.queue_free()
	session.set("selected_mode", "Team Battle")
	var game := arena.instantiate()
	root.add_child(game)
	await process_frame
	if game.get("player_health") == null or game.get("platforms") == null:
		push_error("ARENA_SMOKE_FAILED: arena state not initialized")
		quit(1)
		return
	if (game.get("allies") as Array).size() != 3:
		push_error("ARENA_SMOKE_FAILED: Team Battle allied squad not initialized")
		quit(1)
		return
	if (game.get("platforms") as Array).size() < 4:
		push_error("ARENA_SMOKE_FAILED: map platforms missing")
		quit(1)
		return
	print("ARENA_SMOKE_OK: lobby and arena scenes load; match state and map initialized.")
	quit(0)
