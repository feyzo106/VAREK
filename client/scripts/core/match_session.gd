extends Node

## Lightweight session context passing match launch parameters cleanly between scenes.

enum Mode {
	LOCAL = 0,
	VS_AI = 1,
	ONLINE = 2,
	TUTORIAL = 3,
	PUZZLE = 4,
}

var mode: Mode = Mode.LOCAL
var ai_difficulty: int = 2
var player_color: String = "crimson"
var time_control_id: String = "rapid"
var initial_seconds: int = 600
var increment_seconds: int = 5
var online_match_id: String = ""
var online_room_code: String = ""
var online_opponent_name: String = ""
var online_initial_state: Dictionary = {}
var tutorial_lesson_index: int = 0
var tutorial_lesson_id: String = "basic_01_what_is_varek"
var puzzle_id: String = ""
var local_match_history: Array[Dictionary] = []


func configure_local(tc_id: String = "rapid", init_sec: int = 600, inc_sec: int = 5) -> void:
	mode = Mode.LOCAL
	time_control_id = tc_id
	initial_seconds = init_sec
	increment_seconds = inc_sec
	player_color = "crimson"


func configure_ai(difficulty_level: int, human_color: String = "crimson", tc_id: String = "unlimited") -> void:
	mode = Mode.VS_AI
	ai_difficulty = clampi(difficulty_level, 1, 8)
	player_color = human_color
	time_control_id = tc_id
	initial_seconds = 0 if tc_id == "unlimited" else 600
	increment_seconds = 0 if tc_id == "unlimited" else 5


func configure_online(match_id: String, room_code: String, my_color: String, opp_name: String, state_dict: Dictionary) -> void:
	mode = Mode.ONLINE
	online_match_id = match_id
	online_room_code = room_code
	player_color = my_color
	online_opponent_name = opp_name
	online_initial_state = state_dict.duplicate(true)


func configure_tutorial(lesson_idx: int = 0) -> void:
	mode = Mode.TUTORIAL
	tutorial_lesson_index = lesson_idx
	var all_l: Array[Dictionary] = TutorialCurriculum.get_all_lessons()
	tutorial_lesson_id = str(all_l[clampi(lesson_idx, 0, all_l.size() - 1)]["id"])
	player_color = "crimson"


func configure_tutorial_lesson(lesson_id: String) -> void:
	mode = Mode.TUTORIAL
	tutorial_lesson_id = lesson_id
	player_color = "crimson"


func configure_puzzle(pid: String) -> void:
	mode = Mode.PUZZLE
	puzzle_id = pid
	player_color = "crimson"


func record_completed_match(summary: Dictionary) -> void:
	local_match_history.push_front(summary)
	if local_match_history.size() > 50:
		local_match_history.resize(50)
