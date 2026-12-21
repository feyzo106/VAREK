class_name HexSlotRow
extends Control

## 6-Slot Hexagonal Captive Tray matching Image 1's exact design.
## Draws 6 dark obsidian hexagonal outlines; occupied slots place real clickable Buttons
## centered on each hex so both mouse clicks and automated UI tests work seamlessly.

signal slot_clicked(piece_id: String)

const SLOT_COUNT: int = 6

var pieces_data: Array[Dictionary] = []


func _ready() -> void:
	custom_minimum_size = Vector2(310, 56)
	mouse_filter = Control.MOUSE_FILTER_PASS
	resized.connect(_layout_buttons)


func set_pieces(list: Array[Dictionary]) -> void:
	pieces_data = list.duplicate(true)
	for c: Node in get_children():
		c.queue_free()
	for i: int in range(mini(SLOT_COUNT, pieces_data.size())):
		var p: Dictionary = pieces_data[i]
		var pid: String = str(p["id"])
		var ptype: String = str(p.get("type", "root"))
		var def: PieceDefinition = PieceRegistry.get_definition(ptype)
		var btn := Button.new()
		btn.flat = true
		btn.text = def.symbol if def != null else "●"
		btn.tooltip_text = "%s (%s)" % [ptype.capitalize(), pid]
		btn.add_theme_font_size_override("font_size", 20)
		btn.add_theme_color_override("font_color", Color("#EAE7E0"))
		btn.add_theme_color_override("font_hover_color", VarekColors.GOLD_ACCENT)
		btn.pressed.connect(func() -> void: slot_clicked.emit(pid))
		add_child(btn)
	_layout_buttons()
	queue_redraw()


func _layout_buttons() -> void:
	var w: float = maxf(280.0, size.x)
	var step: float = w / float(SLOT_COUNT)
	var rad: float = minf(23.0, step * 0.44)
	var cy: float = maxf(28.0, size.y * 0.5)
	for i: int in range(get_child_count()):
		var b: Control = get_child(i) as Control
		if b != null:
			var cx: float = step * (float(i) + 0.5)
			b.position = Vector2(cx - rad, cy - rad)
			b.size = Vector2(rad * 2.0, rad * 2.0)


func _draw() -> void:
	var w: float = maxf(280.0, size.x)
	var step: float = w / float(SLOT_COUNT)
	var rad: float = minf(23.0, step * 0.44)
	var cy: float = size.y * 0.5

	for i: int in range(SLOT_COUNT):
		var c := Vector2(step * (float(i) + 0.5), cy)
		var hex := PackedVector2Array()
		for k: int in range(6):
			var a: float = deg_to_rad(60.0 * float(k) - 90.0)
			hex.append(c + Vector2(cos(a), sin(a)) * rad)

		var has_p: bool = i < pieces_data.size()
		var fill_col: Color = Color("#1B2029")
		var border_col: Color = Color("#464D5D")
		if has_p:
			var owner: String = str(pieces_data[i].get("owner", "crimson"))
			var pcol: Color = VarekColors.PLAYER_CRIMSON if owner == "crimson" else VarekColors.PLAYER_JADE
			fill_col = Color("#171C24").lerp(pcol, 0.34)
			border_col = pcol

		draw_colored_polygon(hex, fill_col)
		var closed := PackedVector2Array(hex)
		closed.append(hex[0])
		draw_polyline(closed, border_col, 1.5 if has_p else 1.2, true)
