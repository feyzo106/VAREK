class_name PieceDefinition
extends Resource

## Central data resource defining a VAREK piece type.
## Shared by board rendering, movement rules, pressure evaluation, and AI.

@export var piece_id: String = ""
@export var name_key: String = ""
@export var description_key: String = ""
@export var symbol: String = ""
@export var starting_count: int = 1
@export var max_owned: int = 1
@export var move_range: int = 1
@export var can_turn_mid_move: bool = false
@export var can_jump: bool = false
@export var pressure: int = 1
@export var base_resistance: int = 2
@export var is_special: bool = false
@export var can_be_transformed: bool = false
@export var adjacent_ally_resistance_bonus: int = 0
@export var remote_link_distance: int = 0
@export var can_solo_capture: bool = false
@export var can_transform_allied_root: bool = false
@export var icon_path: String = ""
