class_name VarekAI
extends RefCounted

## Offline deterministic VAREK AI supporting 8 difficulty levels (Novice -> Ascendant).
## Uses Minimax with Alpha-Beta Pruning, move ordering, and rich VAREK tactical heuristics:
## piece value, mobility, active network size, seal control, center & outer corner control,
## pressure potential, defense, isolated piece penalty, essence, reserve/captives, and victory proximity.
## Never peeks at hidden information and ONLY returns RuleEngine-validated legal actions.

const DIFFICULTY_NAMES: PackedStringArray = [
	"Novice",
	"Apprentice",
	"Adept",
	"Tactician",
	"Strategist",
	"Master",
	"Grandmaster",
	"Ascendant",
]

const PIECE_VALUES: Dictionary = {
	"root": 100.0,
	"bastion": 165.0,
	"raider": 160.0,
	"breaker": 175.0,
	"nexus": 150.0,
	"shaper": 145.0,
}


static func choose_action(state: GameState, player: String, difficulty: int = 3) -> Dictionary:
	var level: int = clampi(difficulty, 1, 8)
	var legal_actions: Array[Dictionary] = RuleEngine.get_all_legal_actions(state, player)
	if legal_actions.is_empty():
		return {"type": "PASS"}

	# Deployment phase: pick strategically from presets or strongest deploy square
	if state.phase == GameState.Phase.DEPLOYMENT:
		return _choose_deployment_action(state, player, legal_actions, level)

	# Determine search depth & branching budget based on difficulty 1..8
	var search_depth: int = 1
	var max_candidates: int = 14
	var noise_scale: float = 0.0
	match level:
		1:
			search_depth = 1; max_candidates = 10; noise_scale = 80.0
		2:
			search_depth = 1; max_candidates = 14; noise_scale = 35.0
		3:
			search_depth = 1; max_candidates = 20; noise_scale = 8.0
		4:
			search_depth = 2; max_candidates = 12; noise_scale = 4.0
		5:
			search_depth = 2; max_candidates = 16; noise_scale = 0.0
		6:
			search_depth = 2; max_candidates = 22; noise_scale = 0.0
		7:
			search_depth = 3; max_candidates = 12; noise_scale = 0.0
		8:
			search_depth = 3; max_candidates = 18; noise_scale = 0.0

	var ordered: Array[Dictionary] = _order_actions(state, player, legal_actions, max_candidates)
	var best_action: Dictionary = ordered[0]
	var best_score: float = -1e9
	var alpha: float = -1e9
	var beta: float = 1e9
	var rng := RandomNumberGenerator.new()
	rng.seed = int(state.turn_number * 997 + state.state_version * 31 + level * 13)

	for act: Dictionary in ordered:
		# Avoid PASS if any non-pass action exists unless pass is truly superior
		if str(act["type"]) == "PASS" and ordered.size() > 1:
			continue
		var child: GameState = state.clone()
		var res: Dictionary = RuleEngine.apply_action(child, player, act)
		if not bool(res["ok"]):
			continue
		var score: float = _alphabeta(child, search_depth - 1, alpha, beta, false, player, max_candidates / 2 + 4)
		if noise_scale > 0.0:
			score += rng.randf_range(-noise_scale, noise_scale)
		if score > best_score:
			best_score = score
			best_action = act
		alpha = maxf(alpha, best_score)

	return best_action


static func _choose_deployment_action(state: GameState, player: String, legal_actions: Array[Dictionary], level: int) -> Dictionary:
	var preset_names: Array = RuleEngine.get_deployment_presets().keys()
	var preset_key: String = str(preset_names[level % preset_names.size()])
	var preset_list: Array = RuleEngine.get_deployment_presets()[preset_key]
	for item: Dictionary in preset_list:
		var target_c: Vector2i = item["coord"] if player == "crimson" else Vector2i(-int(item["coord"].x), -int(item["coord"].y))
		if state.is_occupied(target_c):
			continue
		for act: Dictionary in legal_actions:
			var t: Dictionary = act.get("target", {})
			if int(t.get("q", 999)) == target_c.x and int(t.get("r", 999)) == target_c.y:
				var p: Dictionary = state.pieces.get(str(act["pieceId"]), {})
				if str(p.get("type", "")) == str(item["type"]):
					return act
	# Fallback to first valid legal deployment
	return legal_actions[0]


static func _order_actions(state: GameState, player: String, actions: Array[Dictionary], limit: int) -> Array[Dictionary]:
	var scored: Array[Dictionary] = []
	for act: Dictionary in actions:
		var quick: float = 0.0
		var at: String = str(act["type"])
		if at == "TRANSFORM":
			quick += 60.0
		elif at == "DESTROY_CAPTIVE":
			quick += 55.0
		elif at == "DEPLOY_RESERVE":
			quick += 35.0
		elif at == "RESCUE_CAPTIVE":
			quick += 40.0
		elif at == "MOVE":
			var t: Dictionary = act["target"]
			var tc := Vector2i(int(t["q"]), int(t["r"]))
			if HexCoord.is_center(tc):
				quick += 45.0
			elif HexCoord.is_seal(tc):
				quick += 38.0
			elif HexCoord.is_outer_corner(tc):
				quick += 20.0
			else:
				quick += float(4 - HexCoord.distance(tc, HexCoord.CENTER)) * 4.0
		elif at == "PASS":
			quick -= 100.0
		scored.append({"act": act, "q": quick})

	scored.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["q"]) > float(b["q"]))
	var out: Array[Dictionary] = []
	var take: int = mini(limit, scored.size())
	for i: int in range(take):
		out.append(scored[i]["act"])
	return out


static func _alphabeta(
	state: GameState,
	depth: int,
	alpha: float,
	beta: float,
	maximizing: bool,
	root_player: String,
	branch_cap: int
) -> float:
	if state.phase == GameState.Phase.ENDED or depth <= 0:
		return evaluate(state, root_player)

	var mover: String = state.active_player
	var actions: Array[Dictionary] = _order_actions(state, mover, RuleEngine.get_all_legal_actions(state, mover), branch_cap)
	if actions.is_empty():
		return evaluate(state, root_player)

	if maximizing:
		var val: float = -1e9
		for act: Dictionary in actions:
			if str(act["type"]) == "PASS" and actions.size() > 1:
				continue
			var child: GameState = state.clone()
			var res: Dictionary = RuleEngine.apply_action(child, mover, act)
			if not bool(res["ok"]):
				continue
			val = maxf(val, _alphabeta(child, depth - 1, alpha, beta, false, root_player, branch_cap))
			alpha = maxf(alpha, val)
			if beta <= alpha:
				break
		return val
	else:
		var val: float = 1e9
		for act: Dictionary in actions:
			if str(act["type"]) == "PASS" and actions.size() > 1:
				continue
			var child: GameState = state.clone()
			var res: Dictionary = RuleEngine.apply_action(child, mover, act)
			if not bool(res["ok"]):
				continue
			val = minf(val, _alphabeta(child, depth - 1, alpha, beta, true, root_player, branch_cap))
			beta = minf(beta, val)
			if beta <= alpha:
				break
		return val


static func evaluate(state: GameState, player: String) -> float:
	var opp: String = GameState.opponent_of(player)
	if state.phase == GameState.Phase.ENDED:
		if state.winner == player:
			return 100000.0 - float(state.turn_number)
		if state.winner == opp:
			return -100000.0 + float(state.turn_number)
		return 0.0

	var score: float = 0.0
	score += _score_side(state, player) - _score_side(state, opp)
	return score


static func _score_side(state: GameState, owner: String) -> float:
	var opp: String = GameState.opponent_of(owner)
	var s: float = 0.0

	# Essence & victory hold proximity
	s += float(state.essence[owner]) * 28.0
	s += float(state.seal_hold_turns[owner]) * 320.0
	if bool(state.convergence_pending[owner]):
		s += 450.0

	var seals_controlled: int = 0
	for sc: Vector2i in HexCoord.DIRECTIONS:
		if str(state.seal_owners.get(sc, "")) == owner:
			seals_controlled += 1
	s += float(seals_controlled) * 58.0
	if seals_controlled >= 4:
		s += 180.0

	for p: Dictionary in state.pieces.values():
		if str(p["owner"]) != owner:
			continue
		var zone: String = str(p["zone"])
		var base_val: float = float(PIECE_VALUES.get(str(p["type"]), 100.0))
		if zone == "board":
			s += base_val
			var coord: Vector2i = p["coord"]
			if state.is_piece_active(str(p["id"])):
				s += 26.0
			else:
				s -= 14.0 # Isolated piece penalty
			if HexCoord.is_center(coord):
				s += 45.0
			elif HexCoord.is_seal(coord):
				s += 30.0
			elif HexCoord.is_outer_corner(coord):
				s += 18.0
			# Center proximity bonus
			s += float(4 - HexCoord.distance(coord, HexCoord.CENTER)) * 5.0
			# Threat penalty if opponent is close to capturing this piece
			var pr: Dictionary = RuleEngine.get_pressure_and_resistance(state, coord, opp)
			if int(pr["attacker_count"]) >= 1 and int(pr["total_pressure"]) >= int(pr["total_resistance"]) - 1:
				s -= 42.0
		elif zone == "reserve":
			s += base_val * 0.52
		elif zone == "captive":
			s += base_val * 0.20

	return s
