class_name EssenceDisplay
extends Control

## 6-slot luminous hexagonal Essence (Öz) gauge with gain/spend visual pulse (Section 36).

const MAX_SLOTS: int = 6

var current_essence: int = 3
var _pulse_alpha: float = 0.0
var _pulse_color: Color = VarekColors.GOLD_ACCENT


func _ready() -> void:
	custom_minimum_size = Vector2(210, 32)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func set_essence(value: int, animate: bool = true) -> void:
	var clamped: int = clampi(value, 0, MAX_SLOTS)
	if animate and clamped != current_essence and is_inside_tree():
		_pulse_color = VarekColors.VALID_MOVE if clamped > current_essence else VarekColors.GOLD_ACCENT
		_pulse_alpha = 1.0
		var tw: Tween = create_tween()
		tw.tween_method(func(v: float) -> void:
			_pulse_alpha = v
			queue_redraw()
		, 1.0, 0.0, 0.35)
	current_essence = clamped
	queue_redraw()


func _draw() -> void:
	var font: Font = ThemeDB.fallback_font
	var r: float = 11.0
	var gap: float = 28.0
	var start_x: float = 16.0
	var cy: float = size.y * 0.5

	for i: int in range(MAX_SLOTS):
		var c := Vector2(start_x + float(i) * gap, cy)
		var poly := PackedVector2Array()
		for k: int in range(6):
			var a: float = deg_to_rad(60.0 * float(k) - 30.0)
			poly.append(c + Vector2(cos(a), sin(a)) * r)
		var filled: bool = i < current_essence
		var fill_col: Color = Color("#D7B572") if filled else Color("#161A22")
		if filled and _pulse_alpha > 0.01:
			fill_col = fill_col.lerp(_pulse_color, _pulse_alpha * 0.55)
		draw_colored_polygon(poly, fill_col)
		var closed := PackedVector2Array(poly)
		closed.append(poly[0])
		draw_polyline(closed, VarekColors.GOLD_ACCENT if filled else VarekColors.BORDER, 1.6 if filled else 1.2, true)
		if filled:
			draw_circle(c, r * 0.34, Color("#FFF1C9"))

	if font != null:
		var txt: String = "Öz %d/%d" % [current_essence, MAX_SLOTS]
		draw_string(font, Vector2(start_x + float(MAX_SLOTS) * gap + 4.0, cy + 5.0), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, VarekColors.GOLD_ACCENT)
