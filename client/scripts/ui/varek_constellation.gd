class_name VarekConstellation
extends Control

## Procedural 3-layer luminous golden hexagonal constellation matching the VAREK reference visual.
## Resolution-independent 2D vector art with subtle breathing pulse & warm ambient particles.
## Uses MOUSE_FILTER_IGNORE so it never intercepts UI clicks.

var _time: float = 0.0
var _particles: Array[Dictionary] = []


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261221
	for i: int in range(36):
		_particles.append({
			"angle": rng.randf_range(0.0, TAU),
			"radius": rng.randf_range(0.32, 1.08),
			"speed": rng.randf_range(-0.08, 0.08),
			"size": rng.randf_range(1.2, 2.8),
			"phase": rng.randf_range(0.0, TAU),
		})


func _process(delta: float) -> void:
	var animate: bool = true
	var sm: Node = get_node_or_null("/root/SettingsManager")
	if sm != null:
		animate = bool(sm.get("background_effects")) and not bool(sm.get("reduced_motion"))
	if animate:
		_time += delta
		queue_redraw()


func _draw() -> void:
	var center: Vector2 = size * 0.5
	var base_r: float = minf(size.x, size.y) * 0.42
	if base_r <= 10.0:
		return

	var pulse: float = 0.92 + 0.08 * sin(_time * 1.4)
	var gold_bright := Color("#F6DF9F")
	var gold_main := Color("#C6A66B")
	var gold_dim := Color("#79613E")

	# 1. Soft warm radial obsidian-gold glow behind constellation
	for ring: int in range(8, 0, -1):
		var frac: float = float(ring) / 8.0
		var glow_col := Color(gold_main.r, gold_main.g, gold_main.b, 0.018 * (1.1 - frac) * pulse)
		draw_circle(center, base_r * 1.25 * frac, glow_col)

	# 2. Delicate outer rotated wireframe hex + secondary diamond lattice
	var outer_wire_r: float = base_r * 1.12
	var wire_pts: Array[Vector2] = _hex_points(center, outer_wire_r, 0.0)
	_draw_closed_ring(wire_pts, Color(gold_dim.r, gold_dim.g, gold_dim.b, 0.42), 1.1)
	for p: Vector2 in wire_pts:
		draw_circle(p, 3.2, Color(gold_main.r, gold_main.g, gold_main.b, 0.55))

	# 3. Three primary concentric pointy-top hexagons (outer, middle, inner)
	var r1: float = base_r * 0.96
	var r2: float = base_r * 0.65
	var r3: float = base_r * 0.36
	var ring1: Array[Vector2] = _hex_points(center, r1, -90.0)
	var ring2: Array[Vector2] = _hex_points(center, r2, -90.0)
	var ring3: Array[Vector2] = _hex_points(center, r3, -90.0)

	# Delicate cross-chord energy web connecting outer wireframe & concentric rings
	var web_col := Color(gold_main.r, gold_main.g, gold_main.b, 0.24)
	for i: int in range(6):
		var nxt: int = (i + 1) % 6
		var prev: int = (i + 5) % 6
		draw_line(ring1[i], ring2[nxt], web_col, 1.1, true)
		draw_line(ring1[i], ring2[prev], web_col, 1.1, true)
		draw_line(ring2[i], ring3[nxt], web_col, 1.0, true)
		draw_line(ring1[i], wire_pts[i], Color(gold_dim.r, gold_dim.g, gold_dim.b, 0.32), 1.0, true)
		draw_line(ring1[i], wire_pts[prev], Color(gold_dim.r, gold_dim.g, gold_dim.b, 0.32), 1.0, true)

	# Primary radial spokes (ring1 -> ring2 -> ring3) with soft bloom
	for i: int in range(6):
		_draw_glow_line(ring1[i], ring2[i], gold_main, 2.2, pulse)
		_draw_glow_line(ring2[i], ring3[i], gold_main, 2.0, pulse)

	# Concentric hex perimeters with layered glow
	_draw_glow_ring(ring1, gold_main, 2.6, pulse)
	_draw_glow_ring(ring2, gold_main, 2.2, pulse)
	_draw_glow_ring(ring3, gold_main, 2.0, pulse)

	# 4. Luminous golden energy nodes at all 18 vertices
	for p: Vector2 in ring1:
		_draw_energy_node(p, base_r * 0.048, gold_bright, gold_main, pulse)
	for p: Vector2 in ring2:
		_draw_energy_node(p, base_r * 0.040, gold_bright, gold_main, pulse)
	for p: Vector2 in ring3:
		_draw_energy_node(p, base_r * 0.034, gold_bright, gold_main, pulse)

	# 5. Subtle ambient floating gold dust particles
	for pt: Dictionary in _particles:
		var ang: float = float(pt["angle"]) + _time * float(pt["speed"])
		var rad: float = base_r * float(pt["radius"])
		var pos: Vector2 = center + Vector2(cos(ang), sin(ang)) * rad
		var alpha: float = 0.25 + 0.35 * (0.5 + 0.5 * sin(_time * 1.8 + float(pt["phase"])))
		draw_circle(pos, float(pt["size"]), Color(gold_bright.r, gold_bright.g, gold_bright.b, alpha))


func _hex_points(center: Vector2, radius: float, start_deg: float) -> Array[Vector2]:
	var pts: Array[Vector2] = []
	for i: int in range(6):
		var a: float = deg_to_rad(start_deg + 60.0 * float(i))
		pts.append(center + Vector2(cos(a), sin(a)) * radius)
	return pts


func _draw_closed_ring(pts: Array[Vector2], col: Color, width: float) -> void:
	var poly := PackedVector2Array(pts)
	poly.append(pts[0])
	draw_polyline(poly, col, width, true)


func _draw_glow_line(a: Vector2, b: Vector2, col: Color, width: float, pulse: float) -> void:
	draw_line(a, b, Color(col.r, col.g, col.b, 0.22 * pulse), width * 3.0, true)
	draw_line(a, b, Color(col.r, col.g, col.b, 0.92), width, true)


func _draw_glow_ring(pts: Array[Vector2], col: Color, width: float, pulse: float) -> void:
	_draw_closed_ring(pts, Color(col.r, col.g, col.b, 0.22 * pulse), width * 3.0)
	_draw_closed_ring(pts, Color(col.r, col.g, col.b, 0.94), width)


func _draw_energy_node(pos: Vector2, r: float, bright: Color, main: Color, pulse: float) -> void:
	draw_circle(pos, r * 2.1, Color(main.r, main.g, main.b, 0.16 * pulse))
	draw_circle(pos, r * 1.35, Color(main.r, main.g, main.b, 0.34 * pulse))
	draw_circle(pos, r, Color("#15130E"))
	draw_arc(pos, r, 0.0, TAU, 24, bright, 2.0, true)
	draw_circle(pos, r * 0.52, bright)
