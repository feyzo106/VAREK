class_name PieceRegistry
extends RefCounted

## Deterministic registry loading the 6 canonical PieceDefinition resources.

const PIECE_ORDER: PackedStringArray = [
	"root",
	"bastion",
	"raider",
	"breaker",
	"nexus",
	"shaper",
]

const RESOURCE_PATHS: Dictionary = {
	"root": "res://resources/pieces/root.tres",
	"bastion": "res://resources/pieces/bastion.tres",
	"raider": "res://resources/pieces/raider.tres",
	"breaker": "res://resources/pieces/breaker.tres",
	"nexus": "res://resources/pieces/nexus.tres",
	"shaper": "res://resources/pieces/shaper.tres",
}

static var _cache: Dictionary = {}


static func get_definition(piece_id: String) -> PieceDefinition:
	if _cache.is_empty():
		_load_all()
	return _cache.get(piece_id, null) as PieceDefinition


static func get_all_definitions() -> Array[PieceDefinition]:
	if _cache.is_empty():
		_load_all()
	var result: Array[PieceDefinition] = []
	for pid: String in PIECE_ORDER:
		var def: PieceDefinition = _cache.get(pid, null)
		if def != null:
			result.append(def)
	return result


static func get_total_starting_pieces_per_player() -> int:
	var total: int = 0
	for def: PieceDefinition in get_all_definitions():
		total += def.starting_count
	return total


static func _load_all() -> void:
	_cache.clear()
	for pid: String in PIECE_ORDER:
		var path: String = RESOURCE_PATHS[pid]
		var res: Resource = load(path)
		if res is PieceDefinition:
			_cache[pid] = res
		else:
			push_error("VAREK PieceRegistry: Failed to load PieceDefinition at %s" % path)
