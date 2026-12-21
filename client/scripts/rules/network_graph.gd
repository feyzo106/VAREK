class_name NetworkGraph
extends RefCounted

## Computes active connection networks for both players using BFS.
## Includes:
##  1. Adjacent friendly links (distance 1)
##  2. Nexus (Düğüm) remote bridges across 1 empty cell along any of the 6 hex directions
##  3. Line formation (3+ aligned contiguous allies) endpoint bridges across 1 empty cell along line axis

const LINE_AXES: Array[Vector2i] = [
	Vector2i(1, 0),
	Vector2i(1, -1),
	Vector2i(0, -1),
]


static func recompute_all(state: GameState) -> void:
	state.network_edges.clear()
	for owner: String in GameState.PLAYERS:
		var res: Dictionary = compute_for_player(state, owner)
		state.active_network_ids[owner] = res["active_ids"]
		for edge: Dictionary in res["edges"]:
			state.network_edges.append(edge)

	# Update seal control (must be occupied by an ACTIVE-network piece)
	state.seal_owners.clear()
	for dir: Vector2i in HexCoord.DIRECTIONS:
		var occ: Dictionary = state.get_piece_at(dir)
		if not occ.is_empty() and state.is_piece_active(str(occ["id"])):
			state.seal_owners[dir] = str(occ["owner"])
		else:
			state.seal_owners[dir] = ""


static func compute_for_player(state: GameState, owner: String) -> Dictionary:
	var adj: Dictionary = {} # piece_id -> Array[String]
	var edge_dedup: Dictionary = {} # "idA|idB" -> Dictionary
	var board_pieces: Array[Dictionary] = state.get_pieces_by_owner_and_zone(owner, "board")

	for p: Dictionary in board_pieces:
		adj[str(p["id"])] = []

	# 1. Adjacent links & 2. Nexus remote links
	for p: Dictionary in board_pieces:
		var pid: String = str(p["id"])
		var coord: Vector2i = p["coord"]
		for dir: Vector2i in HexCoord.DIRECTIONS:
			var n_coord: Vector2i = coord + dir
			if not HexCoord.is_valid(n_coord):
				continue
			var neighbor: Dictionary = state.get_piece_at(n_coord)
			if not neighbor.is_empty() and str(neighbor["owner"]) == owner:
				_add_edge(adj, edge_dedup, pid, str(neighbor["id"]), coord, n_coord, owner, "adjacent")
			elif neighbor.is_empty() and str(p["type"]) == "nexus":
				# Nexus bridges across 1 empty cell to an allied piece at distance 2
				var far_coord: Vector2i = coord + dir * 2
				if HexCoord.is_valid(far_coord):
					var far_piece: Dictionary = state.get_piece_at(far_coord)
					if not far_piece.is_empty() and str(far_piece["owner"]) == owner:
						_add_edge(adj, edge_dedup, pid, str(far_piece["id"]), coord, far_coord, owner, "nexus_bridge")

	# 3. Line formation endpoint bridges (BN-005)
	var lines: Array[Array] = FormationDetector.get_lines(state, owner)
	for line_coords: Array in lines:
		if line_coords.size() < 3:
			continue
		var first_c: Vector2i = line_coords[0]
		var second_c: Vector2i = line_coords[1]
		var last_c: Vector2i = line_coords[line_coords.size() - 1]
		var axis_dir: Vector2i = second_c - first_c
		# Extend forward from last_c and backward from first_c
		_try_line_extension(state, adj, edge_dedup, owner, last_c, axis_dir)
		_try_line_extension(state, adj, edge_dedup, owner, first_c, -axis_dir)

	# 4. BFS from all allied pieces standing inside player's own deploy zone
	var active_ids: Dictionary = {}
	var queue: Array[String] = []
	for p: Dictionary in board_pieces:
		var coord: Vector2i = p["coord"]
		if HexCoord.is_deploy_zone(coord, owner):
			var pid: String = str(p["id"])
			if not active_ids.has(pid):
				active_ids[pid] = true
				queue.append(pid)

	var head: int = 0
	while head < queue.size():
		var curr: String = queue[head]
		head += 1
		var neighbors_list: Array = adj.get(curr, [])
		for nxt: String in neighbors_list:
			if not active_ids.has(nxt):
				active_ids[nxt] = true
				queue.append(nxt)

	var edges_arr: Array[Dictionary] = []
	for key: String in edge_dedup.keys():
		var e: Dictionary = edge_dedup[key]
		e["active"] = active_ids.has(e["id_a"]) and active_ids.has(e["id_b"])
		edges_arr.append(e)

	return {
		"active_ids": active_ids,
		"edges": edges_arr,
		"adjacency": adj,
	}


static func _try_line_extension(
	state: GameState,
	adj: Dictionary,
	edge_dedup: Dictionary,
	owner: String,
	endpoint: Vector2i,
	outward_dir: Vector2i
) -> void:
	var mid: Vector2i = endpoint + outward_dir
	var far: Vector2i = endpoint + outward_dir * 2
	if not HexCoord.is_valid(mid) or not HexCoord.is_valid(far):
		return
	if state.is_occupied(mid):
		return
	var ep_piece: Dictionary = state.get_piece_at(endpoint)
	var far_piece: Dictionary = state.get_piece_at(far)
	if not ep_piece.is_empty() and not far_piece.is_empty() and str(far_piece["owner"]) == owner:
		_add_edge(adj, edge_dedup, str(ep_piece["id"]), str(far_piece["id"]), endpoint, far, owner, "line_bridge")


static func _add_edge(
	adj: Dictionary,
	edge_dedup: Dictionary,
	id_a: String,
	id_b: String,
	coord_a: Vector2i,
	coord_b: Vector2i,
	owner: String,
	kind: String
) -> void:
	if id_a == id_b:
		return
	var k: String = ("%s|%s" % [id_a, id_b]) if id_a < id_b else ("%s|%s" % [id_b, id_a])
	if edge_dedup.has(k):
		return
	(adj[id_a] as Array).append(id_b)
	(adj[id_b] as Array).append(id_a)
	edge_dedup[k] = {
		"id_a": id_a,
		"id_b": id_b,
		"from": coord_a,
		"to": coord_b,
		"owner": owner,
		"kind": kind,
		"active": false,
	}


static func get_active_component_containing(state: GameState, owner: String, start_coord: Vector2i) -> Array[Vector2i]:
	var start_piece: Dictionary = state.get_piece_at(start_coord)
	if start_piece.is_empty() or str(start_piece["owner"]) != owner:
		return []
	var start_id: String = str(start_piece["id"])
	if not state.is_piece_active(start_id):
		return []
	var net: Dictionary = compute_for_player(state, owner)
	var adj: Dictionary = net["adjacency"]
	var visited: Dictionary = {start_id: true}
	var queue: Array[String] = [start_id]
	var coords: Array[Vector2i] = [start_coord]
	var head: int = 0
	while head < queue.size():
		var curr: String = queue[head]
		head += 1
		for nxt: String in adj.get(curr, []):
			if not visited.has(nxt):
				visited[nxt] = true
				queue.append(nxt)
				coords.append(state.pieces[nxt]["coord"])
	return coords
