extends Control

## Stage 1 interactive board showcase & geometry inspector.
## Lets the developer/player verify all 61 axial hex cells, special zones, all 6 piece symbols,
## active links, valid-move indicators, pressure overlays, zoom, rotation, colorblind modes, and TR/EN localization.

var _board_model: BoardModel
var _board_view: HexBoardView

var _header_title: Label
var _hover_label: Label
var _piece_info_label: Label
var _btn_back: Button
var _btn_rot_l: Button
var _btn_rot_r: Button
var _btn_reset: Button
var _btn_coords: Button
var _btn_links: Button
var _btn_pressure: Button
var _btn_cb: Button
var _btn_lang: Button


func _ready() -> void:
	_board_model = BoardModel.new(GameConfig.get_board_radius())
	_seed_stage1_showcase_pieces()
	_build_ui()
	_apply_showcase_overlays()
	LocalizationManager.locale_changed.connect(func(_l: String) -> void: _refresh_texts())
	ThemeManager.accessibility_changed.connect(func(_m: ThemeManager.ColorblindMode) -> void: _refresh_texts())
	_refresh_texts()


func _seed_stage1_showcase_pieces() -> void:
	# Place one of each of the 6 piece types per side to visually verify all emblems & zones.
	_board_model.set_occupant(Vector2i(0, -4), {"id": "c_root_1", "owner": "crimson", "type": "root"})
	_board_model.set_occupant(Vector2i(1, -4), {"id": "c_bastion_1", "owner": "crimson", "type": "bastion"})
	_board_model.set_occupant(Vector2i(2, -4), {"id": "c_raider_1", "owner": "crimson", "type": "raider"})
	_board_model.set_occupant(Vector2i(1, -3), {"id": "c_breaker_1", "owner": "crimson", "type": "breaker"})
	_board_model.set_occupant(Vector2i(0, -3), {"id": "c_nexus_1", "owner": "crimson", "type": "nexus"})
	_board_model.set_occupant(Vector2i(2, -3), {"id": "c_shaper_1", "owner": "crimson", "type": "shaper"})

	_board_model.set_occupant(Vector2i(0, 4), {"id": "j_root_1", "owner": "jade", "type": "root"})
	_board_model.set_occupant(Vector2i(-1, 4), {"id": "j_bastion_1", "owner": "jade", "type": "bastion"})
	_board_model.set_occupant(Vector2i(-2, 4), {"id": "j_raider_1", "owner": "jade", "type": "raider"})
	_board_model.set_occupant(Vector2i(-1, 3), {"id": "j_breaker_1", "owner": "jade", "type": "breaker"})
	_board_model.set_occupant(Vector2i(0, 3), {"id": "j_nexus_1", "owner": "jade", "type": "nexus"})
	_board_model.set_occupant(Vector2i(-2, 3), {"id": "j_shaper_1", "owner": "jade", "type": "shaper"})


func _apply_showcase_overlays() -> void:
	_board_view.set_connection_links([
		{"from": Vector2i(0, -4), "to": Vector2i(1, -4), "owner": "crimson", "active": true},
		{"from": Vector2i(1, -4), "to": Vector2i(1, -3), "owner": "crimson", "active": true},
		{"from": Vector2i(0, -4), "to": Vector2i(0, -3), "owner": "crimson", "active": true},
		{"from": Vector2i(0, 4), "to": Vector2i(-1, 4), "owner": "jade", "active": true},
		{"from": Vector2i(-1, 4), "to": Vector2i(-1, 3), "owner": "jade", "active": true},
		{"from": Vector2i(0, 4), "to": Vector2i(0, 3), "owner": "jade", "active": true},
	])
	_board_view.set_last_move(Vector2i(0, -3), Vector2i(0, -2))
	_board_view.set_pressure_overlays({
		Vector2i(1, -3): {"pressure": 0, "resistance": 3, "danger": false},
		Vector2i(-1, 3): {"pressure": 0, "resistance": 3, "danger": false},
	})


func _build_ui() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var bg := ColorRect.new()
	bg.color = ThemeManager.BG_PRIMARY
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 20)
	margin.add_theme_constant_override("margin_right", 20)
	margin.add_theme_constant_override("margin_top", 16)
	margin.add_theme_constant_override("margin_bottom", 16)
	add_child(margin)

	var main_vbox := VBoxContainer.new()
	main_vbox.add_theme_constant_override("separation", 12)
	margin.add_child(main_vbox)

	# Top toolbar
	var toolbar := HBoxContainer.new()
	toolbar.add_theme_constant_override("separation", 10)
	main_vbox.add_child(toolbar)

	_btn_back = Button.new()
	_btn_back.pressed.connect(func() -> void: SceneRouter.go_to_scene(SceneRouter.MAIN_MENU_SCENE))
	toolbar.add_child(_btn_back)

	_header_title = Label.new()
	_header_title.add_theme_font_size_override("font_size", 20)
	_header_title.add_theme_color_override("font_color", ThemeManager.GOLD_ACCENT)
	_header_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	toolbar.add_child(_header_title)

	_btn_rot_l = Button.new()
	_btn_rot_l.pressed.connect(func() -> void: _board_view.rotate_board(-60.0))
	toolbar.add_child(_btn_rot_l)

	_btn_rot_r = Button.new()
	_btn_rot_r.pressed.connect(func() -> void: _board_view.rotate_board(60.0))
	toolbar.add_child(_btn_rot_r)

	_btn_reset = Button.new()
	_btn_reset.pressed.connect(func() -> void: _board_view.reset_view())
	toolbar.add_child(_btn_reset)

	_btn_lang = Button.new()
	_btn_lang.pressed.connect(func() -> void: LocalizationManager.toggle_locale())
	toolbar.add_child(_btn_lang)

	# Body split: Board center + Right Inspector
	var body := HBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 14)
	main_vbox.add_child(body)

	var board_panel := PanelContainer.new()
	board_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	board_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	board_panel.add_theme_stylebox_override("panel", ThemeManager.create_panel_style(ThemeManager.BG_SECONDARY, ThemeManager.BORDER, 10, 1))
	body.add_child(board_panel)

	_board_view = HexBoardView.new()
	_board_view.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_board_view.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_board_view.set_board_model(_board_model)
	_board_view.cell_hovered.connect(_on_cell_hovered)
	_board_view.cell_clicked.connect(_on_cell_clicked)
	board_panel.add_child(_board_view)

	# Right inspector panel
	var side_panel := PanelContainer.new()
	side_panel.custom_minimum_size = Vector2(320, 0)
	side_panel.add_theme_stylebox_override("panel", ThemeManager.create_panel_style(ThemeManager.PANEL_BG, ThemeManager.BORDER, 10, 1))
	body.add_child(side_panel)

	var side_vbox := VBoxContainer.new()
	side_vbox.add_theme_constant_override("separation", 12)
	side_panel.add_child(side_vbox)

	_hover_label = Label.new()
	_hover_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_hover_label.add_theme_color_override("font_color", ThemeManager.TEXT_PRIMARY)
	side_vbox.add_child(_hover_label)

	_piece_info_label = Label.new()
	_piece_info_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_piece_info_label.add_theme_color_override("font_color", ThemeManager.TEXT_SECONDARY)
	side_vbox.add_child(_piece_info_label)

	var sep := HSeparator.new()
	side_vbox.add_child(sep)

	_btn_coords = Button.new()
	_btn_coords.pressed.connect(func() -> void:
		_board_view.show_coordinates = not _board_view.show_coordinates
		GameConfig.show_coordinates = _board_view.show_coordinates
		_board_view.queue_redraw()
	)
	side_vbox.add_child(_btn_coords)

	_btn_links = Button.new()
	_btn_links.pressed.connect(func() -> void:
		_board_view.show_connection_lines = not _board_view.show_connection_lines
		GameConfig.show_connection_lines = _board_view.show_connection_lines
		_board_view.queue_redraw()
	)
	side_vbox.add_child(_btn_links)

	_btn_pressure = Button.new()
	_btn_pressure.pressed.connect(func() -> void:
		_board_view.show_pressure_preview = not _board_view.show_pressure_preview
		GameConfig.show_pressure_preview = _board_view.show_pressure_preview
		_board_view.queue_redraw()
	)
	side_vbox.add_child(_btn_pressure)

	_btn_cb = Button.new()
	_btn_cb.pressed.connect(func() -> void: ThemeManager.cycle_colorblind_mode())
	side_vbox.add_child(_btn_cb)


func _refresh_texts() -> void:
	_header_title.text = LocalizationManager.translate_text("BOARD_STAGE1_TITLE")
	_btn_back.text = LocalizationManager.translate_text("BTN_BACK")
	_btn_rot_l.text = LocalizationManager.translate_text("BTN_ROTATE_LEFT")
	_btn_rot_r.text = LocalizationManager.translate_text("BTN_ROTATE_RIGHT")
	_btn_reset.text = LocalizationManager.translate_text("BTN_RESET_VIEW")
	_btn_coords.text = LocalizationManager.translate_text("BTN_TOGGLE_COORDS")
	_btn_links.text = LocalizationManager.translate_text("BTN_TOGGLE_LINKS")
	_btn_pressure.text = LocalizationManager.translate_text("BTN_TOGGLE_PRESSURE")
	_btn_cb.text = "%s: %s" % [
		LocalizationManager.translate_text("BTN_COLORBLIND"),
		LocalizationManager.translate_text(ThemeManager.get_colorblind_label_key()),
	]
	_btn_lang.text = LocalizationManager.current_locale.to_upper()
	_hover_label.text = LocalizationManager.translate_text("BOARD_HOVER_NONE")


func _on_cell_hovered(coord: Vector2i, valid: bool) -> void:
	if not valid:
		_hover_label.text = LocalizationManager.translate_text("BOARD_HOVER_NONE")
		return
	var zone_name: String = LocalizationManager.translate_text(_board_model.get_zone_key(_board_model.get_zone(coord)))
	_hover_label.text = LocalizationManager.translate_text("BOARD_CELL_INFO", {
		"q": coord.x,
		"r": coord.y,
		"s": HexCoord.get_s(coord),
		"zone": zone_name,
	})


func _on_cell_clicked(coord: Vector2i) -> void:
	# Highlight empty adjacent cells as preview valid moves
	var preview_moves: Array[Vector2i] = []
	for n: Vector2i in HexCoord.get_neighbors(coord):
		if _board_model.get_occupant(n) == null:
			preview_moves.append(n)
	_board_view.set_valid_moves(preview_moves)

	var occ: Variant = _board_model.get_occupant(coord)
	if occ != null and typeof(occ) == TYPE_DICTIONARY:
		var piece_dict := occ as Dictionary
		var def: PieceDefinition = PieceRegistry.get_definition(str(piece_dict.get("type", "")))
		if def != null:
			var owner_key: String = "PLAYER_CRIMSON" if str(piece_dict.get("owner", "")) == "crimson" else "PLAYER_JADE"
			_piece_info_label.text = "%s %s (%s)\nMove: %d | Pressure: %d | Resistance: %d\n%s" % [
				def.symbol,
				LocalizationManager.translate_text(def.name_key),
				LocalizationManager.translate_text(owner_key),
				def.move_range,
				def.pressure,
				def.base_resistance,
				LocalizationManager.translate_text(def.description_key),
			]
			return
	_piece_info_label.text = ""
