extends SceneTree

## Captures real rendered Godot 4 screenshots of VAREK's redesigned Main Menu,
## live Match Screen (with piece selected & valid moves), and Online Lobby.

const OUT_DIR: String = "C:/Users/feyzu/.gemini/antigravity/brain/e85e33f6-6107-40c1-aee6-146c477f7f6c/scratch/screenshots"


func _init() -> void:
	call_deferred("_capture_all")


func _capture_all() -> void:
	DirAccess.make_dir_recursive_absolute(OUT_DIR)
	root.size = Vector2i(1280, 720)

	# 1. Main Menu
	await _snap_scene("res://scenes/main_menu/main_menu.tscn", "01_main_menu.png")

	# 2. Live Match Screen (Battle Phase + piece selected + valid moves visible!)
	var match_packed: PackedScene = load("res://scenes/game/match_screen.tscn")
	var match_node: Node = match_packed.instantiate()
	var ms: Node = root.get_node_or_null("MatchSession")
	if ms != null:
		ms.call("configure_local", "rapid", 600, 5)
	root.add_child(match_node)
	await process_frame
	await process_frame
	# Apply balanced deployment and select a Crimson piece so valid targets + links glow!
	RuleEngine.apply_deployment_preset_for_both(match_node.game_state, "balanced", "balanced")
	match_node.game_state.active_player = "crimson"
	match_node.board_view.sync_from_game_state(match_node.game_state)
	match_node.input_ctrl.sync_with_game_state(match_node.game_state)
	match_node.input_ctrl.handle_cell_click(match_node.game_state, Vector2i(0, -3))
	match_node._refresh_all_ui()
	await process_frame
	await process_frame
	await process_frame
	var img_m: Image = root.get_texture().get_image()
	img_m.save_png(OUT_DIR + "/02_match_screen_selected.png")
	match_node.queue_free()
	await process_frame

	# 3. Online Lobby
	await _snap_scene("res://scenes/lobby/online_lobby.tscn", "03_online_lobby.png")

	print("SCREENSHOTS_SAVED_OK")
	quit(0)


func _snap_scene(scene_path: String, file_name: String) -> void:
	var packed: PackedScene = load(scene_path)
	var inst: Node = packed.instantiate()
	root.add_child(inst)
	for _i: int in range(4):
		await process_frame
	var img: Image = root.get_texture().get_image()
	img.save_png(OUT_DIR + "/" + file_name)
	inst.queue_free()
	await process_frame
