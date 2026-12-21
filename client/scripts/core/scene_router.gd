extends Node

## Lightweight non-blocking scene transition manager (200 ms Obsidian Dark fade).

const MAIN_MENU_SCENE: String = "res://scenes/main_menu/main_menu.tscn"
const MATCH_SCENE: String = "res://scenes/game/match_screen.tscn"
const LOBBY_SCENE: String = "res://scenes/lobby/online_lobby.tscn"
const TUTORIAL_HUB_SCENE: String = "res://scenes/tutorial/tutorial_hub.tscn"
const BOARD_SANDBOX_SCENE: String = "res://scenes/game/board_sandbox.tscn"

var _overlay_layer: CanvasLayer
var _fade_rect: ColorRect
var _is_transitioning: bool = false


func _ready() -> void:
	_overlay_layer = CanvasLayer.new()
	_overlay_layer.layer = 100
	add_child(_overlay_layer)

	_fade_rect = ColorRect.new()
	_fade_rect.color = Color(0.0313726, 0.0352941, 0.0431373, 0.0)
	_fade_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_overlay_layer.add_child(_fade_rect)


func go_to_scene(scene_path: String) -> void:
	if _is_transitioning:
		return
	if not ResourceLoader.exists(scene_path):
		push_error("VAREK SceneRouter: Scene does not exist: %s" % scene_path)
		return
	_is_transitioning = true
	var half_duration: float = 0.08 if (SettingsManager != null and SettingsManager.reduced_motion) else 0.10
	var tween_out: Tween = create_tween()
	tween_out.tween_property(_fade_rect, "color:a", 1.0, half_duration)
	await tween_out.finished

	var err: Error = get_tree().change_scene_to_file(scene_path)
	if err != OK:
		push_error("VAREK SceneRouter: Failed to load scene %s (err=%d)" % [scene_path, err])

	var tween_in: Tween = create_tween()
	tween_in.tween_property(_fade_rect, "color:a", 0.0, half_duration)
	await tween_in.finished
	_is_transitioning = false
