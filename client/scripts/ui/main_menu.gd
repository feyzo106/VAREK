extends Control

## VAREK Main Menu — High-fidelity 1080p Obsidian Dark + Metallic Gold UI with Cinzel & Inter typography.
## Left column: Hex-Cube Logo, Cinzel Gold VAREK title, slogan, framed metallic gold CTA "Oyna",
## 6 crisp obsidian mode buttons, and 4 bottom utility buttons.
## Top-right: Rounded capsule bar (Profil | Maç Geçmişi | Liderlik Tablosu) + compact TR/EN switch.
## Right hero: Procedural 3-layer luminous golden hexagonal constellation (VarekConstellation).
## All modals use unified high-readability 1080p typography (no tiny text anywhere!).

var _buttons: Dictionary = {}
var _title_lbl: Label
var _slogan_lbl: Label
var _lang_btn: Button

# Unified Obsidian + Gold Modal Shell
var _modal_bg: ColorRect
var _modal_card: PanelContainer
var _modal_title: Label
var _modal_subtitle: Label
var _modal_direct_box: VBoxContainer
var _modal_scroll: ScrollContainer
var _modal_scroll_box: VBoxContainer
var _modal_content_box: VBoxContainer
var _modal_close_btn: Button

const AI_TIERS_TR: PackedStringArray = [
	"Başlangıç",
	"Çırak",
	"Usta Adayı",
	"Taktisyen",
	"Stratejist",
	"Usta",
	"Büyükusta",
	"Yükselen",
]


func _ready() -> void:
	_build_ui()
	LocalizationManager.locale_changed.connect(func(_l: String) -> void: _refresh_texts())
	_refresh_texts()
	_maybe_run_cli_exe_selftest()


func _maybe_run_cli_exe_selftest() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var mode: String = ""
	var sync_file: String = ""
	for a: String in args:
		if a.begins_with("--varek-mp-role="):
			mode = a.substr("--varek-mp-role=".length())
		elif a.begins_with("--varek-mp-sync="):
			sync_file = a.substr("--varek-mp-sync=".length())
		elif a == "--varek-smoke":
			mode = "smoke"
	if mode.is_empty():
		return
	call_deferred("_exec_cli_selftest", mode, sync_file)


func _exec_cli_selftest(mode: String, sync_file: String) -> void:
	if mode == "smoke":
		await get_tree().process_frame
		await get_tree().process_frame
		var slogan: String = LocalizationManager.translate_text("GAME_SLOGAN")
		var ok_loc: bool = slogan == "Güç, bağlantıdan doğar." or slogan == "Power Through Connection."
		print("[VAREK_EXE_SMOKE] OK release=%s loc_ok=%s http=%s ws=%s" % [str(SettingsManager.is_release_build()), str(ok_loc), SettingsManager.server_http_url, SettingsManager.server_ws_url])
		get_tree().quit(0 if ok_loc else 10)
		return

	# Full 2-EXE independent multiplayer verification (host + guest processes)
	var ctx: Dictionary = {
		"authed": false,
		"code": "",
		"players": 0,
		"room_status": "",
		"mid": "",
		"col": "",
		"st": {},
		"ver": -1,
		"reconn_sync": false,
		"opp_reconn": false,
	}
	NetworkClient.authenticated.connect(func(_u: String, _n: String, _g: bool) -> void: ctx["authed"] = true)
	NetworkClient.room_updated.connect(func(r: Dictionary) -> void:
		ctx["code"] = str(r.get("roomCode", ""))
		ctx["players"] = (r.get("players", []) as Array).size()
		ctx["room_status"] = str(r.get("status", ""))
	)
	NetworkClient.match_started.connect(func(mid: String, _rc: String, col: String, _opp: String, st: Dictionary) -> void:
		ctx["mid"] = mid
		ctx["col"] = col
		ctx["st"] = st
		ctx["ver"] = int(st.get("stateVersion", 0))
	)
	NetworkClient.game_state_updated.connect(func(st: Dictionary) -> void:
		ctx["st"] = st
		ctx["ver"] = int(st.get("stateVersion", 0))
	)
	NetworkClient.reconnected_to_match.connect(func(_mid: String) -> void: ctx["reconn_sync"] = true)
	NetworkClient.opponent_reconnected.connect(func(_n: String) -> void: ctx["opp_reconn"] = true)

	var wait_for := func(pred: Callable, sec: float) -> bool:
		var t0: int = Time.get_ticks_msec()
		while (Time.get_ticks_msec() - t0) < int(sec * 1000.0):
			if pred.call():
				return true
			await get_tree().process_frame
		return false

	NetworkClient.connect_to_server("EXE_Host" if mode == "host" else "EXE_Guest")
	if not await wait_for.call(func() -> bool: return bool(ctx["authed"]), 10.0):
		print("[VAREK_EXE_MP:%s] FAIL auth timeout" % mode)
		get_tree().quit(2)
		return

	if mode == "host":
		NetworkClient.create_room("", "rapid", "EXE Arena", "crimson", "balanced")
		if not await wait_for.call(func() -> bool: return str(ctx["code"]).length() == 6, 8.0):
			print("[VAREK_EXE_MP:host] FAIL create_room")
			get_tree().quit(3)
			return
		var f := FileAccess.open(sync_file, FileAccess.WRITE)
		f.store_string(str(ctx["code"]))
		f.close()
		if not await wait_for.call(func() -> bool: return int(ctx["players"]) == 2, 12.0):
			print("[VAREK_EXE_MP:host] FAIL guest did not join")
			get_tree().quit(4)
			return
		NetworkClient.set_ready(true)
		if not await wait_for.call(func() -> bool: return str(ctx["room_status"]) == "ready", 10.0):
			print("[VAREK_EXE_MP:host] FAIL room not ready")
			get_tree().quit(5)
			return
		NetworkClient.start_match()
	else:
		if not await wait_for.call(func() -> bool: return FileAccess.file_exists(sync_file) and FileAccess.get_file_as_string(sync_file).strip_edges().length() == 6, 12.0):
			print("[VAREK_EXE_MP:guest] FAIL room code file missing")
			get_tree().quit(3)
			return
		var code_in: String = FileAccess.get_file_as_string(sync_file).strip_edges()
		NetworkClient.join_room(code_in, "")
		if not await wait_for.call(func() -> bool: return int(ctx["players"]) == 2, 8.0):
			print("[VAREK_EXE_MP:guest] FAIL join_room")
			get_tree().quit(4)
			return
		NetworkClient.set_ready(true)

	if not await wait_for.call(func() -> bool: return not str(ctx["mid"]).is_empty(), 10.0):
		print("[VAREK_EXE_MP:%s] FAIL match_started" % mode)
		get_tree().quit(6)
		return

	var st0: Dictionary = ctx["st"]
	var v0: int = int(ctx["ver"])
	NetworkClient.send_match_loaded(str(ctx["mid"]))
	if str(st0.get("activePlayer", "")) == str(ctx["col"]):
		var my_c: String = str(ctx["col"])
		var target_r: int = -2 if my_c == "crimson" else 2
		for p: Dictionary in st0.get("pieces", []):
			if str(p["owner"]) == my_c and str(p["zone"]) == "board" and p["coord"] != null and int(p["coord"]["r"]) == (-3 if my_c == "crimson" else 3):
				NetworkClient.send_move(str(ctx["mid"]), v0, {"type": "MOVE", "pieceId": str(p["id"]), "target": {"q": int(p["coord"]["q"]), "r": target_r}})
				break

	if not await wait_for.call(func() -> bool: return int(ctx["ver"]) > v0, 10.0):
		print("[VAREK_EXE_MP:%s] FAIL move sync" % mode)
		get_tree().quit(7)
		return

	var synced_hash: String = str((ctx["st"] as Dictionary).get("stateHash", ""))

	# Verify live disconnect + automatic reconnect STATE_SYNC on host EXE!
	if mode == "host":
		NetworkClient._ws.close(1001, "sim_drop")
		if not await wait_for.call(func() -> bool: return bool(ctx["reconn_sync"]), 10.0):
			print("[VAREK_EXE_MP:host] FAIL reconnect STATE_SYNC")
			get_tree().quit(8)
			return
	else:
		if not await wait_for.call(func() -> bool: return bool(ctx["opp_reconn"]), 12.0):
			print("[VAREK_EXE_MP:guest] FAIL opponent_reconnected")
			get_tree().quit(8)
			return

	print("[VAREK_EXE_MP:%s] PASS room=%s match=%s ver=%d hash=%s reconn=OK" % [mode, str(ctx["code"]), str(ctx["mid"]).substr(0, 8), int(ctx["ver"]), synced_hash.substr(0, 12)])
	NetworkClient.disconnect_from_server()
	get_tree().quit(0)


func _unhandled_input(event: InputEvent) -> void:
	if _modal_bg != null and _modal_bg.visible and event is InputEventKey:
		var ke := event as InputEventKey
		if ke.pressed and not ke.echo and ke.keycode == KEY_ESCAPE:
			_close_modal()
			get_viewport().set_input_as_handled()


func _build_ui() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	# 1. Deep Obsidian Honeycomb Background
	var bg := HexBackground.new()
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	# 2. Main Layout Split (Spacious 1080p Left Column + Right Luminous Constellation)
	var outer_margin := MarginContainer.new()
	outer_margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	outer_margin.add_theme_constant_override("margin_left", 84)
	outer_margin.add_theme_constant_override("margin_right", 52)
	outer_margin.add_theme_constant_override("margin_top", 32)
	outer_margin.add_theme_constant_override("margin_bottom", 36)
	add_child(outer_margin)

	var main_hbox := HBoxContainer.new()
	main_hbox.add_theme_constant_override("separation", 40)
	outer_margin.add_child(main_hbox)

	# --- LEFT MENU COLUMN (Commanding 440px width for 1920x1080 readability) ---
	var left_center := CenterContainer.new()
	left_center.custom_minimum_size = Vector2(448, 0)
	left_center.size_flags_vertical = Control.SIZE_EXPAND_FILL
	main_hbox.add_child(left_center)

	var left_stack := VBoxContainer.new()
	left_stack.custom_minimum_size = Vector2(440, 0)
	left_stack.alignment = BoxContainer.ALIGNMENT_CENTER
	left_stack.add_theme_constant_override("separation", 12)
	left_center.add_child(left_stack)

	# Logo emblem
	var logo_rect := TextureRect.new()
	logo_rect.custom_minimum_size = Vector2(112, 112)
	logo_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	logo_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	logo_rect.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var icon_res: Resource = load("res://assets/icons/varek_icon.svg")
	if icon_res is Texture2D:
		logo_rect.texture = icon_res as Texture2D
	left_stack.add_child(logo_rect)

	_title_lbl = Label.new()
	_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ThemeManager.apply_display_font(_title_lbl, 68)
	_title_lbl.add_theme_color_override("font_color", Color("#E8CA8C"))
	left_stack.add_child(_title_lbl)

	_slogan_lbl = Label.new()
	_slogan_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_slogan_lbl.add_theme_font_size_override("font_size", 20)
	_slogan_lbl.add_theme_color_override("font_color", Color("#B2B7C2"))
	left_stack.add_child(_slogan_lbl)

	var spacer_top := Control.new()
	spacer_top.custom_minimum_size = Vector2(0, 14)
	left_stack.add_child(spacer_top)

	# Primary Metallic Gold CTA Button ("Oyna") with outer gold frame
	var play_pair: Dictionary = _make_framed_gold_cta("", func() -> void: _on_action("play"), 58, 24)
	left_stack.add_child(play_pair["frame"] as PanelContainer)
	_buttons["play"] = play_pair["button"] as Button

	# 6 Sleek Obsidian Stack Buttons
	var stack_ids: PackedStringArray = [
		"ranked",
		"vs_ai",
		"play_friends",
		"local",
		"puzzles",
		"rules",
	]
	for sid: String in stack_ids:
		var b := Button.new()
		b.custom_minimum_size = Vector2(0, 52)
		ThemeManager.apply_bold_font(b, 20)
		b.add_theme_stylebox_override("normal", _create_obsidian_btn_style(Color("#161A21"), Color("#3C4250")))
		b.add_theme_stylebox_override("hover", _create_obsidian_btn_style(Color("#1F2530"), Color("#C6A66B")))
		b.add_theme_stylebox_override("pressed", _create_obsidian_btn_style(Color("#101318"), Color("#E5CC96")))
		b.add_theme_stylebox_override("focus", _create_obsidian_btn_style(Color("#1F2530"), Color("#C6A66B")))
		b.add_theme_color_override("font_color", Color("#EFECE6"))
		b.add_theme_color_override("font_hover_color", Color("#F0D69A"))
		b.pressed.connect(_on_action.bind(sid))
		left_stack.add_child(b)
		_buttons[sid] = b

	var spacer_bot := Control.new()
	spacer_bot.custom_minimum_size = Vector2(0, 10)
	left_stack.add_child(spacer_bot)

	# 4 Bottom Utility Buttons (Eğitim | Ayarlar | Yapımcılar | Çıkış)
	var util_row := HBoxContainer.new()
	util_row.add_theme_constant_override("separation", 10)
	left_stack.add_child(util_row)
	for uid: String in ["tutorial", "settings", "credits", "quit"]:
		var ub := Button.new()
		ub.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		ub.custom_minimum_size = Vector2(0, 44)
		ThemeManager.apply_bold_font(ub, 16)
		ub.add_theme_stylebox_override("normal", _create_obsidian_btn_style(Color("#13171D"), Color("#383E4B"), 6))
		ub.add_theme_stylebox_override("hover", _create_obsidian_btn_style(Color("#1D232D"), Color("#C6A66B"), 6))
		ub.add_theme_stylebox_override("pressed", _create_obsidian_btn_style(Color("#0D1015"), Color("#E5CC96"), 6))
		ub.add_theme_color_override("font_color", Color("#DCDFE6"))
		ub.add_theme_color_override("font_hover_color", Color("#F0D69A"))
		ub.pressed.connect(_on_action.bind(uid))
		util_row.add_child(ub)
		_buttons[uid] = ub

	# --- RIGHT HERO COLUMN (Top-Right Pill Bar + Luminous Golden Constellation) ---
	var right_vbox := VBoxContainer.new()
	right_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_vbox.size_flags_vertical = Control.SIZE_EXPAND_FILL
	main_hbox.add_child(right_vbox)

	var top_bar_h := HBoxContainer.new()
	top_bar_h.alignment = BoxContainer.ALIGNMENT_END
	top_bar_h.add_theme_constant_override("separation", 12)
	right_vbox.add_child(top_bar_h)

	var pill_panel := PanelContainer.new()
	pill_panel.add_theme_stylebox_override("panel", _create_obsidian_btn_style(Color("#12151B"), Color("#3A404E"), 8))
	top_bar_h.add_child(pill_panel)

	var pill_h := HBoxContainer.new()
	pill_h.add_theme_constant_override("separation", 8)
	pill_panel.add_child(pill_h)

	for pid: String in ["profile", "history", "leaderboard"]:
		var pb := Button.new()
		pb.custom_minimum_size = Vector2(0, 40)
		ThemeManager.apply_bold_font(pb, 17)
		pb.add_theme_stylebox_override("normal", _create_obsidian_btn_style(Color("#191D25"), Color("#383E4C"), 6))
		pb.add_theme_stylebox_override("hover", _create_obsidian_btn_style(Color("#242A36"), Color("#C6A66B"), 6))
		pb.add_theme_color_override("font_color", Color("#EAE7E0"))
		pb.add_theme_color_override("font_hover_color", Color("#F0D69A"))
		pb.pressed.connect(_on_action.bind(pid))
		pill_h.add_child(pb)
		_buttons[pid] = pb

	_lang_btn = Button.new()
	_lang_btn.custom_minimum_size = Vector2(66, 46)
	ThemeManager.apply_bold_font(_lang_btn, 16)
	_lang_btn.add_theme_stylebox_override("normal", _create_obsidian_btn_style(Color("#12151B"), Color("#3A404E"), 7))
	_lang_btn.add_theme_stylebox_override("hover", _create_obsidian_btn_style(Color("#1F2530"), Color("#C6A66B"), 7))
	_lang_btn.pressed.connect(func() -> void:
		var next_loc: String = LocalizationManager.toggle_locale()
		SettingsManager.language = next_loc
		SettingsManager.save_settings()
		AudioManager.play_ui("ui_click")
	)
	top_bar_h.add_child(_lang_btn)

	# Glowing 3-layer golden hexagonal constellation
	var constellation := VarekConstellation.new()
	constellation.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	constellation.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right_vbox.add_child(constellation)

	# 3. Unified Obsidian + Metallic Gold Modal Shell
	_build_modal_shell()


# ==================== SHARED STYLE HELPERS ====================

func _create_gold_cta_style(bright: bool) -> StyleBoxTexture:
	var grad := Gradient.new()
	grad.offsets = PackedFloat32Array([0.0, 0.35, 0.65, 1.0])
	if bright:
		grad.colors = PackedColorArray([Color("#C9A563"), Color("#F0D99F"), Color("#E5C989"), Color("#BA9452")])
	else:
		grad.colors = PackedColorArray([Color("#AE894B"), Color("#E3C78C"), Color("#D2B170"), Color("#9D783D")])
	var tex := GradientTexture2D.new()
	tex.gradient = grad
	tex.width = 256
	tex.height = 56
	tex.fill_from = Vector2(0, 0.5)
	tex.fill_to = Vector2(1, 0.5)
	var sb := StyleBoxTexture.new()
	sb.texture = tex
	sb.content_margin_left = 20.0
	sb.content_margin_right = 20.0
	sb.content_margin_top = 10.0
	sb.content_margin_bottom = 10.0
	return sb


func _make_framed_gold_cta(label_text: String, cb: Callable, min_h: int = 52, font_sz: int = 20) -> Dictionary:
	var frame := PanelContainer.new()
	var frame_style := StyleBoxFlat.new()
	frame_style.bg_color = Color(0, 0, 0, 0)
	frame_style.border_color = Color("#C6A66B")
	frame_style.set_border_width_all(1)
	frame_style.set_corner_radius_all(7)
	frame_style.set_content_margin_all(3)
	frame.add_theme_stylebox_override("panel", frame_style)

	var btn := Button.new()
	btn.text = label_text
	btn.custom_minimum_size = Vector2(0, min_h)
	ThemeManager.apply_bold_font(btn, font_sz)
	btn.add_theme_color_override("font_color", Color("#08090B"))
	btn.add_theme_color_override("font_hover_color", Color("#050607"))
	btn.add_theme_color_override("font_pressed_color", Color("#050607"))
	btn.add_theme_color_override("font_focus_color", Color("#050607"))
	btn.add_theme_stylebox_override("normal", _create_gold_cta_style(false))
	btn.add_theme_stylebox_override("hover", _create_gold_cta_style(true))
	btn.add_theme_stylebox_override("pressed", _create_gold_cta_style(false))
	btn.add_theme_stylebox_override("focus", _create_gold_cta_style(true))
	btn.pressed.connect(cb)
	frame.add_child(btn)
	return {"frame": frame, "button": btn}


func _create_obsidian_btn_style(bg_col: Color, border_col: Color, radius: int = 7) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg_col
	sb.border_color = border_col
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = 16.0
	sb.content_margin_right = 16.0
	sb.content_margin_top = 8.0
	sb.content_margin_bottom = 8.0
	return sb


func _make_inner_card_style(border_col: Color = Color("#323A4A"), bg_col: Color = Color("#151A22"), pad: int = 16) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg_col
	sb.border_color = border_col
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(8)
	sb.set_content_margin_all(pad)
	return sb


func _make_gold_hairline() -> ColorRect:
	var line := ColorRect.new()
	line.custom_minimum_size = Vector2(0, 1)
	line.color = Color(VarekColors.GOLD_ACCENT.r, VarekColors.GOLD_ACCENT.g, VarekColors.GOLD_ACCENT.b, 0.52)
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return line


func _make_modal_header_style() -> StyleBoxTexture:
	var grad := Gradient.new()
	grad.offsets = PackedFloat32Array([0.0, 0.55, 1.0])
	grad.colors = PackedColorArray([Color("#2B2419"), Color("#181B23"), Color("#12151D")])
	var tex := GradientTexture2D.new()
	tex.gradient = grad
	tex.width = 512
	tex.height = 68
	tex.fill_from = Vector2(0, 0.5)
	tex.fill_to = Vector2(1, 0.5)
	var sb := StyleBoxTexture.new()
	sb.texture = tex
	sb.content_margin_left = 22.0
	sb.content_margin_right = 18.0
	sb.content_margin_top = 16.0
	sb.content_margin_bottom = 16.0
	return sb


func _make_section_label(txt: String) -> Label:
	var l := Label.new()
	l.text = txt
	ThemeManager.apply_display_font(l, 16)
	l.add_theme_color_override("font_color", Color("#E2C282"))
	return l


func _make_styled_line_edit(initial: String, placeholder: String) -> LineEdit:
	var le := LineEdit.new()
	le.text = initial
	le.placeholder_text = placeholder
	le.custom_minimum_size = Vector2(0, 44)
	le.add_theme_font_size_override("font_size", 17)
	le.add_theme_stylebox_override("normal", _create_obsidian_btn_style(Color("#0F131A"), Color("#3A4354"), 7))
	le.add_theme_stylebox_override("focus", _create_obsidian_btn_style(Color("#141923"), Color("#C6A66B"), 7))
	le.add_theme_color_override("font_color", Color("#EFECE6"))
	return le


# ==================== UNIFIED MODAL SHELL (HIGH-READABILITY 1080P) ====================

func _build_modal_shell() -> void:
	_modal_bg = ColorRect.new()
	_modal_bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_modal_bg.color = Color(0.015, 0.018, 0.026, 0.85)
	_modal_bg.visible = false
	add_child(_modal_bg)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_modal_bg.add_child(center)

	_modal_card = PanelContainer.new()
	_modal_card.custom_minimum_size = Vector2(840, 0)
	var card_sb := StyleBoxFlat.new()
	card_sb.bg_color = Color("#11151C")
	card_sb.border_color = Color("#C6A66B")
	card_sb.set_border_width_all(1)
	card_sb.set_corner_radius_all(12)
	card_sb.set_content_margin_all(1)
	_modal_card.add_theme_stylebox_override("panel", card_sb)
	center.add_child(_modal_card)

	var outer_v := VBoxContainer.new()
	outer_v.add_theme_constant_override("separation", 0)
	_modal_card.add_child(outer_v)

	# Gradient Header Strip with VAREK Hex Crest + Cinzel Title + Top-right X
	var hdr_panel := PanelContainer.new()
	hdr_panel.add_theme_stylebox_override("panel", _make_modal_header_style())
	outer_v.add_child(hdr_panel)

	var hdr_h := HBoxContainer.new()
	hdr_h.add_theme_constant_override("separation", 14)
	hdr_panel.add_child(hdr_h)

	var hdr_icon := TextureRect.new()
	hdr_icon.custom_minimum_size = Vector2(36, 36)
	hdr_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	hdr_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	hdr_icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var icon_res: Resource = load("res://assets/icons/varek_icon.svg")
	if icon_res is Texture2D:
		hdr_icon.texture = icon_res as Texture2D
	hdr_h.add_child(hdr_icon)

	var title_v := VBoxContainer.new()
	title_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_v.add_theme_constant_override("separation", 3)
	hdr_h.add_child(title_v)

	_modal_title = Label.new()
	ThemeManager.apply_display_font(_modal_title, 28)
	_modal_title.add_theme_color_override("font_color", Color("#EDD196"))
	title_v.add_child(_modal_title)

	_modal_subtitle = Label.new()
	_modal_subtitle.add_theme_font_size_override("font_size", 15)
	_modal_subtitle.add_theme_color_override("font_color", Color("#B0B6C4"))
	title_v.add_child(_modal_subtitle)

	var x_btn := Button.new()
	x_btn.text = "✕"
	x_btn.custom_minimum_size = Vector2(40, 40)
	x_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	ThemeManager.apply_bold_font(x_btn, 18)
	x_btn.add_theme_stylebox_override("normal", _create_obsidian_btn_style(Color("#191E28"), Color("#3F485A"), 7))
	x_btn.add_theme_stylebox_override("hover", _create_obsidian_btn_style(Color("#2D1C20"), Color("#D95353"), 7))
	x_btn.add_theme_color_override("font_color", Color("#DCDFE8"))
	x_btn.pressed.connect(_close_modal)
	hdr_h.add_child(x_btn)

	outer_v.add_child(_make_gold_hairline())

	# Smart Body (Auto-fitting Direct Box OR Scrollable Box)
	var body_pad := MarginContainer.new()
	body_pad.add_theme_constant_override("margin_left", 24)
	body_pad.add_theme_constant_override("margin_right", 24)
	body_pad.add_theme_constant_override("margin_top", 20)
	body_pad.add_theme_constant_override("margin_bottom", 18)
	outer_v.add_child(body_pad)

	var body_holder := VBoxContainer.new()
	body_holder.add_theme_constant_override("separation", 0)
	body_pad.add_child(body_holder)

	_modal_direct_box = VBoxContainer.new()
	_modal_direct_box.add_theme_constant_override("separation", 14)
	body_holder.add_child(_modal_direct_box)

	_modal_scroll = ScrollContainer.new()
	_modal_scroll.visible = false
	body_holder.add_child(_modal_scroll)

	var scroll_pad := MarginContainer.new()
	scroll_pad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll_pad.add_theme_constant_override("margin_right", 12)
	_modal_scroll.add_child(scroll_pad)

	_modal_scroll_box = VBoxContainer.new()
	_modal_scroll_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_modal_scroll_box.add_theme_constant_override("separation", 14)
	scroll_pad.add_child(_modal_scroll_box)

	_modal_content_box = _modal_direct_box

	# Footer divider + Close button
	var foot_line := ColorRect.new()
	foot_line.custom_minimum_size = Vector2(0, 1)
	foot_line.color = Color("#262C38")
	foot_line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	outer_v.add_child(foot_line)

	var foot_pad := MarginContainer.new()
	foot_pad.add_theme_constant_override("margin_left", 24)
	foot_pad.add_theme_constant_override("margin_right", 24)
	foot_pad.add_theme_constant_override("margin_top", 12)
	foot_pad.add_theme_constant_override("margin_bottom", 14)
	outer_v.add_child(foot_pad)

	var foot_h := HBoxContainer.new()
	foot_h.alignment = BoxContainer.ALIGNMENT_END
	foot_pad.add_child(foot_h)

	_modal_close_btn = Button.new()
	_modal_close_btn.custom_minimum_size = Vector2(124, 42)
	ThemeManager.apply_bold_font(_modal_close_btn, 16)
	_modal_close_btn.add_theme_stylebox_override("normal", _create_obsidian_btn_style(Color("#171C24"), Color("#424A5C"), 7))
	_modal_close_btn.add_theme_stylebox_override("hover", _create_obsidian_btn_style(Color("#222836"), Color("#C6A66B"), 7))
	_modal_close_btn.add_theme_color_override("font_color", Color("#E6E4DE"))
	_modal_close_btn.add_theme_color_override("font_hover_color", Color("#F0D69A"))
	_modal_close_btn.pressed.connect(_close_modal)
	foot_h.add_child(_modal_close_btn)


func _close_modal() -> void:
	_modal_bg.visible = false
	AudioManager.play_ui("ui_click")


func _open_modal(title: String, subtitle: String = "", width: int = 840, scroll_height: int = 0) -> void:
	for c: Node in _modal_direct_box.get_children():
		c.queue_free()
	for c: Node in _modal_scroll_box.get_children():
		c.queue_free()

	_modal_card.custom_minimum_size = Vector2(width, 0)
	_modal_title.text = title
	_modal_subtitle.text = subtitle
	_modal_subtitle.visible = not subtitle.is_empty()

	if scroll_height > 0:
		_modal_direct_box.visible = false
		_modal_scroll.visible = true
		_modal_scroll.custom_minimum_size = Vector2(0, scroll_height)
		_modal_content_box = _modal_scroll_box
	else:
		_modal_direct_box.visible = true
		_modal_scroll.visible = false
		_modal_content_box = _modal_direct_box

	_modal_bg.visible = true


func _add_modal_text(txt: String, col: Color = Color("#EAE7E0"), font_sz: int = 17) -> Label:
	var l := Label.new()
	l.text = txt
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override("font_size", font_sz)
	l.add_theme_color_override("font_color", col)
	_modal_content_box.add_child(l)
	return l


func _refresh_texts() -> void:
	_title_lbl.text = LocalizationManager.translate_text("GAME_TITLE")
	_slogan_lbl.text = LocalizationManager.translate_text("GAME_SLOGAN")
	_lang_btn.text = LocalizationManager.current_locale.to_upper()
	_modal_close_btn.text = LocalizationManager.translate_text("BTN_CLOSE")

	var key_map: Dictionary = {
		"play": "MENU_PLAY",
		"ranked": "MENU_RANKED",
		"vs_ai": "MENU_VS_AI",
		"play_friends": "MENU_PLAY_FRIENDS",
		"local": "MENU_LOCAL",
		"puzzles": "MENU_PUZZLES",
		"rules": "MENU_RULES",
		"tutorial": "MENU_TUTORIAL",
		"settings": "MENU_SETTINGS",
		"credits": "MENU_CREDITS",
		"quit": "MENU_QUIT",
		"profile": "MENU_PROFILE",
		"history": "MENU_HISTORY",
		"leaderboard": "MENU_LEADERBOARD",
	}
	for id: String in key_map.keys():
		if _buttons.has(id):
			(_buttons[id] as Button).text = LocalizationManager.translate_text(str(key_map[id]))


func _on_action(action_id: String) -> void:
	AudioManager.play_ui("ui_click")
	match action_id:
		"play":
			_show_mode_picker()
		"local":
			MatchSession.configure_local("rapid", 600, 5)
			SceneRouter.go_to_scene(SceneRouter.MATCH_SCENE)
		"play_friends":
			SceneRouter.go_to_scene(SceneRouter.LOBBY_SCENE)
		"vs_ai":
			_show_ai_setup()
		"ranked":
			_show_ranked_modal()
		"tutorial":
			SceneRouter.go_to_scene(SceneRouter.TUTORIAL_HUB_SCENE)
		"puzzles":
			_show_puzzle_picker()
		"rules":
			_show_rules_modal()
		"settings":
			_show_settings_modal()
		"profile":
			_show_profile_modal()
		"history":
			_show_history_modal()
		"leaderboard":
			_show_leaderboard_modal()
		"credits":
			_show_credits_modal()
		"quit":
			_show_quit_confirm()


# ==================== REDESIGNED HIGH-READABILITY 1080P MODALS ====================

func _show_mode_picker() -> void:
	_open_modal("Oyun Modu Seç", "VAREK — Güç, bağlantıdan doğar.", 880, 0)

	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 16)
	grid.add_theme_constant_override("v_separation", 16)
	_modal_content_box.add_child(grid)

	var modes: Array[Dictionary] = [
		{
			"title": "◆  Yerel İki Oyunculu Maç",
			"desc": "Aynı bilgisayarda Kızıl ve Yeşim olarak karşılıklı strateji düellosu.",
			"tag": "Çevrimdışı • Rapid 10+5",
			"accent": Color("#E2C282"),
			"cb": func() -> void: MatchSession.configure_local("rapid", 600, 5); SceneRouter.go_to_scene(SceneRouter.MATCH_SCENE),
		},
		{
			"title": "✧  Yapay Zekâya Karşı",
			"desc": "Novice'ten Ascendant'a 8 farklı zorluk seviyesinde taktik antrenman.",
			"tag": "Çevrimdışı • 8 Seviye",
			"accent": Color("#EE8686"),
			"cb": func() -> void: _show_ai_setup(),
		},
		{
			"title": "◎  Arkadaşlarla Online Oda",
			"desc": "6 karakterli güvenli oda koduyla internet üzerinden gerçek zamanlı maç.",
			"tag": "Authoritative Server • WSS",
			"accent": Color("#6DD3BD"),
			"cb": func() -> void: SceneRouter.go_to_scene(SceneRouter.LOBBY_SCENE),
		},
		{
			"title": "●  Eğitim Akademisi",
			"desc": "4 kategori ve 29 uygulamalı etkileşimli dersle VAREK'i sıfırdan öğren.",
			"tag": "4 Kategori • 29 Ders",
			"accent": Color("#E5CC96"),
			"cb": func() -> void: SceneRouter.go_to_scene(SceneRouter.TUTORIAL_HUB_SCENE),
		},
	]

	for m: Dictionary in modes:
		var card_btn := Button.new()
		card_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card_btn.custom_minimum_size = Vector2(0, 136)
		card_btn.add_theme_stylebox_override("normal", _create_obsidian_btn_style(Color("#151A22"), Color("#343C4D"), 9))
		card_btn.add_theme_stylebox_override("hover", _create_obsidian_btn_style(Color("#1D2432"), m["accent"] as Color, 9))
		card_btn.add_theme_stylebox_override("pressed", _create_obsidian_btn_style(Color("#11151C"), Color("#E5CC96"), 9))
		card_btn.pressed.connect(m["cb"] as Callable)
		grid.add_child(card_btn)

		var pad := MarginContainer.new()
		pad.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pad.add_theme_constant_override("margin_left", 18)
		pad.add_theme_constant_override("margin_right", 18)
		pad.add_theme_constant_override("margin_top", 14)
		pad.add_theme_constant_override("margin_bottom", 14)
		card_btn.add_child(pad)

		var v := VBoxContainer.new()
		v.mouse_filter = Control.MOUSE_FILTER_IGNORE
		v.add_theme_constant_override("separation", 6)
		pad.add_child(v)

		var t := Label.new()
		t.text = str(m["title"])
		t.mouse_filter = Control.MOUSE_FILTER_IGNORE
		ThemeManager.apply_display_font(t, 20)
		t.add_theme_color_override("font_color", m["accent"] as Color)
		v.add_child(t)

		var d := Label.new()
		d.text = str(m["desc"])
		d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		d.mouse_filter = Control.MOUSE_FILTER_IGNORE
		d.add_theme_font_size_override("font_size", 15)
		d.add_theme_color_override("font_color", Color("#D5D9E2"))
		v.add_child(d)

		var tag := Label.new()
		tag.text = str(m["tag"])
		tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tag.add_theme_font_size_override("font_size", 14)
		tag.add_theme_color_override("font_color", Color("#9CA3B2"))
		v.add_child(tag)


func _show_ai_setup() -> void:
	_open_modal("Yapay Zekâya Karşı", "Zorluk seviyesini, tarafını ve süreyi seç — tamamen çevrimdışı çalışır.", 900, 0)

	var pm: Node = get_node_or_null("/root/ProfileManager")
	var default_col: String = str(pm.get("favorite_color")) if pm != null else "crimson"
	var sel: Dictionary = {
		"diff": 3,
		"color": default_col,
		"time_id": "unlimited",
		"init_sec": 0,
		"inc_sec": 0,
	}

	# 1. Zorluk Seviyesi (2x4 Interactive Cards)
	_modal_content_box.add_child(_make_section_label("ZORLUK SEVİYESİ (8 KADEMELİ YAPAY ZEKÂ)"))

	var diff_grid := GridContainer.new()
	diff_grid.columns = 4
	diff_grid.add_theme_constant_override("h_separation", 10)
	diff_grid.add_theme_constant_override("v_separation", 10)
	_modal_content_box.add_child(diff_grid)

	var diff_btns: Array[Button] = []
	var refresh_diff := func() -> void:
		for i: int in range(diff_btns.size()):
			var active: bool = (i + 1 == int(sel["diff"]))
			diff_btns[i].add_theme_stylebox_override("normal", _create_obsidian_btn_style(
				Color("#242B3B") if active else Color("#151A22"),
				Color("#E8CA8C") if active else Color("#343C4D"), 8
			))
			diff_btns[i].add_theme_color_override("font_color", Color("#F6E4B4") if active else Color("#E0E2E8"))

	for i: int in range(VarekAI.DIFFICULTY_NAMES.size()):
		var b := Button.new()
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size = Vector2(0, 68)
		ThemeManager.apply_bold_font(b, 16)
		b.text = "%d. %s\n%s" % [i + 1, VarekAI.DIFFICULTY_NAMES[i], AI_TIERS_TR[i]]
		b.add_theme_stylebox_override("hover", _create_obsidian_btn_style(Color("#202736"), Color("#C6A66B"), 8))
		var lvl: int = i + 1
		b.pressed.connect(func() -> void:
			sel["diff"] = lvl
			AudioManager.play_ui("ui_click")
			refresh_diff.call()
		)
		diff_grid.add_child(b)
		diff_btns.append(b)
	refresh_diff.call()

	# 2. Taraf Seçimi
	_modal_content_box.add_child(_make_section_label("TARAF SEÇİMİ"))

	var side_h := HBoxContainer.new()
	side_h.add_theme_constant_override("separation", 14)
	_modal_content_box.add_child(side_h)

	var side_btns: Dictionary = {}
	var refresh_sides := func() -> void:
		for sc: String in ["crimson", "jade"]:
			var active: bool = (str(sel["color"]) == sc)
			var btn: Button = side_btns[sc] as Button
			var base_bg: Color = Color("#391920") if sc == "crimson" else Color("#153831")
			var idle_bg: Color = Color("#171B24")
			var accent: Color = VarekColors.PLAYER_CRIMSON if sc == "crimson" else VarekColors.PLAYER_JADE
			btn.add_theme_stylebox_override("normal", _create_obsidian_btn_style(
				base_bg if active else idle_bg,
				accent if active else Color("#343C4D"), 9
			))
			var check: String = "  ✓ SEÇİLİ" if active else ""
			if sc == "crimson":
				btn.text = "◆  KIZIL (Crimson)%s\nBaşlangıç yerleşimine ilk başlar • Üst bölge" % check
				btn.add_theme_color_override("font_color", Color("#F8C4C4") if active else Color("#D2D6DF"))
			else:
				btn.text = "◆  YEŞİM (Jade)%s\nMücadele aşamasına ilk başlar • Alt bölge" % check
				btn.add_theme_color_override("font_color", Color("#B0F2E2") if active else Color("#D2D6DF"))

	for sc: String in ["crimson", "jade"]:
		var sb := Button.new()
		sb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		sb.custom_minimum_size = Vector2(0, 78)
		sb.alignment = HORIZONTAL_ALIGNMENT_LEFT
		ThemeManager.apply_bold_font(sb, 17)
		sb.add_theme_stylebox_override("hover", _create_obsidian_btn_style(Color("#202634"), Color("#C6A66B"), 9))
		var chosen: String = sc
		sb.pressed.connect(func() -> void:
			sel["color"] = chosen
			AudioManager.play_ui("ui_click")
			refresh_sides.call()
		)
		side_h.add_child(sb)
		side_btns[sc] = sb
	refresh_sides.call()

	# 3. Süre Kontrolü
	_modal_content_box.add_child(_make_section_label("SÜRE KONTROLÜ"))

	var time_frame := PanelContainer.new()
	time_frame.add_theme_stylebox_override("panel", _make_inner_card_style(Color("#363E4F"), Color("#131720"), 5))
	_modal_content_box.add_child(time_frame)

	var time_h := HBoxContainer.new()
	time_h.add_theme_constant_override("separation", 6)
	time_frame.add_child(time_h)

	var time_defs: Array[Dictionary] = [
		{"id": "unlimited", "lbl": "Süresiz (∞)", "sec": 0, "inc": 0},
		{"id": "rapid", "lbl": "Rapid (10+5)", "sec": 600, "inc": 5},
		{"id": "blitz", "lbl": "Blitz (3+2)", "sec": 180, "inc": 2},
		{"id": "classical", "lbl": "Classical (20+10)", "sec": 1200, "inc": 10},
	]
	var time_btns: Dictionary = {}
	var refresh_time := func() -> void:
		for td: Dictionary in time_defs:
			var tid: String = str(td["id"])
			var active: bool = (str(sel["time_id"]) == tid)
			var tb: Button = time_btns[tid] as Button
			tb.add_theme_stylebox_override("normal", _create_obsidian_btn_style(
				Color("#2B3345") if active else Color(0, 0, 0, 0),
				Color("#C6A66B") if active else Color(0, 0, 0, 0), 6
			))
			tb.add_theme_color_override("font_color", Color("#F0D396") if active else Color("#B4BAC7"))

	for td: Dictionary in time_defs:
		var tb := Button.new()
		tb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tb.custom_minimum_size = Vector2(0, 44)
		tb.text = str(td["lbl"])
		ThemeManager.apply_bold_font(tb, 16)
		tb.add_theme_stylebox_override("hover", _create_obsidian_btn_style(Color("#202634"), Color("#C6A66B"), 6))
		var td_copy: Dictionary = td
		tb.pressed.connect(func() -> void:
			sel["time_id"] = str(td_copy["id"])
			sel["init_sec"] = int(td_copy["sec"])
			sel["inc_sec"] = int(td_copy["inc"])
			AudioManager.play_ui("ui_click")
			refresh_time.call()
		)
		time_h.add_child(tb)
		time_btns[str(td["id"])] = tb
	refresh_time.call()

	# 4. Metallic Gold Framed CTA Button
	var sp := Control.new()
	sp.custom_minimum_size = Vector2(0, 4)
	_modal_content_box.add_child(sp)

	var start_pair: Dictionary = _make_framed_gold_cta("Yapay Zekâ Maçını Başlat", func() -> void:
		MatchSession.configure_ai(int(sel["diff"]), str(sel["color"]), str(sel["time_id"]))
		MatchSession.initial_seconds = int(sel["init_sec"])
		MatchSession.increment_seconds = int(sel["inc_sec"])
		SceneRouter.go_to_scene(SceneRouter.MATCH_SCENE)
	, 54, 20)
	_modal_content_box.add_child(start_pair["frame"] as PanelContainer)


func _show_profile_modal() -> void:
	var pm: Node = get_node_or_null("/root/ProfileManager")
	var dname: String = str(pm.get("display_name")) if pm != null else "Stratejist"
	var avatar_id: String = str(pm.get("avatar_id")) if pm != null else "gold_hex"
	var country: String = str(pm.get("country")) if pm != null else "TR"
	var bio: String = str(pm.get("bio")) if pm != null else "Güç, bağlantıdan doğar."
	var fav_col: String = str(pm.get("favorite_color")) if pm != null else "crimson"
	var elo_val: int = int(pm.get("elo")) if pm != null else 1000
	var high_elo: int = int(pm.get("highest_elo")) if pm != null else 1000
	var lg: Dictionary = pm.call("get_league_info") if pm != null else {"name": "Silver", "color": Color("#C9D1DC"), "progress": 0.0, "next_elo": 1200}
	var net_online: bool = (NetworkClient != null and NetworkClient.is_connected_ws())

	_open_modal("Oyuncu Profili & Kariyer", "Stratejist kimliğini özelleştir ve tüm VAREK istatistiklerini takip et.", 1020, 792)

	var edit_state: Dictionary = {"avatar": avatar_id, "fav_color": fav_col}

	# --- 1. HERO IDENTITY BANNER ---
	var hero_card := PanelContainer.new()
	hero_card.add_theme_stylebox_override("panel", _make_inner_card_style(Color("#A88B53"), Color("#151922"), 12))
	_modal_content_box.add_child(hero_card)

	var hero_h := HBoxContainer.new()
	hero_h.add_theme_constant_override("separation", 18)
	hero_card.add_child(hero_h)

	var hero_crest := AvatarCrest.new()
	hero_crest.custom_minimum_size = Vector2(84, 84)
	hero_crest.set_avatar(avatar_id, true)
	hero_h.add_child(hero_crest)

	var hero_mid := VBoxContainer.new()
	hero_mid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hero_mid.add_theme_constant_override("separation", 6)
	hero_h.add_child(hero_mid)

	var name_row := HBoxContainer.new()
	name_row.add_theme_constant_override("separation", 12)
	hero_mid.add_child(name_row)

	var hero_name_lbl := Label.new()
	hero_name_lbl.text = dname
	ThemeManager.apply_display_font(hero_name_lbl, 30)
	hero_name_lbl.add_theme_color_override("font_color", Color("#F5E8CA"))
	name_row.add_child(hero_name_lbl)

	var lg_pill := PanelContainer.new()
	lg_pill.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var lg_col: Color = lg["color"] as Color
	lg_pill.add_theme_stylebox_override("panel", _create_obsidian_btn_style(Color("#1D222D"), lg_col, 7))
	name_row.add_child(lg_pill)
	var lg_lbl := Label.new()
	lg_lbl.text = "%s Ligi • %d ELO" % [str(lg["name"]), elo_val]
	ThemeManager.apply_bold_font(lg_lbl, 15)
	lg_lbl.add_theme_color_override("font_color", lg_col)
	lg_pill.add_child(lg_lbl)

	var country_pill := PanelContainer.new()
	country_pill.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	country_pill.add_theme_stylebox_override("panel", _create_obsidian_btn_style(Color("#1A1F28"), Color("#424B5D"), 6))
	name_row.add_child(country_pill)
	var country_lbl := Label.new()
	country_lbl.text = country
	ThemeManager.apply_bold_font(country_lbl, 15)
	country_lbl.add_theme_color_override("font_color", Color("#DCE0E8"))
	country_pill.add_child(country_lbl)

	var hero_bio_lbl := Label.new()
	hero_bio_lbl.text = "“%s”  •  %s" % [bio, "● Sunucuya Bağlı" if net_online else "○ Yerel Profil"]
	hero_bio_lbl.add_theme_font_size_override("font_size", 16)
	hero_bio_lbl.add_theme_color_override("font_color", Color("#B6BCC9"))
	hero_mid.add_child(hero_bio_lbl)

	var elo_prog := ProgressBar.new()
	elo_prog.max_value = 100.0
	elo_prog.value = float(lg["progress"])
	elo_prog.show_percentage = false
	elo_prog.custom_minimum_size = Vector2(0, 10)
	var pbg := StyleBoxFlat.new(); pbg.bg_color = Color("#1B202A"); pbg.border_color = Color("#7A653F"); pbg.set_border_width_all(1); pbg.set_corner_radius_all(5)
	var pfill := StyleBoxFlat.new(); pfill.bg_color = Color("#D6B574"); pfill.set_corner_radius_all(5)
	elo_prog.add_theme_stylebox_override("background", pbg)
	elo_prog.add_theme_stylebox_override("fill", pfill)
	hero_mid.add_child(elo_prog)

	var elo_sub := Label.new()
	elo_sub.text = "Sonraki Lig Hedefi: %d ELO  |  En Yüksek ELO: %d" % [int(lg["next_elo"]), high_elo]
	elo_sub.add_theme_font_size_override("font_size", 14)
	elo_sub.add_theme_color_override("font_color", Color("#9EA5B4"))
	hero_mid.add_child(elo_sub)

	# --- 2. GEOMETRIC AVATAR SELECTOR ---
	_modal_content_box.add_child(_make_section_label("SEMBOL / AVATAR SEÇİMİ"))

	var av_row := HBoxContainer.new()
	av_row.add_theme_constant_override("separation", 10)
	_modal_content_box.add_child(av_row)

	var av_btns: Dictionary = {}
	var av_crests: Dictionary = {}
	var refresh_avatars := func() -> void:
		for aid: String in ProfileManager.AVATAR_IDS:
			var is_sel: bool = (str(edit_state["avatar"]) == aid)
			var ab: Button = av_btns[aid] as Button
			ab.add_theme_stylebox_override("normal", _create_obsidian_btn_style(
				Color("#222837") if is_sel else Color("#141921"),
				Color("#E8CA8C") if is_sel else Color("#333B4C"), 8
			))
			(av_crests[aid] as AvatarCrest).set_avatar(aid, is_sel)
		hero_crest.set_avatar(str(edit_state["avatar"]), true)

	for aid: String in ProfileManager.AVATAR_IDS:
		var ab := Button.new()
		ab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		ab.custom_minimum_size = Vector2(0, 80)
		ab.add_theme_stylebox_override("hover", _create_obsidian_btn_style(Color("#1D2330"), Color("#C6A66B"), 8))
		var aid_copy: String = aid
		ab.pressed.connect(func() -> void:
			edit_state["avatar"] = aid_copy
			AudioManager.play_ui("ui_click")
			refresh_avatars.call()
		)
		av_row.add_child(ab)
		av_btns[aid] = ab

		var av_v := VBoxContainer.new()
		av_v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		av_v.alignment = BoxContainer.ALIGNMENT_CENTER
		av_v.mouse_filter = Control.MOUSE_FILTER_IGNORE
		av_v.add_theme_constant_override("separation", 4)
		ab.add_child(av_v)

		var cr := AvatarCrest.new()
		cr.custom_minimum_size = Vector2(52, 52)
		cr.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		av_v.add_child(cr)
		av_crests[aid] = cr

		var al := Label.new()
		al.text = str(ProfileManager.AVATAR_LABELS.get(aid, aid))
		al.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		al.mouse_filter = Control.MOUSE_FILTER_IGNORE
		ThemeManager.apply_bold_font(al, 14)
		al.add_theme_color_override("font_color", Color("#DCE0E8"))
		av_v.add_child(al)
	refresh_avatars.call()

	# --- 3. PROFILE CUSTOMIZATION CARD ---
	var edit_card := PanelContainer.new()
	edit_card.add_theme_stylebox_override("panel", _make_inner_card_style(Color("#323A4A"), Color("#151A22"), 14))
	_modal_content_box.add_child(edit_card)
	var ev := VBoxContainer.new()
	ev.add_theme_constant_override("separation", 10)
	edit_card.add_child(ev)

	var row1 := HBoxContainer.new()
	row1.add_theme_constant_override("separation", 12)
	ev.add_child(row1)

	var name_in := _make_styled_line_edit(dname, "Görünen Oyuncu Adı")
	name_in.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row1.add_child(name_in)

	var country_opt := OptionButton.new()
	var countries: PackedStringArray = ["TR", "EN", "US", "DE", "FR", "GB", "JP", "KR"]
	for c_code: String in countries:
		country_opt.add_item(c_code)
	var c_idx: int = countries.find(country)
	country_opt.selected = c_idx if c_idx >= 0 else 0
	country_opt.custom_minimum_size = Vector2(102, 44)
	row1.add_child(country_opt)

	var fav_btn := Button.new()
	fav_btn.custom_minimum_size = Vector2(180, 44)
	ThemeManager.apply_bold_font(fav_btn, 16)
	var sync_fav := func() -> void:
		var is_c: bool = str(edit_state["fav_color"]) == "crimson"
		fav_btn.text = "Favori: Kızıl ◆" if is_c else "Favori: Yeşim ◆"
		fav_btn.add_theme_stylebox_override("normal", _create_obsidian_btn_style(
			Color("#36181F") if is_c else Color("#14362F"),
			VarekColors.PLAYER_CRIMSON if is_c else VarekColors.PLAYER_JADE, 7
		))
	fav_btn.pressed.connect(func() -> void:
		edit_state["fav_color"] = "jade" if str(edit_state["fav_color"]) == "crimson" else "crimson"
		AudioManager.play_ui("ui_click")
		sync_fav.call()
	)
	sync_fav.call()
	row1.add_child(fav_btn)

	var row2 := HBoxContainer.new()
	row2.add_theme_constant_override("separation", 12)
	ev.add_child(row2)

	var bio_in := _make_styled_line_edit(bio, "Stratejist sloganın / biyografin")
	bio_in.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row2.add_child(bio_in)

	var save_fb := Label.new()
	save_fb.add_theme_font_size_override("font_size", 15)
	save_fb.add_theme_color_override("font_color", Color("#7BD4B8"))

	var save_pair: Dictionary = _make_framed_gold_cta("Profili Kaydet", func() -> void:
		if pm != null:
			var clean_n: String = name_in.text.strip_edges()
			if not clean_n.is_empty():
				pm.set("display_name", clean_n)
			pm.set("bio", bio_in.text.strip_edges())
			pm.set("avatar_id", str(edit_state["avatar"]))
			pm.set("country", countries[country_opt.selected])
			pm.set("favorite_color", str(edit_state["fav_color"]))
			pm.call("save_profile")
			hero_name_lbl.text = str(pm.get("display_name"))
			country_lbl.text = str(pm.get("country"))
			hero_bio_lbl.text = "“%s”  •  %s" % [str(pm.get("bio")), "● Sunucuya Bağlı" if net_online else "○ Yerel Profil"]
			save_fb.text = "✓ Profil kaydedildi ve çevrimiçi kullanıcı adına uygulandı."
			AudioManager.play_sfx("essence_gain")
	, 40, 16)
	row2.add_child(save_pair["frame"] as PanelContainer)
	ev.add_child(save_fb)

	# --- 4. CAREER STATISTICS GRID (4x2 Obsidian Metric Cards) ---
	_modal_content_box.add_child(_make_section_label("KARİYER İSTATİSTİKLERİ"))

	var stat_grid := GridContainer.new()
	stat_grid.columns = 4
	stat_grid.add_theme_constant_override("h_separation", 10)
	stat_grid.add_theme_constant_override("v_separation", 10)
	_modal_content_box.add_child(stat_grid)

	var total_m: int = int(pm.get("total_matches")) if pm != null else 0
	var wins_m: int = int(pm.get("wins")) if pm != null else 0
	var losses_m: int = int(pm.get("losses")) if pm != null else 0
	var draws_m: int = int(pm.get("draws")) if pm != null else 0
	var wr_pct: int = int(pm.call("get_win_rate_percent")) if pm != null else 0
	var caps_m: int = int(pm.get("pieces_captured")) if pm != null else 0
	var seal_v: int = int(pm.get("seal_victories")) if pm != null else 0
	var conv_v: int = int(pm.get("convergence_victories")) if pm != null else 0
	var elim_v: int = int(pm.get("elimination_victories")) if pm != null else 0
	var trans_m: int = int(pm.get("transformations")) if pm != null else 0

	var metrics: Array[Dictionary] = [
		{"lbl": "Toplam Maç", "val": str(total_m), "col": Color("#F0EFEA")},
		{"lbl": "G / M / B", "val": "%d / %d / %d" % [wins_m, losses_m, draws_m], "col": Color("#72D4BE")},
		{"lbl": "Kazanma Oranı", "val": "%%%d" % wr_pct, "col": Color("#EDD196")},
		{"lbl": "Ele Geçirilen Taş", "val": str(caps_m), "col": Color("#EC8E8E")},
		{"lbl": "Mühür Zaferi", "val": str(seal_v), "col": Color("#E5C682")},
		{"lbl": "Birleşim Zaferi", "val": str(conv_v), "col": Color("#72D4BE")},
		{"lbl": "Tasfiye Zaferi", "val": str(elim_v), "col": Color("#EC8E8E")},
		{"lbl": "Eviren Dönüşümü", "val": str(trans_m), "col": Color("#D6B574")},
	]
	for met: Dictionary in metrics:
		var mc := PanelContainer.new()
		mc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		mc.add_theme_stylebox_override("panel", _make_inner_card_style(Color("#2E3647"), Color("#141921"), 12))
		stat_grid.add_child(mc)
		var mv := VBoxContainer.new()
		mv.add_theme_constant_override("separation", 3)
		mc.add_child(mv)
		var val_l := Label.new()
		val_l.text = str(met["val"])
		ThemeManager.apply_bold_font(val_l, 26)
		val_l.add_theme_color_override("font_color", met["col"] as Color)
		mv.add_child(val_l)
		var cap_l := Label.new()
		cap_l.text = str(met["lbl"])
		cap_l.add_theme_font_size_override("font_size", 14)
		cap_l.add_theme_color_override("font_color", Color("#AEB4C2"))
		mv.add_child(cap_l)

	# --- 5. TUTORIAL ACADEMY PROGRESS CARD ---
	var tut_stats: Dictionary = TutorialProgressManager.get_overall_stats()
	var tut_card := PanelContainer.new()
	tut_card.add_theme_stylebox_override("panel", _make_inner_card_style(Color("#3C4456"), Color("#141921"), 14))
	_modal_content_box.add_child(tut_card)
	var th := HBoxContainer.new()
	th.add_theme_constant_override("separation", 16)
	tut_card.add_child(th)
	var tv := VBoxContainer.new()
	tv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tv.add_theme_constant_override("separation", 6)
	th.add_child(tv)
	var tl := Label.new()
	tl.text = "VAREK Eğitim Akademisi İlerlemesi: %d / %d Ders (%%%d)" % [int(tut_stats["done"]), int(tut_stats["total"]), int(tut_stats["percent"])]
	ThemeManager.apply_bold_font(tl, 16)
	tl.add_theme_color_override("font_color", Color("#EDD196"))
	tv.add_child(tl)
	var tbar := ProgressBar.new()
	tbar.max_value = 100.0
	tbar.value = float(tut_stats["percent"])
	tbar.show_percentage = false
	tbar.custom_minimum_size = Vector2(0, 10)
	tbar.add_theme_stylebox_override("background", pbg)
	tbar.add_theme_stylebox_override("fill", pfill)
	tv.add_child(tbar)
	var go_tut := Button.new()
	go_tut.text = "Akademiye Git →"
	go_tut.custom_minimum_size = Vector2(180, 44)
	ThemeManager.apply_bold_font(go_tut, 16)
	go_tut.add_theme_stylebox_override("normal", _create_obsidian_btn_style(Color("#1A202B"), Color("#C6A66B"), 7))
	go_tut.add_theme_stylebox_override("hover", _create_obsidian_btn_style(Color("#242C3A"), Color("#E5CC96"), 7))
	go_tut.add_theme_color_override("font_color", Color("#EDD196"))
	go_tut.pressed.connect(func() -> void: SceneRouter.go_to_scene(SceneRouter.TUTORIAL_HUB_SCENE))
	th.add_child(go_tut)


func _show_ranked_modal() -> void:
	var pm: Node = get_node_or_null("/root/ProfileManager")
	var elo_val: int = int(pm.get("elo")) if pm != null else 1000
	var lg: Dictionary = pm.call("get_league_info") if pm != null else {"name": "Silver", "color": Color("#C9D1DC")}
	var online_now: bool = (NetworkClient != null and NetworkClient.is_connected_ws())

	_open_modal("Dereceli Oyun (ELO)", "Rekabetçi lig sıralaması ve sunucu doğrulamalı ELO sistemi.", 780, 0)

	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", _make_inner_card_style(Color("#A0844E"), Color("#151A22"), 18))
	_modal_content_box.add_child(card)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	card.add_child(v)

	var l1 := Label.new()
	l1.text = "Mevcut Lig: %s (%d ELO)  •  Sunucu: %s" % [str(lg["name"]), elo_val, "● Çevrimiçi" if online_now else "○ Çevrimdışı"]
	ThemeManager.apply_bold_font(l1, 19)
	l1.add_theme_color_override("font_color", lg["color"] as Color)
	v.add_child(l1)

	var l2 := Label.new()
	l2.text = "Not: Kalıcı ELO puanlaması ve dereceli eşleştirme için yetkili VAREK sunucusunun Neon PostgreSQL (DATABASE_URL) bağlantısıyla çalışması gerekir. Arkadaşlarla özel odalar ELO puanını etkilemez."
	l2.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l2.add_theme_font_size_override("font_size", 16)
	l2.add_theme_color_override("font_color", Color("#B8BECB"))
	v.add_child(l2)

	var lobby_pair: Dictionary = _make_framed_gold_cta("Online Lobi & Sunucu Bağlantısına Git", func() -> void:
		SceneRouter.go_to_scene(SceneRouter.LOBBY_SCENE)
	, 52, 19)
	_modal_content_box.add_child(lobby_pair["frame"] as PanelContainer)


func _show_puzzle_picker() -> void:
	_open_modal("Taktik Bulmacalar", "Tek veya çok hamlelik gerçek VAREK kural bulmacaları.", 840, 460)
	for puz: Dictionary in PuzzleCatalog.get_puzzles():
		var pid: String = str(puz["id"])
		var b := Button.new()
		b.custom_minimum_size = Vector2(0, 74)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.text = "✧  %s   [%s]\n%s" % [str(puz["title"]), str(puz["difficulty"]), str(puz.get("objective", ""))]
		ThemeManager.apply_bold_font(b, 16)
		b.add_theme_stylebox_override("normal", _create_obsidian_btn_style(Color("#151A22"), Color("#343C4D"), 8))
		b.add_theme_stylebox_override("hover", _create_obsidian_btn_style(Color("#1D2430"), Color("#C6A66B"), 8))
		b.add_theme_color_override("font_color", Color("#EFECE6"))
		b.pressed.connect(func() -> void:
			MatchSession.configure_puzzle(pid)
			SceneRouter.go_to_scene(SceneRouter.MATCH_SCENE)
		)
		_modal_content_box.add_child(b)


func _show_rules_modal() -> void:
	_open_modal(LocalizationManager.translate_text("RULES_SUMMARY_TITLE"), "VAREK Resmî Kural Özeti (Ruleset v1.0.0)", 940, 620)

	var core_card := PanelContainer.new()
	core_card.add_theme_stylebox_override("panel", _make_inner_card_style(Color("#A0844E"), Color("#151A22"), 16))
	_modal_content_box.add_child(core_card)
	var cl := Label.new()
	cl.text = LocalizationManager.translate_text("RULES_SUMMARY_BODY")
	cl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	cl.add_theme_font_size_override("font_size", 16)
	cl.add_theme_color_override("font_color", Color("#EFECE6"))
	core_card.add_child(cl)

	_modal_content_box.add_child(_make_section_label("TAŞ SİSTEMİ (HER OYUNCU 15 TAŞ — 6 TÜR)"))
	var pgrid := GridContainer.new()
	pgrid.columns = 2
	pgrid.add_theme_constant_override("h_separation", 12)
	pgrid.add_theme_constant_override("v_separation", 12)
	_modal_content_box.add_child(pgrid)

	var pieces_info: Array[Dictionary] = [
		{"n": "● Kök (×5)", "s": "Hareket: 1 | Baskı: 1 | Direnç: 2", "d": "Temel bağlantı taşı. Eviren ile dönüştürülebilir."},
		{"n": "◈ Hisar (×3)", "s": "Hareket: 1 | Baskı: 1 | Direnç: 3", "d": "Komşu dostlara +1 direnç verir (birikmez)."},
		{"n": "➤ Akın (×3)", "s": "Hareket: 2 | Baskı: 1 | Direnç: 2", "d": "2 boş hücre gider, dönüş yapabilir, atlayamaz."},
		{"n": "✕ Kıran (×2)", "s": "Hareket: 1 | Baskı: 2 | Direnç: 2", "d": "Ağır kuşatma taşı. Tek başına taş ele geçiremez."},
		{"n": "◎ Düğüm (×1)", "s": "Hareket: 1 | Baskı: 1 | Direnç: 2", "d": "1 boş hücre üzerinden 2 adım uzak ağ köprüsü kurar."},
		{"n": "✧ Eviren (×1)", "s": "Hareket: 1 | Baskı: 1 | Direnç: 2", "d": "Aktif üçgende dost Kök'ü 2 Öz ile dönüştürür."},
	]
	for pi: Dictionary in pieces_info:
		var pc := PanelContainer.new()
		pc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		pc.add_theme_stylebox_override("panel", _make_inner_card_style(Color("#323A4B"), Color("#141921"), 14))
		pgrid.add_child(pc)
		var pv := VBoxContainer.new()
		pv.add_theme_constant_override("separation", 4)
		pc.add_child(pv)
		var l1 := Label.new(); l1.text = str(pi["n"]); ThemeManager.apply_display_font(l1, 18); l1.add_theme_color_override("font_color", Color("#EDD196")); pv.add_child(l1)
		var l2 := Label.new(); l2.text = str(pi["s"]); ThemeManager.apply_bold_font(l2, 14); l2.add_theme_color_override("font_color", Color("#7BD4B8")); pv.add_child(l2)
		var l3 := Label.new(); l3.text = str(pi["d"]); l3.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; l3.add_theme_font_size_override("font_size", 15); l3.add_theme_color_override("font_color", Color("#CBD0DC")); pv.add_child(l3)


func _show_settings_modal() -> void:
	_open_modal(LocalizationManager.translate_text("SETTINGS_TITLE"), "Görüntü kalitesi (1080p), yazı boyutu, oynanış ve sunucu tercihleri.", 880, 620)

	# Group 1: Display, 1080p Resolution & Text Scale
	var g0 := PanelContainer.new()
	g0.add_theme_stylebox_override("panel", _make_inner_card_style())
	_modal_content_box.add_child(g0)
	var v0 := VBoxContainer.new(); v0.add_theme_constant_override("separation", 10); g0.add_child(v0)
	v0.add_child(_make_section_label("GÖRÜNTÜ KALİTESİ & YAZI BOYUTU"))

	var disp_row := HBoxContainer.new(); disp_row.add_theme_constant_override("separation", 12); v0.add_child(disp_row)

	var res_labels: PackedStringArray = ["1280×720 (HD)", "1366×768", "1600×900", "1920×1080 (Full HD)"]
	var res_btn := Button.new()
	res_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	res_btn.custom_minimum_size = Vector2(0, 44)
	ThemeManager.apply_bold_font(res_btn, 16)
	res_btn.text = "Çözünürlük: %s" % res_labels[clampi(SettingsManager.resolution_index, 0, res_labels.size() - 1)]
	res_btn.add_theme_stylebox_override("normal", _create_obsidian_btn_style(Color("#1A202B"), Color("#C6A66B"), 7))
	res_btn.add_theme_stylebox_override("hover", _create_obsidian_btn_style(Color("#242C3A"), Color("#E5CC96"), 7))
	res_btn.pressed.connect(func() -> void:
		SettingsManager.resolution_index = (SettingsManager.resolution_index + 1) % res_labels.size()
		SettingsManager.save_settings()
		res_btn.text = "Çözünürlük: %s" % res_labels[SettingsManager.resolution_index]
	)
	disp_row.add_child(res_btn)

	var scale_btn := Button.new()
	scale_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scale_btn.custom_minimum_size = Vector2(0, 44)
	ThemeManager.apply_bold_font(scale_btn, 16)
	scale_btn.text = "Yazı Boyutu: %s" % SettingsManager.UI_SCALE_LABELS[clampi(SettingsManager.ui_scale_index, 0, SettingsManager.UI_SCALE_LABELS.size() - 1)]
	scale_btn.add_theme_stylebox_override("normal", _create_obsidian_btn_style(Color("#1A202B"), Color("#C6A66B"), 7))
	scale_btn.add_theme_stylebox_override("hover", _create_obsidian_btn_style(Color("#242C3A"), Color("#E5CC96"), 7))
	scale_btn.pressed.connect(func() -> void:
		SettingsManager.ui_scale_index = (SettingsManager.ui_scale_index + 1) % SettingsManager.UI_SCALE_LABELS.size()
		SettingsManager.save_settings()
		scale_btn.text = "Yazı Boyutu: %s" % SettingsManager.UI_SCALE_LABELS[SettingsManager.ui_scale_index]
	)
	disp_row.add_child(scale_btn)

	var fs_btn := Button.new()
	fs_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fs_btn.custom_minimum_size = Vector2(0, 44)
	ThemeManager.apply_bold_font(fs_btn, 16)
	fs_btn.text = "Ekran Modu: Tam Ekran" if SettingsManager.window_mode == 1 else "Ekran Modu: Pencereli"
	fs_btn.add_theme_stylebox_override("normal", _create_obsidian_btn_style(Color("#1A202B"), Color("#40485A"), 7))
	fs_btn.add_theme_stylebox_override("hover", _create_obsidian_btn_style(Color("#242C3A"), Color("#C6A66B"), 7))
	fs_btn.pressed.connect(func() -> void:
		SettingsManager.window_mode = 1 if SettingsManager.window_mode == 0 else 0
		SettingsManager.save_settings()
		fs_btn.text = "Ekran Modu: Tam Ekran" if SettingsManager.window_mode == 1 else "Ekran Modu: Pencereli"
	)
	disp_row.add_child(fs_btn)

	# Group 2: Gameplay & Board
	var g1 := PanelContainer.new()
	g1.add_theme_stylebox_override("panel", _make_inner_card_style())
	_modal_content_box.add_child(g1)
	var v1 := VBoxContainer.new(); v1.add_theme_constant_override("separation", 8); g1.add_child(v1)
	v1.add_child(_make_section_label("OYNANIŞ & TAHTA"))

	for item: Array in [
		["Hamle Onayı Gerekli (2 aşamalı onay)", SettingsManager.confirm_move, func(v: bool) -> void: SettingsManager.confirm_move = v; SettingsManager.save_settings()],
		[LocalizationManager.translate_text("SETTINGS_SHOW_COORDS"), SettingsManager.show_coordinates, func(v: bool) -> void: SettingsManager.show_coordinates = v; SettingsManager.save_settings()],
		[LocalizationManager.translate_text("SETTINGS_SHOW_LINKS"), SettingsManager.show_connection_lines, func(v: bool) -> void: SettingsManager.show_connection_lines = v; SettingsManager.save_settings()],
		["Yerel Maçta Sıra Değişince Tahtayı Otomatik Döndür", SettingsManager.auto_rotate_board, func(v: bool) -> void: SettingsManager.auto_rotate_board = v; SettingsManager.save_settings()],
	]:
		var cb := CheckBox.new()
		cb.text = str(item[0])
		cb.add_theme_font_size_override("font_size", 16)
		cb.button_pressed = bool(item[1])
		cb.toggled.connect(item[2] as Callable)
		v1.add_child(cb)

	# Group 3: Audio & Accessibility
	var g2 := PanelContainer.new()
	g2.add_theme_stylebox_override("panel", _make_inner_card_style())
	_modal_content_box.add_child(g2)
	var v2 := VBoxContainer.new(); v2.add_theme_constant_override("separation", 8); g2.add_child(v2)
	v2.add_child(_make_section_label("SES & ERİŞİLEBİLİRLİK"))

	var cb_bg := CheckBox.new()
	cb_bg.text = "Arka Plan Animasyonları"
	cb_bg.add_theme_font_size_override("font_size", 16)
	cb_bg.button_pressed = SettingsManager.background_effects
	cb_bg.toggled.connect(func(v: bool) -> void: SettingsManager.background_effects = v; SettingsManager.save_settings())
	v2.add_child(cb_bg)

	var cb_mute := CheckBox.new()
	cb_mute.text = "Tüm Sesleri Sustur"
	cb_mute.add_theme_font_size_override("font_size", 16)
	cb_mute.button_pressed = SettingsManager.muted
	cb_mute.toggled.connect(func(v: bool) -> void: SettingsManager.muted = v; SettingsManager.save_settings())
	v2.add_child(cb_mute)

	var cb_mode_btn := Button.new()
	cb_mode_btn.custom_minimum_size = Vector2(0, 42)
	ThemeManager.apply_bold_font(cb_mode_btn, 16)
	cb_mode_btn.text = "Renk Körlüğü Modu: %s" % LocalizationManager.translate_text(ThemeManager.get_colorblind_label_key())
	cb_mode_btn.add_theme_stylebox_override("normal", _create_obsidian_btn_style(Color("#1A202B"), Color("#3D4557"), 7))
	cb_mode_btn.add_theme_stylebox_override("hover", _create_obsidian_btn_style(Color("#222A38"), Color("#C6A66B"), 7))
	cb_mode_btn.pressed.connect(func() -> void:
		SettingsManager.colorblind_mode = int(ThemeManager.cycle_colorblind_mode())
		SettingsManager.save_settings()
		cb_mode_btn.text = "Renk Körlüğü Modu: %s" % LocalizationManager.translate_text(ThemeManager.get_colorblind_label_key())
	)
	v2.add_child(cb_mode_btn)

	# Group 4: Authoritative Server URL
	var g3 := PanelContainer.new()
	g3.add_theme_stylebox_override("panel", _make_inner_card_style())
	_modal_content_box.add_child(g3)
	var v3 := VBoxContainer.new(); v3.add_theme_constant_override("separation", 10); g3.add_child(v3)
	v3.add_child(_make_section_label("OYUN SUNUCUSU ADRESİ (HTTPS / HTTP)"))
	var srv_row := HBoxContainer.new(); srv_row.add_theme_constant_override("separation", 12); v3.add_child(srv_row)
	var srv_in := _make_styled_line_edit(SettingsManager.server_http_url, "https://varek-server.onrender.com")
	srv_in.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	srv_in.text_submitted.connect(func(t: String) -> void: SettingsManager.set_server_base_url(t))
	srv_row.add_child(srv_in)
	var srv_save: Dictionary = _make_framed_gold_cta("Kaydet", func() -> void:
		SettingsManager.set_server_base_url(srv_in.text)
		AudioManager.play_sfx("essence_gain")
	, 40, 16)
	srv_row.add_child(srv_save["frame"] as PanelContainer)


func _show_history_modal() -> void:
	_open_modal("Maç Geçmişi", "Bu oturumda tamamlanan VAREK karşılaşmaları.", 820, 440)
	if MatchSession.local_match_history.is_empty():
		var empty_c := PanelContainer.new()
		empty_c.add_theme_stylebox_override("panel", _make_inner_card_style())
		_modal_content_box.add_child(empty_c)
		var l := Label.new()
		l.text = "Bu oturumda henüz tamamlanmış maç kaydı bulunmuyor.\nYerel, Yapay Zekâ veya Online maç oynadığında burada kronolojik olarak listelenecektir."
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.add_theme_font_size_override("font_size", 16)
		l.add_theme_color_override("font_color", Color("#B4BAC7"))
		empty_c.add_child(l)
		return
	for m: Dictionary in MatchSession.local_match_history:
		var w: String = str(m.get("winner", ""))
		var wcol: Color = VarekColors.PLAYER_CRIMSON if w == "crimson" else (VarekColors.PLAYER_JADE if w == "jade" else VarekColors.GOLD_ACCENT)
		var card := PanelContainer.new()
		card.add_theme_stylebox_override("panel", _make_inner_card_style(wcol * Color(1, 1, 1, 0.65), Color("#151A22"), 12))
		_modal_content_box.add_child(card)
		var l := Label.new()
		l.text = "◆  %s   |   Kazanan: %s (%s)   •   %d Tur" % [
			str(m.get("timestamp", "")), w.capitalize(), str(m.get("victory_type", "")), int(m.get("turns", 0))
		]
		ThemeManager.apply_bold_font(l, 16)
		l.add_theme_color_override("font_color", Color("#EFECE6"))
		card.add_child(l)


func _show_leaderboard_modal() -> void:
	_open_modal("Liderlik Tablosu & Ligler", "VAREK 9 Kademeli ELO Lig Sistemi (Başlangıç: 1000 — Silver)", 880, 520)
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 12)
	_modal_content_box.add_child(grid)

	var leagues: Array[Array] = [
		["Iron", "0 – 799", Color("#8C929B")],
		["Bronze", "800 – 999", Color("#C98B5B")],
		["Silver", "1000 – 1199", Color("#D2DAE5")],
		["Gold", "1200 – 1399", Color("#E8CA8C")],
		["Platinum", "1400 – 1599", Color("#65D0BE")],
		["Diamond", "1600 – 1799", Color("#7CB6F4")],
		["Master", "1800 – 1999", Color("#CE8DF2")],
		["Grandmaster", "2000 – 2199", Color("#EC6B6B")],
		["Ascendant", "2200+", Color("#F8E4AC")],
	]
	for lg: Array in leagues:
		var col: Color = lg[2] as Color
		var c := PanelContainer.new()
		c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		c.add_theme_stylebox_override("panel", _make_inner_card_style(col * Color(1, 1, 1, 0.60), Color("#151A22"), 14))
		grid.add_child(c)
		var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 3); c.add_child(v)
		var n := Label.new(); n.text = "◆  " + str(lg[0]); ThemeManager.apply_display_font(n, 19); n.add_theme_color_override("font_color", col); v.add_child(n)
		var r := Label.new(); r.text = str(lg[1]) + " ELO"; r.add_theme_font_size_override("font_size", 15); r.add_theme_color_override("font_color", Color("#C2C7D2")); v.add_child(r)

	_add_modal_text("Canlı küresel sıralama, sunucunun Neon PostgreSQL veritabanına bağlandığı üretim ortamında otomatik olarak listelenir.", Color("#AEB4C2"), 15)


func _show_credits_modal() -> void:
	_open_modal(LocalizationManager.translate_text("MENU_CREDITS"), "VAREK — Original Abstract Strategy", 720, 0)
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", _make_inner_card_style(Color("#A0844E"), Color("#151A22"), 18))
	_modal_content_box.add_child(card)
	var l := Label.new()
	l.text = LocalizationManager.translate_text("CREDITS_BODY") + "\n\nSürüm: v0.4.1 • Ruleset v1.0.0\nTipografi: Cinzel & Inter (SIL OFL 1.1)\nMotor: Godot 4 (GL Compatibility) • Authoritative Server (Node.js/TypeScript)"
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override("font_size", 16)
	l.add_theme_color_override("font_color", Color("#EFECE6"))
	card.add_child(l)


func _show_quit_confirm() -> void:
	_open_modal("Çıkış Onayı", "VAREK oturumunu sonlandırmak üzeresin.", 580, 0)
	_add_modal_text("VAREK'ten çıkmak istediğinden emin misin?", Color("#EFECE6"), 18)
	var h := HBoxContainer.new()
	h.alignment = BoxContainer.ALIGNMENT_END
	h.add_theme_constant_override("separation", 12)
	_modal_content_box.add_child(h)
	var qbtn := Button.new()
	qbtn.text = "Evet, Oyunu Kapat"
	qbtn.custom_minimum_size = Vector2(210, 46)
	ThemeManager.apply_bold_font(qbtn, 17)
	qbtn.add_theme_stylebox_override("normal", _create_obsidian_btn_style(Color("#3D181E"), Color("#D95353"), 7))
	qbtn.add_theme_stylebox_override("hover", _create_obsidian_btn_style(Color("#562129"), Color("#F27979"), 7))
	qbtn.add_theme_color_override("font_color", Color("#F8D4D4"))
	qbtn.pressed.connect(func() -> void: get_tree().quit())
	h.add_child(qbtn)
