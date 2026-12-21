extends Control

## Play With Friends / Private Room Lobby & Connection Diagnostics (Sections 23-26, 31).
## Auto-connects cleanly on entry, supports Room Name, Host Color, Time Control, Manual/Preset Deployment,
## Optional Password, Paste Room Code, all 8 distinct Turkish error explanations, and Live Diagnostics.

var _status_lbl: Label
var _server_input: LineEdit
var _name_input: LineEdit
var _room_name_input: LineEdit
var _create_pass_input: LineEdit
var _color_opt: OptionButton
var _time_opt: OptionButton
var _deploy_opt: OptionButton
var _room_code_input: LineEdit
var _join_pass_input: LineEdit
var _btn_connect: Button
var _btn_diag: Button
var _btn_create: Button
var _btn_join: Button
var _btn_copy_code: Button
var _btn_ready: Button
var _btn_start: Button
var _btn_leave_room: Button
var _room_panel: PanelContainer
var _room_code_lbl: Label
var _room_meta_lbl: Label
var _p1_card_lbl: Label
var _p2_card_lbl: Label
var _feedback_lbl: Label
var _diag_panel: PanelContainer
var _diag_lbl: Label
var _is_ready: bool = false


func _ready() -> void:
	_build_ui()
	NetworkClient.connection_changed.connect(_on_conn_changed)
	NetworkClient.authenticated.connect(_on_authenticated)
	NetworkClient.room_updated.connect(_on_room_updated)
	NetworkClient.match_started.connect(_on_match_started)
	NetworkClient.error_received.connect(_on_error)
	NetworkClient.diagnostics_completed.connect(_on_diagnostics_completed)
	NetworkClient.reconnected_to_match.connect(_on_reconnected_to_match)

	# Auto-connect when entering Play With Friends so players don't hit dead buttons!
	if not NetworkClient.is_connected_ws():
		NetworkClient.connect_to_server(_name_input.text.strip_edges())
		_set_feedback("Sunucuya bağlanılıyor (%s)..." % SettingsManager.server_http_url, false)
	elif not NetworkClient.current_room.is_empty():
		_on_room_updated(NetworkClient.current_room)
	_refresh_state()


func _exit_tree() -> void:
	if NetworkClient != null:
		for sig_pair: Array in [
			[NetworkClient.connection_changed, _on_conn_changed],
			[NetworkClient.authenticated, _on_authenticated],
			[NetworkClient.room_updated, _on_room_updated],
			[NetworkClient.match_started, _on_match_started],
			[NetworkClient.error_received, _on_error],
			[NetworkClient.diagnostics_completed, _on_diagnostics_completed],
			[NetworkClient.reconnected_to_match, _on_reconnected_to_match],
		]:
			var sig: Signal = sig_pair[0]
			var cb: Callable = sig_pair[1]
			if sig.is_connected(cb):
				sig.disconnect(cb)


func _on_conn_changed(connected: bool) -> void:
	if connected:
		_set_feedback("WebSocket bağlantısı kuruldu, kimlik doğrulanıyor...", false)
	else:
		_set_feedback("Sunucu bağlantısı kesildi veya sunucu çalışmıyor. Adresi kontrol edip 'Yeniden Bağlan'a tıkla.", true)
	_refresh_state()


func _on_authenticated(_uid: String, uname: String, _guest: bool) -> void:
	_set_feedback("Bağlantı hazır (%s). Oda oluşturabilir veya 6 karakterli kodla katılabilirsin." % uname, false)
	_refresh_state()


func _on_room_updated(room: Dictionary) -> void:
	_room_panel.visible = not room.is_empty()
	if room.is_empty():
		return
	var code: String = str(room.get("roomCode", ""))
	var rname: String = str(room.get("roomName", "Özel Oda"))
	_room_code_lbl.text = "%s  •  Kod: %s" % [rname, code]
	_room_meta_lbl.text = "Süre: %s | Dizilim: %s | Şifre: %s" % [
		str(room.get("timeControl", "rapid")),
		str(room.get("deploymentMode", "manual")),
		"Var" if bool(room.get("hasPassword", false)) else "Yok",
	]
	var players: Array = room.get("players", [])
	_p1_card_lbl.text = _format_player_card(players[0] if players.size() > 0 else {})
	_p2_card_lbl.text = _format_player_card(players[1] if players.size() > 1 else {})

	var is_host: bool = str(room.get("hostId", "")) == NetworkClient.user_id
	var both_ready: bool = players.size() == 2 and bool(players[0].get("ready", false)) and bool(players[1].get("ready", false))
	_btn_start.visible = is_host
	_btn_start.disabled = not both_ready
	if players.size() < 2:
		_set_feedback("Oda kodu (%s) hazır! Kodu arkadaşına gönder, katılması bekleniyor..." % code, false)
	elif both_ready:
		_set_feedback("Her iki oyuncu hazır! Oda sahibi 'Maçı Başlat' tuşuna basabilir.", false)
	else:
		_set_feedback("İki oyuncu lobide — başlamak için her iki oyuncunun 'Hazır Ol' demesi gerekiyor.", false)
	_refresh_state()


func _format_player_card(p: Dictionary) -> String:
	if p.is_empty():
		return "İkinci oyuncu bekleniyor...\nOda kodunu arkadaşına paylaş."
	var col_txt: String = "Kızıl (Crimson)" if str(p.get("color", "")) == "crimson" else "Yeşim (Jade)"
	var ready_txt: String = "✓ HAZIR" if bool(p.get("ready", false)) else "• Hazır bekleniyor"
	return "%s\n%s  •  %s" % [str(p.get("username", "?")), col_txt, ready_txt]


func _on_match_started(_mid: String, _rcode: String, _col: String, _opp: String, _st: Dictionary) -> void:
	SceneRouter.go_to_scene(SceneRouter.MATCH_SCENE)


func _on_reconnected_to_match(_mid: String) -> void:
	SceneRouter.go_to_scene(SceneRouter.MATCH_SCENE)


func _on_error(code: String) -> void:
	var msg: String = "Bağlantı hatası: " + code
	match code:
		"ROOM_NOT_FOUND":
			msg = "Oda bulunamadı. 6 karakterli kodu büyük/küçük harf veya yazım açısından kontrol et."
		"ROOM_FULL":
			msg = "Bu oda dolu (en fazla 2 oyuncu katılabilir)."
		"MATCH_ALREADY_STARTED":
			msg = "Bu odadaki oyun zaten başladı."
		"ROOM_CLOSED":
			msg = "Bu oda kapatılmış."
		"INVALID_ROOM_PASSWORD":
			msg = "Girilen oda şifresi hatalı."
		"SERVER_UNREACHABLE":
			msg = "Oyun sunucusuna ulaşılamadı (%s). Sunucu henüz başlatılmamış olabilir veya uyku modundan uyanıyor olabilir; 15-30 sn bekleyip 'Bağlan / Yeniden Bağlan'a tıkla ya da 'Bağlantıyı Test Et' ile kontrol et." % SettingsManager.server_http_url
		"UNAUTHORIZED", "NOT_AUTHENTICATED":
			msg = "Oturum geçersiz. 'Bağlan / Yeniden Bağlan' tuşuna basarak yeni oturum başlat."
		"CONNECTION_TIMEOUT":
			msg = "Bağlantı zaman aşımına uğradı (12 sn). Ücretsiz bulut sunucusu uyku modundan uyanıyor olabilir — birkaç saniye sonra tekrar 'Bağlan'a tıkla."
		"RECONNECT_WINDOW_EXPIRED":
			msg = "120 saniyelik yeniden bağlanma süresi doldu. İnternet bağlantını kontrol edip tekrar bağlan."
		"PLAYERS_NOT_READY":
			msg = "Maç başlatılmadan önce her iki oyuncunun da Hazır Ol demesi gerekir."
	_set_feedback(msg, true)
	AudioManager.play_sfx("error")


func _on_diagnostics_completed(report: Dictionary) -> void:
	_diag_panel.visible = true
	var api_s: String = "OK (HTTP 200)" if bool(report.get("http_ok", false)) else "ULAŞILAMADI"
	var ws_s: String = "BAĞLI" if bool(report.get("ws_connected", false)) else "KAPALI"
	var auth_s: String = "DOĞRULANDI" if bool(report.get("authenticated", false)) else "BEKLENİYOR"
	var db_s: String = str(report.get("database_status", "unknown"))
	var err_s: String = str(report.get("last_error", ""))
	_diag_lbl.text = (
		"BAĞLANTI TEŞHİSİ — %s\n" +
		"• HTTP API (/ready): %s  |  WebSocket: %s  |  Oturum: %s\n" +
		"• Gecikme (Ping): %d ms  |  Neon DB: %s\n" +
		"• İstemci v%s  |  Sunucu v%s  |  Ruleset v%s\n" +
		"• Son Hata: %s"
	) % [
		str(report.get("server_url", "-")),
		api_s, ws_s, auth_s,
		int(report.get("ping_ms", 0)), db_s,
		str(report.get("client_version", "-")),
		str(report.get("server_version", "-")),
		str(report.get("ruleset_version", "-")),
		err_s if not err_s.is_empty() else "Yok",
	]


func _set_feedback(text: String, is_err: bool) -> void:
	if _feedback_lbl != null:
		_feedback_lbl.text = text
		_feedback_lbl.add_theme_color_override("font_color", VarekColors.DANGER if is_err else VarekColors.GOLD_ACCENT)


func _refresh_state() -> void:
	var authed: bool = NetworkClient.is_connected_ws() and NetworkClient.is_authenticated
	_status_lbl.text = "● Çevrimiçi (%d ms)" % NetworkClient.ping_ms if authed else "○ Çevrimdışı"
	_status_lbl.add_theme_color_override("font_color", VarekColors.VALID_MOVE if authed else VarekColors.TEXT_SECONDARY)
	_btn_create.disabled = not authed
	_btn_join.disabled = not authed
	_btn_ready.text = "Hazır İptal" if _is_ready else "Hazır Ol"


func _build_ui() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var bg := HexBackground.new()
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 44)
	margin.add_theme_constant_override("margin_right", 44)
	margin.add_theme_constant_override("margin_top", 26)
	margin.add_theme_constant_override("margin_bottom", 26)
	add_child(margin)

	var scroll := ScrollContainer.new()
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	margin.add_child(scroll)

	var root_v := VBoxContainer.new()
	root_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root_v.add_theme_constant_override("separation", 14)
	scroll.add_child(root_v)

	# Header
	var hdr := HBoxContainer.new()
	hdr.add_theme_constant_override("separation", 12)
	root_v.add_child(hdr)

	var back_btn := Button.new()
	back_btn.text = "← Ana Menü"
	back_btn.pressed.connect(func() -> void:
		NetworkClient.leave_room()
		SceneRouter.go_to_scene(SceneRouter.MAIN_MENU_SCENE)
	)
	hdr.add_child(back_btn)

	var title := Label.new()
	title.text = "ARKADAŞLARLA OYNA — ÖZEL ODA LOBİSİ"
	ThemeManager.apply_display_font(title, 30)
	title.add_theme_color_override("font_color", Color("#E8CA8C"))
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr.add_child(title)

	_status_lbl = Label.new()
	ThemeManager.apply_bold_font(_status_lbl, 17)
	hdr.add_child(_status_lbl)

	# Server Connection Bar + Diagnostics Trigger
	var conn_card := PanelContainer.new()
	conn_card.add_theme_stylebox_override("panel", ThemeManager.create_panel_style(Color("#14171C"), VarekColors.BORDER, 8, 1))
	root_v.add_child(conn_card)
	var conn_h := HBoxContainer.new()
	conn_h.add_theme_constant_override("separation", 10)
	conn_card.add_child(conn_h)

	var pm: Node = get_node_or_null("/root/ProfileManager")
	var initial_uname: String = str(pm.get("display_name")) if pm != null else NetworkClient.username
	_name_input = LineEdit.new()
	_name_input.text = initial_uname if not initial_uname.is_empty() else NetworkClient.username
	_name_input.placeholder_text = "Kullanıcı adın"
	_name_input.custom_minimum_size = Vector2(180, 0)
	conn_h.add_child(_name_input)

	_server_input = LineEdit.new()
	_server_input.text = SettingsManager.server_http_url
	_server_input.placeholder_text = "https://varek-authoritative-server.onrender.com"
	_server_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	conn_h.add_child(_server_input)

	_btn_connect = Button.new()
	_btn_connect.text = "Bağlan / Yeniden Bağlan"
	_btn_connect.pressed.connect(func() -> void:
		SettingsManager.set_server_base_url(_server_input.text)
		NetworkClient.connect_to_server(_name_input.text.strip_edges())
		_set_feedback("Sunucuya bağlanılıyor...", false)
		AudioManager.play_ui("ui_click")
	)
	conn_h.add_child(_btn_connect)

	_btn_diag = Button.new()
	_btn_diag.text = "Bağlantıyı Test Et"
	_btn_diag.pressed.connect(func() -> void:
		SettingsManager.set_server_base_url(_server_input.text)
		NetworkClient.run_connection_diagnostics()
		AudioManager.play_ui("ui_click")
	)
	conn_h.add_child(_btn_diag)

	# Connection Diagnostics Output Panel
	_diag_panel = PanelContainer.new()
	_diag_panel.visible = false
	_diag_panel.add_theme_stylebox_override("panel", ThemeManager.create_panel_style(Color("#10131A"), VarekColors.GOLD_ACCENT, 8, 1))
	root_v.add_child(_diag_panel)
	_diag_lbl = Label.new()
	_diag_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_diag_lbl.add_theme_font_size_override("font_size", 16)
	_diag_panel.add_child(_diag_lbl)

	# Main Two-Option Split: ODA OLUŞTUR | ODA KODUYLA KATIL
	var split := HBoxContainer.new()
	split.add_theme_constant_override("separation", 18)
	root_v.add_child(split)

	# --- CREATE ROOM ---
	var create_card := PanelContainer.new()
	create_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	create_card.add_theme_stylebox_override("panel", ThemeManager.create_panel_style(Color("#14171C"), VarekColors.GOLD_ACCENT * Color(1, 1, 1, 0.55), 8, 1))
	split.add_child(create_card)
	var cv := VBoxContainer.new()
	cv.add_theme_constant_override("separation", 10)
	create_card.add_child(cv)

	var ct := Label.new()
	ct.text = "1. ÖZEL ODA OLUŞTUR"
	ThemeManager.apply_display_font(ct, 22)
	ct.add_theme_color_override("font_color", Color("#EDD196"))
	cv.add_child(ct)

	_room_name_input = LineEdit.new()
	_room_name_input.placeholder_text = "Oda adı (isteğe bağlı, ör. Strateji Masası)"
	cv.add_child(_room_name_input)

	var create_opts := HBoxContainer.new()
	create_opts.add_theme_constant_override("separation", 8)
	cv.add_child(create_opts)

	_color_opt = OptionButton.new()
	_color_opt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_color_opt.add_item("Renk: Kızıl")
	_color_opt.add_item("Renk: Yeşim")
	create_opts.add_child(_color_opt)

	_time_opt = OptionButton.new()
	_time_opt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_time_opt.add_item("Rapid (10+5)")
	_time_opt.add_item("Blitz (3+2)")
	_time_opt.add_item("Classical (20+10)")
	_time_opt.add_item("Süresiz")
	create_opts.add_child(_time_opt)

	_deploy_opt = OptionButton.new()
	_deploy_opt.add_item("Başlangıç: Manuel Yerleştirme (7 Taş)")
	_deploy_opt.add_item("Başlangıç: Hazır Dengeli Dizilim")
	_deploy_opt.add_item("Başlangıç: Hazır Savunmacı Dizilim")
	_deploy_opt.add_item("Başlangıç: Hazır Saldırgan Dizilim")
	cv.add_child(_deploy_opt)

	_create_pass_input = LineEdit.new()
	_create_pass_input.placeholder_text = "Oda şifresi (isteğe bağlı)"
	_create_pass_input.secret = true
	cv.add_child(_create_pass_input)

	_btn_create = Button.new()
	_btn_create.custom_minimum_size = Vector2(0, 44)
	_btn_create.text = "Oda Oluştur (6 Karakterli Kod Üret)"
	var gold_grad := Gradient.new()
	gold_grad.offsets = PackedFloat32Array([0.0, 0.5, 1.0])
	gold_grad.colors = PackedColorArray([Color("#AE894B"), Color("#E3C78C"), Color("#9D783D")])
	var gtex := GradientTexture2D.new()
	gtex.gradient = gold_grad; gtex.width = 256; gtex.height = 44
	var gsb := StyleBoxTexture.new(); gsb.texture = gtex
	_btn_create.add_theme_stylebox_override("normal", gsb)
	_btn_create.add_theme_color_override("font_color", Color("#08090B"))
	_btn_create.add_theme_color_override("font_hover_color", Color("#050607"))
	_btn_create.pressed.connect(func() -> void:
		var tc_map := ["rapid", "blitz", "classical", "unlimited"]
		var dep_map := ["manual", "balanced", "defensive", "aggressive"]
		var host_col: String = "crimson" if _color_opt.selected == 0 else "jade"
		NetworkClient.create_room(
			_create_pass_input.text,
			tc_map[_time_opt.selected],
			_room_name_input.text,
			host_col,
			dep_map[_deploy_opt.selected]
		)
		AudioManager.play_ui("ui_click")
	)
	cv.add_child(_btn_create)

	# --- JOIN ROOM ---
	var join_card := PanelContainer.new()
	join_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	join_card.add_theme_stylebox_override("panel", ThemeManager.create_panel_style(Color("#14171C"), VarekColors.BORDER, 8, 1))
	split.add_child(join_card)
	var jv := VBoxContainer.new()
	jv.add_theme_constant_override("separation", 10)
	join_card.add_child(jv)

	var jt := Label.new()
	jt.text = "2. ODA KODUYLA KATIL"
	ThemeManager.apply_display_font(jt, 22)
	jt.add_theme_color_override("font_color", Color("#EDD196"))
	jv.add_child(jt)

	var code_row := HBoxContainer.new()
	code_row.add_theme_constant_override("separation", 8)
	jv.add_child(code_row)

	_room_code_input = LineEdit.new()
	_room_code_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_room_code_input.placeholder_text = "6 karakterli oda kodu (ör. A7K9Q2)"
	_room_code_input.max_length = 6
	code_row.add_child(_room_code_input)

	var paste_btn := Button.new()
	paste_btn.text = "Yapıştır"
	paste_btn.pressed.connect(func() -> void:
		var clip: String = DisplayServer.clipboard_get().strip_edges().to_upper().substr(0, 6)
		_room_code_input.text = clip
		AudioManager.play_ui("ui_click")
	)
	code_row.add_child(paste_btn)

	_join_pass_input = LineEdit.new()
	_join_pass_input.placeholder_text = "Oda şifresi (varsa)"
	_join_pass_input.secret = true
	jv.add_child(_join_pass_input)

	_btn_join = Button.new()
	_btn_join.custom_minimum_size = Vector2(0, 42)
	_btn_join.text = "Odaya Katıl"
	_btn_join.pressed.connect(func() -> void:
		if _room_code_input.text.strip_edges().length() != 6:
			_set_feedback("Lütfen geçerli 6 karakterli oda kodunu gir.", true)
			return
		NetworkClient.join_room(_room_code_input.text, _join_pass_input.text)
		AudioManager.play_ui("ui_click")
	)
	jv.add_child(_btn_join)

	# --- ACTIVE PRIVATE ROOM LOBBY ---
	_room_panel = PanelContainer.new()
	_room_panel.visible = false
	_room_panel.add_theme_stylebox_override("panel", ThemeManager.create_panel_style(Color("#14171C"), VarekColors.GOLD_ACCENT, 10, 1))
	root_v.add_child(_room_panel)
	var rv := VBoxContainer.new()
	rv.add_theme_constant_override("separation", 12)
	_room_panel.add_child(rv)

	var rh := HBoxContainer.new()
	rv.add_child(rh)
	var rh_v := VBoxContainer.new()
	rh_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rh.add_child(rh_v)
	_room_code_lbl = Label.new()
	_room_code_lbl.add_theme_font_size_override("font_size", 22)
	_room_code_lbl.add_theme_color_override("font_color", VarekColors.GOLD_ACCENT)
	rh_v.add_child(_room_code_lbl)
	_room_meta_lbl = Label.new()
	_room_meta_lbl.add_theme_color_override("font_color", VarekColors.TEXT_SECONDARY)
	rh_v.add_child(_room_meta_lbl)

	_btn_copy_code = Button.new()
	_btn_copy_code.text = "Kodu Kopyala"
	_btn_copy_code.pressed.connect(func() -> void:
		DisplayServer.clipboard_set(str(NetworkClient.current_room.get("roomCode", "")))
		_set_feedback("Oda kodu panoya kopyalandı! Arkadaşına gönderebilirsin.", false)
		AudioManager.play_ui("ui_click")
	)
	rh.add_child(_btn_copy_code)

	var cards_h := HBoxContainer.new()
	cards_h.add_theme_constant_override("separation", 16)
	rv.add_child(cards_h)

	var c1 := PanelContainer.new()
	c1.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	c1.add_theme_stylebox_override("panel", ThemeManager.create_panel_style(Color("#1C2027"), VarekColors.PLAYER_CRIMSON, 6, 1))
	cards_h.add_child(c1)
	_p1_card_lbl = Label.new()
	c1.add_child(_p1_card_lbl)

	var c2 := PanelContainer.new()
	c2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	c2.add_theme_stylebox_override("panel", ThemeManager.create_panel_style(Color("#1C2027"), VarekColors.PLAYER_JADE, 6, 1))
	cards_h.add_child(c2)
	_p2_card_lbl = Label.new()
	c2.add_child(_p2_card_lbl)

	var rbtns := HBoxContainer.new()
	rbtns.add_theme_constant_override("separation", 12)
	rv.add_child(rbtns)

	_btn_ready = Button.new()
	_btn_ready.text = "Hazır Ol"
	_btn_ready.pressed.connect(func() -> void:
		_is_ready = not _is_ready
		NetworkClient.set_ready(_is_ready)
		_refresh_state()
	)
	rbtns.add_child(_btn_ready)

	_btn_start = Button.new()
	_btn_start.text = "Maçı Başlat"
	_btn_start.disabled = true
	_btn_start.pressed.connect(func() -> void: NetworkClient.start_match())
	rbtns.add_child(_btn_start)

	_btn_leave_room = Button.new()
	_btn_leave_room.text = "Odadan Ayrıl"
	_btn_leave_room.pressed.connect(func() -> void:
		_is_ready = false
		NetworkClient.leave_room()
		_room_panel.visible = false
		_set_feedback("Odadan ayrıldın.", false)
	)
	rbtns.add_child(_btn_leave_room)

	_feedback_lbl = Label.new()
	_feedback_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	root_v.add_child(_feedback_lbl)
