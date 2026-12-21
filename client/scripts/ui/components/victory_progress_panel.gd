class_name VictoryProgressPanel
extends PanelContainer

## Live 3-Path Victory Tracker (Section 37):
## Seal Victory (4/6 Seals + 2-turn hold), Convergence Victory (Center + 4/6 Corners), Elimination (<= 4 pieces).

var _seal_lbl: Label
var _seal_bar: ProgressBar
var _conv_lbl: Label
var _conv_bar: ProgressBar
var _elim_lbl: Label
var _elim_bar: ProgressBar


func _ready() -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color("#141820")
	sb.border_color = VarekColors.BORDER
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(8)
	sb.set_content_margin_all(10)
	add_theme_stylebox_override("panel", sb)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 5)
	add_child(v)

	var hdr := Label.new()
	hdr.text = "ZAFER İLERLEMESİ"
	hdr.add_theme_font_size_override("font_size", 13)
	hdr.add_theme_color_override("font_color", VarekColors.GOLD_ACCENT)
	v.add_child(hdr)

	_seal_lbl = _make_row_label(v)
	_seal_bar = _make_bar(v, 4.0)
	_conv_lbl = _make_row_label(v)
	_conv_bar = _make_bar(v, 4.0)
	_elim_lbl = _make_row_label(v)
	_elim_bar = _make_bar(v, 11.0)


func _make_row_label(parent: VBoxContainer) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", 12)
	l.add_theme_color_override("font_color", VarekColors.TEXT_PRIMARY)
	parent.add_child(l)
	return l


func _make_bar(parent: VBoxContainer, max_v: float) -> ProgressBar:
	var pb := ProgressBar.new()
	pb.max_value = max_v
	pb.show_percentage = false
	pb.custom_minimum_size = Vector2(0, 7)
	parent.add_child(pb)
	return pb


func update_from_state(state: GameState, viewer_owner: String) -> void:
	var opp: String = GameState.opponent_of(viewer_owner)

	# 1. Seal Victory
	var my_seals: int = 0
	var opp_seals: int = 0
	for sc: Vector2i in HexCoord.DIRECTIONS:
		var o: String = str(state.seal_owners.get(sc, ""))
		if o == viewer_owner:
			my_seals += 1
		elif o == opp:
			opp_seals += 1
	_seal_lbl.text = "Mühür: Sen %d/4 (Koruma %d/2) | Rakip %d/4" % [my_seals, int(state.seal_hold_turns[viewer_owner]), opp_seals]
	_seal_bar.value = float(mini(4, my_seals))

	# 2. Convergence Victory
	var center_occ: Dictionary = state.get_piece_at(HexCoord.CENTER)
	var has_center: bool = not center_occ.is_empty() and str(center_occ["owner"]) == viewer_owner and state.is_piece_active(str(center_occ["id"]))
	var corners_linked: int = 0
	if has_center:
		var comp: Array[Vector2i] = NetworkGraph.get_active_component_containing(state, viewer_owner, HexCoord.CENTER)
		for corner: Vector2i in HexCoord.OUTER_CORNERS:
			if comp.has(corner):
				corners_linked += 1
	_conv_lbl.text = "Birleşim: Merkez %s • Köşe %d/4" % ["✓" if has_center else "○", corners_linked]
	_conv_bar.value = float(mini(4, corners_linked))

	# 3. Elimination Victory (15 -> <= 4 means 11 pieces eliminated)
	var opp_rem: int = state.count_remaining_pieces(opp)
	var my_rem: int = state.count_remaining_pieces(viewer_owner)
	_elim_lbl.text = "Tasfiye: Rakip %d taş (<=4 Zafer) | Sen %d" % [opp_rem, my_rem]
	_elim_bar.value = float(clampi(15 - opp_rem, 0, 11))
