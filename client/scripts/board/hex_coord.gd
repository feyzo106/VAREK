class_name HexCoord
extends RefCounted

## Pure axial hex coordinate utilities for VAREK's 61-cell radius-4 hex board.
## Uses q = x, r = y, s = -q - r (pointy-top orientation).

const RADIUS: int = 4
const CENTER := Vector2i(0, 0)
const SQRT3: float = 1.7320508075688772

const DIRECTIONS: Array[Vector2i] = [
	Vector2i(1, 0),
	Vector2i(1, -1),
	Vector2i(0, -1),
	Vector2i(-1, 0),
	Vector2i(-1, 1),
	Vector2i(0, 1),
]

const OUTER_CORNERS: Array[Vector2i] = [
	Vector2i(4, 0),
	Vector2i(4, -4),
	Vector2i(0, -4),
	Vector2i(-4, 0),
	Vector2i(-4, 4),
	Vector2i(0, 4),
]


static func get_s(coord: Vector2i) -> int:
	return -coord.x - coord.y


static func is_valid(coord: Vector2i, radius: int = RADIUS) -> bool:
	var q: int = coord.x
	var r: int = coord.y
	var s: int = -q - r
	return maxi(maxi(absi(q), absi(r)), absi(s)) <= radius


static func distance(a: Vector2i, b: Vector2i) -> int:
	var dq: int = a.x - b.x
	var dr: int = a.y - b.y
	var ds: int = get_s(a) - get_s(b)
	return (absi(dq) + absi(dr) + absi(ds)) / 2


static func get_neighbors(coord: Vector2i, radius: int = RADIUS) -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	for dir: Vector2i in DIRECTIONS:
		var next_coord: Vector2i = coord + dir
		if is_valid(next_coord, radius):
			result.append(next_coord)
	return result


static func get_all_coords(radius: int = RADIUS) -> Array[Vector2i]:
	var coords: Array[Vector2i] = []
	for r: int in range(-radius, radius + 1):
		var q_min: int = maxi(-radius, -r - radius)
		var q_max: int = mini(radius, -r + radius)
		for q: int in range(q_min, q_max + 1):
			coords.append(Vector2i(q, r))
	return coords


static func is_center(coord: Vector2i) -> bool:
	return coord == CENTER


static func is_seal(coord: Vector2i) -> bool:
	return distance(coord, CENTER) == 1


static func is_outer_corner(coord: Vector2i) -> bool:
	return OUTER_CORNERS.has(coord)


static func is_crimson_deploy(coord: Vector2i) -> bool:
	return is_valid(coord) and coord.y <= -3


static func is_jade_deploy(coord: Vector2i) -> bool:
	return is_valid(coord) and coord.y >= 3


static func is_deploy_zone(coord: Vector2i, owner: String) -> bool:
	if owner == "crimson":
		return is_crimson_deploy(coord)
	if owner == "jade":
		return is_jade_deploy(coord)
	return false


static func axial_to_pixel(coord: Vector2i, hex_size: float) -> Vector2:
	var x: float = hex_size * SQRT3 * (float(coord.x) + float(coord.y) * 0.5)
	var y: float = hex_size * 1.5 * float(coord.y)
	return Vector2(x, y)


static func pixel_to_axial(pos: Vector2, hex_size: float) -> Vector2i:
	if hex_size <= 0.0:
		return Vector2i(999, 999)
	var fq: float = ((SQRT3 / 3.0) * pos.x - (1.0 / 3.0) * pos.y) / hex_size
	var fr: float = ((2.0 / 3.0) * pos.y) / hex_size
	return _cube_round(fq, fr, -fq - fr)


static func _cube_round(fq: float, fr: float, fs: float) -> Vector2i:
	var rq: int = int(roundf(fq))
	var rr: int = int(roundf(fr))
	var rs: int = int(roundf(fs))

	var dq: float = absf(float(rq) - fq)
	var dr: float = absf(float(rr) - fr)
	var ds: float = absf(float(rs) - fs)

	if dq > dr and dq > ds:
		rq = -rr - rs
	elif dr > ds:
		rr = -rq - rs
	return Vector2i(rq, rr)


static func get_hex_polygon(center: Vector2, hex_size: float) -> PackedVector2Array:
	var points := PackedVector2Array()
	points.resize(6)
	for i: int in range(6):
		var angle_rad: float = deg_to_rad(60.0 * float(i) - 30.0)
		points[i] = center + Vector2(cos(angle_rad), sin(angle_rad)) * hex_size
	return points


static func to_key(coord: Vector2i) -> String:
	return "%d,%d" % [coord.x, coord.y]
