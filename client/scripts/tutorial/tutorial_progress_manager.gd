class_name TutorialProgressManager
extends RefCounted

## Offline local progress storage for VAREK's 4-category Tutorial Academy (user://tutorial_progress.cfg).

const PROGRESS_PATH: String = "user://tutorial_progress.cfg"


static func _load_completed() -> Dictionary:
	var cfg := ConfigFile.new()
	var completed: Dictionary = {}
	if cfg.load(PROGRESS_PATH) == OK:
		for key: String in cfg.get_section_keys("completed"):
			if bool(cfg.get_value("completed", key, false)):
				completed[key] = true
	return completed


static func mark_completed(lesson_id: String) -> void:
	var cfg := ConfigFile.new()
	cfg.load(PROGRESS_PATH)
	cfg.set_value("completed", lesson_id, true)
	cfg.save(PROGRESS_PATH)


static func is_completed(lesson_id: String) -> bool:
	return _load_completed().has(lesson_id)


static func get_category_stats(category_id: String) -> Dictionary:
	var completed: Dictionary = _load_completed()
	var lessons: Array[Dictionary] = TutorialCurriculum.get_lessons_by_category(category_id)
	var done_count: int = 0
	for l: Dictionary in lessons:
		if completed.has(str(l["id"])):
			done_count += 1
	var total: int = lessons.size()
	var pct: int = int(roundf(100.0 * float(done_count) / float(maxi(1, total))))
	return {"done": done_count, "total": total, "percent": pct}


static func get_overall_stats() -> Dictionary:
	var completed: Dictionary = _load_completed()
	var lessons: Array[Dictionary] = TutorialCurriculum.get_all_lessons()
	var done_count: int = 0
	for l: Dictionary in lessons:
		if completed.has(str(l["id"])):
			done_count += 1
	var total: int = lessons.size()
	var pct: int = int(roundf(100.0 * float(done_count) / float(maxi(1, total))))
	return {"done": done_count, "total": total, "percent": pct}
