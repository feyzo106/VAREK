class_name PieceInfoPanel
extends PanelContainer

## Dynamic Selected Piece Info Card (Section 37).
## Displays live Piece Icon/Symbol, Name, Role, Move, Pressure, Base + Bastion Resistance,
## Active/Isolated Network Status, and Special Ability description.

var _header_lbl: Label
var _role_lbl: Label
var _stats_lbl: Label
var _status_lbl: Label
var _desc_lbl: Label


func _ready() -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color("#141820")
	sb.border_color = VarekColors.BORDER
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(8)
	sb.set_content_margin_all(12)
	add_theme_stylebox_override("panel", sb)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	add_child(v)

	var tm: Node = get_node_or_null("/root/ThemeManager")

	_header_lbl = Label.new()
	if tm != null and tm.has_method("apply_display_font"):
		tm.call("apply_display_font", _header_lbl, 20)
	else:
		_header_lbl.add_theme_font_size_override("font_size", 20)
	_header_lbl.add_theme_color_override("font_color", Color("#E5CC96"))
	v.add_child(_header_lbl)

	_role_lbl = Label.new()
	_role_lbl.add_theme_font_size_override("font_size", 14)
	_role_lbl.add_theme_color_override("font_color", Color("#AEB4C2"))
	v.add_child(_role_lbl)

	_stats_lbl = Label.new()
	if tm != null and tm.has_method("apply_bold_font"):
		tm.call("apply_bold_font", _stats_lbl, 16)
	else:
		_stats_lbl.add_theme_font_size_override("font_size", 16)
	_stats_lbl.add_theme_color_override("font_color", Color("#F2F0EC"))
	v.add_child(_stats_lbl)

	_status_lbl = Label.new()
	_status_lbl.add_theme_font_size_override("font_size", 15)
	v.add_child(_status_lbl)

	_desc_lbl = Label.new()
	_desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_desc_lbl.add_theme_font_size_override("font_size", 15)
	_desc_lbl.add_theme_color_override("font_color", Color("#B8BECB"))
	v.add_child(_desc_lbl)

	clear_info()


func clear_info() -> void:
	_header_lbl.text = "TAŞ BİLGİSİ"
	_role_lbl.text = "İncelemek için bir taş seç"
	_stats_lbl.text = ""
	_status_lbl.text = ""
	_desc_lbl.text = "Tahtadaki veya rezervdeki herhangi bir taşa tıklayarak baskı, direnç, bağlantı ve özel yeteneğini görebilirsin."


func show_piece(state: GameState, piece: Dictionary) -> void:
	if piece.is_empty():
		clear_info()
		return
	var ptype: String = str(piece.get("type", "root"))
	var owner: String = str(piece.get("owner", "crimson"))
	var def: PieceDefinition = PieceRegistry.get_definition(ptype)
	if def == null:
		clear_info()
		return

	var role_map: Dictionary = {
		"root": "Temel Bağlantı Taşı",
		"bastion": "Savunma Uzmanı (+1 Komşu Direnç)",
		"raider": "Hareketlilik Uzmanı (2 Adım + Dönüş)",
		"breaker": "Saldırı Uzmanı (2 Baskı, Tek Almaz)",
		"nexus": "Ağ Uzmanı (2 Adım Uzak Köprü)",
		"shaper": "Dönüşüm Uzmanı (Aktif Üçgen)",
	}
	var loc: Node = get_node_or_null("/root/LocalizationManager")
	var pname: String = loc.call("translate_text", def.name_key) if loc != null else ptype.capitalize()
	var owner_txt: String = "Kızıl" if owner == "crimson" else "Yeşim"

	_header_lbl.text = "%s  %s  (%s)" % [def.symbol, pname.to_upper(), owner_txt]
	_role_lbl.text = str(role_map.get(ptype, ""))

	var base_res: int = def.base_resistance
	var bonus_res: int = 0
	var incoming_p: int = 0
	var is_active: bool = false
	if str(piece.get("zone", "")) == "board":
		var pr: Dictionary = RuleEngine.get_pressure_and_resistance(state, piece["coord"], GameState.opponent_of(owner))
		bonus_res = int(pr["bastion_bonus"])
		incoming_p = int(pr["total_pressure"])
		is_active = state.is_piece_active(str(piece["id"]))

	var total_res: int = base_res + bonus_res
	var bonus_str: String = " (+%d Hisar)" % bonus_res if bonus_res > 0 else ""
	_stats_lbl.text = "Hareket: %d  •  Baskı: %d  •  Direnç: %d%s" % [def.move_range, def.pressure, total_res, bonus_str]

	if str(piece.get("zone", "")) == "board":
		var net_str: String = "● Aktif Ağda (Mühür/Eviren açık)" if is_active else "○ İzole (Başlangıç bağlantısı yok)"
		if incoming_p > 0:
			net_str += " | Gelen Baskı: %d/%d" % [incoming_p, total_res]
		_status_lbl.text = net_str
		_status_lbl.add_theme_color_override("font_color", VarekColors.VALID_MOVE if is_active else VarekColors.TEXT_SECONDARY)
	else:
		_status_lbl.text = "Konum: " + str(piece.get("zone", "")).capitalize()
		_status_lbl.add_theme_color_override("font_color", VarekColors.TEXT_SECONDARY)

	_desc_lbl.text = loc.call("translate_text", def.description_key) if loc != null else ""
