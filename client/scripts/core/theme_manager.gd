extends Node

## Obsidian Dark palette, premium Cinzel + Inter typography system, and colorblind accessibility manager.

signal accessibility_changed(mode: ColorblindMode)

enum ColorblindMode {
	STANDARD = 0,
	HIGH_CONTRAST = 1,
	SYMBOL_PATTERN = 2,
}

# Canonical Obsidian Dark palette
const BG_PRIMARY := Color("#08090B")
const BG_SECONDARY := Color("#101216")
const PANEL_BG := Color("#171A20")
const BORDER := Color("#292D35")
const TEXT_PRIMARY := Color("#EAE7E0")
const TEXT_SECONDARY := Color("#A2A8B4")
const GOLD_ACCENT := Color("#C6A66B")
const CELL_LIGHT := Color("#30343B")
const CELL_DARK := Color("#1C1F25")
const PLAYER_CRIMSON := Color("#B94B4B")
const PLAYER_JADE := Color("#398B78")
const VALID_MOVE := Color("#659C83")
const DANGER := Color("#D95353")
const SELECTED_PIECE := Color("#E0BC75")

# High-contrast colorblind-safe player colors (deuteranopia / protanopia safe)
const CB_CRIMSON := Color("#D66A38")
const CB_JADE := Color("#3E89C4")

var colorblind_mode: ColorblindMode = ColorblindMode.STANDARD

# Bundled SIL-OFL Typography (full Turkish + geometric symbol fallback chain)
var font_ui: Font
var font_ui_bold: Font
var font_display: Font


func _ready() -> void:
	_setup_typography()


func _setup_typography() -> void:
	var sym_fallback := SystemFont.new()
	sym_fallback.font_names = PackedStringArray(["Segoe UI Symbol", "Segoe UI", "DejaVu Sans", "Arial Unicode MS"])
	sym_fallback.antialiasing = TextServer.FONT_ANTIALIASING_LCD

	var inter_res: Resource = load("res://assets/fonts/Inter-Variable.ttf")
	if inter_res is FontFile:
		var inter_ff := inter_res as FontFile
		inter_ff.fallbacks = [sym_fallback]
		inter_ff.antialiasing = TextServer.FONT_ANTIALIASING_LCD

		var ui_reg := FontVariation.new()
		ui_reg.base_font = inter_ff
		ui_reg.variation_opentype = {"wght": 480}
		font_ui = ui_reg

		var ui_bold := FontVariation.new()
		ui_bold.base_font = inter_ff
		ui_bold.variation_opentype = {"wght": 650}
		font_ui_bold = ui_bold
	else:
		font_ui = sym_fallback
		font_ui_bold = sym_fallback

	var cinzel_res: Resource = load("res://assets/fonts/Cinzel-Variable.ttf")
	if cinzel_res is FontFile:
		var cinzel_ff := cinzel_res as FontFile
		cinzel_ff.fallbacks = [font_ui_bold, sym_fallback]
		cinzel_ff.antialiasing = TextServer.FONT_ANTIALIASING_LCD

		var disp := FontVariation.new()
		disp.base_font = cinzel_ff
		disp.variation_opentype = {"wght": 660}
		disp.spacing_glyph = 1
		font_display = disp
	else:
		font_display = font_ui_bold

	# Apply globally to the active project Theme so EVERY control inherits crisp Inter 18px!
	var proj_theme: Theme = ThemeDB.get_project_theme()
	if proj_theme != null and font_ui != null:
		proj_theme.default_font = font_ui
		proj_theme.default_font_size = 18
		proj_theme.set_font("font", "Button", font_ui_bold)
		proj_theme.set_font_size("font_size", "Button", 17)
		proj_theme.set_font("font", "Label", font_ui)
		proj_theme.set_font_size("font_size", "Label", 17)
		proj_theme.set_font("font", "LineEdit", font_ui)
		proj_theme.set_font_size("font_size", "LineEdit", 17)
		proj_theme.set_font("font", "CheckBox", font_ui)
		proj_theme.set_font_size("font_size", "CheckBox", 17)
		proj_theme.set_font("font", "OptionButton", font_ui_bold)
		proj_theme.set_font_size("font_size", "OptionButton", 16)
		proj_theme.set_font("normal_font", "RichTextLabel", font_ui)
		proj_theme.set_font_size("normal_font_size", "RichTextLabel", 16)


func apply_display_font(ctrl: Control, font_size: int) -> void:
	if font_display != null:
		ctrl.add_theme_font_override("font", font_display)
	ctrl.add_theme_font_size_override("font_size", font_size)


func apply_bold_font(ctrl: Control, font_size: int) -> void:
	if font_ui_bold != null:
		ctrl.add_theme_font_override("font", font_ui_bold)
	ctrl.add_theme_font_size_override("font_size", font_size)


func get_ui_font() -> Font:
	return font_ui if font_ui != null else ThemeDB.fallback_font


func get_bold_font() -> Font:
	return font_ui_bold if font_ui_bold != null else ThemeDB.fallback_font


func set_colorblind_mode(mode: ColorblindMode) -> void:
	if colorblind_mode == mode:
		return
	colorblind_mode = mode
	accessibility_changed.emit(colorblind_mode)


func cycle_colorblind_mode() -> ColorblindMode:
	var next_index: int = (int(colorblind_mode) + 1) % 3
	set_colorblind_mode(next_index as ColorblindMode)
	return colorblind_mode


func get_player_color(owner: String) -> Color:
	var use_cb: bool = colorblind_mode != ColorblindMode.STANDARD
	if owner == "crimson":
		return CB_CRIMSON if use_cb else PLAYER_CRIMSON
	return CB_JADE if use_cb else PLAYER_JADE


func uses_pattern_markers() -> bool:
	return colorblind_mode == ColorblindMode.SYMBOL_PATTERN


func get_colorblind_label_key() -> String:
	match colorblind_mode:
		ColorblindMode.HIGH_CONTRAST:
			return "COLORBLIND_HIGH_CONTRAST"
		ColorblindMode.SYMBOL_PATTERN:
			return "COLORBLIND_PATTERN"
		_:
			return "COLORBLIND_STANDARD"


func create_panel_style(bg: Color = PANEL_BG, border_color: Color = BORDER, corner_radius: int = 8, border_width: int = 1) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = bg
	style.border_color = border_color
	style.set_border_width_all(border_width)
	style.set_corner_radius_all(corner_radius)
	style.content_margin_left = 18.0
	style.content_margin_right = 18.0
	style.content_margin_top = 14.0
	style.content_margin_bottom = 14.0
	return style
