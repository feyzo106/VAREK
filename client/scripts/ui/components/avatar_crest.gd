class_name AvatarCrest
extends Control

## Procedural geometric Obsidian + Metallic Gold avatar crest for VAREK Player Profile & Cards.

var avatar_id: String = "gold_hex"
var selected: bool = false


func _ready() -> void:
	custom_minimum_size = Vector2(56, 56)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func set_avatar(aid: String, is_selected: bool = false) -> void:
	avatar_id = aid
	selected = is_selected
	queue_redraw()


func _draw() -> void:
	var c: Vector2 = size * 0.5
	var r: float = minf(size.x, size.y) * 0.44
	var hex := PackedVector2Array()
	for i: int in range(6):
		var a: float = deg_to_rad(60.0 * float(i) - 90.0)
		hex.append(c + Vector2(cos(a), sin(a)) * r)

	var accent: Color = VarekColors.GOLD_ACCENT
	match avatar_id:
		"crimson_breaker":
			accent = VarekColors.PLAYER_CRIMSON
		"jade_bastion":
			accent = VarekColors.PLAYER_JADE
		"nexus_star":
			accent = Color("#E5CC96")
		"shaper_seal":
			accent = Color("#D9A85B")
		"raider_wing":
			accent = Color("#659C83")

	draw_colored_polygon(hex, Color("#131720").lerp(accent, 0.16))
	var closed := PackedVector2Array(hex)
	closed.append(hex[0])
	draw_polyline(closed, Color("#F3D999") if selected else accent, 2.4 if selected else 1.6, true)

	var sr: float = r * 0.52
	match avatar_id:
		"crimson_breaker":
			draw_line(c - Vector2(sr, sr) * 0.75, c + Vector2(sr, sr) * 0.75, Color("#EAE7E0"), 2.8, true)
			draw_line(c - Vector2(sr, -sr) * 0.75, c + Vector2(sr, -sr) * 0.75, Color("#EAE7E0"), 2.8, true)
			draw_arc(c, sr * 0.42, 0.0, TAU, 16, accent, 1.5, true)
		"jade_bastion":
			var d := PackedVector2Array([c + Vector2(0, -sr), c + Vector2(sr, 0), c + Vector2(0, sr), c + Vector2(-sr, 0), c + Vector2(0, -sr)])
			draw_polyline(d, Color("#EAE7E0"), 2.2, true)
			draw_circle(c, sr * 0.25, accent)
		"nexus_star":
			draw_arc(c, sr * 0.85, 0.0, TAU, 24, accent, 1.8, true)
			draw_arc(c, sr * 0.45, 0.0, TAU, 18, Color("#EAE7E0"), 1.5, true)
			draw_circle(c, sr * 0.18, accent)
		"shaper_seal":
			var star := PackedVector2Array()
			for i: int in range(8):
				var ang: float = deg_to_rad(45.0 * float(i) - 90.0)
				star.append(c + Vector2(cos(ang), sin(ang)) * (sr if i % 2 == 0 else sr * 0.35))
			draw_colored_polygon(star, accent)
		"raider_wing":
			var arrow := PackedVector2Array([c + Vector2(0, -sr), c + Vector2(sr * 0.8, sr * 0.7), c + Vector2(0, sr * 0.2), c + Vector2(-sr * 0.8, sr * 0.7)])
			draw_colored_polygon(arrow, Color("#EAE7E0"))
		_:
			# gold_hex emblem
			for i: int in range(3):
				var a1: float = deg_to_rad(60.0 * float(i) - 90.0)
				var a2: float = a1 + PI
				draw_line(c + Vector2(cos(a1), sin(a1)) * sr, c + Vector2(cos(a2), sin(a2)) * sr, Color(accent.r, accent.g, accent.b, 0.55), 1.2, true)
			draw_circle(c, sr * 0.34, accent)
