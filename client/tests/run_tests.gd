extends SceneTree

## VAREK Comprehensive Automated Test Suite (Stages 1-6: Board, Rules, Input, AI, Tutorial, Puzzles, Scenes)

var _passed: int = 0
var _failed: int = 0
var _failures: PackedStringArray = []


func _init() -> void:
	print("=== VAREK Full Automated Test Suite ===")
	call_deferred("_run_all")


func _run_all() -> void:
	_test_board_and_shared_vectors()
	_test_piece_definitions_and_localization()
	_test_deployment_and_presets()
	_test_board_input_controller_clicks()
	_test_raider_and_movement_rules()
	_test_pressure_bastion_and_simultaneous_capture()
	_test_network_nexus_line_triangle_ring()
	_test_essence_reserve_captive_and_transform()
	_test_victories_and_draws()
	_test_ai_tutorial_and_puzzles()
	_test_all_scenes_instantiate()

	print("------------------------------------------")
	print("PASSED: %d | FAILED: %d" % [_passed, _failed])
	if _failed > 0:
		for msg: String in _failures:
			push_error("FAIL: " + msg)
		quit(1)
	else:
		print("ALL VAREK GODOT TESTS PASSED.")
		quit(0)


func _assert_true(condition: bool, label: String) -> void:
	if condition:
		_passed += 1
	else:
		_failed += 1
		_failures.append(label)
		print("[FAIL] %s" % label)


func _assert_eq(actual: Variant, expected: Variant, label: String) -> void:
	if actual == expected:
		_passed += 1
	else:
		_failed += 1
		var detail: String = "%s (expected=%s, actual=%s)" % [label, str(expected), str(actual)]
		_failures.append(detail)
		print("[FAIL] %s" % detail)


func _place(st: GameState, pid: String, coord: Vector2i) -> void:
	st.pieces[pid]["zone"] = "board"
	st.pieces[pid]["coord"] = coord
	st.board_map[coord] = pid


func _test_board_and_shared_vectors() -> void:
	var board := BoardModel.new(4)
	_assert_eq(board.get_cell_count(), 61, "61 hex cells")
	_assert_eq(board.get_cells_in_zone(BoardModel.ZoneType.CENTER).size(), 1, "1 center")
	_assert_eq(board.get_cells_in_zone(BoardModel.ZoneType.SEAL).size(), 6, "6 seals")
	_assert_eq(board.get_cells_in_zone(BoardModel.ZoneType.CRIMSON_DEPLOY).size(), 11, "11 crimson deploy")
	_assert_eq(board.get_cells_in_zone(BoardModel.ZoneType.JADE_DEPLOY).size(), 11, "11 jade deploy")
	_assert_eq(board.get_cells_in_zone(BoardModel.ZoneType.NEUTRAL).size(), 32, "32 neutral")
	_assert_eq(board.get_outer_corners().size(), 6, "6 outer corners")
	var roundtrip_ok: bool = true
	for c: Vector2i in HexCoord.get_all_coords(4):
		if HexCoord.pixel_to_axial(HexCoord.axial_to_pixel(c, 42.0), 42.0) != c:
			roundtrip_ok = false
			break
	_assert_true(roundtrip_ok, "61-cell axial<->pixel roundtrip exact")


func _test_piece_definitions_and_localization() -> void:
	_assert_eq(PieceRegistry.get_all_definitions().size(), 6, "6 PieceDefinition resources")
	_assert_eq(PieceRegistry.get_total_starting_pieces_per_player(), 15, "15 starting pieces per player")
	var loc: Node = root.get_node_or_null("LocalizationManager")
	_assert_true(loc != null, "LocalizationManager active")
	if loc != null:
		loc.call("set_locale", "tr")
		_assert_eq(loc.call("translate_text", "GAME_SLOGAN"), "Güç, bağlantıdan doğar.", "TR slogan")
		loc.call("set_locale", "en")
		_assert_eq(loc.call("translate_text", "GAME_SLOGAN"), "Power Through Connection.", "EN slogan")
		loc.call("set_locale", "tr")


func _test_deployment_and_presets() -> void:
	for preset_name: String in ["balanced", "defensive", "aggressive", "network", "mobility"]:
		var st := RuleEngine.create_standard_game("crimson")
		var ok: bool = RuleEngine.apply_deployment_preset_for_both(st, preset_name, preset_name)
		_assert_true(ok, "preset '%s' deploys legally for both players" % preset_name)
		_assert_eq(st.phase, GameState.Phase.BATTLE, "preset '%s' transitions to BATTLE" % preset_name)
		_assert_eq(st.active_player, "jade", "second deployer (jade) starts BATTLE")
		_assert_eq(st.get_pieces_by_owner_and_zone("crimson", "board").size(), 7, "7 crimson deployed")
		_assert_eq(st.get_pieces_by_owner_and_zone("crimson", "reserve").size(), 8, "8 crimson in reserve")

	# Enforce min 2 Roots rule
	var st_min := RuleEngine.create_standard_game("crimson")
	var non_roots := ["crimson_bastion_01", "crimson_bastion_02", "crimson_bastion_03", "crimson_raider_01", "crimson_raider_02", "crimson_breaker_01"]
	var c_coords := [Vector2i(0, -4), Vector2i(1, -4), Vector2i(2, -4), Vector2i(3, -4), Vector2i(4, -4), Vector2i(0, -3)]
	var j_coords := [Vector2i(0, 4), Vector2i(-1, 4), Vector2i(-2, 4), Vector2i(-3, 4), Vector2i(-4, 4), Vector2i(0, 3)]
	var j_ids := ["jade_root_01", "jade_root_02", "jade_bastion_01", "jade_bastion_02", "jade_raider_01", "jade_breaker_01"]
	for i: int in range(5):
		_assert_true(bool(RuleEngine.apply_action(st_min, "crimson", {"type": "DEPLOY_INITIAL", "pieceId": non_roots[i], "target": {"q": c_coords[i].x, "r": c_coords[i].y}})["ok"]), "deploy non-root %d" % i)
		_assert_true(bool(RuleEngine.apply_action(st_min, "jade", {"type": "DEPLOY_INITIAL", "pieceId": j_ids[i], "target": {"q": j_coords[i].x, "r": j_coords[i].y}})["ok"]), "jade deploy %d" % i)
	# 6th crimson piece with 0 roots placed MUST reject non-root!
	var bad6: Dictionary = RuleEngine.validate_action(st_min, "crimson", {"type": "DEPLOY_INITIAL", "pieceId": non_roots[5], "target": {"q": c_coords[5].x, "r": c_coords[5].y}})
	_assert_eq(bad6["ok"], false, "6th non-root deployment blocked by min-2-roots rule")
	_assert_eq(bad6["code"], "MIN_ROOTS_REQUIRED", "MIN_ROOTS_REQUIRED code returned")


func _test_board_input_controller_clicks() -> void:
	var st := RuleEngine.create_standard_game("crimson")
	RuleEngine.apply_deployment_preset_for_both(st, "balanced", "balanced")
	st.active_player = "crimson"
	var ctrl := BoardInputController.new()
	ctrl.sync_with_game_state(st)

	var requested_actions: Array[Dictionary] = []
	ctrl.action_requested.connect(func(_p: String, a: Dictionary) -> void: requested_actions.append(a))

	# 1. Clicking empty cell MUST NOT show ghost valid moves!
	ctrl.handle_cell_click(st, Vector2i(0, 0))
	_assert_eq(ctrl.selected_piece_id, "", "Empty cell click leaves selection empty")
	_assert_eq(ctrl.valid_targets.size(), 0, "Empty cell click produces 0 valid target indicators")

	# 2. Clicking opponent piece MUST NOT select or move it
	ctrl.handle_cell_click(st, Vector2i(0, 4))
	_assert_eq(ctrl.selected_piece_id, "", "Opponent piece click does not select")

	# 3. Clicking friendly piece at (1,-3) selects it & populates valid targets
	ctrl.handle_cell_click(st, Vector2i(1, -3))
	_assert_true(not ctrl.selected_piece_id.is_empty(), "Friendly piece click selects piece")
	_assert_true(ctrl.valid_targets.has(Vector2i(1, -2)), "Legal neighbor (1,-2) highlighted")

	# 4. Clicking valid target immediately requests MOVE (confirm_move default OFF)
	ctrl.handle_cell_click(st, Vector2i(1, -2))
	_assert_eq(requested_actions.size(), 1, "Clicking valid target emits MOVE action")
	var apply_res: Dictionary = RuleEngine.apply_action(st, "crimson", requested_actions[0])
	_assert_true(bool(apply_res["ok"]), "Requested MOVE succeeds in RuleEngine")
	_assert_eq(st.active_player, "jade", "Turn advances to jade after move")

	# 5. Confirm-move mode stages instead of immediate execution
	ctrl.confirm_move_enabled = true
	ctrl.sync_with_game_state(st)
	requested_actions.clear()
	ctrl.handle_cell_click(st, Vector2i(-1, 3))
	ctrl.handle_cell_click(st, Vector2i(-1, 2))
	_assert_eq(ctrl.ui_state, BoardInputController.UIState.CONFIRMING_MOVE, "Confirm mode stages move")
	_assert_eq(requested_actions.size(), 0, "Confirm mode waits before executing")
	ctrl.confirm_pending_action(st)
	_assert_eq(requested_actions.size(), 1, "Confirm button executes staged move")


func _test_raider_and_movement_rules() -> void:
	var st := RuleEngine.create_standard_game("crimson")
	st.phase = GameState.Phase.BATTLE
	st.active_player = "crimson"
	_place(st, "crimson_raider_01", Vector2i(0, 0))
	_place(st, "crimson_root_01", Vector2i(1, 0)) # occupied cell
	var moves: Array[Vector2i] = RuleEngine.get_legal_moves_for_piece(st, "crimson_raider_01")
	_assert_true(not moves.has(Vector2i(1, 0)), "Raider cannot land on occupied cell")
	_assert_true(moves.has(Vector2i(2, -1)), "Raider reaches (2,-1) by turning via empty (1,-1)")
	_assert_true(not moves.has(Vector2i(2, 0)) or moves.has(Vector2i(1, -1)), "Raider uses only empty intermediate cells")
	# Block all 6 neighbors -> Raider has 0 moves (cannot jump!)
	for i: int in range(6):
		var c: Vector2i = HexCoord.DIRECTIONS[i]
		if not st.is_occupied(c):
			_place(st, "jade_root_%02d" % mini(5, i + 1), c)
	_place(st, "jade_bastion_01", Vector2i(0, 1))
	_assert_eq(RuleEngine.get_legal_moves_for_piece(st, "crimson_raider_01").size(), 0, "Completely surrounded Raider cannot jump")


func _test_pressure_bastion_and_simultaneous_capture() -> void:
	# 1. Single Breaker cannot solo capture
	var st := RuleEngine.create_standard_game("crimson")
	st.phase = GameState.Phase.BATTLE
	st.active_player = "crimson"
	_place(st, "crimson_breaker_01", Vector2i(1, 0))
	_place(st, "jade_root_01", Vector2i(0, 0))
	_assert_eq(RuleEngine.get_pressure_and_resistance(st, Vector2i(0, 0), "crimson")["will_capture"], false, "Single Breaker cannot solo capture")

	# 2. Two Roots fail against Bastion-protected Root (2 < 3)
	var st2 := RuleEngine.create_standard_game("crimson")
	st2.phase = GameState.Phase.BATTLE
	st2.active_player = "crimson"
	_place(st2, "crimson_root_01", Vector2i(1, 0))
	_place(st2, "crimson_root_02", Vector2i(-1, 0))
	_place(st2, "jade_root_01", Vector2i(0, 0))
	_place(st2, "jade_bastion_01", Vector2i(0, 1))
	_place(st2, "jade_bastion_02", Vector2i(0, -1))
	var pr2: Dictionary = RuleEngine.get_pressure_and_resistance(st2, Vector2i(0, 0), "crimson")
	_assert_eq(pr2["total_resistance"], 3, "Two Bastions DO NOT stack (resistance 2+1=3)")
	_assert_eq(pr2["will_capture"], false, "Two Roots cannot capture Bastion-protected Root")

	# 3. Breaker (2) + Root (1) = 3 captures Bastion-protected Root & awards +1 Essence
	st2.pieces["crimson_root_01"]["type"] = "breaker"
	var pr3: Dictionary = RuleEngine.get_pressure_and_resistance(st2, Vector2i(0, 0), "crimson")
	_assert_eq(pr3["will_capture"], true, "Breaker + Root captures Bastion-protected Root")

	# 4. Simultaneous capture without chaining
	var st3 := RuleEngine.create_standard_game("crimson")
	st3.phase = GameState.Phase.BATTLE
	st3.active_player = "crimson"
	_place(st3, "crimson_root_01", Vector2i(0, -2))
	_place(st3, "crimson_root_02", Vector2i(-1, 0))
	_place(st3, "crimson_root_03", Vector2i(2, -1))
	_place(st3, "jade_root_01", Vector2i(0, 0))
	_place(st3, "jade_root_02", Vector2i(1, -1))
	var mv: Dictionary = RuleEngine.apply_action(st3, "crimson", {"type": "MOVE", "pieceId": "crimson_root_01", "target": {"q": 0, "r": -1}})
	_assert_eq((mv["captured"] as Array).size(), 2, "Simultaneous double capture removes both enemy pieces")
	_assert_eq(st3.essence["crimson"], 5, "Essence increases by +2 (3 -> 5)")


func _test_network_nexus_line_triangle_ring() -> void:
	# Nexus remote bridge
	var st := RuleEngine.create_standard_game("crimson")
	st.phase = GameState.Phase.BATTLE
	_place(st, "crimson_nexus_01", Vector2i(0, -3))
	_place(st, "crimson_root_01", Vector2i(0, -1))
	NetworkGraph.recompute_all(st)
	_assert_true(st.is_piece_active("crimson_root_01"), "Nexus activates ally 2 cells away across empty cell")

	# Line 3-in-a-row endpoint bridge
	var st2 := RuleEngine.create_standard_game("crimson")
	st2.phase = GameState.Phase.BATTLE
	_place(st2, "crimson_root_01", Vector2i(0, -3))
	_place(st2, "crimson_root_02", Vector2i(0, -2))
	_place(st2, "crimson_root_03", Vector2i(0, -1))
	_place(st2, "crimson_root_04", Vector2i(0, 1)) # 1 empty cell (0,0) past line endpoint
	NetworkGraph.recompute_all(st2)
	_assert_true(st2.is_piece_active("crimson_root_04"), "Line formation bridges across 1 empty cell")

	# Ring formation ignores resistance (captures Bastion-protected Bastion)
	var st3 := TutorialCatalog.build_lesson_state(7)
	var mv: Dictionary = RuleEngine.apply_action(st3, "crimson", {"type": "MOVE", "pieceId": "crimson_root_05", "target": {"q": 0, "r": -1}})
	_assert_true((mv["captured"] as Array).has("jade_bastion_01"), "Ring formation captures protected Bastion")


func _test_essence_reserve_captive_and_transform() -> void:
	# Reserve deploy (1 Essence), Captive rescue (2/3), Captive destroy (2), Shaper Transform (2)
	var st := TutorialCatalog.build_lesson_state(9)
	st.essence["crimson"] = 6
	# Transform Root in active Shaper triangle -> Nexus (cost 2 -> 4)
	var tr_res: Dictionary = RuleEngine.apply_action(st, "crimson", {"type": "TRANSFORM", "pieceId": "crimson_root_02", "targetType": "nexus"})
	_assert_true(bool(tr_res["ok"]), "Shaper transforms Root inside active triangle")
	_assert_eq(st.pieces["crimson_root_02"]["type"], "nexus", "Transformed piece changes type to nexus")
	_assert_eq(st.essence["crimson"], 4, "Transform costs 2 Essence")

	# Essence cap at 6 & Deploy from reserve costs 1
	st.active_player = "crimson"
	var dep_res: Dictionary = RuleEngine.apply_action(st, "crimson", {"type": "DEPLOY_RESERVE", "pieceId": "crimson_root_03", "target": {"q": 2, "r": -4}})
	_assert_true(bool(dep_res["ok"]), "Deploy from reserve succeeds")
	_assert_eq(st.essence["crimson"], 3, "Reserve deploy costs 1 Essence")

	# Rescue captive Root (cost 2) & Destroy enemy captive (cost 2)
	st.pieces["crimson_root_04"]["zone"] = "captive"
	st.pieces["jade_root_02"]["zone"] = "captive"
	st.active_player = "crimson"
	st.essence["crimson"] = 5
	_assert_true(bool(RuleEngine.apply_action(st, "crimson", {"type": "RESCUE_CAPTIVE", "pieceId": "crimson_root_04", "target": {"q": 3, "r": -4}})["ok"]), "Rescue captive Root succeeds")
	_assert_eq(st.essence["crimson"], 3, "Rescue Root costs 2 Essence")
	st.active_player = "crimson"
	_assert_true(bool(RuleEngine.apply_action(st, "crimson", {"type": "DESTROY_CAPTIVE", "pieceId": "jade_root_02"})["ok"]), "Destroy enemy captive succeeds")
	_assert_eq(st.pieces["jade_root_02"]["zone"], "destroyed", "Destroyed captive permanently removed")
	_assert_eq(st.essence["crimson"], 1, "Destroy captive costs 2 Essence")


func _test_victories_and_draws() -> void:
	# 1. Seal Victory (4 seals held through 2 consecutive opponent turns while keeping active network!)
	var st := TutorialCatalog.build_lesson_state(10)
	_assert_true(bool(RuleEngine.apply_action(st, "crimson", {"type": "MOVE", "pieceId": "crimson_root_03", "target": {"q": 0, "r": -1}})["ok"]), "Crimson claims 4th Seal")
	RuleEngine.apply_action(st, "jade", {"type": "PASS"})
	_assert_eq(st.seal_hold_turns["crimson"], 1, "Seal hold increments to 1 after 1st opponent turn")
	# Move (0,-3) -> (1,-3): stays in deploy zone AND keeps adjacency to (0,-2) so all 4 seals stay ACTIVE!
	_assert_true(bool(RuleEngine.apply_action(st, "crimson", {"type": "MOVE", "pieceId": "crimson_root_01", "target": {"q": 1, "r": -3}})["ok"]), "Crimson keeps active network intact")
	RuleEngine.apply_action(st, "jade", {"type": "PASS"})
	_assert_eq(st.winner, "crimson", "Crimson wins Seal Victory after 2nd opponent turn")
	_assert_eq(st.victory_type, "seal", "Victory type is seal")

	# 1b. Breaking active network resets seal hold counter to 0!
	var st_brk := TutorialCatalog.build_lesson_state(10)
	RuleEngine.apply_action(st_brk, "crimson", {"type": "MOVE", "pieceId": "crimson_root_03", "target": {"q": 0, "r": -1}})
	RuleEngine.apply_action(st_brk, "jade", {"type": "PASS"})
	_assert_eq(st_brk.seal_hold_turns["crimson"], 1, "Seal hold is 1 before isolation")
	RuleEngine.apply_action(st_brk, "crimson", {"type": "MOVE", "pieceId": "crimson_root_01", "target": {"q": -1, "r": -3}})
	_assert_eq(st_brk.seal_hold_turns["crimson"], 0, "Isolating network resets seal hold counter to 0")

	# 2. Elimination Victory (opponent <= 4 remaining pieces)
	var st_el := RuleEngine.create_standard_game("crimson")
	st_el.phase = GameState.Phase.BATTLE
	st_el.active_player = "crimson"
	st_el.essence["crimson"] = 4
	var destroyed_cnt: int = 0
	for p: Dictionary in st_el.pieces.values():
		if str(p["owner"]) == "jade" and destroyed_cnt < 10:
			p["zone"] = "destroyed"
			destroyed_cnt += 1
	# Jade now has 5 pieces left; destroy 1 captive -> 4 -> Elimination!
	var victim_id: String = ""
	for p: Dictionary in st_el.pieces.values():
		if str(p["owner"]) == "jade" and str(p["zone"]) != "destroyed":
			p["zone"] = "captive"
			victim_id = str(p["id"])
			break
	RuleEngine.apply_action(st_el, "crimson", {"type": "DESTROY_CAPTIVE", "pieceId": victim_id})
	_assert_eq(st_el.winner, "crimson", "Elimination triggers at <= 4 opponent pieces")
	_assert_eq(st_el.victory_type, "elimination", "Victory type is elimination")

	# 3. Consecutive passes draw
	var st_dr := RuleEngine.create_standard_game("crimson")
	RuleEngine.apply_deployment_preset_for_both(st_dr, "balanced", "balanced")
	RuleEngine.apply_action(st_dr, "jade", {"type": "PASS"})
	RuleEngine.apply_action(st_dr, "crimson", {"type": "PASS"})
	_assert_eq(st_dr.winner, "draw", "Two consecutive passes end in draw")
	_assert_eq(st_dr.victory_type, "consecutive_passes", "Draw type is consecutive_passes")


func _test_ai_tutorial_and_puzzles() -> void:
	# AI produces legal actions across difficulty levels
	var st := RuleEngine.create_standard_game("crimson")
	RuleEngine.apply_deployment_preset_for_both(st, "balanced", "balanced")
	for diff: int in [1, 3, 5]:
		var act: Dictionary = VarekAI.choose_action(st, st.active_player, diff)
		var chk: Dictionary = RuleEngine.validate_action(st, st.active_player, act)
		_assert_true(bool(chk["ok"]), "AI difficulty %d returns legal action (%s)" % [diff, str(act.get("type", ""))])

	# All 12 tutorials & 3 puzzles construct valid GameStates
	_assert_eq(TutorialCatalog.get_lessons().size(), 12, "12 tutorial lessons defined")
	for i: int in range(12):
		var ts: GameState = TutorialCatalog.build_lesson_state(i)
		_assert_true(ts != null and ts.pieces.size() == 30, "Tutorial lesson %d builds valid state" % (i + 1))

	_assert_eq(PuzzleCatalog.get_puzzles().size(), 3, "3 tactical puzzles defined")
	for puz: Dictionary in PuzzleCatalog.get_puzzles():
		var ps: GameState = PuzzleCatalog.build_puzzle_state(str(puz["id"]))
		_assert_true(ps != null and ps.pieces.size() == 30, "Puzzle %s builds valid state" % str(puz["id"]))


func _test_all_scenes_instantiate() -> void:
	for path: String in [
		"res://scenes/main_menu/main_menu.tscn",
		"res://scenes/game/match_screen.tscn",
		"res://scenes/lobby/online_lobby.tscn",
		"res://scenes/game/board_sandbox.tscn",
	]:
		var packed: PackedScene = load(path)
		_assert_true(packed != null, "Scene loads: " + path)
		if packed != null:
			var inst: Node = packed.instantiate()
			root.add_child(inst)
			_assert_true(inst.is_inside_tree(), "Scene enters tree cleanly: " + path)
			inst.queue_free()
