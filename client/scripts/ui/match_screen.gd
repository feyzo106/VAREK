extends Control

## VAREK Match Screen — High-fidelity visual match to Reference Image 1.
## Preserves 100% of Local, VS AI, Authoritative Online, 29-Lesson Tutorial Academy, and Puzzle systems
## while matching the exact Obsidian Dark + Metallic Gold unified side panels, gradient header strips,
## 6-hexagonal captive slots, floating gold-framed hex board, and thin gold top/bottom dividers.

var game_state: GameState
var input_ctrl: BoardInputController = BoardInputController.new()
var board_view: HexBoardView

var clocks: Dictionary = {"crimson": 600.0, "jade": 600.0}
var clock_enabled: bool = false
var _ai_busy: bool = false
var _last_error_msg: String = ""
var _debug_visible: bool = false
var _match_captures: int = 0
var _match_transforms: int = 0

# Top bar
var _top_mode_lbl: Label
var _top_net_lbl: Label

# Left unified gold-bordered panel (Image 1)
var _left_hdr_panel: PanelContainer
var _left_name_lbl: Label
var _left_badge_panel: PanelContainer
var _left_badge_lbl: Label
var _left_clock_lbl: Label
var _left_essence_pill_lbl: Label
var _left_deploy_box: VBoxContainer
var _left_deploy_lbl: Label
var _left_deploy_bar: ProgressBar
var _preset_box: HBoxContainer
var _preset_buttons: Dictionary = {}
var _active_preset: String = "balanced"
var _reserve_grid: GridContainer
var _my_captives_box: HexSlotRow
var _enemy_captives_box: HexSlotRow
var _transform_panel: VBoxContainer
var _transform_buttons_box: HBoxContainer

# Right unified gold-bordered panel (Image 1)
var _right_hdr_panel: PanelContainer
var _right_name_lbl: Label
var _right_badge_panel: PanelContainer
var _right_badge_lbl: Label
var _right_clock_lbl: Label
var _victory_crimson_lbl: Label
var _victory_jade_lbl: Label
var _victory_conv_lbl: Label
var _piece_info_panel: PieceInfoPanel
var _history_list: VBoxContainer
var _chat_panel: VBoxContainer
var _chat_log: RichTextLabel
var _chat_input: LineEdit

# Bottom bar
var _bottom_phase_lbl: Label
var _bottom_feedback_lbl: Label
var _hover_preview_lbl: Label
var _btn_confirm: Button
var _btn_cancel: Button
var _btn_pass: Button
var _btn_draw: Button
var _btn_resign: Button
var _btn_restart: Button

var _tooltip_panel: PanelContainer
var _tooltip_label: Label
var _debug_panel: PanelContainer
var _debug_label: Label

# Modals
var _victory_overlay: ColorRect
var _victory_title: Label
var _victory_desc: Label
var _leave_overlay: ColorRect
var _draw_offer_overlay: ColorRect
var _draw_offer_lbl: Label

# Tutorial Overlay
var _tutorial_panel: PanelContainer
var _tut_header_lbl: Label
var _tut_step_bar: ProgressBar
var _tut_brief_lbl: Label
var _tut_prompt_lbl: Label
var _tut_math_lbl: Label
var _tut_hint_lbl: Label
var _tut_guidance_opt: OptionButton
var _tut_hint_btn: Button
var _tut_prev_btn: Button
var _tut_retry_btn: Button
var _tut_next_btn: Button
var _tut_ack_btn: Button

var _cur_lesson: Dictionary = {}
var _cur_step_idx: int = 0
var _cur_step_completed: bool = false
var _hint_level: int = 0
var _guidance_intensity: int = 0
var _active_puzzle: Dictionary = {}


func _ready() -> void:
	_build_ui()
	_connect_controller()
	_init_match_from_session()
	LocalizationManager.locale_changed.connect(func(_l: String) -> void: _refresh_all_ui())
	SettingsManager.settings_changed.connect(_on_settings_changed)
	if NetworkClient != null:
		NetworkClient.game_state_updated.connect(_on_online_state_updated)
		NetworkClient.clocks_updated.connect(_on_online_clocks_updated)
		NetworkClient.move_rejected.connect(_on_online_move_rejected)
		NetworkClient.chat_received.connect(_on_online_chat_received)
		NetworkClient.draw_offered.connect(_on_online_draw_offered)
		NetworkClient.draw_rejected.connect(_on_online_draw_rejected)
		NetworkClient.match_ended.connect(_on_online_match_ended)
		NetworkClient.match_started.connect(_on_online_rematch_started)
		NetworkClient.connection_changed.connect(_on_online_connection_changed)
		NetworkClient.opponent_disconnected.connect(_on_opponent_disconnected)
		NetworkClient.opponent_reconnected.connect(_on_opponent_reconnected)
		NetworkClient.reconnecting_tick.connect(_on_reconnecting_tick)


func _exit_tree() -> void:
	_ai_busy = false
	if NetworkClient != null:
		for pair: Array in [
			[NetworkClient.game_state_updated, _on_online_state_updated],
			[NetworkClient.clocks_updated, _on_online_clocks_updated],
			[NetworkClient.move_rejected, _on_online_move_rejected],
			[NetworkClient.chat_received, _on_online_chat_received],
			[NetworkClient.draw_offered, _on_online_draw_offered],
			[NetworkClient.draw_rejected, _on_online_draw_rejected],
			[NetworkClient.match_ended, _on_online_match_ended],
			[NetworkClient.match_started, _on_online_rematch_started],
			[NetworkClient.connection_changed, _on_online_connection_changed],
			[NetworkClient.opponent_disconnected, _on_opponent_disconnected],
			[NetworkClient.opponent_reconnected, _on_opponent_reconnected],
			[NetworkClient.reconnecting_tick, _on_reconnecting_tick],
		]:
			var s: Signal = pair[0]
			var cb: Callable = pair[1]
			if s.is_connected(cb):
				s.disconnect(cb)


func _on_settings_changed() -> void:
	input_ctrl.confirm_move_enabled = SettingsManager.confirm_move
	_refresh_all_ui()


func _process(delta: float) -> void:
	if clock_enabled and game_state != null and game_state.phase == GameState.Phase.BATTLE:
		var ap: String = game_state.active_player
		clocks[ap] = maxf(0.0, float(clocks[ap]) - delta)
		_refresh_clocks()
		if float(clocks[ap]) <= 0.0 and MatchSession.mode != MatchSession.Mode.ONLINE:
			game_state.phase = GameState.Phase.ENDED
			game_state.winner = GameState.opponent_of(ap)
			game_state.victory_type = "timeout"
			_on_game_ended()

	if _debug_visible:
		_update_debug_overlay()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey:
		var ke := event as InputEventKey
		if ke.pressed and not ke.echo and ke.keycode == KEY_F3:
			_debug_visible = not _debug_visible
			_debug_panel.visible = _debug_visible
			get_viewport().set_input_as_handled()


func _connect_controller() -> void:
	input_ctrl.confirm_move_enabled = SettingsManager.confirm_move
	input_ctrl.selection_changed.connect(_on_selection_changed)
	input_ctrl.action_requested.connect(_on_action_requested)
	input_ctrl.feedback_emitted.connect(_on_feedback_emitted)
	input_ctrl.state_changed.connect(func(_s: BoardInputController.UIState) -> void: _refresh_action_buttons())

	board_view.cell_clicked.connect(func(c: Vector2i) -> void:
		if MatchSession.mode == MatchSession.Mode.TUTORIAL and _handle_tutorial_pre_click(c):
			return
		input_ctrl.handle_cell_click(game_state, c)
		_check_tutorial_selection_hook(c)
	)
	board_view.cancel_requested.connect(func() -> void:
		input_ctrl.clear_selection(true)
		board_view.set_pending_target(HexBoardView.INVALID_COORD)
		_hover_preview_lbl.text = ""
		AudioManager.play_ui("ui_click")
	)
	board_view.cell_hovered.connect(_on_cell_hovered_preview)
	board_view.piece_hovered.connect(_on_piece_hovered)

	_my_captives_box.slot_clicked.connect(func(pid: String) -> void:
		input_ctrl.select_offboard_piece(game_state, pid, "RESCUE_CAPTIVE")
	)
	_enemy_captives_box.slot_clicked.connect(func(pid: String) -> void:
		var actor: String = game_state.active_player if MatchSession.mode == MatchSession.Mode.LOCAL else MatchSession.player_color
		_on_action_requested(actor, {"type": "DESTROY_CAPTIVE", "pieceId": pid})
	)


func _init_match_from_session() -> void:
	_ai_busy = false
	_match_captures = 0
	_match_transforms = 0
	_victory_overlay.visible = false
	_draw_offer_overlay.visible = false
	_tutorial_panel.visible = false
	_chat_panel.visible = false
	board_view.clear_tutorial_guides()
	clock_enabled = MatchSession.initial_seconds > 0
	clocks = {"crimson": float(MatchSession.initial_seconds), "jade": float(MatchSession.initial_seconds)}

	match MatchSession.mode:
		MatchSession.Mode.LOCAL:
			game_state = RuleEngine.create_standard_game("crimson")
			input_ctrl.local_controlled_players = PackedStringArray(["crimson", "jade"])
		MatchSession.Mode.VS_AI:
			game_state = RuleEngine.create_standard_game("crimson")
			input_ctrl.local_controlled_players = PackedStringArray([MatchSession.player_color])
		MatchSession.Mode.ONLINE:
			if not MatchSession.online_initial_state.is_empty():
				game_state = GameState.from_dict(MatchSession.online_initial_state)
			else:
				game_state = RuleEngine.create_standard_game("crimson")
			input_ctrl.local_controlled_players = PackedStringArray([MatchSession.player_color])
			_chat_panel.visible = true
			if NetworkClient != null:
				NetworkClient.send_match_loaded(MatchSession.online_match_id)
		MatchSession.Mode.TUTORIAL:
			_start_tutorial_lesson(MatchSession.tutorial_lesson_id)
		MatchSession.Mode.PUZZLE:
			_load_puzzle_scenario(MatchSession.puzzle_id)

	input_ctrl.sync_with_game_state(game_state)
	board_view.sync_from_game_state(game_state)
	AudioManager.play_sfx("match_start")
	_refresh_all_ui()
	_maybe_trigger_ai()


func _on_selection_changed(piece_id: String, targets: Array[Vector2i]) -> void:
	board_view.set_valid_moves(targets)
	board_view.set_pending_target(HexBoardView.INVALID_COORD)
	_hover_preview_lbl.text = ""
	if piece_id.is_empty():
		board_view.set_selected_coord(HexBoardView.INVALID_COORD)
		_transform_panel.visible = false
		_piece_info_panel.visible = false
	else:
		AudioManager.play_sfx("piece_select")
		var p: Dictionary = game_state.pieces.get(piece_id, {})
		if str(p.get("zone", "")) == "board":
			board_view.set_selected_coord(p["coord"])
		else:
			board_view.set_selected_coord(HexBoardView.INVALID_COORD)
		_piece_info_panel.visible = true
		_piece_info_panel.show_piece(game_state, p)
		_update_transform_panel(piece_id)
	_refresh_action_buttons()


func _on_cell_hovered_preview(coord: Vector2i, valid: bool) -> void:
	if not valid or input_ctrl.selected_piece_id.is_empty() or not input_ctrl.valid_targets.has(coord):
		_hover_preview_lbl.text = ""
		return
	if MatchSession.mode == MatchSession.Mode.ONLINE and MatchSession.time_control_id == "ranked":
		_hover_preview_lbl.text = ""
		return
	var sim: GameState = game_state.clone()
	var act := {"type": input_ctrl.selected_mode, "pieceId": input_ctrl.selected_piece_id, "target": {"q": coord.x, "r": coord.y}}
	var res: Dictionary = RuleEngine.apply_action(sim, game_state.active_player, act)
	if not bool(res["ok"]):
		_hover_preview_lbl.text = ""
		return
	var notes: PackedStringArray = []
	var caps: Array = res.get("captured", [])
	if not caps.is_empty():
		notes.append("✕ %d taş ele geçirir (+%d Öz)" % [caps.size(), caps.size()])
	notes.append("● Aktif ağda" if sim.is_piece_active(input_ctrl.selected_piece_id) else "○ İzole kalır")
	if HexCoord.is_seal(coord):
		notes.append("◈ Mühür hücresi")
	elif HexCoord.is_center(coord):
		notes.append("◎ Merkez hücresi")
	_hover_preview_lbl.text = "Hamle Önizleme (%d,%d): %s" % [coord.x, coord.y, " • ".join(notes)]


func _on_action_requested(player: String, action: Dictionary) -> void:
	if MatchSession.mode == MatchSession.Mode.ONLINE:
		if NetworkClient != null and NetworkClient.is_connected_ws():
			NetworkClient.send_move(MatchSession.online_match_id, game_state.state_version, action)
			_set_feedback("FEEDBACK_WAITING_SERVER", false)
		else:
			_set_feedback("FEEDBACK_SERVER_UNREACHABLE", true)
		return

	var moved_pid: String = str(action.get("pieceId", ""))
	var from_c: Vector2i = GameState.INVALID_COORD
	if str(action.get("type", "")) == "MOVE" and game_state.pieces.has(moved_pid):
		from_c = game_state.pieces[moved_pid]["coord"]

	var pre_captured_coords: Dictionary = {}
	for pid: String in game_state.pieces.keys():
		if str(game_state.pieces[pid]["zone"]) == "board":
			pre_captured_coords[pid] = {"coord": game_state.pieces[pid]["coord"], "owner": game_state.pieces[pid]["owner"]}

	var result: Dictionary = RuleEngine.apply_action(game_state, player, action)
	if not bool(result["ok"]):
		_last_error_msg = str(result.get("code", "ERR"))
		_set_feedback(str(result.get("message_key", "FEEDBACK_INVALID_ACTION")), true)
		AudioManager.play_sfx("error")
		return

	if clock_enabled and MatchSession.increment_seconds > 0 and game_state.phase == GameState.Phase.BATTLE:
		clocks[player] = float(clocks[player]) + float(MatchSession.increment_seconds)

	board_view.sync_from_game_state(game_state)
	var at: String = str(action["type"])
	if at == "MOVE" and from_c != GameState.INVALID_COORD:
		var t: Dictionary = action["target"]
		board_view.animate_piece_move(moved_pid, from_c, Vector2i(int(t["q"]), int(t["r"])))
		AudioManager.play_sfx("piece_move")
	elif at == "DEPLOY_INITIAL" or at == "DEPLOY_RESERVE" or at == "RESCUE_CAPTIVE":
		AudioManager.play_sfx("piece_deploy")
	elif at == "TRANSFORM":
		_match_transforms += 1
		AudioManager.play_sfx("seal_activate")

	var captured: Array = result.get("captured", [])
	if not captured.is_empty():
		_match_captures += captured.size()
		AudioManager.play_sfx("piece_capture")
		for cap_id: Variant in captured:
			var info: Dictionary = pre_captured_coords.get(str(cap_id), {})
			if info.has("coord"):
				board_view.animate_capture_burst(info["coord"], str(info["owner"]))

	if MatchSession.mode == MatchSession.Mode.LOCAL and SettingsManager.auto_rotate_board:
		board_view.set_rotation_degrees_smooth(180.0 if game_state.active_player == "jade" else 0.0)

	if MatchSession.mode == MatchSession.Mode.TUTORIAL:
		_check_tutorial_action_hook(player, action, result)
	elif MatchSession.mode == MatchSession.Mode.PUZZLE:
		_check_puzzle_completion(action, result)

	input_ctrl.sync_with_game_state(game_state)
	_refresh_all_ui()

	if game_state.phase == GameState.Phase.ENDED:
		_on_game_ended()
	else:
		_maybe_trigger_ai()


func _maybe_trigger_ai() -> void:
	var is_ai_turn: bool = (MatchSession.mode == MatchSession.Mode.VS_AI and game_state.active_player != MatchSession.player_color)
	var is_guided_ai: bool = (MatchSession.mode == MatchSession.Mode.TUTORIAL and bool(_cur_lesson.get("is_guided_match", false)) and game_state.active_player != "crimson")
	if not (is_ai_turn or is_guided_ai):
		return
	if game_state.phase == GameState.Phase.ENDED or _ai_busy:
		return

	_ai_busy = true
	input_ctrl.sync_with_game_state(game_state, true, false)
	_set_feedback("FEEDBACK_AI_THINKING", false)

	var state_copy: GameState = game_state.clone()
	var ai_player: String = game_state.active_player
	var diff: int = MatchSession.ai_difficulty if MatchSession.mode == MatchSession.Mode.VS_AI else int(_cur_lesson.get("ai_level", 1))
	WorkerThreadPool.add_task(func() -> void:
		var chosen: Dictionary = VarekAI.choose_action(state_copy, ai_player, diff)
		call_deferred("_apply_ai_result", ai_player, chosen)
	)


func _apply_ai_result(ai_player: String, chosen_action: Dictionary) -> void:
	if not is_inside_tree():
		return
	_ai_busy = false
	if game_state.phase == GameState.Phase.ENDED or game_state.active_player != ai_player:
		input_ctrl.sync_with_game_state(game_state)
		return
	await get_tree().create_timer(0.25).timeout
	if not is_inside_tree() or game_state.phase == GameState.Phase.ENDED:
		return
	_on_action_requested(ai_player, chosen_action)


func _on_game_ended() -> void:
	input_ctrl.sync_with_game_state(game_state)
	if MatchSession.mode == MatchSession.Mode.TUTORIAL and not _cur_lesson.is_empty():
		TutorialProgressManager.mark_completed(str(_cur_lesson["id"]))
	var w: String = game_state.winner
	if w == "draw":
		_victory_title.text = LocalizationManager.translate_text("RESULT_DRAW")
		AudioManager.play_sfx("seal_activate")
	else:
		var winner_name: String = LocalizationManager.translate_text("PLAYER_CRIMSON" if w == "crimson" else "PLAYER_JADE")
		_victory_title.text = LocalizationManager.translate_text("RESULT_WINNER", {"player": winner_name})
		var is_local_win: bool = (MatchSession.mode == MatchSession.Mode.LOCAL) or (w == MatchSession.player_color)
		AudioManager.play_sfx("victory" if is_local_win else "defeat")

	_victory_desc.text = "%s\nTur: %d" % [
		LocalizationManager.translate_text("VICTORY_TYPE_" + game_state.victory_type.to_upper()),
		game_state.turn_number,
	]
	_victory_overlay.visible = true

	MatchSession.record_completed_match({
		"mode": MatchSession.mode,
		"winner": w,
		"victory_type": game_state.victory_type,
		"turns": game_state.turn_number,
		"timestamp": Time.get_datetime_string_from_system(),
	})
	var pm: Node = get_node_or_null("/root/ProfileManager")
	if pm != null and MatchSession.mode != MatchSession.Mode.TUTORIAL and MatchSession.mode != MatchSession.Mode.PUZZLE:
		var did_win: bool = (w == MatchSession.player_color) or (MatchSession.mode == MatchSession.Mode.LOCAL and w != "draw")
		pm.call("record_match_result", did_win, w == "draw", game_state.victory_type, _match_captures, _match_transforms)


# ==================== ONLINE EVENT HANDLERS ====================

func _on_online_state_updated(state_dict: Dictionary) -> void:
	if MatchSession.mode != MatchSession.Mode.ONLINE:
		return
	game_state = GameState.from_dict(state_dict)
	board_view.sync_from_game_state(game_state)
	input_ctrl.sync_with_game_state(game_state)
	AudioManager.play_sfx("piece_move")
	_refresh_all_ui()
	if NetworkClient != null:
		NetworkClient.send_verify_hash(MatchSession.online_match_id, game_state.last_state_hash)
	if game_state.phase == GameState.Phase.ENDED:
		_on_game_ended()


func _on_online_clocks_updated(clocks_ms: Dictionary) -> void:
	if MatchSession.mode != MatchSession.Mode.ONLINE:
		return
	var c_ms: int = int(clocks_ms.get("crimson", 0))
	var j_ms: int = int(clocks_ms.get("jade", 0))
	clock_enabled = c_ms > 0 or j_ms > 0
	clocks["crimson"] = float(c_ms) / 1000.0
	clocks["jade"] = float(j_ms) / 1000.0
	_refresh_clocks()


func _on_online_draw_offered(from_name: String) -> void:
	_draw_offer_lbl.text = "%s beraberlik teklif etti. Kabul ediyor musun?" % from_name
	_draw_offer_overlay.visible = true


func _on_online_draw_rejected() -> void:
	_bottom_feedback_lbl.text = "Rakibin beraberlik teklifini reddetti."
	_bottom_feedback_lbl.add_theme_color_override("font_color", VarekColors.TEXT_SECONDARY)


func _on_online_rematch_started(_mid: String, _rc: String, _col: String, _opp: String, _st: Dictionary) -> void:
	if MatchSession.mode == MatchSession.Mode.ONLINE:
		_init_match_from_session()


func _on_online_move_rejected(reason: String) -> void:
	_last_error_msg = reason
	_set_feedback("FEEDBACK_MOVE_REJECTED", true)
	AudioManager.play_sfx("error")
	input_ctrl.sync_with_game_state(game_state)


func _on_online_chat_received(sender: String, msg: String) -> void:
	if _chat_log != null:
		_chat_log.append_text("[color=#C6A66B]%s:[/color] %s\n" % [sender, msg])


func _on_online_match_ended(winner: String, vtype: String) -> void:
	if MatchSession.mode != MatchSession.Mode.ONLINE:
		return
	game_state.phase = GameState.Phase.ENDED
	game_state.winner = winner
	game_state.victory_type = vtype
	_on_game_ended()


func _on_online_connection_changed(connected: bool) -> void:
	if MatchSession.mode != MatchSession.Mode.ONLINE:
		return
	input_ctrl.sync_with_game_state(game_state, false, not connected)
	_set_feedback("FEEDBACK_RECONNECTED" if connected else "FEEDBACK_RECONNECTING", not connected)
	_refresh_all_ui()


func _on_opponent_disconnected(grace_sec: int) -> void:
	_bottom_feedback_lbl.text = "%s (%d sn bekleniyor)" % [LocalizationManager.translate_text("FEEDBACK_OPP_DISCONNECTED"), grace_sec]
	_bottom_feedback_lbl.add_theme_color_override("font_color", VarekColors.DANGER)


func _on_opponent_reconnected(opp_name: String) -> void:
	_bottom_feedback_lbl.text = "✓ %s maça yeniden bağlandı!" % opp_name
	_bottom_feedback_lbl.add_theme_color_override("font_color", VarekColors.VALID_MOVE)


func _on_reconnecting_tick(sec_left: int) -> void:
	if MatchSession.mode != MatchSession.Mode.ONLINE:
		return
	_bottom_feedback_lbl.text = "Sunucu bağlantısı koptu — otomatik yeniden bağlanılıyor (%d sn kaldı)..." % sec_left
	_bottom_feedback_lbl.add_theme_color_override("font_color", VarekColors.DANGER)


# ==================== TUTORIAL & PUZZLE ENGINE ====================

func _start_tutorial_lesson(lesson_id: String) -> void:
	_cur_lesson = TutorialCurriculum.get_lesson_by_id(lesson_id)
	_cur_step_idx = 0
	_guidance_intensity = int(_cur_lesson.get("default_guidance", 0))
	_tut_guidance_opt.selected = _guidance_intensity
	_tut_guidance_opt.visible = bool(_cur_lesson.get("is_guided_match", false))
	game_state = TutorialCurriculum.build_state_for_lesson(lesson_id)
	input_ctrl.local_controlled_players = PackedStringArray(["crimson"])
	_tutorial_panel.visible = true
	_load_tutorial_step(0, false)


func _load_tutorial_step(step_idx: int, force_reload_state: bool = false) -> void:
	var steps: Array = _cur_lesson.get("steps", [])
	_cur_step_idx = clampi(step_idx, 0, maxi(0, steps.size() - 1))
	var step: Dictionary = steps[_cur_step_idx]
	_cur_step_completed = false
	_hint_level = 0
	_tut_hint_lbl.text = ""
	_tut_hint_lbl.visible = false

	if force_reload_state or step.has("reload_sub"):
		game_state = TutorialCurriculum.build_state_for_lesson(str(_cur_lesson["id"]), str(step.get("reload_sub", "")))
		board_view.sync_from_game_state(game_state)
		input_ctrl.sync_with_game_state(game_state)
	elif bool(step.get("keep_turn", false)):
		game_state.active_player = "crimson"
		input_ctrl.sync_with_game_state(game_state)

	_tut_header_lbl.text = "%s  •  Adım %d / %d" % [str(_cur_lesson["title_tr"]), _cur_step_idx + 1, steps.size()]
	_tut_step_bar.max_value = float(maxi(1, steps.size()))
	_tut_step_bar.value = float(_cur_step_idx + 1)

	var brief: String = str(_cur_lesson.get("piece_brief", ""))
	_tut_brief_lbl.text = brief
	_tut_brief_lbl.visible = not brief.is_empty()

	_tut_prompt_lbl.text = str(step.get("prompt_tr", ""))
	var math_txt: String = str(step.get("math_card", ""))
	_tut_math_lbl.text = math_txt
	_tut_math_lbl.visible = not math_txt.is_empty()

	var sp: Array[Vector2i] = []
	for c: Variant in step.get("spotlight", []):
		sp.append(c as Vector2i)
	var hl: Array[Vector2i] = []
	for c: Variant in step.get("highlight", []):
		hl.append(c as Vector2i)
	var plines: Array[Dictionary] = []
	for pair: Variant in step.get("pressure_lines", []):
		var arr: Array = pair
		plines.append({"from": arr[0], "to": arr[1]})
	board_view.set_highlight_coords(hl)
	board_view.set_tutorial_guides(sp, {}, plines)

	var req: String = str(step.get("req", "acknowledge"))
	_tut_ack_btn.visible = (req == "acknowledge" or req == "play_match")
	_tut_ack_btn.text = "Eğitimi Tamamla ✓" if _cur_step_idx >= steps.size() - 1 else "Anladım — Devam →"
	_tut_next_btn.visible = (req != "acknowledge" and req != "play_match")
	_tut_next_btn.disabled = true
	_tut_prev_btn.disabled = (_cur_step_idx <= 0)
	_refresh_all_ui()


func _advance_tutorial_hint() -> void:
	var steps: Array = _cur_lesson.get("steps", [])
	if _cur_step_idx >= steps.size():
		return
	var step: Dictionary = steps[_cur_step_idx]
	_hint_level = mini(3, _hint_level + 1)
	AudioManager.play_ui("ui_click")

	_tut_hint_lbl.text = "İpucu (%d/3): %s" % [_hint_level, str(step.get("hint1_tr", "Vurgulanan taşı seçip hedef hücreye tıkla."))]
	_tut_hint_lbl.visible = true

	if _hint_level >= 2:
		var hl: Array[Vector2i] = []
		if step.has("from"):
			hl.append(step["from"] as Vector2i)
		if step.has("target"):
			hl.append(step["target"] as Vector2i)
		if step.has("arrow"):
			var ar: Array = step["arrow"]
			hl.append(ar[0] as Vector2i)
			hl.append(ar[1] as Vector2i)
		if not hl.is_empty():
			board_view.set_highlight_coords(hl)

	if _hint_level >= 3 and step.has("arrow"):
		var ar: Array = step["arrow"]
		board_view.set_tutorial_guides(board_view.spotlight_coords, {"from": ar[0], "to": ar[1]}, board_view.pressure_demo_lines)


func _handle_tutorial_pre_click(coord: Vector2i) -> bool:
	var steps: Array = _cur_lesson.get("steps", [])
	if _cur_step_idx >= steps.size():
		return false
	var step: Dictionary = steps[_cur_step_idx]
	if str(step.get("req", "")) == "click_coord":
		if coord == step.get("target", GameState.INVALID_COORD):
			_mark_tutorial_step_success()
		else:
			_show_tutorial_constructive_fail(str(step.get("fail_tr", "Vurgulanan hedef hücreye tıkla.")))
		return true
	return false


func _check_tutorial_selection_hook(clicked_coord: Vector2i) -> void:
	if MatchSession.mode != MatchSession.Mode.TUTORIAL:
		return
	var steps: Array = _cur_lesson.get("steps", [])
	if _cur_step_idx >= steps.size():
		return
	var step: Dictionary = steps[_cur_step_idx]
	if str(step.get("req", "")) == "select_coord":
		if clicked_coord == step.get("target", GameState.INVALID_COORD) and not input_ctrl.selected_piece_id.is_empty():
			_mark_tutorial_step_success()
		else:
			_show_tutorial_constructive_fail(str(step.get("fail_tr", "Taşı seçmek için doğrudan kendi taşına tıkla.")))


func _check_tutorial_action_hook(actor: String, action: Dictionary, result: Dictionary) -> void:
	if actor != "crimson":
		return
	var steps: Array = _cur_lesson.get("steps", [])
	if _cur_step_idx >= steps.size():
		return
	var step: Dictionary = steps[_cur_step_idx]
	var req: String = str(step.get("req", ""))

	if req == "play_match":
		if _guidance_intensity <= 1 and game_state.phase == GameState.Phase.BATTLE:
			var c_seals: int = 0
			for sc: Vector2i in HexCoord.DIRECTIONS:
				if str(game_state.seal_owners.get(sc, "")) == "crimson":
					c_seals += 1
			if c_seals >= 2:
				_tut_hint_lbl.text = "Rehber: %d mühür kontrolündesin — 4 mühre ulaşıp 2 tur korursan Mühür Zaferi kazanırsın!" % c_seals
				_tut_hint_lbl.visible = true
		return

	var ok: bool = false
	var at: String = str(action.get("type", ""))
	match req:
		"any_move":
			ok = (at == "MOVE")
		"move_to":
			var t: Dictionary = action.get("target", {})
			ok = (at == "MOVE" and Vector2i(int(t.get("q", 999)), int(t.get("r", 999))) == step.get("target", GameState.INVALID_COORD))
		"capture":
			ok = not (result.get("captured", []) as Array).is_empty()
		"deploy_reserve":
			ok = (at == "DEPLOY_RESERVE")
		"rescue_captive":
			ok = (at == "RESCUE_CAPTIVE")
		"destroy_captive":
			ok = (at == "DESTROY_CAPTIVE")
		"transform":
			ok = (at == "TRANSFORM")
		"win":
			ok = (game_state.winner == "crimson")

	if ok:
		if bool(step.get("ai_reply", false)):
			var ai_act: Dictionary = VarekAI.choose_action(game_state, "jade", 1)
			RuleEngine.apply_action(game_state, "jade", ai_act)
			board_view.sync_from_game_state(game_state)
		else:
			game_state.active_player = "crimson"
		_mark_tutorial_step_success()
	else:
		_show_tutorial_constructive_fail(str(step.get("fail_tr", "Beklenen görev henüz tamamlanmadı — 'İpucu Al' veya 'Tekrar' kullanabilirsin.")))
		game_state.active_player = "crimson"


func _mark_tutorial_step_success() -> void:
	_cur_step_completed = true
	_tut_next_btn.disabled = false
	_tut_hint_lbl.text = "✓ Başarılı! Sağdaki 'Sonraki Adım →' butonuna bas."
	_tut_hint_lbl.add_theme_color_override("font_color", VarekColors.VALID_MOVE)
	_tut_hint_lbl.visible = true
	AudioManager.play_sfx("essence_gain")


func _show_tutorial_constructive_fail(explanation: String) -> void:
	_tut_hint_lbl.text = "Neden olmadı? " + explanation
	_tut_hint_lbl.add_theme_color_override("font_color", VarekColors.DANGER)
	_tut_hint_lbl.visible = true
	AudioManager.play_sfx("error")


func _go_next_tutorial_step() -> void:
	var steps: Array = _cur_lesson.get("steps", [])
	if _cur_step_idx + 1 < steps.size():
		_load_tutorial_step(_cur_step_idx + 1, false)
	else:
		TutorialProgressManager.mark_completed(str(_cur_lesson["id"]))
		AudioManager.play_sfx("victory")
		_victory_title.text = "Eğitim Tamamlandı ✓"
		_victory_desc.text = "%s başarıyla bitirildi ve ilerlemen kaydedildi!" % str(_cur_lesson["title_tr"])
		_victory_overlay.visible = true


func _load_puzzle_scenario(pid: String) -> void:
	_active_puzzle = PuzzleCatalog.get_puzzle(pid)
	game_state = PuzzleCatalog.build_puzzle_state(pid)
	input_ctrl.local_controlled_players = PackedStringArray(["crimson"])
	_tutorial_panel.visible = true
	_tut_header_lbl.text = str(_active_puzzle.get("title", "Bulmaca"))
	_tut_prompt_lbl.text = str(_active_puzzle.get("objective", ""))
	_tut_step_bar.visible = false
	_tut_brief_lbl.visible = false
	_tut_math_lbl.visible = false
	_tut_guidance_opt.visible = false
	_tut_prev_btn.visible = false
	_tut_next_btn.visible = false
	_tut_ack_btn.visible = false


func _check_puzzle_completion(action: Dictionary, result: Dictionary) -> void:
	var goal: String = str(_active_puzzle.get("goal", "capture"))
	var solved: bool = false
	if goal == "capture":
		solved = not (result.get("captured", []) as Array).is_empty()
	elif goal == "transform":
		solved = str(action.get("type", "")) == "TRANSFORM"
	elif goal == "elimination":
		solved = game_state.winner == "crimson"
	if solved:
		AudioManager.play_sfx("victory")
		_victory_title.text = LocalizationManager.translate_text("FEEDBACK_PUZZLE_SOLVED")
		_victory_desc.text = str(_active_puzzle.get("title", ""))
		_victory_overlay.visible = true


# ==================== UI REFRESH (IMAGE 1 EXACT STYLING) ====================

func _refresh_all_ui() -> void:
	if game_state == null:
		return
	var ap: String = game_state.active_player
	var ap_name: String = LocalizationManager.translate_text("PLAYER_CRIMSON" if ap == "crimson" else "PLAYER_JADE")

	var mode_keys: PackedStringArray = ["MENU_LOCAL", "MENU_VS_AI", "MENU_PLAY_FRIENDS", "MENU_TUTORIAL", "MENU_PUZZLES"]
	_top_mode_lbl.text = "VAREK  •  %s" % LocalizationManager.translate_text(mode_keys[int(MatchSession.mode)])
	if MatchSession.mode == MatchSession.Mode.ONLINE:
		var ping_ms: int = NetworkClient.ping_ms if NetworkClient != null else 0
		var conn_txt: String = "● Çevrimiçi" if (NetworkClient != null and NetworkClient.is_connected_ws()) else "○ Bağlantı Kesildi"
		_top_net_lbl.text = "%s | Oda: %s | %d ms" % [conn_txt, MatchSession.online_room_code, ping_ms]
	else:
		_top_net_lbl.text = LocalizationManager.translate_text("STATUS_OFFLINE")

	var left_side: String = ap if MatchSession.mode == MatchSession.Mode.LOCAL else MatchSession.player_color
	var right_side: String = GameState.opponent_of(left_side)

	# Style Left & Right Gradient Headers dynamically matching active color (Crimson red / Jade teal!)
	_apply_header_gradient(_left_hdr_panel, left_side)
	_apply_header_gradient(_right_hdr_panel, right_side)

	var l_name: String = LocalizationManager.translate_text("PLAYER_CRIMSON" if left_side == "crimson" else "PLAYER_JADE")
	var r_name: String = LocalizationManager.translate_text("PLAYER_CRIMSON" if right_side == "crimson" else "PLAYER_JADE")
	if MatchSession.mode == MatchSession.Mode.VS_AI and right_side != MatchSession.player_color:
		r_name += " (AI)"
	elif MatchSession.mode == MatchSession.Mode.ONLINE and not MatchSession.online_opponent_name.is_empty():
		r_name = MatchSession.online_opponent_name

	_left_name_lbl.text = l_name
	_left_name_lbl.add_theme_color_override("font_color", Color("#E07474") if left_side == "crimson" else Color("#5EC2AD"))
	_right_name_lbl.text = r_name
	_right_name_lbl.add_theme_color_override("font_color", Color("#E07474") if right_side == "crimson" else Color("#5EC2AD"))

	# Badges matching Image 1: Left shows "Sıra Sende" crimson/jade pill when active, Right shows "Öz: 3 / 6" gold pill!
	if ap == left_side:
		_left_badge_lbl.text = LocalizationManager.translate_text("TAG_YOUR_TURN")
		_left_badge_panel.add_theme_stylebox_override("panel", _make_pill_style(
			Color("#3D171C") if left_side == "crimson" else Color("#153B34"),
			VarekColors.PLAYER_CRIMSON if left_side == "crimson" else VarekColors.PLAYER_JADE
		))
		_left_badge_lbl.add_theme_color_override("font_color", Color("#F2C2C2") if left_side == "crimson" else Color("#BCEEE2"))
	else:
		_left_badge_lbl.text = "Öz: %d / 6" % int(game_state.essence[left_side])
		_left_badge_panel.add_theme_stylebox_override("panel", _make_pill_style(Color("#252015"), Color("#B89656")))
		_left_badge_lbl.add_theme_color_override("font_color", Color("#E8CA8C"))

	_left_essence_pill_lbl.text = "Öz: %d / 6" % int(game_state.essence[left_side])

	_right_badge_lbl.text = "Öz: %d / 6" % int(game_state.essence[right_side])
	_right_badge_panel.add_theme_stylebox_override("panel", _make_pill_style(Color("#252015"), Color("#B89656")))
	_right_badge_lbl.add_theme_color_override("font_color", Color("#E8CA8C"))

	_refresh_clocks()

	# Deployment progress bar + preset strip
	var in_deploy: bool = game_state.phase == GameState.Phase.DEPLOYMENT
	_left_deploy_box.visible = in_deploy
	_preset_box.visible = in_deploy and game_state.turn_number == 0 and MatchSession.mode != MatchSession.Mode.ONLINE
	if in_deploy:
		var dep_cnt: int = int(game_state.deployment_counts[left_side])
		_left_deploy_lbl.text = "Başlangıç Yerleştirmesi: %d / 7" % dep_cnt
		_left_deploy_bar.value = float(dep_cnt)

	_rebuild_trays(left_side, right_side)

	# Right panel Zafer İlerlemesi (matching Image 1 exact format with colored diamonds!)
	var c_seals: int = 0
	var j_seals: int = 0
	for sc: Vector2i in HexCoord.DIRECTIONS:
		var o: String = str(game_state.seal_owners.get(sc, ""))
		if o == "crimson":
			c_seals += 1
		elif o == "jade":
			j_seals += 1
	_victory_crimson_lbl.text = "◆  Kızıl: %d/4 Mühür (%d/2) | Taş: %d" % [c_seals, int(game_state.seal_hold_turns["crimson"]), game_state.count_remaining_pieces("crimson")]
	_victory_jade_lbl.text = "◆  Yeşim: %d/4 Mühür (%d/2) | Taş: %d" % [j_seals, int(game_state.seal_hold_turns["jade"]), game_state.count_remaining_pieces("jade")]

	var center_occ: Dictionary = game_state.get_piece_at(HexCoord.CENTER)
	var center_txt: String = "Boş"
	if not center_occ.is_empty():
		center_txt = "Kızıl" if str(center_occ["owner"]) == "crimson" else "Yeşim"
	_victory_conv_lbl.text = "◎  Merkez: %s  •  Aktif Ağ Bağlantısı" % center_txt

	# Right panel Hamle Geçmişi (clean Turkish action names + crisp 15px typography!)
	for ch: Node in _history_list.get_children():
		ch.queue_free()
	var action_tr: Dictionary = {
		"DEPLOY_INITIAL": "Yerleşim",
		"DEPLOY_RESERVE": "Rezerv",
		"MOVE": "Hareket",
		"RESCUE_CAPTIVE": "Kurtarma",
		"DESTROY_CAPTIVE": "Yok Etme",
		"TRANSFORM": "Dönüşüm",
		"PASS": "Pas",
		"RESIGN": "Teslim",
	}
	var start_i: int = maxi(0, game_state.move_history.size() - 24)
	for i: int in range(start_i, game_state.move_history.size()):
		var mh: Dictionary = game_state.move_history[i]
		var pl: String = str(mh.get("player", ""))
		var act: Dictionary = mh.get("action", {})
		var pid: String = str(act.get("pieceId", ""))
		var sym: String = "●"
		if game_state.pieces.has(pid):
			var d: PieceDefinition = PieceRegistry.get_definition(str(game_state.pieces[pid]["type"]))
			if d != null:
				sym = d.symbol
		var coord_txt: String = ""
		if mh.has("from") and mh.has("to"):
			coord_txt = " (%d,%d)→(%d,%d)" % [int(mh["from"]["q"]), int(mh["from"]["r"]), int(mh["to"]["q"]), int(mh["to"]["r"])]
		elif mh.has("to"):
			coord_txt = " →(%d,%d)" % [int(mh["to"]["q"]), int(mh["to"]["r"])]
		var caps: Array = mh.get("captured", [])
		var cap_txt: String = " [✕%d]" % caps.size() if not caps.is_empty() else ""
		var raw_t: String = str(act.get("type", ""))
		var label_t: String = str(action_tr.get(raw_t, raw_t))
		var row := Label.new()
		row.add_theme_font_size_override("font_size", 15)
		row.add_theme_color_override("font_color", Color("#E98E8E") if pl == "crimson" else Color("#72D0BC"))
		row.text = "#%d  %s %s%s%s" % [i + 1, sym, label_t, coord_txt, cap_txt]
		_history_list.add_child(row)

	# Bottom bar phase & turn
	var phase_key: String = "PHASE_DEPLOYMENT" if in_deploy else ("PHASE_ENDED" if game_state.phase == GameState.Phase.ENDED else "PHASE_BATTLE")
	_bottom_phase_lbl.text = "%s  •  %s: %s  •  Tur %d" % [
		LocalizationManager.translate_text(phase_key),
		LocalizationManager.translate_text("LABEL_TURN"),
		ap_name,
		game_state.turn_number,
	]
	_refresh_action_buttons()


func _refresh_clocks() -> void:
	if game_state == null:
		return
	var left_side: String = game_state.active_player if MatchSession.mode == MatchSession.Mode.LOCAL else MatchSession.player_color
	var right_side: String = GameState.opponent_of(left_side)
	_left_clock_lbl.text = _fmt_time(float(clocks[left_side])) if clock_enabled else "10:00" if MatchSession.initial_seconds > 0 else "∞"
	_right_clock_lbl.text = _fmt_time(float(clocks[right_side])) if clock_enabled else "10:00" if MatchSession.initial_seconds > 0 else "∞"
	_left_clock_lbl.add_theme_color_override("font_color", VarekColors.DANGER if (clock_enabled and float(clocks[left_side]) < 30.0) else Color("#F0EFEA"))
	_right_clock_lbl.add_theme_color_override("font_color", VarekColors.DANGER if (clock_enabled and float(clocks[right_side]) < 30.0) else Color("#F0EFEA"))


func _fmt_time(sec: float) -> String:
	var total: int = maxi(0, int(ceilf(sec)))
	return "%02d:%02d" % [total / 60, total % 60]


func _rebuild_trays(left_side: String, right_side: String) -> void:
	for c: Node in _reserve_grid.get_children():
		c.queue_free()
	var reserve_list: Array[Dictionary] = game_state.get_pieces_by_owner_and_zone(left_side, "reserve")
	var grouped: Dictionary = {}
	for p: Dictionary in reserve_list:
		var pt: String = str(p["type"])
		if not grouped.has(pt):
			grouped[pt] = []
		(grouped[pt] as Array).append(str(p["id"]))

	for pt: String in RuleEngine.PIECE_ORDER:
		if not grouped.has(pt):
			continue
		var ids: Array = grouped[pt]
		var def: PieceDefinition = PieceRegistry.get_definition(pt)
		var btn := Button.new()
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.custom_minimum_size = Vector2(0, 46)
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.text = "%s  %s ×%d" % [def.symbol if def != null else "", LocalizationManager.translate_text(def.name_key if def != null else pt), ids.size()]
		ThemeManager.apply_bold_font(btn, 16)
		var first_id: String = str(ids[0])
		var deploy_mode: String = "DEPLOY_INITIAL" if game_state.phase == GameState.Phase.DEPLOYMENT else "DEPLOY_RESERVE"
		var is_sel: bool = (input_ctrl.selected_piece_id == first_id)
		btn.add_theme_stylebox_override("normal", _make_card_btn_style(Color("#1A202B") if is_sel else Color("#151A22"), VarekColors.GOLD_ACCENT if is_sel else Color("#2F3644")))
		btn.add_theme_stylebox_override("hover", _make_card_btn_style(Color("#1E2532"), VarekColors.GOLD_ACCENT))
		btn.add_theme_color_override("font_color", VarekColors.SELECTED_PIECE if is_sel else Color("#E5E4DF"))
		btn.pressed.connect(func() -> void:
			input_ctrl.select_offboard_piece(game_state, first_id, deploy_mode)
			_piece_info_panel.visible = true
			_piece_info_panel.show_piece(game_state, game_state.pieces[first_id])
			_rebuild_trays(left_side, right_side)
		)
		_reserve_grid.add_child(btn)

	# 6-Hexagonal Captive Trays (Image 1 exact design!)
	_my_captives_box.set_pieces(game_state.get_pieces_by_owner_and_zone(left_side, "captive"))
	_enemy_captives_box.set_pieces(game_state.get_pieces_by_owner_and_zone(right_side, "captive"))


func _update_transform_panel(piece_id: String) -> void:
	for c: Node in _transform_buttons_box.get_children():
		c.queue_free()
	if game_state.phase != GameState.Phase.BATTLE or not FormationDetector.can_transform_root(game_state, game_state.active_player, piece_id):
		_transform_panel.visible = false
		return
	_transform_panel.visible = true
	for tt: String in RuleEngine.TRANSFORM_TARGETS:
		var def: PieceDefinition = PieceRegistry.get_definition(tt)
		var btn := Button.new()
		btn.text = "%s %s" % [def.symbol if def != null else "", LocalizationManager.translate_text(def.name_key if def != null else tt)]
		btn.disabled = not bool(RuleEngine.validate_action(game_state, game_state.active_player, {"type": "TRANSFORM", "pieceId": piece_id, "targetType": tt})["ok"])
		btn.pressed.connect(func() -> void:
			_on_action_requested(game_state.active_player, {"type": "TRANSFORM", "pieceId": piece_id, "targetType": tt})
		)
		_transform_buttons_box.add_child(btn)


func _on_piece_hovered(piece: Dictionary, screen_pos: Vector2) -> void:
	if piece.is_empty():
		_tooltip_panel.visible = false
		return
	var def: PieceDefinition = PieceRegistry.get_definition(str(piece.get("type", "")))
	if def == null:
		_tooltip_panel.visible = false
		return
	_tooltip_label.text = "%s %s | Hareket:%d Baskı:%d Direnç:%d\n%s" % [
		def.symbol,
		LocalizationManager.translate_text(def.name_key),
		def.move_range,
		def.pressure,
		def.base_resistance,
		LocalizationManager.translate_text(def.description_key),
	]
	_tooltip_panel.position = screen_pos + Vector2(18, 18)
	_tooltip_panel.visible = true


func _on_feedback_emitted(key: String, is_err: bool) -> void:
	_set_feedback(key, is_err)


func _set_feedback(key: String, is_err: bool) -> void:
	_bottom_feedback_lbl.text = LocalizationManager.translate_text(key)
	_bottom_feedback_lbl.add_theme_color_override("font_color", VarekColors.DANGER if is_err else VarekColors.GOLD_ACCENT)


func _refresh_action_buttons() -> void:
	if _btn_confirm == null:
		return
	_btn_confirm.visible = input_ctrl.confirm_move_enabled
	_btn_confirm.disabled = input_ctrl.ui_state != BoardInputController.UIState.CONFIRMING_MOVE
	_btn_cancel.disabled = input_ctrl.selected_piece_id.is_empty()
	_btn_pass.disabled = game_state == null or game_state.phase != GameState.Phase.BATTLE or _ai_busy
	_btn_resign.disabled = game_state == null or game_state.phase == GameState.Phase.ENDED
	_btn_restart.visible = MatchSession.mode != MatchSession.Mode.ONLINE


func _update_debug_overlay() -> void:
	var sel_p: Dictionary = game_state.pieces.get(input_ctrl.selected_piece_id, {})
	_debug_label.text = "FPS:%d | UI:%d | Turn:%s | Phase:%s | Hover:%s | Sel:%s (%s) | Targets:%d | Ver:%d | Hash:%s" % [
		Engine.get_frames_per_second(),
		int(input_ctrl.ui_state),
		game_state.active_player,
		game_state.phase_to_string(),
		str(board_view.hovered_coord),
		input_ctrl.selected_piece_id,
		str(sel_p.get("type", "-")),
		input_ctrl.valid_targets.size(),
		game_state.state_version,
		game_state.last_state_hash.substr(0, 10),
	]


# ==================== STYLE HELPERS (IMAGE 1 EXACT PALETTE) ====================

func _make_gold_bordered_side_panel() -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color("#11151C")
	sb.border_color = Color("#B59457")
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(10)
	sb.set_content_margin_all(1)
	return sb


func _apply_header_gradient(panel: PanelContainer, owner: String) -> void:
	var grad := Gradient.new()
	grad.offsets = PackedFloat32Array([0.0, 1.0])
	if owner == "crimson":
		grad.colors = PackedColorArray([Color("#4B1C21"), Color("#18151A")])
	else:
		grad.colors = PackedColorArray([Color("#174038"), Color("#14191F")])
	var tex := GradientTexture2D.new()
	tex.gradient = grad
	tex.width = 280
	tex.height = 52
	tex.fill_from = Vector2(0, 0.5)
	tex.fill_to = Vector2(1, 0.5)
	var sb := StyleBoxTexture.new()
	sb.texture = tex
	sb.content_margin_left = 16.0
	sb.content_margin_right = 14.0
	sb.content_margin_top = 12.0
	sb.content_margin_bottom = 12.0
	panel.add_theme_stylebox_override("panel", sb)


func _make_pill_style(bg_col: Color, border_col: Color) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg_col
	sb.border_color = border_col
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(6)
	sb.content_margin_left = 10.0
	sb.content_margin_right = 10.0
	sb.content_margin_top = 4.0
	sb.content_margin_bottom = 4.0
	return sb


func _make_card_btn_style(bg_col: Color, border_col: Color, radius: int = 6) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg_col
	sb.border_color = border_col
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = 10.0
	sb.content_margin_right = 10.0
	sb.content_margin_top = 6.0
	sb.content_margin_bottom = 6.0
	return sb


func _make_inner_box_style() -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color("#151A22")
	sb.border_color = Color("#2F3644")
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(8)
	sb.set_content_margin_all(10)
	return sb


func _make_gold_hairline() -> ColorRect:
	var line := ColorRect.new()
	line.custom_minimum_size = Vector2(0, 1)
	line.color = Color(VarekColors.GOLD_ACCENT.r, VarekColors.GOLD_ACCENT.g, VarekColors.GOLD_ACCENT.b, 0.48)
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return line


# ==================== BUILD IMAGE-1 EXACT LAYOUT ====================

func _build_ui() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	# Obsidian honeycomb background (matching Main Menu & Image 1!)
	var bg := HexBackground.new()
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	var root_vbox := VBoxContainer.new()
	root_vbox.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root_vbox.add_theme_constant_override("separation", 0)
	add_child(root_vbox)

	# 1. TOP BAR + GOLD HAIRLINE SEPARATOR
	var top_margin := MarginContainer.new()
	top_margin.add_theme_constant_override("margin_left", 20)
	top_margin.add_theme_constant_override("margin_right", 20)
	top_margin.add_theme_constant_override("margin_top", 8)
	top_margin.add_theme_constant_override("margin_bottom", 8)
	root_vbox.add_child(top_margin)

	var top_bar := HBoxContainer.new()
	top_bar.add_theme_constant_override("separation", 10)
	top_margin.add_child(top_bar)

	var logo_mini := TextureRect.new()
	logo_mini.custom_minimum_size = Vector2(36, 36)
	logo_mini.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	logo_mini.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	var icon_res: Resource = load("res://assets/icons/varek_icon.svg")
	if icon_res is Texture2D:
		logo_mini.texture = icon_res as Texture2D
	top_bar.add_child(logo_mini)

	_top_mode_lbl = Label.new()
	ThemeManager.apply_display_font(_top_mode_lbl, 24)
	_top_mode_lbl.add_theme_color_override("font_color", Color("#E8CA8C"))
	_top_mode_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_bar.add_child(_top_mode_lbl)

	_top_net_lbl = Label.new()
	_top_net_lbl.add_theme_font_size_override("font_size", 16)
	_top_net_lbl.add_theme_color_override("font_color", Color("#AEB4C2"))
	top_bar.add_child(_top_net_lbl)

	for pair: Array in [["↺", -60.0], ["↻", 60.0]]:
		var rb := Button.new()
		rb.custom_minimum_size = Vector2(42, 38)
		rb.text = str(pair[0])
		ThemeManager.apply_bold_font(rb, 18)
		rb.add_theme_stylebox_override("normal", _make_card_btn_style(Color("#151921"), Color("#7B6743"), 6))
		rb.add_theme_stylebox_override("hover", _make_card_btn_style(Color("#1F2530"), Color("#E2C282"), 6))
		rb.add_theme_color_override("font_color", Color("#E2C282"))
		var deg: float = float(pair[1])
		rb.pressed.connect(func() -> void: board_view.rotate_board(deg))
		top_bar.add_child(rb)

	var btn_reset_v := Button.new()
	btn_reset_v.custom_minimum_size = Vector2(42, 38)
	btn_reset_v.text = "◎"
	ThemeManager.apply_bold_font(btn_reset_v, 18)
	btn_reset_v.add_theme_stylebox_override("normal", _make_card_btn_style(Color("#151921"), Color("#7B6743"), 6))
	btn_reset_v.add_theme_stylebox_override("hover", _make_card_btn_style(Color("#1F2530"), Color("#E2C282"), 6))
	btn_reset_v.add_theme_color_override("font_color", Color("#E2C282"))
	btn_reset_v.pressed.connect(func() -> void: board_view.reset_view())
	top_bar.add_child(btn_reset_v)

	var btn_lang := Button.new()
	btn_lang.custom_minimum_size = Vector2(78, 38)
	btn_lang.text = "TR/EN"
	ThemeManager.apply_bold_font(btn_lang, 15)
	btn_lang.add_theme_stylebox_override("normal", _make_card_btn_style(Color("#151921"), Color("#3C4352"), 6))
	btn_lang.add_theme_stylebox_override("hover", _make_card_btn_style(Color("#1F2530"), Color("#C6A66B"), 6))
	btn_lang.pressed.connect(func() -> void: LocalizationManager.toggle_locale())
	top_bar.add_child(btn_lang)

	var btn_leave := Button.new()
	btn_leave.custom_minimum_size = Vector2(86, 38)
	btn_leave.text = "Menü"
	ThemeManager.apply_bold_font(btn_leave, 16)
	btn_leave.add_theme_stylebox_override("normal", _make_card_btn_style(Color("#151921"), Color("#7B6743"), 6))
	btn_leave.add_theme_stylebox_override("hover", _make_card_btn_style(Color("#1F2530"), Color("#E2C282"), 6))
	btn_leave.pressed.connect(func() -> void:
		if MatchSession.mode == MatchSession.Mode.TUTORIAL:
			SceneRouter.go_to_scene(SceneRouter.TUTORIAL_HUB_SCENE)
		else:
			_leave_overlay.visible = true
	)
	top_bar.add_child(btn_leave)

	root_vbox.add_child(_make_gold_hairline())

	# 2. OPTIONAL TUTORIAL PANEL
	var tut_margin := MarginContainer.new()
	tut_margin.add_theme_constant_override("margin_left", 18)
	tut_margin.add_theme_constant_override("margin_right", 18)
	tut_margin.add_theme_constant_override("margin_top", 8)
	root_vbox.add_child(tut_margin)

	_tutorial_panel = PanelContainer.new()
	_tutorial_panel.visible = false
	_tutorial_panel.add_theme_stylebox_override("panel", ThemeManager.create_panel_style(Color("#131720"), VarekColors.GOLD_ACCENT, 8, 1))
	tut_margin.add_child(_tutorial_panel)
	var tv := VBoxContainer.new()
	tv.add_theme_constant_override("separation", 6)
	_tutorial_panel.add_child(tv)

	var th := HBoxContainer.new()
	th.add_theme_constant_override("separation", 10)
	tv.add_child(th)
	_tut_header_lbl = Label.new()
	ThemeManager.apply_display_font(_tut_header_lbl, 21)
	_tut_header_lbl.add_theme_color_override("font_color", Color("#E8CA8C"))
	_tut_header_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	th.add_child(_tut_header_lbl)

	_tut_guidance_opt = OptionButton.new()
	_tut_guidance_opt.visible = false
	for gl: String in ["Tam Rehberlik", "Önemli İpuçları", "İstediğimde Yardım", "Yardımsız"]:
		_tut_guidance_opt.add_item(gl)
	_tut_guidance_opt.item_selected.connect(func(idx: int) -> void: _guidance_intensity = idx)
	th.add_child(_tut_guidance_opt)

	_tut_step_bar = ProgressBar.new()
	_tut_step_bar.custom_minimum_size = Vector2(150, 14)
	_tut_step_bar.show_percentage = false
	th.add_child(_tut_step_bar)

	_tut_hint_btn = Button.new(); _tut_hint_btn.text = "İpucu Al"; _tut_hint_btn.pressed.connect(_advance_tutorial_hint); th.add_child(_tut_hint_btn)
	_tut_prev_btn = Button.new(); _tut_prev_btn.text = "← Önceki"; _tut_prev_btn.pressed.connect(func() -> void: _load_tutorial_step(_cur_step_idx - 1, true)); th.add_child(_tut_prev_btn)
	_tut_retry_btn = Button.new(); _tut_retry_btn.text = "↺ Tekrar"; _tut_retry_btn.pressed.connect(func() -> void: _load_tutorial_step(_cur_step_idx, true)); th.add_child(_tut_retry_btn)
	_tut_ack_btn = Button.new(); _tut_ack_btn.text = "Anladım — Devam →"; _tut_ack_btn.pressed.connect(_go_next_tutorial_step); th.add_child(_tut_ack_btn)
	_tut_next_btn = Button.new(); _tut_next_btn.text = "Sonraki Adım →"; _tut_next_btn.pressed.connect(_go_next_tutorial_step); th.add_child(_tut_next_btn)

	_tut_brief_lbl = Label.new(); _tut_brief_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; _tut_brief_lbl.add_theme_font_size_override("font_size", 15); _tut_brief_lbl.add_theme_color_override("font_color", Color("#AEB4C2")); tv.add_child(_tut_brief_lbl)
	_tut_prompt_lbl = Label.new(); _tut_prompt_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; _tut_prompt_lbl.add_theme_font_size_override("font_size", 18); tv.add_child(_tut_prompt_lbl)
	_tut_math_lbl = Label.new(); _tut_math_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; ThemeManager.apply_bold_font(_tut_math_lbl, 16); _tut_math_lbl.add_theme_color_override("font_color", Color("#E5CC96")); tv.add_child(_tut_math_lbl)
	_tut_hint_lbl = Label.new(); _tut_hint_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; ThemeManager.apply_bold_font(_tut_hint_lbl, 16); _tut_hint_lbl.add_theme_color_override("font_color", VarekColors.VALID_MOVE); tv.add_child(_tut_hint_lbl)

	# 3. MAIN BODY (Unified Gold-Bordered Left Panel | Floating Gold Hex Board | Unified Gold-Bordered Right Panel)
	var body_margin := MarginContainer.new()
	body_margin.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body_margin.add_theme_constant_override("margin_left", 18)
	body_margin.add_theme_constant_override("margin_right", 18)
	body_margin.add_theme_constant_override("margin_top", 12)
	body_margin.add_theme_constant_override("margin_bottom", 12)
	root_vbox.add_child(body_margin)

	var body := HBoxContainer.new()
	body.add_theme_constant_override("separation", 18)
	body_margin.add_child(body)

	# --- LEFT UNIFIED GOLD-BORDERED PANEL (SPACIOUS 1080P PROPORTIONS) ---
	var left_panel := PanelContainer.new()
	left_panel.custom_minimum_size = Vector2(384, 0)
	left_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left_panel.clip_contents = true
	left_panel.add_theme_stylebox_override("panel", _make_gold_bordered_side_panel())
	body.add_child(left_panel)

	var left_outer_v := VBoxContainer.new()
	left_outer_v.add_theme_constant_override("separation", 0)
	left_panel.add_child(left_outer_v)

	# Left Gradient Header Strip ("Kızıl" + "Sıra Sende" pill)
	_left_hdr_panel = PanelContainer.new()
	left_outer_v.add_child(_left_hdr_panel)
	var lh := HBoxContainer.new()
	_left_hdr_panel.add_child(lh)
	_left_name_lbl = Label.new()
	ThemeManager.apply_display_font(_left_name_lbl, 27)
	_left_name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lh.add_child(_left_name_lbl)
	_left_badge_panel = PanelContainer.new()
	_left_badge_panel.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	lh.add_child(_left_badge_panel)
	_left_badge_lbl = Label.new()
	ThemeManager.apply_bold_font(_left_badge_lbl, 15)
	_left_badge_panel.add_child(_left_badge_lbl)
	left_outer_v.add_child(_make_gold_hairline())

	var left_scroll := ScrollContainer.new()
	left_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left_outer_v.add_child(left_scroll)

	var left_pad := MarginContainer.new()
	left_pad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_pad.add_theme_constant_override("margin_left", 18)
	left_pad.add_theme_constant_override("margin_right", 18)
	left_pad.add_theme_constant_override("margin_top", 14)
	left_pad.add_theme_constant_override("margin_bottom", 16)
	left_scroll.add_child(left_pad)

	var left_v := VBoxContainer.new()
	left_v.add_theme_constant_override("separation", 14)
	left_pad.add_child(left_v)

	# Clock + Essence pill
	var clk_h := HBoxContainer.new()
	left_v.add_child(clk_h)
	_left_clock_lbl = Label.new()
	ThemeManager.apply_bold_font(_left_clock_lbl, 40)
	_left_clock_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	clk_h.add_child(_left_clock_lbl)
	var lp_pill := PanelContainer.new()
	lp_pill.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	lp_pill.add_theme_stylebox_override("panel", _make_pill_style(Color("#241F14"), Color("#B89656")))
	clk_h.add_child(lp_pill)
	_left_essence_pill_lbl = Label.new()
	ThemeManager.apply_bold_font(_left_essence_pill_lbl, 16)
	_left_essence_pill_lbl.add_theme_color_override("font_color", Color("#F0D396"))
	lp_pill.add_child(_left_essence_pill_lbl)

	# Deployment progress + gold progress bar
	_left_deploy_box = VBoxContainer.new()
	_left_deploy_box.add_theme_constant_override("separation", 8)
	left_v.add_child(_left_deploy_box)
	_left_deploy_lbl = Label.new()
	ThemeManager.apply_bold_font(_left_deploy_lbl, 16)
	_left_deploy_lbl.add_theme_color_override("font_color", Color("#E6E4DE"))
	_left_deploy_box.add_child(_left_deploy_lbl)

	_left_deploy_bar = ProgressBar.new()
	_left_deploy_bar.max_value = 7.0
	_left_deploy_bar.show_percentage = false
	_left_deploy_bar.custom_minimum_size = Vector2(0, 11)
	var bar_bg := StyleBoxFlat.new()
	bar_bg.bg_color = Color("#1B2029")
	bar_bg.border_color = Color("#9B804D")
	bar_bg.set_border_width_all(1)
	bar_bg.set_corner_radius_all(5)
	var bar_fill := StyleBoxFlat.new()
	bar_fill.bg_color = Color("#D6B574")
	bar_fill.set_corner_radius_all(5)
	_left_deploy_bar.add_theme_stylebox_override("background", bar_bg)
	_left_deploy_bar.add_theme_stylebox_override("fill", bar_fill)
	_left_deploy_box.add_child(_left_deploy_bar)

	# Preset Segmented Pill Bar (BAL | DEF | AGG | NET | MOB)
	var preset_frame := PanelContainer.new()
	var pf_sb := StyleBoxFlat.new()
	pf_sb.bg_color = Color("#141821")
	pf_sb.border_color = Color("#343B4B")
	pf_sb.set_border_width_all(1)
	pf_sb.set_corner_radius_all(7)
	pf_sb.set_content_margin_all(4)
	preset_frame.add_theme_stylebox_override("panel", pf_sb)
	_left_deploy_box.add_child(preset_frame)
	_preset_box = HBoxContainer.new()
	_preset_box.add_theme_constant_override("separation", 4)
	preset_frame.add_child(_preset_box)
	for preset_id: String in ["balanced", "defensive", "aggressive", "network", "mobility"]:
		var pb := Button.new()
		pb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		pb.custom_minimum_size = Vector2(0, 34)
		pb.text = preset_id.substr(0, 3).to_upper()
		ThemeManager.apply_bold_font(pb, 14)
		var is_def: bool = (preset_id == "balanced")
		var n_sb := _make_card_btn_style(Color("#2D3442") if is_def else Color(0, 0, 0, 0), Color(0, 0, 0, 0), 5)
		n_sb.content_margin_left = 4.0
		n_sb.content_margin_right = 4.0
		n_sb.content_margin_top = 4.0
		n_sb.content_margin_bottom = 4.0
		var h_sb := _make_card_btn_style(Color("#2A3140"), Color("#C6A66B"), 5)
		h_sb.content_margin_left = 4.0
		h_sb.content_margin_right = 4.0
		h_sb.content_margin_top = 4.0
		h_sb.content_margin_bottom = 4.0
		pb.add_theme_stylebox_override("normal", n_sb)
		pb.add_theme_stylebox_override("hover", h_sb)
		pb.pressed.connect(func() -> void:
			_active_preset = preset_id
			if RuleEngine.apply_deployment_preset_for_both(game_state, preset_id, "balanced"):
				board_view.sync_from_game_state(game_state)
				input_ctrl.sync_with_game_state(game_state)
				AudioManager.play_sfx("piece_deploy")
				_refresh_all_ui()
				_maybe_trigger_ai()
		)
		_preset_box.add_child(pb)
		_preset_buttons[preset_id] = pb

	# Rezerv Taşlar (2-column grid matching Image 1!)
	var res_hdr := Label.new()
	res_hdr.text = "Rezerv Taşlar"
	ThemeManager.apply_bold_font(res_hdr, 16)
	res_hdr.add_theme_color_override("font_color", Color("#E2C282"))
	left_v.add_child(res_hdr)

	_reserve_grid = GridContainer.new()
	_reserve_grid.columns = 2
	_reserve_grid.add_theme_constant_override("h_separation", 10)
	_reserve_grid.add_theme_constant_override("v_separation", 10)
	left_v.add_child(_reserve_grid)

	# Kurtarılabilir Esirler (Inner box + 6 Hex Slots matching Image 1!)
	var cap_box := PanelContainer.new()
	cap_box.add_theme_stylebox_override("panel", _make_inner_box_style())
	left_v.add_child(cap_box)
	var cap_v := VBoxContainer.new()
	cap_v.add_theme_constant_override("separation", 8)
	cap_box.add_child(cap_v)
	var cap_lbl := Label.new()
	cap_lbl.text = "Kurtarılabilir Esirler"
	ThemeManager.apply_bold_font(cap_lbl, 15)
	cap_lbl.add_theme_color_override("font_color", Color("#D8D6D0"))
	cap_v.add_child(cap_lbl)
	_my_captives_box = HexSlotRow.new()
	cap_v.add_child(_my_captives_box)

	# Rakip Esirler (Yok Et) (Inner box + 6 Hex Slots matching Image 1!)
	var ecap_box := PanelContainer.new()
	ecap_box.add_theme_stylebox_override("panel", _make_inner_box_style())
	left_v.add_child(ecap_box)
	var ecap_v := VBoxContainer.new()
	ecap_v.add_theme_constant_override("separation", 8)
	ecap_box.add_child(ecap_v)
	var ecap_lbl := Label.new()
	ecap_lbl.text = "Rakip Esirler (Yok Et)"
	ThemeManager.apply_bold_font(ecap_lbl, 15)
	ecap_lbl.add_theme_color_override("font_color", Color("#D8D6D0"))
	ecap_v.add_child(ecap_lbl)
	_enemy_captives_box = HexSlotRow.new()
	ecap_v.add_child(_enemy_captives_box)

	# Dynamic Eviren Transform box
	_transform_panel = VBoxContainer.new()
	_transform_panel.visible = false
	left_v.add_child(_transform_panel)
	var tr_hdr := Label.new()
	tr_hdr.text = "✧ Eviren Dönüşümü (2 Öz)"
	ThemeManager.apply_bold_font(tr_hdr, 16)
	tr_hdr.add_theme_color_override("font_color", Color("#E5CC96"))
	_transform_panel.add_child(tr_hdr)
	_transform_buttons_box = HBoxContainer.new()
	_transform_panel.add_child(_transform_buttons_box)

	# --- CENTER FLOATING HEX BOARD ---
	board_view = HexBoardView.new()
	board_view.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	board_view.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(board_view)

	# --- RIGHT UNIFIED GOLD-BORDERED PANEL (SPACIOUS 1080P MIRROR) ---
	var right_panel := PanelContainer.new()
	right_panel.custom_minimum_size = Vector2(384, 0)
	right_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right_panel.clip_contents = true
	right_panel.add_theme_stylebox_override("panel", _make_gold_bordered_side_panel())
	body.add_child(right_panel)

	var right_outer_v := VBoxContainer.new()
	right_outer_v.add_theme_constant_override("separation", 0)
	right_panel.add_child(right_outer_v)

	# Right Gradient Header Strip ("Yeşim" + "Öz: 3 / 6" gold pill)
	_right_hdr_panel = PanelContainer.new()
	right_outer_v.add_child(_right_hdr_panel)
	var rh := HBoxContainer.new()
	_right_hdr_panel.add_child(rh)
	_right_name_lbl = Label.new()
	ThemeManager.apply_display_font(_right_name_lbl, 27)
	_right_name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rh.add_child(_right_name_lbl)
	_right_badge_panel = PanelContainer.new()
	_right_badge_panel.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	rh.add_child(_right_badge_panel)
	_right_badge_lbl = Label.new()
	ThemeManager.apply_bold_font(_right_badge_lbl, 15)
	_right_badge_panel.add_child(_right_badge_lbl)
	right_outer_v.add_child(_make_gold_hairline())

	var right_pad := MarginContainer.new()
	right_pad.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right_pad.add_theme_constant_override("margin_left", 18)
	right_pad.add_theme_constant_override("margin_right", 18)
	right_pad.add_theme_constant_override("margin_top", 14)
	right_pad.add_theme_constant_override("margin_bottom", 16)
	right_outer_v.add_child(right_pad)

	var right_v := VBoxContainer.new()
	right_v.add_theme_constant_override("separation", 14)
	right_pad.add_child(right_v)

	_right_clock_lbl = Label.new()
	ThemeManager.apply_bold_font(_right_clock_lbl, 40)
	right_v.add_child(_right_clock_lbl)

	# Zafer İlerlemesi inner card
	var vic_card := PanelContainer.new()
	vic_card.add_theme_stylebox_override("panel", _make_inner_box_style())
	right_v.add_child(vic_card)
	var vic_v := VBoxContainer.new()
	vic_v.add_theme_constant_override("separation", 7)
	vic_card.add_child(vic_v)
	var vic_hdr := Label.new()
	vic_hdr.text = "Zafer İlerlemesi"
	ThemeManager.apply_display_font(vic_hdr, 18)
	vic_hdr.add_theme_color_override("font_color", Color("#EAE7E0"))
	vic_v.add_child(vic_hdr)
	_victory_crimson_lbl = Label.new()
	ThemeManager.apply_bold_font(_victory_crimson_lbl, 15)
	_victory_crimson_lbl.add_theme_color_override("font_color", Color("#EC8E8E"))
	vic_v.add_child(_victory_crimson_lbl)
	_victory_jade_lbl = Label.new()
	ThemeManager.apply_bold_font(_victory_jade_lbl, 15)
	_victory_jade_lbl.add_theme_color_override("font_color", Color("#72D4BE"))
	vic_v.add_child(_victory_jade_lbl)
	_victory_conv_lbl = Label.new()
	_victory_conv_lbl.add_theme_font_size_override("font_size", 14)
	_victory_conv_lbl.add_theme_color_override("font_color", Color("#B4BAC7"))
	vic_v.add_child(_victory_conv_lbl)

	# Selected Piece Info
	_piece_info_panel = PieceInfoPanel.new()
	_piece_info_panel.visible = false
	right_v.add_child(_piece_info_panel)

	# Hamle Geçmişi (Gold Cinzel header!)
	var hist_hdr := Label.new()
	hist_hdr.text = "Hamle Geçmişi"
	ThemeManager.apply_display_font(hist_hdr, 20)
	hist_hdr.add_theme_color_override("font_color", Color("#E5C682"))
	right_v.add_child(hist_hdr)

	var hist_scroll := ScrollContainer.new()
	hist_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right_v.add_child(hist_scroll)
	_history_list = VBoxContainer.new()
	_history_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_history_list.add_theme_constant_override("separation", 6)
	hist_scroll.add_child(_history_list)

	# Online Chat
	_chat_panel = VBoxContainer.new()
	_chat_panel.visible = false
	right_v.add_child(_chat_panel)
	_chat_log = RichTextLabel.new()
	_chat_log.bbcode_enabled = true
	_chat_log.custom_minimum_size = Vector2(0, 78)
	_chat_panel.add_child(_chat_log)
	_chat_input = LineEdit.new()
	_chat_input.placeholder_text = "Oyun içi sohbet..."
	_chat_input.text_submitted.connect(func(txt: String) -> void:
		if not txt.strip_edges().is_empty() and NetworkClient != null:
			NetworkClient.send_chat(MatchSession.online_match_id, txt.strip_edges())
			_chat_input.clear()
	)
	_chat_panel.add_child(_chat_input)

	# 4. GOLD HAIRLINE + BOTTOM ACTION BAR (IMAGE 1 EXACT)
	root_vbox.add_child(_make_gold_hairline())

	var bot_margin := MarginContainer.new()
	bot_margin.add_theme_constant_override("margin_left", 20)
	bot_margin.add_theme_constant_override("margin_right", 20)
	bot_margin.add_theme_constant_override("margin_top", 8)
	bot_margin.add_theme_constant_override("margin_bottom", 8)
	root_vbox.add_child(bot_margin)

	var bot_h := HBoxContainer.new()
	bot_h.add_theme_constant_override("separation", 10)
	bot_margin.add_child(bot_h)

	var bot_info := VBoxContainer.new()
	bot_info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bot_h.add_child(bot_info)

	_bottom_phase_lbl = Label.new()
	ThemeManager.apply_bold_font(_bottom_phase_lbl, 18)
	_bottom_phase_lbl.add_theme_color_override("font_color", Color("#EFECE6"))
	bot_info.add_child(_bottom_phase_lbl)

	var msg_h := HBoxContainer.new()
	msg_h.add_theme_constant_override("separation", 18)
	bot_info.add_child(msg_h)
	_bottom_feedback_lbl = Label.new()
	_bottom_feedback_lbl.add_theme_font_size_override("font_size", 15)
	_bottom_feedback_lbl.add_theme_color_override("font_color", Color("#E5CC96"))
	msg_h.add_child(_bottom_feedback_lbl)
	_hover_preview_lbl = Label.new()
	ThemeManager.apply_bold_font(_hover_preview_lbl, 15)
	_hover_preview_lbl.add_theme_color_override("font_color", Color("#7BD4B8"))
	msg_h.add_child(_hover_preview_lbl)

	_btn_confirm = _make_bottom_btn("Hamleyi Onayla", true)
	_btn_confirm.pressed.connect(func() -> void: input_ctrl.confirm_pending_action(game_state))
	bot_h.add_child(_btn_confirm)

	_btn_cancel = _make_bottom_btn("İptal (ESC)", false)
	_btn_cancel.pressed.connect(func() -> void: input_ctrl.clear_selection(true))
	bot_h.add_child(_btn_cancel)

	_btn_pass = _make_bottom_btn("Pas Geç", false)
	_btn_pass.pressed.connect(func() -> void: _on_action_requested(game_state.active_player, {"type": "PASS"}))
	bot_h.add_child(_btn_pass)

	_btn_draw = _make_bottom_btn("Beraberlik", true)
	_btn_draw.pressed.connect(func() -> void:
		if MatchSession.mode == MatchSession.Mode.ONLINE and NetworkClient != null:
			NetworkClient.send_ws({"type": "OFFER_DRAW", "matchId": MatchSession.online_match_id})
			_set_feedback("FEEDBACK_DRAW_OFFERED", false)
		else:
			game_state.phase = GameState.Phase.ENDED
			game_state.winner = "draw"
			game_state.victory_type = "mutual_agreement"
			_on_game_ended()
	)
	bot_h.add_child(_btn_draw)

	_btn_resign = _make_bottom_btn("Teslim Ol", true)
	_btn_resign.pressed.connect(func() -> void: _on_action_requested(game_state.active_player if MatchSession.mode == MatchSession.Mode.LOCAL else MatchSession.player_color, {"type": "RESIGN"}))
	bot_h.add_child(_btn_resign)

	_btn_restart = _make_bottom_btn("Yeniden", true)
	_btn_restart.pressed.connect(func() -> void: _init_match_from_session())
	bot_h.add_child(_btn_restart)

	# 5. NON-BLOCKING TOOLTIP & F3 DEBUG OVERLAY
	_tooltip_panel = PanelContainer.new()
	_tooltip_panel.visible = false
	_tooltip_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tooltip_panel.add_theme_stylebox_override("panel", ThemeManager.create_panel_style(Color("#0E1015"), VarekColors.GOLD_ACCENT, 6, 1))
	add_child(_tooltip_panel)
	_tooltip_label = Label.new()
	_tooltip_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tooltip_label.add_theme_font_size_override("font_size", 15)
	_tooltip_panel.add_child(_tooltip_label)

	_debug_panel = PanelContainer.new()
	_debug_panel.visible = false
	_debug_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_debug_panel.position = Vector2(20, 66)
	_debug_panel.add_theme_stylebox_override("panel", ThemeManager.create_panel_style(Color(0.03, 0.04, 0.05, 0.90), VarekColors.GOLD_ACCENT, 6, 1))
	add_child(_debug_panel)
	_debug_label = Label.new()
	_debug_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_debug_label.add_theme_font_size_override("font_size", 14)
	_debug_panel.add_child(_debug_label)

	# 6. OVERLAYS
	_build_overlays()


func _make_bottom_btn(lbl: String, gold_border: bool) -> Button:
	var b := Button.new()
	b.text = lbl
	b.custom_minimum_size = Vector2(108, 42)
	ThemeManager.apply_bold_font(b, 16)
	b.add_theme_stylebox_override("normal", _make_card_btn_style(Color("#151922"), Color("#9B7F4A") if gold_border else Color("#3A4252"), 6))
	b.add_theme_stylebox_override("hover", _make_card_btn_style(Color("#1E2430"), Color("#E2C282"), 6))
	return b


func _build_overlays() -> void:
	_victory_overlay = _make_modal_backdrop()
	var vc := CenterContainer.new(); vc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); _victory_overlay.add_child(vc)
	var vcard := PanelContainer.new(); vcard.custom_minimum_size = Vector2(460, 0)
	vcard.add_theme_stylebox_override("panel", ThemeManager.create_panel_style(Color("#12161E"), VarekColors.GOLD_ACCENT, 10, 2))
	vc.add_child(vcard)
	var vv := VBoxContainer.new(); vv.add_theme_constant_override("separation", 14); vcard.add_child(vv)
	_victory_title = Label.new(); _victory_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_victory_title.add_theme_font_size_override("font_size", 26); _victory_title.add_theme_color_override("font_color", VarekColors.GOLD_ACCENT)
	vv.add_child(_victory_title)
	_victory_desc = Label.new(); _victory_desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; _victory_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vv.add_child(_victory_desc)
	var vbtns := HBoxContainer.new(); vbtns.alignment = BoxContainer.ALIGNMENT_CENTER; vbtns.add_theme_constant_override("separation", 10); vv.add_child(vbtns)
	var btn_rematch := Button.new(); btn_rematch.text = "Rövanş / Tekrar Oyna"
	btn_rematch.pressed.connect(func() -> void:
		if MatchSession.mode == MatchSession.Mode.ONLINE and NetworkClient != null:
			NetworkClient.send_ws({"type": "REMATCH_REQUEST", "matchId": MatchSession.online_match_id})
			_victory_desc.text = "Rövanş isteği gönderildi — rakibin onayı bekleniyor..."
		else:
			_init_match_from_session()
	)
	vbtns.add_child(btn_rematch)
	var btn_vmenu := Button.new(); btn_vmenu.text = "Akademiye / Menüye Dön"
	btn_vmenu.pressed.connect(func() -> void:
		SceneRouter.go_to_scene(SceneRouter.TUTORIAL_HUB_SCENE if MatchSession.mode == MatchSession.Mode.TUTORIAL else SceneRouter.MAIN_MENU_SCENE)
	)
	vbtns.add_child(btn_vmenu)

	_draw_offer_overlay = _make_modal_backdrop()
	var dc := CenterContainer.new(); dc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); _draw_offer_overlay.add_child(dc)
	var dcard := PanelContainer.new(); dcard.custom_minimum_size = Vector2(400, 0)
	dcard.add_theme_stylebox_override("panel", ThemeManager.create_panel_style(Color("#12161E"), VarekColors.GOLD_ACCENT, 10, 1))
	dc.add_child(dcard)
	var dv := VBoxContainer.new(); dv.add_theme_constant_override("separation", 12); dcard.add_child(dv)
	_draw_offer_lbl = Label.new(); _draw_offer_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; dv.add_child(_draw_offer_lbl)
	var dbtns := HBoxContainer.new(); dbtns.alignment = BoxContainer.ALIGNMENT_END; dbtns.add_theme_constant_override("separation", 10); dv.add_child(dbtns)
	var dno := Button.new(); dno.text = "Reddet"
	dno.pressed.connect(func() -> void:
		_draw_offer_overlay.visible = false
		if NetworkClient != null:
			NetworkClient.send_ws({"type": "REJECT_DRAW", "matchId": MatchSession.online_match_id})
	)
	dbtns.add_child(dno)
	var dyes := Button.new(); dyes.text = "Beraberliği Kabul Et"
	dyes.pressed.connect(func() -> void:
		_draw_offer_overlay.visible = false
		if NetworkClient != null:
			NetworkClient.send_ws({"type": "ACCEPT_DRAW", "matchId": MatchSession.online_match_id})
	)
	dbtns.add_child(dyes)

	_leave_overlay = _make_modal_backdrop()
	var lc := CenterContainer.new(); lc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); _leave_overlay.add_child(lc)
	var lcard := PanelContainer.new(); lcard.custom_minimum_size = Vector2(380, 0)
	lcard.add_theme_stylebox_override("panel", ThemeManager.create_panel_style(Color("#12161E"), VarekColors.GOLD_ACCENT, 10, 1))
	lc.add_child(lcard)
	var lv := VBoxContainer.new(); lv.add_theme_constant_override("separation", 14); lcard.add_child(lv)
	var llbl := Label.new(); llbl.text = "Maçtan ayrılıp Ana Menüye dönmek istiyor musun?"; llbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; lv.add_child(llbl)
	var lbtns := HBoxContainer.new(); lbtns.alignment = BoxContainer.ALIGNMENT_END; lbtns.add_theme_constant_override("separation", 10); lv.add_child(lbtns)
	var lno := Button.new(); lno.text = "Vazgeç"; lno.pressed.connect(func() -> void: _leave_overlay.visible = false); lbtns.add_child(lno)
	var lyes := Button.new(); lyes.text = "Ana Menüye Dön"; lyes.pressed.connect(func() -> void: SceneRouter.go_to_scene(SceneRouter.MAIN_MENU_SCENE)); lbtns.add_child(lyes)


func _make_modal_backdrop() -> ColorRect:
	var cr := ColorRect.new()
	cr.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	cr.color = Color(0.02, 0.024, 0.032, 0.80)
	cr.visible = false
	add_child(cr)
	return cr
