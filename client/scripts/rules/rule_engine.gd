class_name RuleEngine
extends RefCounted

## Complete deterministic VAREK rules engine (ruleset v1.0.0).
## Zero UI dependencies. Mirrors server/src/game/ruleEngine.ts identically.

const MAX_ESSENCE: int = 6
const STARTING_ESSENCE: int = 3
const DEPLOY_TARGET_COUNT: int = 7
const MIN_DEPLOY_ROOTS: int = 2
const SEAL_REQUIRED: int = 4
const SEAL_HOLD_OPPONENT_TURNS: int = 2
const CONVERGENCE_CORNERS_REQUIRED: int = 4
const ELIMINATION_THRESHOLD: int = 4
const NO_PROGRESS_DRAW_LIMIT: int = 40

const TRANSFORM_TARGETS: PackedStringArray = ["bastion", "raider", "breaker", "nexus"]

const PIECE_SPECS: Dictionary = {
	"root": {"start": 5, "max": 5, "move": 1, "pressure": 1, "resistance": 2, "special": false},
	"bastion": {"start": 3, "max": 4, "move": 1, "pressure": 1, "resistance": 3, "special": true},
	"raider": {"start": 3, "max": 4, "move": 2, "pressure": 1, "resistance": 2, "special": true},
	"breaker": {"start": 2, "max": 3, "move": 1, "pressure": 2, "resistance": 2, "special": true},
	"nexus": {"start": 1, "max": 2, "move": 1, "pressure": 1, "resistance": 2, "special": true},
	"shaper": {"start": 1, "max": 1, "move": 1, "pressure": 1, "resistance": 2, "special": true},
}

const PIECE_ORDER: PackedStringArray = ["root", "bastion", "raider", "breaker", "nexus", "shaper"]


static func create_standard_game(first_deployer: String = "crimson") -> GameState:
	var st := GameState.new()
	st.first_deployer = first_deployer
	st.active_player = first_deployer
	st.phase = GameState.Phase.DEPLOYMENT
	st.essence = {"crimson": STARTING_ESSENCE, "jade": STARTING_ESSENCE}
	st.deployment_counts = {"crimson": 0, "jade": 0}

	for owner: String in GameState.PLAYERS:
		for ptype: String in PIECE_ORDER:
			var count: int = int(PIECE_SPECS[ptype]["start"])
			for idx: int in range(1, count + 1):
				var pid: String = "%s_%s_%02d" % [owner, ptype, idx]
				st.pieces[pid] = {
					"id": pid,
					"owner": owner,
					"type": ptype,
					"zone": "reserve",
					"coord": GameState.INVALID_COORD,
				}
	st.rebuild_board_map()
	NetworkGraph.recompute_all(st)
	st.last_state_hash = st.compute_state_hash()
	st.state_hash_counts[st.last_state_hash] = 1
	return st


static func get_deployment_presets() -> Dictionary:
	# Each preset places 7 valid pieces (>= 2 roots) in crimson deploy zone (r <= -3);
	# jade coordinates are exact central reflections (-q, -r) in r >= 3.
	return {
		"balanced": [
			{"type": "root", "coord": Vector2i(0, -4)},
			{"type": "root", "coord": Vector2i(2, -4)},
			{"type": "root", "coord": Vector2i(1, -3)},
			{"type": "bastion", "coord": Vector2i(2, -3)},
			{"type": "raider", "coord": Vector2i(0, -3)},
			{"type": "breaker", "coord": Vector2i(3, -3)},
			{"type": "nexus", "coord": Vector2i(1, -4)},
		],
		"defensive": [
			{"type": "root", "coord": Vector2i(1, -4)},
			{"type": "root", "coord": Vector2i(3, -4)},
			{"type": "bastion", "coord": Vector2i(0, -3)},
			{"type": "bastion", "coord": Vector2i(2, -3)},
			{"type": "bastion", "coord": Vector2i(3, -3)},
			{"type": "nexus", "coord": Vector2i(2, -4)},
			{"type": "shaper", "coord": Vector2i(1, -3)},
		],
		"aggressive": [
			{"type": "root", "coord": Vector2i(1, -4)},
			{"type": "root", "coord": Vector2i(2, -4)},
			{"type": "breaker", "coord": Vector2i(1, -3)},
			{"type": "breaker", "coord": Vector2i(2, -3)},
			{"type": "raider", "coord": Vector2i(0, -3)},
			{"type": "raider", "coord": Vector2i(3, -3)},
			{"type": "bastion", "coord": Vector2i(3, -4)},
		],
		"network": [
			{"type": "root", "coord": Vector2i(0, -4)},
			{"type": "root", "coord": Vector2i(2, -4)},
			{"type": "root", "coord": Vector2i(4, -4)},
			{"type": "nexus", "coord": Vector2i(1, -3)},
			{"type": "shaper", "coord": Vector2i(2, -3)},
			{"type": "bastion", "coord": Vector2i(3, -3)},
			{"type": "raider", "coord": Vector2i(-1, -3)},
		],
		"mobility": [
			{"type": "root", "coord": Vector2i(1, -4)},
			{"type": "root", "coord": Vector2i(3, -4)},
			{"type": "raider", "coord": Vector2i(-1, -3)},
			{"type": "raider", "coord": Vector2i(1, -3)},
			{"type": "raider", "coord": Vector2i(3, -3)},
			{"type": "breaker", "coord": Vector2i(2, -3)},
			{"type": "nexus", "coord": Vector2i(2, -4)},
		],
	}


static func apply_deployment_preset_for_both(state: GameState, crimson_preset: String = "balanced", jade_preset: String = "balanced") -> bool:
	var presets: Dictionary = get_deployment_presets()
	if not presets.has(crimson_preset) or not presets.has(jade_preset):
		return false
	if state.phase != GameState.Phase.DEPLOYMENT or state.turn_number != 0:
		return false

	var c_list: Array = presets[crimson_preset]
	var j_list: Array = presets[jade_preset]
	var c_idx: int = 0
	var j_idx: int = 0

	while state.phase == GameState.Phase.DEPLOYMENT:
		var p: String = state.active_player
		var item: Dictionary
		var coord: Vector2i
		if p == "crimson":
			item = c_list[c_idx]
			coord = item["coord"]
			c_idx += 1
		else:
			item = j_list[j_idx]
			var base_c: Vector2i = item["coord"]
			coord = Vector2i(-base_c.x, -base_c.y)
			j_idx += 1

		var chosen_id: String = _find_reserve_piece_of_type(state, p, str(item["type"]))
		if chosen_id.is_empty():
			return false
		var res: Dictionary = apply_action(state, p, {
			"type": "DEPLOY_INITIAL",
			"pieceId": chosen_id,
			"target": {"q": coord.x, "r": coord.y},
		})
		if not bool(res["ok"]):
			return false
	return true


static func _find_reserve_piece_of_type(state: GameState, owner: String, ptype: String) -> String:
	for p: Dictionary in state.get_pieces_by_owner_and_zone(owner, "reserve"):
		if str(p["type"]) == ptype:
			return str(p["id"])
	return ""


static func get_legal_moves_for_piece(state: GameState, piece_id: String) -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	if state.phase != GameState.Phase.BATTLE:
		return result
	if not state.pieces.has(piece_id):
		return result
	var piece: Dictionary = state.pieces[piece_id]
	if str(piece["zone"]) != "board" or str(piece["owner"]) != state.active_player:
		return result

	var origin: Vector2i = piece["coord"]
	var ptype: String = str(piece["type"])
	var move_range: int = int(PIECE_SPECS[ptype]["move"])

	if move_range == 1:
		for n: Vector2i in HexCoord.get_neighbors(origin):
			if not state.is_occupied(n):
				result.append(n)
		return result

	# Raider: up to 2 empty steps, may turn mid-move, cannot jump or land on occupied cells
	var visited: Dictionary = {origin: 0}
	var queue: Array[Vector2i] = [origin]
	var head: int = 0
	while head < queue.size():
		var curr: Vector2i = queue[head]
		head += 1
		var dist: int = int(visited[curr])
		if dist >= move_range:
			continue
		for n: Vector2i in HexCoord.get_neighbors(curr):
			if state.is_occupied(n):
				continue
			if not visited.has(n):
				visited[n] = dist + 1
				result.append(n)
				queue.append(n)
	return result


static func get_pressure_and_resistance(state: GameState, target_coord: Vector2i, attacker_owner: String) -> Dictionary:
	var target: Dictionary = state.get_piece_at(target_coord)
	if target.is_empty():
		return {"attacker_count": 0, "total_pressure": 0, "base_resistance": 0, "bastion_bonus": 0, "total_resistance": 0, "ring_capture": false, "will_capture": false}

	var defender_owner: String = str(target["owner"])
	var target_type: String = str(target["type"])
	var base_res: int = int(PIECE_SPECS[target_type]["resistance"])
	var bastion_bonus: int = 0
	var attacker_count: int = 0
	var total_pressure: int = 0

	for n: Vector2i in HexCoord.get_neighbors(target_coord):
		var occ: Dictionary = state.get_piece_at(n)
		if occ.is_empty():
			continue
		if str(occ["owner"]) == attacker_owner:
			attacker_count += 1
			total_pressure += int(PIECE_SPECS[str(occ["type"])]["pressure"])
		elif str(occ["owner"]) == defender_owner and str(occ["type"]) == "bastion":
			# Adjacent allied bastion gives +1 non-stacking resistance (never self since n != target_coord)
			bastion_bonus = 1

	var total_res: int = base_res + bastion_bonus
	var ring_cap: bool = FormationDetector.is_ring_surrounded(state, target_coord, attacker_owner)
	var will_cap: bool = ring_cap or (attacker_count >= 2 and total_pressure >= total_res)
	return {
		"attacker_count": attacker_count,
		"total_pressure": total_pressure,
		"base_resistance": base_res,
		"bastion_bonus": bastion_bonus,
		"total_resistance": total_res,
		"ring_capture": ring_cap,
		"will_capture": will_cap,
	}


static func get_board_pressure_overlays(state: GameState) -> Dictionary:
	var overlays: Dictionary = {}
	for coord: Vector2i in state.board_map.keys():
		var piece: Dictionary = state.get_piece_at(coord)
		var owner: String = str(piece["owner"])
		var opp: String = GameState.opponent_of(owner)
		var info: Dictionary = get_pressure_and_resistance(state, coord, opp)
		if int(info["total_pressure"]) > 0 or int(info["bastion_bonus"]) > 0:
			overlays[coord] = {
				"pressure": int(info["total_pressure"]),
				"resistance": int(info["total_resistance"]),
				"danger": bool(info["will_capture"]) or (int(info["total_pressure"]) >= int(info["total_resistance"]) - 1 and int(info["attacker_count"]) >= 1),
			}
	return overlays


static func validate_action(state: GameState, player: String, action: Dictionary) -> Dictionary:
	if state.phase == GameState.Phase.ENDED:
		return _err("MATCH_ENDED", "FEEDBACK_MATCH_ENDED")
	var action_type: String = str(action.get("type", ""))
	if action_type == "RESIGN":
		if player != "crimson" and player != "jade":
			return _err("INVALID_PLAYER", "FEEDBACK_INVALID_ACTION")
		return _ok()
	if player != state.active_player:
		return _err("NOT_YOUR_TURN", "FEEDBACK_NOT_YOUR_TURN")

	match action_type:
		"DEPLOY_INITIAL":
			if state.phase != GameState.Phase.DEPLOYMENT:
				return _err("WRONG_PHASE", "FEEDBACK_WRONG_PHASE")
			var pid: String = str(action.get("pieceId", ""))
			if not state.pieces.has(pid):
				return _err("PIECE_NOT_FOUND", "FEEDBACK_INVALID_ACTION")
			var p: Dictionary = state.pieces[pid]
			if str(p["owner"]) != player or str(p["zone"]) != "reserve":
				return _err("PIECE_NOT_IN_RESERVE", "FEEDBACK_NOT_YOUR_PIECE")
			var target: Vector2i = _parse_target(action)
			if not HexCoord.is_deploy_zone(target, player):
				return _err("OUTSIDE_DEPLOY_ZONE", "FEEDBACK_DEPLOY_ZONE_ONLY")
			if state.is_occupied(target):
				return _err("CELL_OCCUPIED", "FEEDBACK_CELL_OCCUPIED")
			# Enforce min 2 Roots during initial 7 placements
			var placed: int = int(state.deployment_counts[player])
			var remaining_after: int = (DEPLOY_TARGET_COUNT - 1) - placed
			var roots_placed: int = state.count_deployed_roots(player)
			var is_root: bool = str(p["type"]) == "root"
			if not is_root and (roots_placed + remaining_after < MIN_DEPLOY_ROOTS):
				return _err("MIN_ROOTS_REQUIRED", "FEEDBACK_MIN_ROOTS_REQUIRED")
			return _ok()

		"MOVE":
			if state.phase != GameState.Phase.BATTLE:
				return _err("DEPLOY_FIRST", "FEEDBACK_DEPLOY_FIRST")
			var pid: String = str(action.get("pieceId", ""))
			if not state.pieces.has(pid):
				return _err("PIECE_NOT_FOUND", "FEEDBACK_INVALID_ACTION")
			var p: Dictionary = state.pieces[pid]
			if str(p["owner"]) != player:
				return _err("NOT_YOUR_PIECE", "FEEDBACK_NOT_YOUR_PIECE")
			if str(p["zone"]) != "board":
				return _err("PIECE_NOT_ON_BOARD", "FEEDBACK_INVALID_ACTION")
			var target: Vector2i = _parse_target(action)
			if not HexCoord.is_valid(target):
				return _err("INVALID_CELL", "FEEDBACK_CANNOT_MOVE_THERE")
			var legal: Array[Vector2i] = get_legal_moves_for_piece(state, pid)
			if not legal.has(target):
				return _err("ILLEGAL_MOVE", "FEEDBACK_CANNOT_MOVE_THERE")
			return _ok()

		"DEPLOY_RESERVE":
			if state.phase != GameState.Phase.BATTLE:
				return _err("WRONG_PHASE", "FEEDBACK_WRONG_PHASE")
			if int(state.essence[player]) < 1:
				return _err("INSUFFICIENT_ESSENCE", "FEEDBACK_NOT_ENOUGH_ESSENCE")
			var pid: String = str(action.get("pieceId", ""))
			if not state.pieces.has(pid):
				return _err("PIECE_NOT_FOUND", "FEEDBACK_INVALID_ACTION")
			var p: Dictionary = state.pieces[pid]
			if str(p["owner"]) != player or str(p["zone"]) != "reserve":
				return _err("PIECE_NOT_IN_RESERVE", "FEEDBACK_INVALID_ACTION")
			var target: Vector2i = _parse_target(action)
			if not HexCoord.is_deploy_zone(target, player) or state.is_occupied(target):
				return _err("INVALID_DEPLOY_CELL", "FEEDBACK_DEPLOY_ZONE_ONLY")
			return _ok()

		"RESCUE_CAPTIVE":
			if state.phase != GameState.Phase.BATTLE:
				return _err("WRONG_PHASE", "FEEDBACK_WRONG_PHASE")
			var pid: String = str(action.get("pieceId", ""))
			if not state.pieces.has(pid):
				return _err("PIECE_NOT_FOUND", "FEEDBACK_INVALID_ACTION")
			var p: Dictionary = state.pieces[pid]
			if str(p["owner"]) != player or str(p["zone"]) != "captive":
				return _err("PIECE_NOT_CAPTIVE", "FEEDBACK_INVALID_ACTION")
			var cost: int = 2 if str(p["type"]) == "root" else 3
			if int(state.essence[player]) < cost:
				return _err("INSUFFICIENT_ESSENCE", "FEEDBACK_NOT_ENOUGH_ESSENCE")
			var target: Vector2i = _parse_target(action)
			if not HexCoord.is_deploy_zone(target, player) or state.is_occupied(target):
				return _err("INVALID_DEPLOY_CELL", "FEEDBACK_DEPLOY_ZONE_ONLY")
			return _ok()

		"DESTROY_CAPTIVE":
			if state.phase != GameState.Phase.BATTLE:
				return _err("WRONG_PHASE", "FEEDBACK_WRONG_PHASE")
			if int(state.essence[player]) < 2:
				return _err("INSUFFICIENT_ESSENCE", "FEEDBACK_NOT_ENOUGH_ESSENCE")
			var pid: String = str(action.get("pieceId", ""))
			if not state.pieces.has(pid):
				return _err("PIECE_NOT_FOUND", "FEEDBACK_INVALID_ACTION")
			var p: Dictionary = state.pieces[pid]
			var opp: String = GameState.opponent_of(player)
			if str(p["owner"]) != opp or str(p["zone"]) != "captive":
				return _err("NOT_ENEMY_CAPTIVE", "FEEDBACK_INVALID_ACTION")
			return _ok()

		"TRANSFORM":
			if state.phase != GameState.Phase.BATTLE:
				return _err("WRONG_PHASE", "FEEDBACK_WRONG_PHASE")
			if int(state.essence[player]) < 2:
				return _err("INSUFFICIENT_ESSENCE", "FEEDBACK_NOT_ENOUGH_ESSENCE")
			var pid: String = str(action.get("pieceId", ""))
			var target_type: String = str(action.get("targetType", ""))
			if not TRANSFORM_TARGETS.has(target_type):
				return _err("INVALID_TRANSFORM_TARGET", "FEEDBACK_INVALID_ACTION")
			if not FormationDetector.can_transform_root(state, player, pid):
				return _err("NO_ACTIVE_SHAPER_TRIANGLE", "FEEDBACK_TRANSFORM_NEEDS_TRIANGLE")
			var max_cap: int = int(PIECE_SPECS[target_type]["max"])
			if state.count_owned_type(player, target_type) >= max_cap:
				return _err("PIECE_LIMIT_REACHED", "FEEDBACK_PIECE_LIMIT")
			return _ok()

		"PASS":
			if state.phase != GameState.Phase.BATTLE:
				return _err("WRONG_PHASE", "FEEDBACK_WRONG_PHASE")
			return _ok()

		_:
			return _err("UNKNOWN_ACTION", "FEEDBACK_INVALID_ACTION")


static func apply_action(state: GameState, player: String, action: Dictionary) -> Dictionary:
	var check: Dictionary = validate_action(state, player, action)
	if not bool(check["ok"]):
		return check

	var action_type: String = str(action["type"])
	var opp: String = GameState.opponent_of(player)
	var captured_ids: Array[String] = []
	var prev_seal_owners: Dictionary = state.seal_owners.duplicate(true)
	var made_progress: bool = false
	var from_coord: Vector2i = GameState.INVALID_COORD
	var to_coord: Vector2i = GameState.INVALID_COORD

	match action_type:
		"RESIGN":
			state.phase = GameState.Phase.ENDED
			state.winner = opp
			state.victory_type = "resign"
			state.state_version += 1
			state.turn_number += 1
			state.last_move = {"player": player, "action": action.duplicate(true), "captured": []}
			state.move_history.append(state.last_move)
			state.last_state_hash = state.compute_state_hash()
			return {"ok": true, "captured": [], "winner": state.winner, "victory_type": state.victory_type}

		"DEPLOY_INITIAL":
			var pid: String = str(action["pieceId"])
			to_coord = _parse_target(action)
			state.pieces[pid]["zone"] = "board"
			state.pieces[pid]["coord"] = to_coord
			state.board_map[to_coord] = pid
			state.deployment_counts[player] = int(state.deployment_counts[player]) + 1
			NetworkGraph.recompute_all(state)
			state.state_version += 1
			state.turn_number += 1
			state.last_move = {"player": player, "action": action.duplicate(true), "captured": [], "to": {"q": to_coord.x, "r": to_coord.y}}
			state.move_history.append(state.last_move)
			if int(state.deployment_counts["crimson"]) >= DEPLOY_TARGET_COUNT and int(state.deployment_counts["jade"]) >= DEPLOY_TARGET_COUNT:
				state.phase = GameState.Phase.BATTLE
				# Second deployer starts Battle Phase
				state.active_player = GameState.opponent_of(state.first_deployer)
			else:
				state.active_player = opp
			state.last_state_hash = state.compute_state_hash()
			state.state_hash_counts[state.last_state_hash] = int(state.state_hash_counts.get(state.last_state_hash, 0)) + 1
			return {"ok": true, "captured": [], "winner": "", "victory_type": ""}

		"MOVE":
			var pid: String = str(action["pieceId"])
			from_coord = state.pieces[pid]["coord"]
			to_coord = _parse_target(action)
			state.board_map.erase(from_coord)
			state.pieces[pid]["coord"] = to_coord
			state.board_map[to_coord] = pid
			state.consecutive_passes = 0

		"DEPLOY_RESERVE":
			var pid: String = str(action["pieceId"])
			to_coord = _parse_target(action)
			state.essence[player] = maxi(0, int(state.essence[player]) - 1)
			state.pieces[pid]["zone"] = "board"
			state.pieces[pid]["coord"] = to_coord
			state.board_map[to_coord] = pid
			state.consecutive_passes = 0
			made_progress = true

		"RESCUE_CAPTIVE":
			var pid: String = str(action["pieceId"])
			to_coord = _parse_target(action)
			var cost: int = 2 if str(state.pieces[pid]["type"]) == "root" else 3
			state.essence[player] = maxi(0, int(state.essence[player]) - cost)
			state.pieces[pid]["zone"] = "board"
			state.pieces[pid]["coord"] = to_coord
			state.board_map[to_coord] = pid
			state.consecutive_passes = 0
			made_progress = true

		"DESTROY_CAPTIVE":
			var pid: String = str(action["pieceId"])
			state.essence[player] = maxi(0, int(state.essence[player]) - 2)
			state.pieces[pid]["zone"] = "destroyed"
			state.pieces[pid]["coord"] = GameState.INVALID_COORD
			state.consecutive_passes = 0
			made_progress = true

		"TRANSFORM":
			var pid: String = str(action["pieceId"])
			var target_type: String = str(action["targetType"])
			state.essence[player] = maxi(0, int(state.essence[player]) - 2)
			state.pieces[pid]["type"] = target_type
			to_coord = state.pieces[pid]["coord"]
			state.consecutive_passes = 0
			made_progress = true

		"PASS":
			state.consecutive_passes += 1

	# Battle Phase steps 4-11:
	# 4. Evaluate pressure & Ring captures ONLY against opponent, simultaneously (no chaining)
	var to_capture: Array[String] = []
	for p: Dictionary in state.get_pieces_by_owner_and_zone(opp, "board"):
		var c: Vector2i = p["coord"]
		var pr: Dictionary = get_pressure_and_resistance(state, c, player)
		if bool(pr["will_capture"]):
			to_capture.append(str(p["id"]))

	# 5. Remove captured pieces simultaneously -> captive pool
	for cap_id: String in to_capture:
		var cap_coord: Vector2i = state.pieces[cap_id]["coord"]
		state.board_map.erase(cap_coord)
		state.pieces[cap_id]["zone"] = "captive"
		state.pieces[cap_id]["coord"] = GameState.INVALID_COORD
		captured_ids.append(cap_id)

	# 6. Award +1 Essence per captured piece (capped at 6)
	if not captured_ids.is_empty():
		state.essence[player] = mini(MAX_ESSENCE, int(state.essence[player]) + captured_ids.size())
		made_progress = true

	# 7. Recompute active connection networks for both players
	NetworkGraph.recompute_all(state)

	# Check seal ownership changes for 40-turn draw counter
	for sc: Vector2i in HexCoord.DIRECTIONS:
		if str(prev_seal_owners.get(sc, "")) != str(state.seal_owners.get(sc, "")):
			made_progress = true
			break

	if made_progress:
		state.no_progress_turns = 0
	else:
		state.no_progress_turns += 1

	# 8. Update Seal & Convergence victory trackers and evaluate Victory BEFORE Draw
	_update_victory_trackers_after_turn(state, player)

	state.state_version += 1
	state.turn_number += 1
	state.last_move = {
		"player": player,
		"action": action.duplicate(true),
		"captured": captured_ids.duplicate(),
	}
	if from_coord != GameState.INVALID_COORD:
		state.last_move["from"] = {"q": from_coord.x, "r": from_coord.y}
	if to_coord != GameState.INVALID_COORD:
		state.last_move["to"] = {"q": to_coord.x, "r": to_coord.y}
	state.move_history.append(state.last_move)

	# Advance turn before hash so repetition includes side-to-move
	if state.phase != GameState.Phase.ENDED:
		state.active_player = opp

	state.last_state_hash = state.compute_state_hash()
	state.state_hash_counts[state.last_state_hash] = int(state.state_hash_counts.get(state.last_state_hash, 0)) + 1

	# Check draw conditions ONLY if no victory occurred
	if state.phase != GameState.Phase.ENDED:
		_evaluate_draws(state)

	return {
		"ok": true,
		"captured": captured_ids,
		"winner": state.winner,
		"victory_type": state.victory_type,
	}


static func _count_active_seals(state: GameState, owner: String) -> int:
	var count: int = 0
	for sc: Vector2i in HexCoord.DIRECTIONS:
		if str(state.seal_owners.get(sc, "")) == owner:
			count += 1
	return count


static func _has_convergence(state: GameState, owner: String) -> bool:
	var center_occ: Dictionary = state.get_piece_at(HexCoord.CENTER)
	if center_occ.is_empty() or str(center_occ["owner"]) != owner:
		return false
	if not state.is_piece_active(str(center_occ["id"])):
		return false
	var comp: Array[Vector2i] = NetworkGraph.get_active_component_containing(state, owner, HexCoord.CENTER)
	var corner_hits: int = 0
	for corner: Vector2i in HexCoord.OUTER_CORNERS:
		if comp.has(corner):
			corner_hits += 1
	return corner_hits >= CONVERGENCE_CORNERS_REQUIRED


static func _update_victory_trackers_after_turn(state: GameState, mover: String) -> void:
	var opp: String = GameState.opponent_of(mover)

	# 1. Check opponent's Seal & Convergence hold counters now that mover just finished a turn!
	if _count_active_seals(state, opp) >= SEAL_REQUIRED:
		# Opponent held >= 4 seals through mover's turn
		if int(state.seal_hold_turns[opp]) >= 0:
			state.seal_hold_turns[opp] = int(state.seal_hold_turns[opp]) + 1
	else:
		state.seal_hold_turns[opp] = 0

	if bool(state.convergence_pending[opp]):
		if _has_convergence(state, opp):
			# Opponent held Convergence through 1 full turn of mover -> Victory!
			state.phase = GameState.Phase.ENDED
			state.winner = opp
			state.victory_type = "convergence"
			return
		else:
			state.convergence_pending[opp] = false

	# Check Seal Victory for opponent (2 consecutive opponent turns survived)
	if int(state.seal_hold_turns[opp]) >= SEAL_HOLD_OPPONENT_TURNS:
		state.phase = GameState.Phase.ENDED
		state.winner = opp
		state.victory_type = "seal"
		return

	# 2. Update mover's own pending flags (reset if lost, arm if achieved)
	if _count_active_seals(state, mover) < SEAL_REQUIRED:
		state.seal_hold_turns[mover] = 0
	state.convergence_pending[mover] = _has_convergence(state, mover)

	# 3. Elimination Victory (immediate): opponent total remaining pieces <= 4
	if state.count_remaining_pieces(opp) <= ELIMINATION_THRESHOLD:
		state.phase = GameState.Phase.ENDED
		state.winner = mover
		state.victory_type = "elimination"
		return
	if state.count_remaining_pieces(mover) <= ELIMINATION_THRESHOLD:
		state.phase = GameState.Phase.ENDED
		state.winner = opp
		state.victory_type = "elimination"
		return


static func _evaluate_draws(state: GameState) -> void:
	if int(state.state_hash_counts.get(state.last_state_hash, 0)) >= 3:
		state.phase = GameState.Phase.ENDED
		state.winner = "draw"
		state.victory_type = "threefold_repetition"
	elif state.consecutive_passes >= 2:
		state.phase = GameState.Phase.ENDED
		state.winner = "draw"
		state.victory_type = "consecutive_passes"
	elif state.no_progress_turns >= NO_PROGRESS_DRAW_LIMIT:
		state.phase = GameState.Phase.ENDED
		state.winner = "draw"
		state.victory_type = "no_progress_40"


static func get_all_legal_actions(state: GameState, player: String) -> Array[Dictionary]:
	var actions: Array[Dictionary] = []
	if state.phase == GameState.Phase.ENDED or state.active_player != player:
		return actions

	if state.phase == GameState.Phase.DEPLOYMENT:
		var reserve: Array[Dictionary] = state.get_pieces_by_owner_and_zone(player, "reserve")
		var seen_types: Dictionary = {}
		var empty_zone: Array[Vector2i] = []
		for c: Vector2i in HexCoord.get_all_coords():
			if HexCoord.is_deploy_zone(c, player) and not state.is_occupied(c):
				empty_zone.append(c)
		for p: Dictionary in reserve:
			var pt: String = str(p["type"])
			if seen_types.has(pt):
				continue
			seen_types[pt] = true
			for c: Vector2i in empty_zone:
				var act := {"type": "DEPLOY_INITIAL", "pieceId": str(p["id"]), "target": {"q": c.x, "r": c.y}}
				if bool(validate_action(state, player, act)["ok"]):
					actions.append(act)
		return actions

	# BATTLE moves
	for p: Dictionary in state.get_pieces_by_owner_and_zone(player, "board"):
		var pid: String = str(p["id"])
		for t: Vector2i in get_legal_moves_for_piece(state, pid):
			actions.append({"type": "MOVE", "pieceId": pid, "target": {"q": t.x, "r": t.y}})

	# Deploy from reserve (cost 1)
	if int(state.essence[player]) >= 1:
		var seen_r: Dictionary = {}
		var empty_zone: Array[Vector2i] = []
		for c: Vector2i in HexCoord.get_all_coords():
			if HexCoord.is_deploy_zone(c, player) and not state.is_occupied(c):
				empty_zone.append(c)
		for p: Dictionary in state.get_pieces_by_owner_and_zone(player, "reserve"):
			var pt: String = str(p["type"])
			if seen_r.has(pt):
				continue
			seen_r[pt] = true
			for c: Vector2i in empty_zone:
				actions.append({"type": "DEPLOY_RESERVE", "pieceId": str(p["id"]), "target": {"q": c.x, "r": c.y}})

	# Rescue captive (cost 2 root / 3 special)
	if int(state.essence[player]) >= 2:
		var empty_zone: Array[Vector2i] = []
		for c: Vector2i in HexCoord.get_all_coords():
			if HexCoord.is_deploy_zone(c, player) and not state.is_occupied(c):
				empty_zone.append(c)
		for p: Dictionary in state.get_pieces_by_owner_and_zone(player, "captive"):
			var cost: int = 2 if str(p["type"]) == "root" else 3
			if int(state.essence[player]) >= cost:
				for c: Vector2i in empty_zone:
					actions.append({"type": "RESCUE_CAPTIVE", "pieceId": str(p["id"]), "target": {"q": c.x, "r": c.y}})

	# Destroy enemy captive (cost 2)
	if int(state.essence[player]) >= 2:
		var opp: String = GameState.opponent_of(player)
		for p: Dictionary in state.get_pieces_by_owner_and_zone(opp, "captive"):
			actions.append({"type": "DESTROY_CAPTIVE", "pieceId": str(p["id"])})

	# Transform root (cost 2)
	if int(state.essence[player]) >= 2:
		for p: Dictionary in state.get_pieces_by_owner_and_zone(player, "board"):
			if str(p["type"]) == "root" and FormationDetector.can_transform_root(state, player, str(p["id"])):
				for tt: String in TRANSFORM_TARGETS:
					var act := {"type": "TRANSFORM", "pieceId": str(p["id"]), "targetType": tt}
					if bool(validate_action(state, player, act)["ok"]):
						actions.append(act)

	actions.append({"type": "PASS"})
	return actions


static func _parse_target(action: Dictionary) -> Vector2i:
	var t: Variant = action.get("target", null)
	if typeof(t) == TYPE_DICTIONARY:
		return Vector2i(int(t.get("q", 999)), int(t.get("r", 999)))
	if typeof(t) == TYPE_VECTOR2I:
		return t as Vector2i
	return GameState.INVALID_COORD


static func _ok() -> Dictionary:
	return {"ok": true, "code": "OK", "message_key": ""}


static func _err(code: String, msg_key: String) -> Dictionary:
	return {"ok": false, "code": code, "message_key": msg_key}
