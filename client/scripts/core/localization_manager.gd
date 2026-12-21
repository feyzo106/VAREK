extends Node

## Runtime JSON/CSV localization loader supporting Turkish (tr) and English (en).
## Loads res://localization/translations.json (preserved verbatim inside Release PCK exports)
## with automatic fallback to res://localization/translations.csv.

signal locale_changed(new_locale: String)

const TRANSLATIONS_JSON_PATH: String = "res://localization/translations.json"
const TRANSLATIONS_CSV_PATH: String = "res://localization/translations.csv"
const SUPPORTED_LOCALES: PackedStringArray = ["tr", "en"]

var current_locale: String = "tr"
var _loaded: bool = false


func _ready() -> void:
	load_translations()
	set_locale("tr")


func load_translations(path: String = "") -> bool:
	if path.is_empty():
		if FileAccess.file_exists(TRANSLATIONS_JSON_PATH):
			return _load_from_json(TRANSLATIONS_JSON_PATH)
		return _load_from_csv(TRANSLATIONS_CSV_PATH)
	if path.ends_with(".json"):
		return _load_from_json(path)
	return _load_from_csv(path)


func _load_from_json(path: String) -> bool:
	var raw: String = FileAccess.get_file_as_string(path)
	var parsed: Variant = JSON.parse_string(raw)
	if typeof(parsed) != TYPE_DICTIONARY:
		push_error("VAREK LocalizationManager: Invalid JSON at %s" % path)
		return false
	var data := parsed as Dictionary
	for loc_key: Variant in data.keys():
		var loc: String = str(loc_key)
		var msgs: Variant = data[loc_key]
		if typeof(msgs) != TYPE_DICTIONARY:
			continue
		var tr_obj := Translation.new()
		tr_obj.locale = loc
		var dict_msgs := msgs as Dictionary
		for k: Variant in dict_msgs.keys():
			tr_obj.add_message(str(k), str(dict_msgs[k]).replace("\\n", "\n"))
		TranslationServer.add_translation(tr_obj)
	_loaded = true
	return true


func _load_from_csv(path: String) -> bool:
	if not FileAccess.file_exists(path):
		push_error("VAREK LocalizationManager: Missing CSV at %s" % path)
		return false
	var file: FileAccess = FileAccess.open(path, FileAccess.READ)
	if file == null:
		push_error("VAREK LocalizationManager: Unable to open %s" % path)
		return false

	var header: PackedStringArray = file.get_csv_line()
	if header.size() < 2:
		file.close()
		push_error("VAREK LocalizationManager: Invalid CSV header.")
		return false

	var locale_map: Dictionary = {}
	for i: int in range(1, header.size()):
		var loc: String = header[i].strip_edges()
		if loc.is_empty():
			continue
		var tr_obj := Translation.new()
		tr_obj.locale = loc
		locale_map[i] = tr_obj

	while not file.eof_reached():
		var row: PackedStringArray = file.get_csv_line()
		if row.size() < 2:
			continue
		var key: String = row[0].strip_edges()
		if key.is_empty():
			continue
		for col_idx: int in locale_map.keys():
			if col_idx < row.size():
				var value: String = row[col_idx].replace("\\n", "\n")
				var tr_obj: Translation = locale_map[col_idx]
				tr_obj.add_message(key, value)

	file.close()
	for tr_obj: Translation in locale_map.values():
		TranslationServer.add_translation(tr_obj)
	_loaded = true
	return true


func set_locale(locale_code: String) -> void:
	if not SUPPORTED_LOCALES.has(locale_code):
		push_warning("VAREK LocalizationManager: Unsupported locale '%s', defaulting to 'tr'." % locale_code)
		locale_code = "tr"
	current_locale = locale_code
	TranslationServer.set_locale(locale_code)
	locale_changed.emit(locale_code)


func toggle_locale() -> String:
	var next_locale: String = "en" if current_locale == "tr" else "tr"
	set_locale(next_locale)
	return next_locale


func translate_text(key: String, placeholders: Dictionary = {}) -> String:
	var text: String = TranslationServer.translate(key)
	for placeholder: String in placeholders.keys():
		text = text.replace("{%s}" % placeholder, str(placeholders[placeholder]))
	return text
