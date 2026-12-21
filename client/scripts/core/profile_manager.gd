extends Node

## Persistent Player Profile & Career Statistics Manager (user://profile.cfg).
## Works 100% offline and synchronizes display name with NetworkClient.

signal profile_changed

const PROFILE_PATH: String = "user://profile.cfg"

const AVATAR_IDS: PackedStringArray = [
	"gold_hex",
	"crimson_breaker",
	"jade_bastion",
	"nexus_star",
	"shaper_seal",
	"raider_wing",
]

const AVATAR_LABELS: Dictionary = {
	"gold_hex": "Altın Altıgen",
	"crimson_breaker": "Kızıl Kıran",
	"jade_bastion": "Yeşim Hisar",
	"nexus_star": "Düğüm Yıldızı",
	"shaper_seal": "Eviren Mührü",
	"raider_wing": "Akın Kanadı",
}

var display_name: String = "Stratejist"
var avatar_id: String = "gold_hex"
var country: String = "TR"
var bio: String = "Güç, bağlantıdan doğar."
var favorite_color: String = "crimson"
var elo: int = 1000
var highest_elo: int = 1000

var total_matches: int = 0
var wins: int = 0
var losses: int = 0
var draws: int = 0
var pieces_captured: int = 0
var transformations: int = 0
var seal_victories: int = 0
var convergence_victories: int = 0
var elimination_victories: int = 0


func _ready() -> void:
	load_profile()
	var nc: Node = get_node_or_null("/root/NetworkClient")
	if nc != null and not display_name.is_empty():
		nc.set("username", display_name)


func load_profile() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(PROFILE_PATH) != OK:
		return
	display_name = str(cfg.get_value("identity", "display_name", display_name))
	avatar_id = str(cfg.get_value("identity", "avatar_id", avatar_id))
	country = str(cfg.get_value("identity", "country", country))
	bio = str(cfg.get_value("identity", "bio", bio))
	favorite_color = str(cfg.get_value("identity", "favorite_color", favorite_color))
	elo = int(cfg.get_value("rating", "elo", elo))
	highest_elo = int(cfg.get_value("rating", "highest_elo", highest_elo))

	total_matches = int(cfg.get_value("stats", "total_matches", 0))
	wins = int(cfg.get_value("stats", "wins", 0))
	losses = int(cfg.get_value("stats", "losses", 0))
	draws = int(cfg.get_value("stats", "draws", 0))
	pieces_captured = int(cfg.get_value("stats", "pieces_captured", 0))
	transformations = int(cfg.get_value("stats", "transformations", 0))
	seal_victories = int(cfg.get_value("stats", "seal_victories", 0))
	convergence_victories = int(cfg.get_value("stats", "convergence_victories", 0))
	elimination_victories = int(cfg.get_value("stats", "elimination_victories", 0))


func save_profile() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("identity", "display_name", display_name)
	cfg.set_value("identity", "avatar_id", avatar_id)
	cfg.set_value("identity", "country", country)
	cfg.set_value("identity", "bio", bio)
	cfg.set_value("identity", "favorite_color", favorite_color)
	cfg.set_value("rating", "elo", elo)
	cfg.set_value("rating", "highest_elo", highest_elo)

	cfg.set_value("stats", "total_matches", total_matches)
	cfg.set_value("stats", "wins", wins)
	cfg.set_value("stats", "losses", losses)
	cfg.set_value("stats", "draws", draws)
	cfg.set_value("stats", "pieces_captured", pieces_captured)
	cfg.set_value("stats", "transformations", transformations)
	cfg.set_value("stats", "seal_victories", seal_victories)
	cfg.set_value("stats", "convergence_victories", convergence_victories)
	cfg.set_value("stats", "elimination_victories", elimination_victories)
	cfg.save(PROFILE_PATH)

	var nc: Node = get_node_or_null("/root/NetworkClient")
	if nc != null and not display_name.is_empty():
		nc.set("username", display_name)
	profile_changed.emit()


func record_match_result(did_win: bool, is_draw: bool, victory_type: String, captured_cnt: int = 0, transform_cnt: int = 0) -> void:
	total_matches += 1
	if is_draw:
		draws += 1
	elif did_win:
		wins += 1
		match victory_type:
			"seal":
				seal_victories += 1
			"convergence":
				convergence_victories += 1
			"elimination":
				elimination_victories += 1
	else:
		losses += 1
	pieces_captured += maxi(0, captured_cnt)
	transformations += maxi(0, transform_cnt)
	save_profile()


func get_win_rate_percent() -> int:
	if total_matches <= 0:
		return 0
	return int(roundf(100.0 * float(wins) / float(total_matches)))


func get_league_info() -> Dictionary:
	var leagues: Array[Dictionary] = [
		{"name": "Iron", "min": 0, "max": 799, "color": Color("#7D828A")},
		{"name": "Bronze", "min": 800, "max": 999, "color": Color("#B87B4C")},
		{"name": "Silver", "min": 1000, "max": 1199, "color": Color("#C9D1DC")},
		{"name": "Gold", "min": 1200, "max": 1399, "color": Color("#E2C282")},
		{"name": "Platinum", "min": 1400, "max": 1599, "color": Color("#5AC2B0")},
		{"name": "Diamond", "min": 1600, "max": 1799, "color": Color("#6CA8E8")},
		{"name": "Master", "min": 1800, "max": 1999, "color": Color("#C27CE8")},
		{"name": "Grandmaster", "min": 2000, "max": 2199, "color": Color("#D95353")},
		{"name": "Ascendant", "min": 2200, "max": 3000, "color": Color("#F6DF9F")},
	]
	for lg: Dictionary in leagues:
		if elo >= int(lg["min"]) and elo <= int(lg["max"]):
			var span: float = maxf(1.0, float(int(lg["max"]) - int(lg["min"]) + 1))
			var pct: float = clampf(100.0 * float(elo - int(lg["min"])) / span, 0.0, 100.0)
			return {"name": lg["name"], "color": lg["color"], "progress": pct, "next_elo": int(lg["max"]) + 1}
	return {"name": "Ascendant", "color": Color("#F6DF9F"), "progress": 100.0, "next_elo": 3000}
