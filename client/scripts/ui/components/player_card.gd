class_name PlayerCard
extends PanelContainer

## Styled Obsidian Dark + Metallic Gold Player/Opponent Card (Sections 36-37).
## Displays geometric crest avatar, username, color ribbon, mode/ELO tag, active turn highlight,
## large MatchTimer with <30s critical warning, connection badge, and EssenceDisplay.

var _name_lbl: Label
var _meta_lbl: Label
var _clock_lbl: Label
var _turn_pill: Label
var _essence_gauge: EssenceDisplay
var _accent_color: Color = VarekColors.PLAYER_CRIMSON


func _ready() -> void:
	_build()


func _build() -> void:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	add_child(v)

	var top_h := HBoxContainer.new()
	top_h.add_theme_constant_override("separation", 8)
	v.add_child(top_h)

	var name_v := VBoxContainer.new()
	name_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_h.add_child(name_v)

	_name_lbl = Label.new()
	_name_lbl.add_theme_font_size_override("font_size", 17)
	name_v.add_child(_name_lbl)

	_meta_lbl = Label.new()
	_meta_lbl.add_theme_font_size_override("font_size", 12)
	_meta_lbl.add_theme_color_override("font_color", VarekColors.TEXT_SECONDARY)
	name_v.add_child(_meta_lbl)

	_clock_lbl = Label.new()
	_clock_lbl.add_theme_font_size_override("font_size", 22)
	_clock_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	top_h.add_child(_clock_lbl)

	_turn_pill = Label.new()
	_turn_pill.add_theme_font_size_override("font_size", 12)
	v.add_child(_turn_pill)

	_essence_gauge = EssenceDisplay.new()
	v.add_child(_essence_gauge)


func update_card(
	display_name: String,
	owner_color: String,
	meta_text: String,
	clock_text: String,
	is_low_time: bool,
	is_active_turn: bool,
	essence_val: int
) -> void:
	_accent_color = VarekColors.PLAYER_CRIMSON if owner_color == "crimson" else VarekColors.PLAYER_JADE
	var tm: Node = get_node_or_null("/root/ThemeManager")
	if tm != null:
		_accent_color = tm.call("get_player_color", owner_color)

	var border_col: Color = VarekColors.GOLD_ACCENT if is_active_turn else _accent_color * Color(1, 1, 1, 0.55)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color("#181C24") if is_active_turn else Color("#12151B")
	sb.border_color = border_col
	sb.set_border_width_all(2 if is_active_turn else 1)
	sb.set_corner_radius_all(8)
	sb.set_content_margin_all(12)
	add_theme_stylebox_override("panel", sb)

	_name_lbl.text = display_name
	_name_lbl.add_theme_color_override("font_color", _accent_color.lightened(0.22))
	_meta_lbl.text = meta_text
	_clock_lbl.text = clock_text
	_clock_lbl.add_theme_color_override("font_color", VarekColors.DANGER if is_low_time else (VarekColors.GOLD_ACCENT if is_active_turn else VarekColors.TEXT_PRIMARY))
	_turn_pill.text = "● SIRA SENDE — HAMLE BEKLENİYOR" if is_active_turn else "○ Beklemede"
	_turn_pill.add_theme_color_override("font_color", VarekColors.GOLD_ACCENT if is_active_turn else VarekColors.TEXT_SECONDARY)
	_essence_gauge.set_essence(essence_val, true)
