class_name FormationDetector
extends RefCounted

## Detects VAREK geometric formations: Line (3+ aligned), Triangle (3 mutually adjacent),
## and Ring (all 6 neighbors of a cell occupied by the same player).

const LINE_AXES: Array[Vector2i] = [
	Vector2i(1, 0),
	Vector2i(1, -1),
	Vector2i(0, -1),
]


static func get_lines(state: GameState, owner: String) -> Array[Array]:
	var lines: Array[Array] = []
	var owned_coords: Dictionary = {}
	for p: Dictionary in state.get_pieces_by_owner_and_zone(owner, "board"):
		owned_coords[p["coord"]] = true

	for axis: Vector2i in LINE_AXES:
		for coord: Vector2i in owned_coords.keys():
			# Only start at the beginning of a maximal contiguous run
			if owned_coords.has(coord - axis):
				continue
			var run: Array[Vector2i] = []
			var curr: Vector2i = coord
			while owned_coords.has(curr):
				run.append(curr)
				curr += axis
			if run.size() >= 3:
				lines.append(run)
	return lines


static func get_triangles(state: GameState, owner: String, active_only: bool = true) -> Array[Array]:
	var triangles: Array[Array] = []
	var dedup: Dictionary = {}
	var board_pieces: Array[Dictionary] = state.get_pieces_by_owner_and_zone(owner, "board")
	var valid_coords: Dictionary = {}

	for p: Dictionary in board_pieces:
		if active_only and not state.is_piece_active(str(p["id"])):
			continue
		valid_coords[p["coord"]] = str(p["id"])

	for a: Vector2i in valid_coords.keys():
		for i: int in range(6):
			var b: Vector2i = a + HexCoord.DIRECTIONS[i]
			var c: Vector2i = a + HexCoord.DIRECTIONS[(i + 1) % 6]
			if valid_coords.has(b) and valid_coords.has(c):
				var ids: Array[String] = [valid_coords[a], valid_coords[b], valid_coords[c]]
				ids.sort()
				var key: String = "|".join(ids)
				if not dedup.has(key):
					dedup[key] = true
					triangles.append([a, b, c])
	return triangles


static func get_rings(state: GameState, owner: String) -> Array[Vector2i]:
	var ring_centers: Array[Vector2i] = []
	for center: Vector2i in HexCoord.get_all_coords():
		var all_six: bool = true
		for dir: Vector2i in HexCoord.DIRECTIONS:
			var n: Vector2i = center + dir
			if not HexCoord.is_valid(n):
				all_six = false
				break
			var occ: Dictionary = state.get_piece_at(n)
			if occ.is_empty() or str(occ["owner"]) != owner:
				all_six = false
				break
		if all_six:
			ring_centers.append(center)
	return ring_centers


static func is_ring_surrounded(state: GameState, target_coord: Vector2i, attacker_owner: String) -> bool:
	for dir: Vector2i in HexCoord.DIRECTIONS:
		var n: Vector2i = target_coord + dir
		if not HexCoord.is_valid(n):
			return false
		var occ: Dictionary = state.get_piece_at(n)
		if occ.is_empty() or str(occ["owner"]) != attacker_owner:
			return false
	return true


static func can_transform_root(state: GameState, owner: String, root_id: String) -> bool:
	if not state.pieces.has(root_id):
		return false
	var root_piece: Dictionary = state.pieces[root_id]
	if str(root_piece["owner"]) != owner or str(root_piece["zone"]) != "board" or str(root_piece["type"]) != "root":
		return false
	if not state.is_piece_active(root_id):
		return false
	var root_coord: Vector2i = root_piece["coord"]

	var triangles: Array[Array] = get_triangles(state, owner, true)
	for tri: Array in triangles:
		if not tri.has(root_coord):
			continue
		for c: Vector2i in tri:
			var occ: Dictionary = state.get_piece_at(c)
			if not occ.is_empty() and str(occ["type"]) == "shaper" and str(occ["owner"]) == owner:
				return true
	return false
