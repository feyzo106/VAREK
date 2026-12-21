class_name BoardInputController
extends RefCounted

## Central state machine & 10-step click pipeline for VAREK board interactions.
## Completely prevents ghost move highlights, enemy piece selection, and stale input locks.

signal state_changed(ui_state: UIState)
signal selection_changed(piece_id: String, valid_targets: Array[Vector2i])
signal action_requested(player: String, action: Dictionary)
signal feedback_emitted(message_key: String, is_error: bool)

enum UIState {
	MAIN_MENU = 0,
	LOBBY = 1,
	DEPLOYMENT = 2,
	WAITING_FOR_TURN = 3,
	SELECTING_PIECE = 4,
	SELECTING_TARGET = 5,
	CONFIRMING_MOVE = 6,
	PROCESSING_ACTION = 7,
	AI_THINKING = 8,
	RECONNECTING = 9,
	PAUSED = 10,
	GAME_OVER = 11,
}

var ui_state: UIState = UIState.DEPLOYMENT
var confirm_move_enabled: bool = false
var local_controlled_players: PackedStringArray = ["crimson", "jade"]

var selected_piece_id: String = ""
var selected_mode: String = "" # "MOVE" | "DEPLOY_INITIAL" | "DEPLOY_RESERVE" | "RESCUE_CAPTIVE"
var valid_targets: Array[Vector2i] = []
var pending_action: Dictionary = {}


func sync_with_game_state(state: GameState, is_ai_thinking: bool = false, is_reconnecting: bool = false) -> void:
	clear_selection(true)
	if state.phase == GameState.Phase.ENDED:
		_set_ui_state(UIState.GAME_OVER)
		return
	if is_reconnecting:
		_set_ui_state(UIState.RECONNECTING)
		return
	if is_ai_thinking:
		_set_ui_state(UIState.AI_THINKING)
		return
	if not local_controlled_players.has(state.active_player):
		_set_ui_state(UIState.WAITING_FOR_TURN)
		return
	if state.phase == GameState.Phase.DEPLOYMENT:
		_set_ui_state(UIState.DEPLOYMENT)
	else:
		_set_ui_state(UIState.SELECTING_PIECE)


func clear_selection(emit_signal_now: bool = true) -> void:
	selected_piece_id = ""
	selected_mode = ""
	valid_targets.clear()
	pending_action.clear()
	if ui_state == UIState.SELECTING_TARGET or ui_state == UIState.CONFIRMING_MOVE:
		_set_ui_state(UIState.SELECTING_PIECE)
	if emit_signal_now:
		var empty_targets: Array[Vector2i] = []
		selection_changed.emit("", empty_targets)


func select_offboard_piece(state: GameState, piece_id: String, mode: String) -> void:
	if ui_state == UIState.GAME_OVER:
		feedback_emitted.emit("FEEDBACK_MATCH_ENDED", true)
		return
	if ui_state == UIState.WAITING_FOR_TURN or ui_state == UIState.AI_THINKING:
		feedback_emitted.emit("FEEDBACK_NOT_YOUR_TURN", true)
		return
	if not state.pieces.has(piece_id):
		return
	var p: Dictionary = state.pieces[piece_id]
	if str(p["owner"]) != state.active_player:
		feedback_emitted.emit("FEEDBACK_NOT_YOUR_PIECE", true)
		return

	# Validate offboard action eligibility (e.g. min 2 roots or essence)
	var candidate_targets: Array[Vector2i] = []
	var last_err_key: String = ""
	for c: Vector2i in HexCoord.get_all_coords():
		if not HexCoord.is_deploy_zone(c, state.active_player) or state.is_occupied(c):
			continue
		var check: Dictionary = RuleEngine.validate_action(state, state.active_player, {
			"type": mode,
			"pieceId": piece_id,
			"target": {"q": c.x, "r": c.y},
		})
		if bool(check["ok"]):
			candidate_targets.append(c)
		else:
			last_err_key = str(check["message_key"])

	if candidate_targets.is_empty():
		feedback_emitted.emit(last_err_key if not last_err_key.is_empty() else "FEEDBACK_INVALID_ACTION", true)
		clear_selection(true)
		return

	selected_piece_id = piece_id
	selected_mode = mode
	valid_targets = candidate_targets
	pending_action.clear()
	selection_changed.emit(selected_piece_id, valid_targets)
	feedback_emitted.emit("FEEDBACK_SELECT_DEPLOY_CELL", false)


func handle_cell_click(state: GameState, coord: Vector2i) -> void:
	# 1-4: coord validity guaranteed by HexBoardView exact hex-hit check; re-verify defensively
	if not HexCoord.is_valid(coord):
		clear_selection(true)
		return

	# 7-8: Check state / phase / turn ownership
	if state.phase == GameState.Phase.ENDED or ui_state == UIState.GAME_OVER:
		feedback_emitted.emit("FEEDBACK_MATCH_ENDED", true)
		return
	if ui_state == UIState.WAITING_FOR_TURN or ui_state == UIState.AI_THINKING:
		feedback_emitted.emit("FEEDBACK_NOT_YOUR_TURN", true)
		return
	if ui_state == UIState.PROCESSING_ACTION or ui_state == UIState.RECONNECTING or ui_state == UIState.PAUSED:
		return

	var occupant: Dictionary = state.get_piece_at(coord)

	# DEPLOYMENT phase handling
	if state.phase == GameState.Phase.DEPLOYMENT:
		if not selected_piece_id.is_empty() and selected_mode == "DEPLOY_INITIAL":
			if valid_targets.has(coord):
				var act := {"type": "DEPLOY_INITIAL", "pieceId": selected_piece_id, "target": {"q": coord.x, "r": coord.y}}
				_submit_or_stage(state.active_player, act)
				return
			elif not occupant.is_empty():
				feedback_emitted.emit("FEEDBACK_DEPLOY_FIRST", true)
				return
			else:
				feedback_emitted.emit("FEEDBACK_DEPLOY_ZONE_ONLY", true)
				return
		else:
			if not occupant.is_empty():
				feedback_emitted.emit("FEEDBACK_DEPLOY_FIRST", true)
			else:
				feedback_emitted.emit("FEEDBACK_SELECT_RESERVE_PIECE", false)
			return

	# BATTLE phase handling
	# A. If an offboard deploy/rescue is armed and target is valid
	if not selected_piece_id.is_empty() and (selected_mode == "DEPLOY_RESERVE" or selected_mode == "RESCUE_CAPTIVE"):
		if valid_targets.has(coord):
			var act := {"type": selected_mode, "pieceId": selected_piece_id, "target": {"q": coord.x, "r": coord.y}}
			_submit_or_stage(state.active_player, act)
			return
		# Clicking own board piece switches to board piece selection
		if not occupant.is_empty() and str(occupant["owner"]) == state.active_player:
			_select_board_piece(state, str(occupant["id"]))
			return
		clear_selection(true)
		feedback_emitted.emit("FEEDBACK_DEPLOY_ZONE_ONLY", true)
		return

	# B. If a board piece is currently selected and clicked cell is a valid move target
	if not selected_piece_id.is_empty() and selected_mode == "MOVE" and valid_targets.has(coord):
		var move_act := {"type": "MOVE", "pieceId": selected_piece_id, "target": {"q": coord.x, "r": coord.y}}
		_submit_or_stage(state.active_player, move_act)
		return

	# C. Clicked on an occupied cell
	if not occupant.is_empty():
		var clicked_id: String = str(occupant["id"])
		if str(occupant["owner"]) != state.active_player:
			feedback_emitted.emit("FEEDBACK_NOT_YOUR_PIECE", true)
			return
		# Clicking already selected piece cancels selection
		if clicked_id == selected_piece_id:
			clear_selection(true)
			return
		# Switch selection to this friendly piece
		_select_board_piece(state, clicked_id)
		return

	# D. Clicked on an empty non-target cell -> NEVER show fake moves!
	if not selected_piece_id.is_empty():
		clear_selection(true)
		feedback_emitted.emit("FEEDBACK_CANNOT_MOVE_THERE", true)
	else:
		clear_selection(true)
		feedback_emitted.emit("FEEDBACK_SELECT_PIECE", false)


func _select_board_piece(state: GameState, piece_id: String) -> void:
	var moves: Array[Vector2i] = RuleEngine.get_legal_moves_for_piece(state, piece_id)
	selected_piece_id = piece_id
	selected_mode = "MOVE"
	valid_targets = moves
	pending_action.clear()
	_set_ui_state(UIState.SELECTING_TARGET)
	selection_changed.emit(selected_piece_id, valid_targets)
	if moves.is_empty():
		feedback_emitted.emit("FEEDBACK_NO_LEGAL_MOVES", true)
	else:
		feedback_emitted.emit("FEEDBACK_SELECT_TARGET", false)


func _submit_or_stage(player: String, action: Dictionary) -> void:
	if confirm_move_enabled:
		pending_action = action
		_set_ui_state(UIState.CONFIRMING_MOVE)
		feedback_emitted.emit("FEEDBACK_CONFIRM_OR_CANCEL", false)
	else:
		pending_action.clear()
		action_requested.emit(player, action)


func confirm_pending_action(state: GameState) -> void:
	if ui_state != UIState.CONFIRMING_MOVE or pending_action.is_empty():
		return
	var act: Dictionary = pending_action.duplicate(true)
	pending_action.clear()
	action_requested.emit(state.active_player, act)


func _set_ui_state(next_state: UIState) -> void:
	if ui_state != next_state:
		ui_state = next_state
		state_changed.emit(ui_state)
