class_name HexBoardView
extends Control

## Resolution-independent 2D vector renderer and exact hit-test controller for VAREK's 61-cell hex board.
## Guarantees accurate clicks at any resolution/zoom/rotation, ESC & right-click cancel, non-blocking
## move/capture animations, enhanced geometric piece silhouettes, and live tooltip/debug hooks.

signal cell_hovered(coord: Vector2i, valid: bool)
signal cell_clicked(coord: Vector2i)
signal cancel_requested()
signal piece_hovered(piece_dict: Dictionary, screen_pos: Vector2)

const MIN_ZOOM: float = 0.72
const MAX_ZOOM: float = 1.65
const ZOOM_STEP: float = 0.1
const INVALID_COORD := Vector2i(999, 999)

var board_model: BoardModel = BoardModel.new()
var hovered_coord: Vector2i = INVALID_COORD
var selected_coord: Vector2i = INVALID_COORD
var pending_target_coord: Vector2i = INVALID_COORD
var last_mouse_screen_pos: Vector2 = Vector2.ZERO
var last_mouse_board_pos: Vector2 = Vector2.ZERO

var valid_move_coords: Array[Vector2i] = []
var threatened_coords: Array[Vector2i] = []
var highlight_coords: Array[Vector2i] = [] # Tutorial / hint ring
var spotlight_coords: Array[Vector2i] = [] # Softly dims non-spotlight cells without blocking clicks
var hint_arrow: Dictionary = {} # { from: Vector2i, to: Vector2i }
var pressure_demo_lines: Array[Dictionary] = [] # { from: Vector2i, to: Vector2i }
var last_move_coords: Array[Vector2i] = []
var connection_links: Array[Dictionary] = []
var pressure_overlays: Dictionary = {}
var active_piece_ids: Dictionary = {} # piece_id -> true

# Non-blocking visual animation states (never lock gameplay input!)
var _anim_piece_id: String = ""
var _anim_from_coord: Vector2i = INVALID_COORD
var _anim_to_coord: Vector2i = INVALID_COORD
var _anim_progress: float = 1.0
var _capture_bursts: Array[Dictionary] = [] # { coord, progress, color }

var zoom_level: float = 1.0
var board_rotation_rad: float = 0.0
var _target_rotation_rad: float = 0.0
var _selection_pulse: float = 0.0

var show_coordinates: bool = true
var show_connection_lines: bool = true
var show_pressure_preview: bool = true
var show_valid_moves: bool = true
var show_last_move: bool = true


func _theme_mgr() -> Node:
	return get_node_or_null("/root/ThemeManager")


func _settings_mgr() -> Node:
	return get_node_or_null("/root/SettingsManager")


func _game_cfg() -> Node:
	return get_node_or_null("/root/GameConfig")


func _player_color(owner: String) -> Color:
	var tm: Node = _theme_mgr()
	if tm != null:
		return tm.call("get_player_color", owner)
	return VarekColors.PLAYER_CRIMSON if owner == "crimson" else VarekColors.PLAYER_JADE


func _uses_patterns() -> bool:
	var tm: Node = _theme_mgr()
	return tm != null and bool(tm.call("uses_pattern_markers"))


func _is_reduced_motion() -> bool:
	var sm: Node = _settings_mgr()
	return sm != null and bool(sm.get("reduced_motion"))


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	focus_mode = Control.FOCUS_CLICK
	clip_contents = true
	_sync_from_settings()
	var tm: Node = _theme_mgr()
	if tm != null and tm.has_signal("accessibility_changed"):
		tm.connect("accessibility_changed", func(_m: int) -> void: queue_redraw())
	var sm: Node = _settings_mgr()
	if sm != null and sm.has_signal("settings_changed"):
		sm.connect("settings_changed", _sync_from_settings)
	queue_redraw()


func _sync_from_settings() -> void:
	var sm: Node = _settings_mgr()
	var gc: Node = _game_cfg()
	if sm != null:
		show_coordinates = bool(sm.get("show_coordinates"))
		show_connection_lines = bool(sm.get("show_connection_lines"))
		show_pressure_preview = bool(sm.get("show_threat_indicators"))
		show_valid_moves = bool(sm.get("show_valid_moves"))
		show_last_move = bool(sm.get("show_last_move"))
	elif gc != null:
		show_coordinates = bool(gc.get("show_coordinates"))
		show_connection_lines = bool(gc.get("show_connection_lines"))
		show_pressure_preview = bool(gc.get("show_pressure_preview"))
	queue_redraw()


func sync_from_game_state(state: GameState) -> void:
	board_model.clear_occupants()
	for coord: Vector2i in state.board_map.keys():
		var pid: String = str(state.board_map[coord])
		board_model.set_occupant(coord, state.pieces[pid])

	active_piece_ids.clear()
	for owner: String in GameState.PLAYERS:
		for pid: String in state.active_network_ids.get(owner, {}).keys():
			active_piece_ids[pid] = true

	connection_links = state.network_edges.duplicate(true)
	pressure_overlays = RuleEngine.get_board_pressure_overlays(state)

	threatened_coords.clear()
	for coord: Vector2i in pressure_overlays.keys():
		if bool(pressure_overlays[coord].get("danger", false)):
			threatened_coords.append(coord)

	last_move_coords.clear()
	if state.last_move.has("from"):
		var f: Dictionary = state.last_move["from"]
		last_move_coords.append(Vector2i(int(f["q"]), int(f["r"])))
	if state.last_move.has("to"):
		var t: Dictionary = state.last_move["to"]
		last_move_coords.append(Vector2i(int(t["q"]), int(t["r"])))
	queue_redraw()


func animate_piece_move(piece_id: String, from_c: Vector2i, to_c: Vector2i) -> void:
	if _is_reduced_motion():
		return
	_anim_piece_id = piece_id
	_anim_from_coord = from_c
	_anim_to_coord = to_c
	_anim_progress = 0.0
	var tween: Tween = create_tween()
	tween.set_trans(Tween.TRANS_CUBIC)
	tween.set_ease(Tween.EASE_OUT)
	tween.tween_method(func(v: float) -> void:
		_anim_progress = v
		queue_redraw()
	, 0.0, 1.0, 0.21)
	tween.finished.connect(func() -> void:
		_anim_piece_id = ""
		_anim_progress = 1.0
		queue_redraw()
	)


func animate_capture_burst(coord: Vector2i, owner: String) -> void:
	if _is_reduced_motion():
		return
	var entry := {"coord": coord, "progress": 0.0, "color": _player_color(owner)}
	_capture_bursts.append(entry)
	var tween: Tween = create_tween()
	tween.tween_method(func(v: float) -> void:
		entry["progress"] = v
		queue_redraw()
	, 0.0, 1.0, 0.30)
	tween.finished.connect(func() -> void:
		_capture_bursts.erase(entry)
		queue_redraw()
	)


func set_board_model(model: BoardModel) -> void:
	board_model = model
	queue_redraw()


func set_selected_coord(coord: Vector2i) -> void:
	selected_coord = coord
	_selection_pulse = 0.0
	if coord != INVALID_COORD:
		var duration: float = 0.12
		var tween: Tween = create_tween()
		tween.tween_method(func(v: float) -> void:
			_selection_pulse = v
			queue_redraw()
		, 0.0, 1.0, duration)
	queue_redraw()


func set_pending_target(coord: Vector2i) -> void:
	pending_target_coord = coord
	queue_redraw()


func set_valid_moves(coords: Array[Vector2i]) -> void:
	valid_move_coords = coords.duplicate()
	queue_redraw()


func set_highlight_coords(coords: Array[Vector2i]) -> void:
	highlight_coords = coords.duplicate()
	queue_redraw()


func set_tutorial_guides(spotlight: Array[Vector2i], arrow: Dictionary, pressure_lines: Array[Dictionary]) -> void:
	spotlight_coords = spotlight.duplicate()
	hint_arrow = arrow.duplicate(true)
	pressure_demo_lines = pressure_lines.duplicate(true)
	queue_redraw()


func clear_tutorial_guides() -> void:
	spotlight_coords.clear()
	highlight_coords.clear()
	hint_arrow.clear()
	pressure_demo_lines.clear()
	queue_redraw()


func set_threatened_coords(coords: Array[Vector2i]) -> void:
	threatened_coords = coords.duplicate()
	queue_redraw()


func set_last_move(from_coord: Vector2i, to_coord: Vector2i) -> void:
	last_move_coords = [from_coord, to_coord]
	queue_redraw()


func set_connection_links(links: Array[Dictionary]) -> void:
	connection_links = links.duplicate(true)
	queue_redraw()


func set_pressure_overlays(overlays: Dictionary) -> void:
	pressure_overlays = overlays.duplicate(true)
	queue_redraw()


func rotate_board(delta_degrees: float) -> void:
	_target_rotation_rad += deg_to_rad(delta_degrees)
	var tween: Tween = create_tween()
	tween.set_trans(Tween.TRANS_CUBIC)
	tween.set_ease(Tween.EASE_OUT)
	tween.tween_method(func(v: float) -> void:
		board_rotation_rad = v
		queue_redraw()
	, board_rotation_rad, _target_rotation_rad, 0.22)


func set_rotation_degrees_smooth(deg: float) -> void:
	_target_rotation_rad = deg_to_rad(deg)
	var tween: Tween = create_tween()
	tween.set_trans(Tween.TRANS_CUBIC)
	tween.set_ease(Tween.EASE_OUT)
	tween.tween_method(func(v: float) -> void:
		board_rotation_rad = v
		queue_redraw()
	, board_rotation_rad, _target_rotation_rad, 0.25)


func adjust_zoom(delta: float) -> void:
	zoom_level = clampf(zoom_level + delta, MIN_ZOOM, MAX_ZOOM)
	queue_redraw()


func reset_view() -> void:
	zoom_level = 1.0
	_target_rotation_rad = 0.0
	board_rotation_rad = 0.0
	queue_redraw()


func _get_base_hex_size() -> float:
	var min_dim: float = minf(size.x, size.y)
	if min_dim <= 0.0:
		min_dim = 720.0
	return (min_dim * 0.465 / 7.55) * zoom_level


func _board_center() -> Vector2:
	return size * 0.5


func coord_to_screen(coord: Vector2i) -> Vector2:
	var hex_size: float = _get_base_hex_size()
	var local_pos: Vector2 = HexCoord.axial_to_pixel(coord, hex_size)
	return _board_center() + local_pos.rotated(board_rotation_rad)


func screen_to_coord(screen_pos: Vector2) -> Vector2i:
	var hex_size: float = _get_base_hex_size()
	if hex_size <= 1.0:
		return INVALID_COORD
	var local_pos: Vector2 = (screen_pos - _board_center()).rotated(-board_rotation_rad)
	last_mouse_board_pos = local_pos
	var candidate: Vector2i = HexCoord.pixel_to_axial(local_pos, hex_size)
	if not board_model.has_cell(candidate):
		return INVALID_COORD
	# Exact polygon hit verification so edge clicks outside the hex boundary never misfire
	var center_local: Vector2 = HexCoord.axial_to_pixel(candidate, hex_size)
	var poly_local: PackedVector2Array = HexCoord.get_hex_polygon(center_local, hex_size * 0.98)
	if not Geometry2D.is_point_in_polygon(local_pos, poly_local):
		return INVALID_COORD
	return candidate


func _unhandled_input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	if event is InputEventKey:
		var ke := event as InputEventKey
		if ke.pressed and not ke.echo and ke.keycode == KEY_ESCAPE:
			cancel_requested.emit()
			get_viewport().set_input_as_handled()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		var mm := event as InputEventMouseMotion
		last_mouse_screen_pos = mm.position
		var next_hover: Vector2i = screen_to_coord(mm.position)
		if next_hover != hovered_coord:
			hovered_coord = next_hover
			cell_hovered.emit(hovered_coord, hovered_coord != INVALID_COORD)
			var occ: Variant = board_model.get_occupant(hovered_coord) if hovered_coord != INVALID_COORD else null
			if occ != null and typeof(occ) == TYPE_DICTIONARY:
				piece_hovered.emit(occ as Dictionary, get_global_mouse_position())
			else:
				piece_hovered.emit({}, get_global_mouse_position())
			queue_redraw()
	elif event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.pressed:
			if mb.button_index == MOUSE_BUTTON_LEFT:
				var clicked: Vector2i = screen_to_coord(mb.position)
				if clicked != INVALID_COORD:
					cell_clicked.emit(clicked)
				else:
					cancel_requested.emit()
				accept_event()
			elif mb.button_index == MOUSE_BUTTON_RIGHT:
				cancel_requested.emit()
				accept_event()
			elif mb.button_index == MOUSE_BUTTON_WHEEL_UP:
				adjust_zoom(ZOOM_STEP)
				accept_event()
			elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN:
				adjust_zoom(-ZOOM_STEP)
				accept_event()


func _draw() -> void:
	var hex_size: float = _get_base_hex_size()
	var tm: Node = _theme_mgr()
	var font: Font = tm.call("get_ui_font") if (tm != null and tm.has_method("get_ui_font")) else ThemeDB.fallback_font
	var bold_font: Font = tm.call("get_bold_font") if (tm != null and tm.has_method("get_bold_font")) else font
	var coord_font_size: int = maxi(11, int(hex_size * 0.25))

	# Luminous metallic-gold hexagonal outer rim matching Image 1 reference
	var outer_ring_radius: float = hex_size * 8.18
	var rim_poly := PackedVector2Array()
	for i: int in range(6):
		var a: float = deg_to_rad(60.0 * float(i)) + board_rotation_rad
		rim_poly.append(_board_center() + Vector2(cos(a), sin(a)) * outer_ring_radius)
	draw_colored_polygon(rim_poly, Color("#0A0C10"))
	var rim_outline := PackedVector2Array(rim_poly)
	rim_outline.append(rim_poly[0])
	# Soft outer warm golden bloom + crisp metallic gold bezel
	draw_polyline(rim_outline, Color(VarekColors.GOLD_ACCENT.r, VarekColors.GOLD_ACCENT.g, VarekColors.GOLD_ACCENT.b, 0.20), 8.0, true)
	draw_polyline(rim_outline, Color(VarekColors.GOLD_ACCENT.r, VarekColors.GOLD_ACCENT.g, VarekColors.GOLD_ACCENT.b, 0.45), 4.0, true)
	draw_polyline(rim_outline, Color("#E5CC96"), 2.2, true)

	# 1. Draw all 61 hex cells
	for coord: Vector2i in board_model.cells.keys():
		_draw_cell(coord, hex_size, font, coord_font_size)

	# 2. Draw connection network lines
	if show_connection_lines and not connection_links.is_empty():
		_draw_connection_links(hex_size)

	# 3. Draw pieces (with non-blocking move interpolation)
	for coord: Vector2i in board_model.cells.keys():
		var occupant: Variant = board_model.get_occupant(coord)
		if occupant != null and typeof(occupant) == TYPE_DICTIONARY:
			var p_dict := occupant as Dictionary
			var draw_pos: Vector2 = coord_to_screen(coord)
			if str(p_dict.get("id", "")) == _anim_piece_id and _anim_progress < 1.0:
				draw_pos = coord_to_screen(_anim_from_coord).lerp(coord_to_screen(_anim_to_coord), _anim_progress)
			_draw_piece(coord, draw_pos, p_dict, hex_size)

	# 4. Draw capture bursts
	for burst: Dictionary in _capture_bursts:
		var bc: Vector2 = coord_to_screen(burst["coord"])
		var prog: float = float(burst["progress"])
		var col: Color = burst["color"]
		col.a = (1.0 - prog) * 0.85
		draw_arc(bc, hex_size * (0.4 + prog * 0.75), 0.0, TAU, 28, col, 3.0 * (1.0 - prog) + 0.5, true)

	# 5. Pressure/Resistance overlays
	if show_pressure_preview and not pressure_overlays.is_empty():
		_draw_pressure_overlays(hex_size, bold_font)

	# 6. Tutorial pressure demo rays & Level-3 Hint Arrow (pure draw, zero click blocking!)
	for pl: Dictionary in pressure_demo_lines:
		var p1: Vector2 = coord_to_screen(pl["from"])
		var p2: Vector2 = coord_to_screen(pl["to"])
		draw_line(p1, p2, Color(VarekColors.DANGER.r, VarekColors.DANGER.g, VarekColors.DANGER.b, 0.85), maxf(3.0, hex_size * 0.09), true)
		draw_circle(p2, hex_size * 0.14, VarekColors.DANGER)

	if hint_arrow.has("from") and hint_arrow.has("to"):
		var a1: Vector2 = coord_to_screen(hint_arrow["from"])
		var a2: Vector2 = coord_to_screen(hint_arrow["to"])
		var dir: Vector2 = (a2 - a1).normalized()
		var tip: Vector2 = a2 - dir * (hex_size * 0.28)
		var perp: Vector2 = Vector2(-dir.y, dir.x)
		draw_line(a1, tip, Color(VarekColors.GOLD_ACCENT.r, VarekColors.GOLD_ACCENT.g, VarekColors.GOLD_ACCENT.b, 0.35), maxf(9.0, hex_size * 0.24), true)
		draw_line(a1, tip, Color("#F6DF9F"), maxf(3.5, hex_size * 0.10), true)
		var head := PackedVector2Array([
			a2,
			tip + perp * (hex_size * 0.24),
			tip - perp * (hex_size * 0.24),
		])
		draw_colored_polygon(head, Color("#F6DF9F"))


func _draw_cell(coord: Vector2i, hex_size: float, font: Font, coord_font_size: int) -> void:
	var center: Vector2 = coord_to_screen(coord)
	var draw_radius: float = hex_size * 0.945
	var poly: PackedVector2Array = _rotated_hex_poly(center, draw_radius)
	var cell: Dictionary = board_model.cells[coord]
	var zone: BoardModel.ZoneType = cell["zone"] as BoardModel.ZoneType
	var is_outer_corner: bool = bool(cell["is_outer_corner"])

	var parity: int = posmod(coord.x - coord.y, 3)
	var fill_color: Color = VarekColors.CELL_LIGHT if parity == 0 else VarekColors.CELL_DARK
	var border_color: Color = VarekColors.BORDER
	var border_width: float = 1.4

	match zone:
		BoardModel.ZoneType.CENTER:
			fill_color = fill_color.lerp(VarekColors.GOLD_ACCENT, 0.28)
			border_color = Color("#E5C682")
			border_width = 2.4
		BoardModel.ZoneType.SEAL:
			fill_color = fill_color.lerp(VarekColors.GOLD_ACCENT, 0.20)
			border_color = Color("#D9B670") * Color(1, 1, 1, 0.88)
			border_width = 1.9
		BoardModel.ZoneType.CRIMSON_DEPLOY:
			fill_color = fill_color.lerp(_player_color("crimson"), 0.26)
			border_color = _player_color("crimson") * Color(1, 1, 1, 0.62)
		BoardModel.ZoneType.JADE_DEPLOY:
			fill_color = fill_color.lerp(_player_color("jade"), 0.26)
			border_color = _player_color("jade") * Color(1, 1, 1, 0.62)

	if show_last_move and last_move_coords.has(coord):
		fill_color = fill_color.lerp(VarekColors.GOLD_ACCENT, 0.20)

	if coord == hovered_coord:
		fill_color = fill_color.lightened(0.13)
		border_color = VarekColors.TEXT_PRIMARY * Color(1, 1, 1, 0.80)

	if coord == selected_coord:
		border_color = VarekColors.SELECTED_PIECE
		border_width = 3.0 + 0.5 * _selection_pulse
		fill_color = fill_color.lerp(VarekColors.SELECTED_PIECE, 0.18)

	# Soft spotlight dimming for non-target cells in Tutorial discovery mode (never blocks clicks!)
	if not spotlight_coords.is_empty() and not spotlight_coords.has(coord) and not highlight_coords.has(coord):
		fill_color = fill_color.darkened(0.52)
		border_color.a *= 0.45

	draw_colored_polygon(poly, fill_color)
	var closed_poly := PackedVector2Array(poly)
	closed_poly.append(poly[0])
	draw_polyline(closed_poly, border_color, border_width, true)

	# Special geometric runes matching Image 1
	if zone == BoardModel.ZoneType.CENTER:
		draw_circle(center, draw_radius * 0.52, Color(VarekColors.GOLD_ACCENT.r, VarekColors.GOLD_ACCENT.g, VarekColors.GOLD_ACCENT.b, 0.18))
		draw_circle(center, draw_radius * 0.34, Color(VarekColors.GOLD_ACCENT.r, VarekColors.GOLD_ACCENT.g, VarekColors.GOLD_ACCENT.b, 0.36))
		draw_circle(center, draw_radius * 0.22, Color("#F4DA9B"))
	elif zone == BoardModel.ZoneType.SEAL:
		var d_r: float = draw_radius * 0.36
		var diamond := PackedVector2Array([
			center + Vector2(0, -d_r).rotated(board_rotation_rad),
			center + Vector2(d_r, 0).rotated(board_rotation_rad),
			center + Vector2(0, d_r).rotated(board_rotation_rad),
			center + Vector2(-d_r, 0).rotated(board_rotation_rad),
			center + Vector2(0, -d_r).rotated(board_rotation_rad),
		])
		draw_polyline(diamond, Color(VarekColors.GOLD_ACCENT.r, VarekColors.GOLD_ACCENT.g, VarekColors.GOLD_ACCENT.b, 0.30), 4.5, true)
		draw_polyline(diamond, Color("#EAC984"), 1.9, true)

	if is_outer_corner:
		draw_arc(center, draw_radius * 0.78, 0.0, TAU, 28, Color("#DFBF7A") * Color(1, 1, 1, 0.65), 1.6, true)
		draw_arc(center, draw_radius * 0.50, 0.0, TAU, 24, Color("#DFBF7A") * Color(1, 1, 1, 0.48), 1.3, true)

	# Tutorial / hint highlight ring
	if highlight_coords.has(coord):
		var h_poly := _rotated_hex_poly(center, draw_radius * 0.88)
		h_poly.append(h_poly[0])
		draw_polyline(h_poly, Color("#E5CC96"), 2.8, true)

	# Valid target indicator
	if show_valid_moves and valid_move_coords.has(coord):
		var target_col: Color = VarekColors.SELECTED_PIECE if coord == pending_target_coord else VarekColors.VALID_MOVE
		draw_circle(center, draw_radius * 0.23, target_col * Color(1, 1, 1, 0.88))
		draw_arc(center, draw_radius * 0.38, 0.0, TAU, 24, target_col, 2.0, true)

	# Threatened cell danger border
	if show_pressure_preview and threatened_coords.has(coord):
		var danger_poly := _rotated_hex_poly(center, draw_radius * 0.84)
		danger_poly.append(danger_poly[0])
		draw_polyline(danger_poly, VarekColors.DANGER, 2.4, true)

	if show_coordinates and font != null:
		var label_text: String = "%d,%d" % [coord.x, coord.y]
		var text_size: Vector2 = font.get_string_size(label_text, HORIZONTAL_ALIGNMENT_CENTER, -1, coord_font_size)
		var text_pos: Vector2 = center + Vector2(-text_size.x * 0.5, draw_radius * 0.72)
		draw_string(font, text_pos, label_text, HORIZONTAL_ALIGNMENT_LEFT, -1, coord_font_size, Color("#C2C7D2") * Color(1, 1, 1, 0.78))


func _draw_connection_links(hex_size: float) -> void:
	for link: Dictionary in connection_links:
		var from_c: Vector2i = link.get("from", INVALID_COORD)
		var to_c: Vector2i = link.get("to", INVALID_COORD)
		if from_c == INVALID_COORD or to_c == INVALID_COORD:
			continue
		var owner: String = str(link.get("owner", "crimson"))
		var is_active: bool = bool(link.get("active", false))
		var kind: String = str(link.get("kind", "adjacent"))
		var p1: Vector2 = coord_to_screen(from_c)
		var p2: Vector2 = coord_to_screen(to_c)
		var line_color: Color = VarekColors.GOLD_ACCENT if is_active else _player_color(owner)
		line_color.a = 0.78 if is_active else 0.28
		var width: float = maxf(2.0, hex_size * (0.075 if is_active else 0.045))
		if kind == "nexus_bridge" or kind == "line_bridge":
			draw_dashed_line(p1, p2, line_color, width, maxf(6.0, hex_size * 0.16), true)
		else:
			draw_line(p1, p2, line_color, width, true)


func _draw_piece(coord: Vector2i, center: Vector2, piece: Dictionary, hex_size: float) -> void:
	var owner: String = str(piece.get("owner", "crimson"))
	var piece_type: String = str(piece.get("type", "root"))
	var pid: String = str(piece.get("id", ""))
	var is_active_net: bool = active_piece_ids.has(pid)
	var is_sel: bool = (coord == selected_coord)
	var p_color: Color = _player_color(owner)
	var r: float = hex_size * (0.61 if is_sel else 0.57)

	# Drop shadow
	draw_circle(center + Vector2(0, hex_size * 0.07), r * 1.03, Color(0, 0, 0, 0.55))

	# Active network golden outer halo
	if is_active_net:
		draw_arc(center, r * 1.10, 0.0, TAU, 32, VarekColors.GOLD_ACCENT * Color(1, 1, 1, 0.55), 1.6, true)

	# Metallic medallion body
	var base_fill: Color = Color("#12151B").lerp(p_color, 0.34)
	draw_circle(center, r, base_fill)
	draw_arc(center, r, 0.0, TAU, 32, VarekColors.SELECTED_PIECE if is_sel else p_color, 3.0 if is_sel else 2.5, true)
	draw_arc(center, r * 0.88, 0.0, TAU, 28, p_color.lightened(0.25) * Color(1, 1, 1, 0.35), 1.0, true)

	# Colorblind pattern markers
	if _uses_patterns():
		if owner == "crimson":
			draw_arc(center, r * 0.78, 0.0, TAU, 24, VarekColors.TEXT_PRIMARY * Color(1, 1, 1, 0.75), 1.4, true)
		else:
			var sq := PackedVector2Array([
				center + Vector2(-r * 0.72, -r * 0.72),
				center + Vector2(r * 0.72, -r * 0.72),
				center + Vector2(r * 0.72, r * 0.72),
				center + Vector2(-r * 0.72, r * 0.72),
				center + Vector2(-r * 0.72, -r * 0.72),
			])
			draw_polyline(sq, VarekColors.TEXT_PRIMARY * Color(1, 1, 1, 0.75), 1.4, true)

	# Distinct geometric emblem per piece type (Section 10)
	var sym_color: Color = Color("#EAE7E0")
	var gold_detail: Color = VarekColors.GOLD_ACCENT
	var sr: float = r * 0.56
	match piece_type:
		"root":
			for i: int in range(6):
				var ang: float = deg_to_rad(60.0 * float(i))
				draw_line(center + Vector2(cos(ang), sin(ang)) * (sr * 0.45), center + Vector2(cos(ang), sin(ang)) * (sr * 0.92), sym_color * Color(1, 1, 1, 0.45), 1.3, true)
			draw_circle(center, sr * 0.56, sym_color)
			draw_circle(center, sr * 0.20, base_fill)
		"bastion":
			var outer_d := PackedVector2Array([
				center + Vector2(0, -sr),
				center + Vector2(sr, 0),
				center + Vector2(0, sr),
				center + Vector2(-sr, 0),
			])
			draw_colored_polygon(outer_d, sym_color * Color(1, 1, 1, 0.16))
			outer_d.append(outer_d[0])
			draw_polyline(outer_d, sym_color, 2.6, true)
			var inner_d := PackedVector2Array([
				center + Vector2(0, -sr * 0.54),
				center + Vector2(sr * 0.54, 0),
				center + Vector2(0, sr * 0.54),
				center + Vector2(-sr * 0.54, 0),
				center + Vector2(0, -sr * 0.54),
			])
			draw_polyline(inner_d, gold_detail, 1.8, true)
			draw_circle(center, sr * 0.18, sym_color)
		"raider":
			var dir_sign: float = 1.0 if owner == "crimson" else -1.0
			var arrow := PackedVector2Array([
				center + Vector2(0, sr * dir_sign),
				center + Vector2(sr * 0.84, -sr * 0.70 * dir_sign),
				center + Vector2(0, -sr * 0.24 * dir_sign),
				center + Vector2(-sr * 0.84, -sr * 0.70 * dir_sign),
			])
			draw_colored_polygon(arrow, sym_color)
			draw_line(center + Vector2(-sr * 0.46, -sr * 0.76 * dir_sign), center + Vector2(0, -sr * 0.48 * dir_sign), gold_detail, 1.8, true)
			draw_line(center + Vector2(sr * 0.46, -sr * 0.76 * dir_sign), center + Vector2(0, -sr * 0.48 * dir_sign), gold_detail, 1.8, true)
		"breaker":
			var d1 := Vector2(sr * 0.76, sr * 0.76)
			var d2 := Vector2(sr * 0.76, -sr * 0.76)
			draw_line(center - d1, center + d1, sym_color, 3.4, true)
			draw_line(center - d2, center + d2, sym_color, 3.4, true)
			draw_arc(center, sr * 0.36, 0.0, TAU, 16, gold_detail, 1.6, true)
		"nexus":
			draw_arc(center, sr * 0.90, 0.0, TAU, 28, sym_color, 2.0, true)
			draw_arc(center, sr * 0.50, 0.0, TAU, 22, gold_detail, 1.8, true)
			for i: int in range(4):
				var ang: float = deg_to_rad(90.0 * float(i))
				draw_circle(center + Vector2(cos(ang), sin(ang)) * (sr * 0.90), sr * 0.14, gold_detail)
			draw_circle(center, sr * 0.18, sym_color)
		"shaper":
			var star := PackedVector2Array()
			for i: int in range(8):
				var ang: float = deg_to_rad(45.0 * float(i) - 90.0)
				var rad_i: float = sr * 1.02 if (i % 2 == 0) else sr * 0.34
				star.append(center + Vector2(cos(ang), sin(ang)) * rad_i)
			draw_colored_polygon(star, gold_detail)
			draw_arc(center, sr * 0.58, 0.0, TAU, 24, sym_color * Color(1, 1, 1, 0.55), 1.2, true)
			draw_circle(center, sr * 0.18, base_fill)


func _draw_pressure_overlays(hex_size: float, font: Font) -> void:
	if font == null:
		return
	var badge_font: int = maxi(12, int(hex_size * 0.27))
	for coord: Vector2i in pressure_overlays.keys():
		var info: Dictionary = pressure_overlays[coord]
		var center: Vector2 = coord_to_screen(coord)
		var txt: String = "%d/%d" % [int(info.get("pressure", 0)), int(info.get("resistance", 0))]
		var is_danger: bool = bool(info.get("danger", false))
		var badge_pos: Vector2 = center + Vector2(hex_size * 0.28, -hex_size * 0.60)
		var bg: Color = VarekColors.DANGER if is_danger else Color("#12161E")
		var bw: float = 36.0
		var bh: float = 20.0
		draw_rect(Rect2(badge_pos - Vector2(bw * 0.5, bh * 0.62), Vector2(bw, bh)), bg, true)
		draw_rect(Rect2(badge_pos - Vector2(bw * 0.5, bh * 0.62), Vector2(bw, bh)), VarekColors.GOLD_ACCENT if is_danger else Color("#4C5464"), false, 1.2)
		var ts: Vector2 = font.get_string_size(txt, HORIZONTAL_ALIGNMENT_CENTER, -1, badge_font)
		draw_string(font, badge_pos + Vector2(-ts.x * 0.5, 3.0), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, badge_font, Color("#F2F0EC"))


func _rotated_hex_poly(center: Vector2, hex_radius: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	pts.resize(6)
	for i: int in range(6):
		var angle_rad: float = deg_to_rad(60.0 * float(i) - 30.0) + board_rotation_rad
		pts[i] = center + Vector2(cos(angle_rad), sin(angle_rad)) * hex_radius
	return pts
