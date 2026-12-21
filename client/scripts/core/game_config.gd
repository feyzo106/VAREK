extends Node

## Central configuration loader backed by shared/ruleset/v1.0.0.json
## (mirrored into res://resources/ruleset_v1.0.0.json for export safety).

const RULESET_RESOURCE_PATH: String = "res://resources/ruleset_v1.0.0.json"

var ruleset: Dictionary = {}
var ruleset_version: String = "1.0.0"

var show_coordinates: bool = true
var show_connection_lines: bool = true
var show_pressure_preview: bool = true


func _ready() -> void:
	load_ruleset()


func load_ruleset(path: String = RULESET_RESOURCE_PATH) -> bool:
	if not FileAccess.file_exists(path):
		push_error("VAREK GameConfig: Ruleset file not found at %s" % path)
		return false
	var file: FileAccess = FileAccess.open(path, FileAccess.READ)
	if file == null:
		push_error("VAREK GameConfig: Failed to open ruleset at %s" % path)
		return false
	var raw_text: String = file.get_as_text()
	file.close()
	var parsed: Variant = JSON.parse_string(raw_text)
	if typeof(parsed) != TYPE_DICTIONARY:
		push_error("VAREK GameConfig: Invalid JSON in ruleset at %s" % path)
		return false
	ruleset = parsed as Dictionary
	ruleset_version = str(ruleset.get("ruleset_version", "1.0.0"))
	return true


func get_board_radius() -> int:
	var board_cfg: Dictionary = ruleset.get("board", {})
	return int(board_cfg.get("radius", 4))


func get_animation_seconds(key: String, fallback_ms: float = 200.0) -> float:
	var anims: Dictionary = ruleset.get("animations_ms", {})
	var ms: float = float(anims.get(key, fallback_ms))
	return ms / 1000.0


func get_piece_spec(piece_id: String) -> Dictionary:
	var pieces: Dictionary = ruleset.get("pieces", {})
	return pieces.get(piece_id, {})
