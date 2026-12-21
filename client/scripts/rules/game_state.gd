class_name GameState
extends RefCounted

## Complete deterministic, serializable state of a VAREK match.
## Mirrors shared/schemas/game_state.schema.json and TypeScript server GameState.

enum Phase {
	DEPLOYMENT = 0,
	BATTLE = 1,
	ENDED = 2,
}

const INVALID_COORD := Vector2i(999, 999)
const PLAYERS: PackedStringArray = ["crimson", "jade"]

var ruleset_version: String = "1.0.0"
var state_version: int = 0
var phase: Phase = Phase.DEPLOYMENT
var first_deployer: String = "crimson"
var active_player: String = "crimson"
var turn_number: int = 0

var deployment_counts: Dictionary = {"crimson": 0, "jade": 0}
var essence: Dictionary = {"crimson": 3, "jade": 3}

# piece_id -> { id, owner, type, zone ("board"|"reserve"|"captive"|"destroyed"), coord: Vector2i }
var pieces: Dictionary = {}
# Vector2i -> piece_id (only occupied board cells)
var board_map: Dictionary = {}

# Derived after every action
var active_network_ids: Dictionary = {"crimson": {}, "jade": {}}
var network_edges: Array[Dictionary] = []
var seal_owners: Dictionary = {} # Vector2i -> "crimson"|"jade"|""
var seal_hold_turns: Dictionary = {"crimson": 0, "jade": 0}
var convergence_pending: Dictionary = {"crimson": false, "jade": false}

# Draw tracking
var consecutive_passes: int = 0
var no_progress_turns: int = 0
var state_hash_counts: Dictionary = {}
var last_state_hash: String = ""

# Outcome & history
var winner: String = "" # "crimson" | "jade" | "draw" | ""
var victory_type: String = ""
var last_move: Dictionary = {}
var move_history: Array[Dictionary] = []


static func opponent_of(player: String) -> String:
	return "jade" if player == "crimson" else "crimson"


func get_piece_at(coord: Vector2i) -> Dictionary:
	if not board_map.has(coord):
		return {}
	var pid: String = str(board_map[coord])
	return pieces.get(pid, {})


func is_occupied(coord: Vector2i) -> bool:
	return board_map.has(coord)


func get_pieces_by_owner_and_zone(owner: String, zone: String) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var sorted_ids: Array = pieces.keys()
	sorted_ids.sort()
	for pid: Variant in sorted_ids:
		var p: Dictionary = pieces[pid]
		if p["owner"] == owner and p["zone"] == zone:
			result.append(p)
	return result


func count_owned_type(owner: String, piece_type: String) -> int:
	# Includes board, reserve, and rescuable captive pieces; excludes destroyed.
	var total: int = 0
	for p: Dictionary in pieces.values():
		if p["owner"] == owner and p["type"] == piece_type and p["zone"] != "destroyed":
			total += 1
	return total


func count_remaining_pieces(owner: String) -> int:
	var total: int = 0
	for p: Dictionary in pieces.values():
		if p["owner"] == owner and p["zone"] != "destroyed":
			total += 1
	return total


func count_deployed_roots(owner: String) -> int:
	var total: int = 0
	for p: Dictionary in pieces.values():
		if p["owner"] == owner and p["zone"] == "board" and p["type"] == "root":
			total += 1
	return total


func is_piece_active(piece_id: String) -> bool:
	if not pieces.has(piece_id):
		return false
	var owner: String = str(pieces[piece_id]["owner"])
	var active_dict: Dictionary = active_network_ids.get(owner, {})
	return active_dict.has(piece_id)


func rebuild_board_map() -> void:
	board_map.clear()
	for pid: String in pieces.keys():
		var p: Dictionary = pieces[pid]
		if p["zone"] == "board":
			var c: Vector2i = p["coord"]
			board_map[c] = pid


func clone() -> GameState:
	var copy := GameState.new()
	copy.ruleset_version = ruleset_version
	copy.state_version = state_version
	copy.phase = phase
	copy.first_deployer = first_deployer
	copy.active_player = active_player
	copy.turn_number = turn_number
	copy.deployment_counts = deployment_counts.duplicate(true)
	copy.essence = essence.duplicate(true)
	copy.pieces = pieces.duplicate(true)
	copy.board_map = board_map.duplicate(true)
	copy.active_network_ids = active_network_ids.duplicate(true)
	copy.network_edges = network_edges.duplicate(true)
	copy.seal_owners = seal_owners.duplicate(true)
	copy.seal_hold_turns = seal_hold_turns.duplicate(true)
	copy.convergence_pending = convergence_pending.duplicate(true)
	copy.consecutive_passes = consecutive_passes
	copy.no_progress_turns = no_progress_turns
	copy.state_hash_counts = state_hash_counts.duplicate(true)
	copy.last_state_hash = last_state_hash
	copy.winner = winner
	copy.victory_type = victory_type
	copy.last_move = last_move.duplicate(true)
	copy.move_history = move_history.duplicate(true)
	return copy


func compute_state_hash() -> String:
	# Canonical deterministic representation for threefold repetition & server sync parity.
	var parts := PackedStringArray()
	parts.append("P:%d|A:%s|E:%d,%d|SH:%d,%d|CP:%d,%d" % [
		int(phase),
		active_player,
		int(essence["crimson"]),
		int(essence["jade"]),
		int(seal_hold_turns["crimson"]),
		int(seal_hold_turns["jade"]),
		1 if bool(convergence_pending["crimson"]) else 0,
		1 if bool(convergence_pending["jade"]) else 0,
	])
	var sorted_ids: Array = pieces.keys()
	sorted_ids.sort()
	for pid: Variant in sorted_ids:
		var p: Dictionary = pieces[pid]
		var c: Vector2i = p["coord"]
		parts.append("%s:%s:%s:%s:%d,%d" % [
			str(p["id"]),
			str(p["owner"]),
			str(p["type"]),
			str(p["zone"]),
			c.x,
			c.y,
		])
	var canonical: String = ";".join(parts)
	return canonical.sha256_text()


func phase_to_string() -> String:
	match phase:
		Phase.DEPLOYMENT:
			return "DEPLOYMENT"
		Phase.BATTLE:
			return "BATTLE"
		_:
			return "ENDED"


static func string_to_phase(s: String) -> Phase:
	match s:
		"DEPLOYMENT":
			return Phase.DEPLOYMENT
		"BATTLE":
			return Phase.BATTLE
		_:
			return Phase.ENDED


func to_dict() -> Dictionary:
	var pieces_arr: Array[Dictionary] = []
	var sorted_ids: Array = pieces.keys()
	sorted_ids.sort()
	for pid: Variant in sorted_ids:
		var p: Dictionary = pieces[pid]
		var coord_val: Variant = null
		if p["zone"] == "board":
			var c: Vector2i = p["coord"]
			coord_val = {"q": c.x, "r": c.y}
		pieces_arr.append({
			"id": p["id"],
			"owner": p["owner"],
			"type": p["type"],
			"zone": p["zone"],
			"coord": coord_val,
		})
	var seals_dict: Dictionary = {}
	for sc: Vector2i in seal_owners.keys():
		seals_dict[HexCoord.to_key(sc)] = seal_owners[sc]
	return {
		"rulesetVersion": ruleset_version,
		"stateVersion": state_version,
		"phase": phase_to_string(),
		"firstDeployer": first_deployer,
		"activePlayer": active_player,
		"turnNumber": turn_number,
		"deploymentCounts": deployment_counts.duplicate(true),
		"essence": essence.duplicate(true),
		"pieces": pieces_arr,
		"sealOwners": seals_dict,
		"sealHoldTurns": seal_hold_turns.duplicate(true),
		"convergencePending": convergence_pending.duplicate(true),
		"consecutivePasses": consecutive_passes,
		"noProgressTurns": no_progress_turns,
		"stateHash": last_state_hash,
		"winner": winner,
		"victoryType": victory_type,
		"lastMove": last_move.duplicate(true),
		"moveHistory": move_history.duplicate(true),
	}


static func from_dict(data: Dictionary) -> GameState:
	var st := GameState.new()
	st.ruleset_version = str(data.get("rulesetVersion", "1.0.0"))
	st.state_version = int(data.get("stateVersion", 0))
	st.phase = string_to_phase(str(data.get("phase", "DEPLOYMENT")))
	st.first_deployer = str(data.get("firstDeployer", "crimson"))
	st.active_player = str(data.get("activePlayer", "crimson"))
	st.turn_number = int(data.get("turnNumber", 0))
	if data.has("deploymentCounts"):
		st.deployment_counts = {
			"crimson": int(data["deploymentCounts"].get("crimson", 0)),
			"jade": int(data["deploymentCounts"].get("jade", 0)),
		}
	if data.has("essence"):
		st.essence = {
			"crimson": int(data["essence"].get("crimson", 3)),
			"jade": int(data["essence"].get("jade", 3)),
		}
	st.pieces.clear()
	for p_var: Variant in data.get("pieces", []):
		var p: Dictionary = p_var
		var c: Vector2i = INVALID_COORD
		if p.get("coord", null) != null and typeof(p["coord"]) == TYPE_DICTIONARY:
			c = Vector2i(int(p["coord"]["q"]), int(p["coord"]["r"]))
		st.pieces[str(p["id"])] = {
			"id": str(p["id"]),
			"owner": str(p["owner"]),
			"type": str(p["type"]),
			"zone": str(p["zone"]),
			"coord": c,
		}
	st.rebuild_board_map()
	if data.has("sealHoldTurns"):
		st.seal_hold_turns = {
			"crimson": int(data["sealHoldTurns"].get("crimson", 0)),
			"jade": int(data["sealHoldTurns"].get("jade", 0)),
		}
	if data.has("convergencePending"):
		st.convergence_pending = {
			"crimson": bool(data["convergencePending"].get("crimson", false)),
			"jade": bool(data["convergencePending"].get("jade", false)),
		}
	st.consecutive_passes = int(data.get("consecutivePasses", 0))
	st.no_progress_turns = int(data.get("noProgressTurns", 0))
	st.winner = str(data.get("winner", ""))
	st.victory_type = str(data.get("victoryType", ""))
	st.last_move = data.get("lastMove", {}).duplicate(true)
	st.move_history.clear()
	for mh: Variant in data.get("moveHistory", []):
		if typeof(mh) == TYPE_DICTIONARY:
			st.move_history.append((mh as Dictionary).duplicate(true))
	NetworkGraph.recompute_all(st)
	st.last_state_hash = st.compute_state_hash()
	return st
