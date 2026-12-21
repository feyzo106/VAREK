extends Node

## Persistent user settings manager backed by user://settings.cfg.
## Production release builds NEVER default to localhost / 127.0.0.1.
## Server URL resolution priority in standalone Release EXE:
##   1) Environment variable VAREK_SERVER_URL (for diagnostics/testing)
##   2) External server_config.json next to VAREK.exe (allows updating live URL without re-exporting!)
##   3) User-saved custom URL in user://settings.cfg (non-localhost in release unless explicitly saved)
##   4) Bundled res://resources/network_config.json production_http_url / production_ws_url (HTTPS/WSS)

signal settings_changed

const SETTINGS_PATH: String = "user://settings.cfg"
const NETWORK_CONFIG_RES: String = "res://resources/network_config.json"

const DEFAULT_PROD_HTTP: String = "https://varek-authoritative-server.onrender.com"
const DEFAULT_PROD_WS: String = "wss://varek-authoritative-server.onrender.com/ws"

# Display
var window_mode: int = 0 # 0 = Maximized/Windowed 1080p, 1 = Fullscreen, 2 = Borderless
var resolution_index: int = 3 # Default 3 = 1920x1080 Full HD!
var ui_scale_index: int = 0 # 0 = 100%, 1 = 112% (Büyük), 2 = 125% (Çok Büyük)
var vsync_enabled: bool = true
var fps_limit: int = 60
var background_effects: bool = true
var reduced_motion: bool = false

# Audio (0.0 - 1.0)
var master_volume: float = 0.85
var music_volume: float = 0.55
var sfx_volume: float = 0.85
var ui_volume: float = 0.80
var muted: bool = false

# Gameplay
var confirm_move: bool = false
var show_valid_moves: bool = true
var show_connection_lines: bool = true
var show_threat_indicators: bool = true
var show_coordinates: bool = true
var show_last_move: bool = true
var auto_rotate_board: bool = false

# Accessibility & Locale
var colorblind_mode: int = 0
var large_text: bool = false
var language: String = "tr"

# Online Server URL (resolved cleanly per build environment — NO hardcoded localhost in release!)
var server_http_url: String = DEFAULT_PROD_HTTP
var server_ws_url: String = DEFAULT_PROD_WS
var server_url_source: String = "production_default"

const RESOLUTIONS: Array[Vector2i] = [
	Vector2i(1280, 720),
	Vector2i(1366, 768),
	Vector2i(1600, 900),
	Vector2i(1920, 1080),
]

const UI_SCALES: PackedFloat32Array = [1.0, 1.12, 1.25]
const UI_SCALE_LABELS: PackedStringArray = ["Normal (%100)", "Büyük (%112)", "Çok Büyük (%125)"]


func _ready() -> void:
	_init_default_server_urls()
	load_settings()
	_apply_external_server_overrides()
	apply_settings()


func is_release_build() -> bool:
	return not OS.has_feature("editor")


func is_local_dev_url(url: String) -> bool:
	var low: String = url.to_lower()
	return low.contains("127.0.0.1") or low.contains("localhost") or low.contains("0.0.0.0")


func _init_default_server_urls() -> void:
	var prod_http: String = DEFAULT_PROD_HTTP
	var prod_ws: String = DEFAULT_PROD_WS
	var dev_http: String = "http://127.0.0.1:8080"
	var dev_ws: String = "ws://127.0.0.1:8080/ws"

	if FileAccess.file_exists(NETWORK_CONFIG_RES):
		var raw: String = FileAccess.get_file_as_string(NETWORK_CONFIG_RES)
		var parsed: Variant = JSON.parse_string(raw)
		if typeof(parsed) == TYPE_DICTIONARY:
			var d := parsed as Dictionary
			prod_http = str(d.get("production_http_url", prod_http)).strip_edges().trim_suffix("/")
			prod_ws = str(d.get("production_ws_url", prod_ws)).strip_edges()
			dev_http = str(d.get("development_http_url", dev_http)).strip_edges().trim_suffix("/")
			dev_ws = str(d.get("development_ws_url", dev_ws)).strip_edges()

	if is_release_build():
		server_http_url = prod_http
		server_ws_url = prod_ws
		server_url_source = "production_default"
	else:
		server_http_url = dev_http
		server_ws_url = dev_ws
		server_url_source = "editor_dev"


func _apply_external_server_overrides() -> void:
	# 1. External server_config.json placed next to VAREK.exe (lets publisher swap live URL cleanly!)
	var exe_dir: String = OS.get_executable_path().get_base_dir()
	var ext_cfg_path: String = exe_dir.path_join("server_config.json")
	if is_release_build() and FileAccess.file_exists(ext_cfg_path):
		var raw: String = FileAccess.get_file_as_string(ext_cfg_path)
		var parsed: Variant = JSON.parse_string(raw)
		if typeof(parsed) == TYPE_DICTIONARY:
			var d := parsed as Dictionary
			var ext_http: String = str(d.get("server_http_url", d.get("production_http_url", ""))).strip_edges().trim_suffix("/")
			if not ext_http.is_empty():
				_set_urls_from_http(ext_http)
				server_url_source = "server_config.json"

	# 2. Environment variable override (for CI / automated EXE tests / custom self-hosted launches)
	var env_url: String = OS.get_environment("VAREK_SERVER_URL").strip_edges().trim_suffix("/")
	if not env_url.is_empty():
		_set_urls_from_http(env_url)
		server_url_source = "env:VAREK_SERVER_URL"


func _set_urls_from_http(http_url: String) -> void:
	var cleaned: String = http_url.strip_edges().trim_suffix("/")
	if cleaned.is_empty():
		return
	server_http_url = cleaned
	if cleaned.begins_with("https://"):
		server_ws_url = "wss://" + cleaned.substr(8) + "/ws"
	elif cleaned.begins_with("http://"):
		server_ws_url = "ws://" + cleaned.substr(7) + "/ws"
	elif cleaned.begins_with("wss://"):
		server_ws_url = cleaned if cleaned.ends_with("/ws") else cleaned + "/ws"
		server_http_url = "https://" + cleaned.substr(6).trim_suffix("/ws")
	elif cleaned.begins_with("ws://"):
		server_ws_url = cleaned if cleaned.ends_with("/ws") else cleaned + "/ws"
		server_http_url = "http://" + cleaned.substr(5).trim_suffix("/ws")


func load_settings() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SETTINGS_PATH) != OK:
		return
	window_mode = int(cfg.get_value("display", "window_mode", window_mode))
	resolution_index = clampi(int(cfg.get_value("display", "resolution_index", resolution_index)), 0, RESOLUTIONS.size() - 1)
	ui_scale_index = clampi(int(cfg.get_value("display", "ui_scale_index", ui_scale_index)), 0, UI_SCALES.size() - 1)
	vsync_enabled = bool(cfg.get_value("display", "vsync_enabled", vsync_enabled))
	fps_limit = int(cfg.get_value("display", "fps_limit", fps_limit))
	background_effects = bool(cfg.get_value("display", "background_effects", background_effects))
	reduced_motion = bool(cfg.get_value("display", "reduced_motion", reduced_motion))

	master_volume = clampf(float(cfg.get_value("audio", "master_volume", master_volume)), 0.0, 1.0)
	music_volume = clampf(float(cfg.get_value("audio", "music_volume", music_volume)), 0.0, 1.0)
	sfx_volume = clampf(float(cfg.get_value("audio", "sfx_volume", sfx_volume)), 0.0, 1.0)
	ui_volume = clampf(float(cfg.get_value("audio", "ui_volume", ui_volume)), 0.0, 1.0)
	muted = bool(cfg.get_value("audio", "muted", muted))

	confirm_move = bool(cfg.get_value("gameplay", "confirm_move", confirm_move))
	show_valid_moves = bool(cfg.get_value("gameplay", "show_valid_moves", show_valid_moves))
	show_connection_lines = bool(cfg.get_value("gameplay", "show_connection_lines", show_connection_lines))
	show_threat_indicators = bool(cfg.get_value("gameplay", "show_threat_indicators", show_threat_indicators))
	show_coordinates = bool(cfg.get_value("gameplay", "show_coordinates", show_coordinates))
	show_last_move = bool(cfg.get_value("gameplay", "show_last_move", show_last_move))
	auto_rotate_board = bool(cfg.get_value("gameplay", "auto_rotate_board", auto_rotate_board))

	colorblind_mode = clampi(int(cfg.get_value("accessibility", "colorblind_mode", colorblind_mode)), 0, 2)
	large_text = bool(cfg.get_value("accessibility", "large_text", large_text))
	language = str(cfg.get_value("accessibility", "language", language))

	var saved_http: String = str(cfg.get_value("network", "server_http_url", "")).strip_edges()
	var saved_ws: String = str(cfg.get_value("network", "server_ws_url", "")).strip_edges()
	if not saved_http.is_empty():
		# In Release EXE, ignore stale dev localhost/127.0.0.1 saved during editor development!
		if not (is_release_build() and is_local_dev_url(saved_http)):
			server_http_url = saved_http
			server_ws_url = saved_ws if not saved_ws.is_empty() else server_ws_url
			if saved_ws.is_empty():
				_set_urls_from_http(saved_http)
			server_url_source = "user_settings"


func save_settings() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("display", "window_mode", window_mode)
	cfg.set_value("display", "resolution_index", resolution_index)
	cfg.set_value("display", "ui_scale_index", ui_scale_index)
	cfg.set_value("display", "vsync_enabled", vsync_enabled)
	cfg.set_value("display", "fps_limit", fps_limit)
	cfg.set_value("display", "background_effects", background_effects)
	cfg.set_value("display", "reduced_motion", reduced_motion)

	cfg.set_value("audio", "master_volume", master_volume)
	cfg.set_value("audio", "music_volume", music_volume)
	cfg.set_value("audio", "sfx_volume", sfx_volume)
	cfg.set_value("audio", "ui_volume", ui_volume)
	cfg.set_value("audio", "muted", muted)

	cfg.set_value("gameplay", "confirm_move", confirm_move)
	cfg.set_value("gameplay", "show_valid_moves", show_valid_moves)
	cfg.set_value("gameplay", "show_connection_lines", show_connection_lines)
	cfg.set_value("gameplay", "show_threat_indicators", show_threat_indicators)
	cfg.set_value("gameplay", "show_coordinates", show_coordinates)
	cfg.set_value("gameplay", "show_last_move", show_last_move)
	cfg.set_value("gameplay", "auto_rotate_board", auto_rotate_board)

	cfg.set_value("accessibility", "colorblind_mode", colorblind_mode)
	cfg.set_value("accessibility", "large_text", large_text)
	cfg.set_value("accessibility", "language", language)

	cfg.set_value("network", "server_http_url", server_http_url)
	cfg.set_value("network", "server_ws_url", server_ws_url)
	cfg.save(SETTINGS_PATH)
	apply_settings()


func apply_settings() -> void:
	if GameConfig != null:
		GameConfig.show_coordinates = show_coordinates
		GameConfig.show_connection_lines = show_connection_lines
		GameConfig.show_pressure_preview = show_threat_indicators
	if ThemeManager != null:
		ThemeManager.set_colorblind_mode(colorblind_mode as ThemeManager.ColorblindMode)
	if LocalizationManager != null and LocalizationManager.current_locale != language:
		LocalizationManager.set_locale(language)
	if not DisplayServer.get_name().to_lower().contains("headless"):
		DisplayServer.window_set_vsync_mode(
			DisplayServer.VSYNC_ENABLED if vsync_enabled else DisplayServer.VSYNC_DISABLED
		)
		Engine.max_fps = fps_limit
		if get_tree() != null and get_tree().root != null:
			get_tree().root.content_scale_factor = UI_SCALES[clampi(ui_scale_index, 0, UI_SCALES.size() - 1)]
		match window_mode:
			1:
				DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
			2:
				DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
				DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_BORDERLESS, true)
				DisplayServer.window_set_size(RESOLUTIONS[clampi(resolution_index, 0, RESOLUTIONS.size() - 1)])
			_:
				DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_BORDERLESS, false)
				if resolution_index == 3:
					DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_MAXIMIZED)
				else:
					DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
					DisplayServer.window_set_size(RESOLUTIONS[clampi(resolution_index, 0, RESOLUTIONS.size() - 1)])
	settings_changed.emit()


func set_server_base_url(http_url: String) -> void:
	var cleaned: String = http_url.strip_edges().trim_suffix("/")
	if cleaned.is_empty():
		return
	_set_urls_from_http(cleaned)
	server_url_source = "user_settings"
	save_settings()
