class_name BoardModel
extends RefCounted

## Pure data representation of VAREK's 61-cell hex board and zone metadata.
## Completely decoupled from rendering / UI nodes.

enum ZoneType {
	CENTER = 0,
	SEAL = 1,
	CRIMSON_DEPLOY = 2,
	JADE_DEPLOY = 3,
	NEUTRAL = 4,
}

var radius: int = HexCoord.RADIUS
var cells: Dictionary = {} # Vector2i -> Dictionary { coord, zone, is_outer_corner, occupant }


func _init(board_radius: int = HexCoord.RADIUS) -> void:
	radius = board_radius
	reset()


func reset() -> void:
	cells.clear()
	for coord: Vector2i in HexCoord.get_all_coords(radius):
		cells[coord] = {
			"coord": coord,
			"zone": _classify_zone(coord),
			"is_outer_corner": HexCoord.is_outer_corner(coord),
			"occupant": null,
		}


func _classify_zone(coord: Vector2i) -> ZoneType:
	if HexCoord.is_center(coord):
		return ZoneType.CENTER
	if HexCoord.is_seal(coord):
		return ZoneType.SEAL
	if HexCoord.is_crimson_deploy(coord):
		return ZoneType.CRIMSON_DEPLOY
	if HexCoord.is_jade_deploy(coord):
		return ZoneType.JADE_DEPLOY
	return ZoneType.NEUTRAL


func has_cell(coord: Vector2i) -> bool:
	return cells.has(coord)


func get_cell_count() -> int:
	return cells.size()


func get_zone(coord: Vector2i) -> ZoneType:
	if not cells.has(coord):
		return ZoneType.NEUTRAL
	return cells[coord]["zone"] as ZoneType


func get_zone_key(zone: ZoneType) -> String:
	match zone:
		ZoneType.CENTER:
			return "ZONE_CENTER"
		ZoneType.SEAL:
			return "ZONE_SEAL"
		ZoneType.CRIMSON_DEPLOY:
			return "ZONE_CRIMSON_DEPLOY"
		ZoneType.JADE_DEPLOY:
			return "ZONE_JADE_DEPLOY"
		_:
			return "ZONE_NEUTRAL"


func get_cells_in_zone(zone: ZoneType) -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	for coord: Vector2i in cells.keys():
		if cells[coord]["zone"] == zone:
			result.append(coord)
	return result


func get_outer_corners() -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	for coord: Vector2i in cells.keys():
		if bool(cells[coord]["is_outer_corner"]):
			result.append(coord)
	return result


func set_occupant(coord: Vector2i, piece_data: Variant) -> bool:
	if not cells.has(coord):
		return false
	cells[coord]["occupant"] = piece_data
	return true


func get_occupant(coord: Vector2i) -> Variant:
	if not cells.has(coord):
		return null
	return cells[coord]["occupant"]


func clear_occupants() -> void:
	for coord: Vector2i in cells.keys():
		cells[coord]["occupant"] = null
