class_name HexBackground
extends Control

## Deep Obsidian Dark background with crisp low-density honeycomb hex framing
## and subtle vignette matching the VAREK reference art. Never intercepts clicks.

const HEX_RADIUS: float = 46.0
const DRIFT_SPEED := Vector2(3.0, 1.8)

var _offset := Vector2.ZERO


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(delta: float) -> void:
	var animate: bool = true
	var sm: Node = get_node_or_null("/root/SettingsManager")
	if sm != null:
		animate = bool(sm.get("background_effects")) and not bool(sm.get("reduced_motion"))
	if animate:
		_offset += DRIFT_SPEED * delta
		var wrap_x: float = HEX_RADIUS * 1.7320508 * 2.0
		var wrap_y: float = HEX_RADIUS * 3.0
		_offset.x = fmod(_offset.x, wrap_x)
		_offset.y = fmod(_offset.y, wrap_y)
		queue_redraw()


func _draw() -> void:
	# Seamless deep obsidian base
	draw_rect(Rect2(Vector2.ZERO, size), Color("#080A0D"), true)

	var col_step: float = HEX_RADIUS * 1.7320508
	var row_step: float = HEX_RADIUS * 1.5
	var cols: int = int(ceilf(size.x / col_step)) + 3
	var rows: int = int(ceilf(size.y / row_step)) + 3
	var line_base := Color("#2B303B")
	var gold_tint := Color("#C6A66B")

	for row: int in range(-1, rows):
		for col: int in range(-1, cols):
			var x_shift: float = (col_step * 0.5) if (posmod(row, 2) == 1) else 0.0
			var center := Vector2(float(col) * col_step + x_shift, float(row) * row_step) + _offset
			# Stronger honeycomb framing along edges & center divider, subtle across open canvas
			var nx: float = center.x / maxf(1.0, size.x)
			var edge_weight: float = maxf(absf(nx - 0.5) * 1.6, 0.25)
			var alpha: float = clampf(0.16 * edge_weight, 0.04, 0.22)
			var poly: PackedVector2Array = HexCoord.get_hex_polygon(center, HEX_RADIUS * 0.94)
			poly.append(poly[0])
			var c: Color = Color(gold_tint.r, gold_tint.g, gold_tint.b, alpha * 0.45) if posmod(col * 3 + row, 11) == 0 else Color(line_base.r, line_base.g, line_base.b, alpha)
			draw_polyline(poly, c, 1.0, true)
