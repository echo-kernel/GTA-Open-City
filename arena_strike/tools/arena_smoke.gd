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
	var session: Node = root.get_node("ArenaSession")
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
	var bot_actor: Dictionary = {"pos": Vector2(800, 300), "vel": Vector2(0, 400)}
	game.call("_move_bot_actor", bot_actor, 0.5)
	var bot_position: Vector2 = bot_actor["pos"]
	if bot_position.y > 350.0:
		push_error("ARENA_SMOKE_FAILED: bot fell through a raised platform")
		quit(1)
		return
	game.queue_free()
	await process_frame
	session.set("selected_mode", "VIP Escort")
	var vip_game := arena.instantiate()
	root.add_child(vip_game)
	await process_frame
	var vip_allies: Array = vip_game.get("allies")
	if vip_allies.size() != 3 or str(vip_allies[0].get("role", "")) != "VIP":
		push_error("ARENA_SMOKE_FAILED: VIP Escort squad role not initialized")
		quit(1)
		return
	vip_game.queue_free()
	await process_frame
	session.set("selected_mode", "Plant the Bomb")
	var bomb_game := arena.instantiate()
	root.add_child(bomb_game)
	await process_frame
	bomb_game.set("player_pos", Vector2(2035, 608))
	bomb_game.call("_objective_button", true)
	if not bool(bomb_game.get("bomb_planted")):
		push_error("ARENA_SMOKE_FAILED: Plant the Bomb objective did not arm at the site")
		quit(1)
		return
	print("ARENA_SMOKE_OK: lobby, Team Battle, platform collision, VIP Escort and Plant the Bomb initialize.")
	quit(0)
