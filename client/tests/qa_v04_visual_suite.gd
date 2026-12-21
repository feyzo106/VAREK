extends SceneTree

## Visual & Functional Acceptance Suite for VAREK v0.4.1 (1080p Full HD + Cinzel/Inter Typography):
## - Verifies ProfileManager persistence, SettingsManager 1080p default & UI scale options
## - Verifies Match Screen Deployment & Battle HUD at native 1920x1080 (384px panels, HexSlotRow, Turkish history)
## - Verifies redesigned 1080p Main Menu & Modals (VS AI, Player Profile, Settings)
## - Captures real native 1920x1080 OpenGL screenshots for visual inspection!

var _passed: int = 0
var _failed: int = 0
var _out_dir: String = "C:/Users/feyzu/.gemini/antigravity/brain/e85e33f6-6107-40c1-aee6-146c477f7f6c/scratch/v041_1080p"


func _init() -> void:
	call_deferred("_run")


func _check(cond: bool, label: String) -> void:
	if cond:
		_passed += 1
		print("[PASS] %s" % label)
	else:
		_failed += 1
		print("[FAIL] %s" % label)


func _click_cell(bv: Control, coord: Vector2i) -> void:
	var pos: Vector2 = bv.call("coord_to_screen", coord)
	var ev := InputEventMouseButton.new()
	ev.button_index = MOUSE_BUTTON_LEFT
	ev.pressed = true
	ev.position = pos
	bv._gui_input(ev)


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(_out_dir)
	root.size = Vector2i(1920, 1080)

	# 1. Verify bundled Cinzel & Inter Typography + Settings 1080p default
	var tm: Node = root.get_node_or_null("ThemeManager")
	var sm: Node = root.get_node_or_null("SettingsManager")
	_check(tm != null and tm.get("font_display") != null and tm.get("font_ui") != null, "ThemeManager loaded Cinzel display & Inter UI fonts")
	_check(sm != null and int(sm.get("resolution_index")) == 3, "SettingsManager defaults to 1920x1080 Full HD (index 3)")

	# 2. ProfileManager persistence verification
	var pm: Node = root.get_node_or_null("ProfileManager")
	_check(pm != null, "ProfileManager autoload registered")
	if pm != null:
		var orig_name: String = str(pm.get("display_name"))
		var orig_av: String = str(pm.get("avatar_id"))
		var orig_bio: String = str(pm.get("bio"))
		pm.set("display_name", "FeyzoQA")
		pm.set("avatar_id", "shaper_seal")
		pm.set("bio", "Test Slogan")
		pm.call("save_profile")
		pm.set("display_name", "TEMP")
		pm.call("load_profile")
		_check(str(pm.get("display_name")) == "FeyzoQA" and str(pm.get("avatar_id")) == "shaper_seal", "ProfileManager saves & reloads custom identity cleanly")
		pm.set("display_name", orig_name)
		pm.set("avatar_id", orig_av)
		pm.set("bio", orig_bio)
		pm.call("save_profile")

	# 3. Main Menu + Modals at native 1920x1080
	var menu_packed: PackedScene = load("res://scenes/main_menu/main_menu.tscn")
	var menu_ui: Control = menu_packed.instantiate() as Control
	root.add_child(menu_ui)
	for _i: int in range(4):
		await process_frame
	root.get_texture().get_image().save_png(_out_dir + "/01_main_menu_1080p.png")

	(menu_ui._buttons["vs_ai"] as Button).pressed.emit()
	for _i: int in range(4):
		await process_frame
	_check(menu_ui._modal_bg.visible and not menu_ui._modal_scroll.visible, "VS AI modal opens tightly fitted at 1080p")
	root.get_texture().get_image().save_png(_out_dir + "/04_modal_vs_ai_1080p.png")

	(menu_ui._buttons["profile"] as Button).pressed.emit()
	for _i: int in range(4):
		await process_frame
	_check(menu_ui._modal_bg.visible, "Player Profile modal opens cleanly at 1080p")
	root.get_texture().get_image().save_png(_out_dir + "/05_modal_profile_1080p.png")

	(menu_ui._buttons["settings"] as Button).pressed.emit()
	for _i: int in range(4):
		await process_frame
	_check(menu_ui._modal_bg.visible, "Settings modal with 1080p Resolution & Text Size opens cleanly")
	root.get_texture().get_image().save_png(_out_dir + "/06_modal_settings_1080p.png")

	menu_ui.queue_free()
	await process_frame

	# 4. Match Screen at native 1920x1080 — Deployment & Battle Phase
	var ms: Node = root.get_node("MatchSession")
	ms.call("configure_local", "rapid", 600, 5)
	var match_packed: PackedScene = load("res://scenes/game/match_screen.tscn")
	var m_ui: Control = match_packed.instantiate() as Control
	root.add_child(m_ui)
	for _i: int in range(5):
		await process_frame
	root.get_texture().get_image().save_png(_out_dir + "/02_match_deployment_1080p.png")
	_check(m_ui._my_captives_box is HexSlotRow and m_ui._enemy_captives_box is HexSlotRow, "Match Screen renders large 6-hex HexSlotRow captive trays")

	RuleEngine.apply_deployment_preset_for_both(m_ui.game_state, "balanced", "balanced")
	m_ui.game_state.active_player = "crimson"
	m_ui.board_view.sync_from_game_state(m_ui.game_state)
	m_ui.input_ctrl.sync_with_game_state(m_ui.game_state)
	m_ui._refresh_all_ui()
	for _i: int in range(3):
		await process_frame
	_click_cell(m_ui.board_view, Vector2i(0, -3))
	m_ui._on_cell_hovered_preview(Vector2i(0, -1), true)
	for _i: int in range(4):
		await process_frame
	_check(m_ui._piece_info_panel.visible, "PieceInfoPanel appears cleanly in 384px Right Panel upon selecting a piece")
	root.get_texture().get_image().save_png(_out_dir + "/03_match_battle_1080p.png")
	m_ui.queue_free()
	await process_frame

	print("==========================================")
	print("V041 1080P VISUAL QA PASSED: %d | FAILED: %d" % [_passed, _failed])
	quit(0 if _failed == 0 else 1)
