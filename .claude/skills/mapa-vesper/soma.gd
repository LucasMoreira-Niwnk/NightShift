extends SceneTree
func _initialize() -> void: call_deferred("run")
func run() -> void:
	var out := ""
	for a in OS.get_cmdline_user_args(): if a.begins_with("--saida="): out = a.trim_prefix("--saida=")
	var game: Node3D = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	for n in [game, game.chapter, game.world]: n.set_process(false)
	game.player.set_physics_process(false)
	for i in range(6): await process_frame
	var rows := []
	for type in ["MeshInstance3D", "CollisionShape3D", "Light3D", "Label3D"]:
		for n in game.world.find_children("*", type, true, false):
			var o: Vector3 = n.global_position
			var s := Vector3.ZERO
			if n is MeshInstance3D and n.mesh != null:
				var b: AABB = n.global_transform * n.get_aabb()
				o = b.position; s = b.size
			rows.append([type, snappedf(o.x,.01), snappedf(o.y,.01), snappedf(o.z,.01), snappedf(s.x,.01), snappedf(s.y,.01), snappedf(s.z,.01), str(n.is_visible_in_tree())])
	for id in game.world.doors: rows.append(["door " + id, snappedf(game.world.doors[id].global_position.x,.01), snappedf(game.world.doors[id].global_position.z,.01), snappedf(game.world.doors[id].rotation.y,.01)])
	var f := FileAccess.open(out, FileAccess.WRITE); f.store_string(JSON.stringify(rows)); f = null
	print("SOMA_OK ", rows.size()); quit(0)
