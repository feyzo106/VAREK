class_name PuzzleCatalog
extends RefCounted

## Tactical Puzzle Catalog (Resource / JSON-compatible definitions).


static func get_puzzles() -> Array[Dictionary]:
	return [
		{
			"id": "puz_01_pressure",
			"title": "Bulmaca 1 — İkili Kıskaç",
			"difficulty": "Kolay",
			"objective": "Tek hamlede (0,0) hücresindeki Yeşim Kökünü baskı ile ele geçir.",
			"goal": "capture",
		},
		{
			"id": "puz_02_breaker",
			"title": "Bulmaca 2 — Hisar Kırıcı",
			"difficulty": "Orta",
			"objective": "Hisar korumasındaki Yeşim taşını Kıran (✕) desteğiyle tek hamlede ele geçir.",
			"goal": "capture",
		},
		{
			"id": "puz_03_transform",
			"title": "Bulmaca 3 — Eviren Uyanışı",
			"difficulty": "Zor",
			"objective": "Aktif Eviren üçgenindeki Kök taşını bir Kıran'a dönüştür.",
			"goal": "transform",
		},
	]


static func get_puzzle(pid: String) -> Dictionary:
	for p: Dictionary in get_puzzles():
		if str(p["id"]) == pid:
			return p
	return get_puzzles()[0]


static func build_puzzle_state(pid: String) -> GameState:
	match pid:
		"puz_02_breaker":
			return TutorialCatalog.build_lesson_state(5)
		"puz_03_transform":
			return TutorialCatalog.build_lesson_state(9)
		_:
			return TutorialCatalog.build_lesson_state(4)
