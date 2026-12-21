class_name MoveHistoryPanel
extends PanelContainer

## Scrollable Rich Move History Panel (Section 37).
## Displays move number, player color badge, piece symbol, action, coordinates, and captures.

var _list: VBoxContainer
var _scroll: ScrollContainer


func _ready() -> void:
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color("#141820")
	sb.border_color = VarekColors.BORDER
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(8)
	sb.set_content_margin_all(10)
	add_theme_stylebox_override("panel", sb)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	add_child(v)

	var hdr := Label.new()
	hdr.text = "HAMLE GEÇMİŞİ"
	hdr.add_theme_font_size_override("font_size", 13)
	hdr.add_theme_color_override("font_color", VarekColors.GOLD_ACCENT)
	v.add_child(hdr)

	_scroll = ScrollContainer.new()
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(_scroll)

	_list = VBoxContainer.new()
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", 3)
	_scroll.add_child(_list)


func update_history(state: GameState) -> void:
	for c: Node in _list.get_children():
		c.queue_free()
	if state.move_history.is_empty():
		var empty_l := Label.new()
		empty_l.text = "Henüz hamle yapılmadı."
		empty_l.add_theme_font_size_override("font_size", 12)
		empty_l.add_theme_color_override("font_color", VarekColors.TEXT_SECONDARY)
		_list.add_child(empty_l)
		return

	var start_idx: int = maxi(0, state.move_history.size() - 25)
	for i: int in range(start_idx, state.move_history.size()):
		var mh: Dictionary = state.move_history[i]
		var player: String = str(mh.get("player", ""))
		var act: Dictionary = mh.get("action", {})
		var pid: String = str(act.get("pieceId", ""))
		var sym: String = "•"
		if state.pieces.has(pid):
			var def: PieceDefinition = PieceRegistry.get_definition(str(state.pieces[pid]["type"]))
			if def != null:
				sym = def.symbol

		var path_str: String = ""
		if mh.has("from") and mh.has("to"):
			path_str = "(%d,%d)→(%d,%d)" % [int(mh["from"]["q"]), int(mh["from"]["r"]), int(mh["to"]["q"]), int(mh["to"]["r"])]
		elif mh.has("to"):
			path_str = "→(%d,%d)" % [int(mh["to"]["q"]), int(mh["to"]["r"])]

		var caps: Array = mh.get("captured", [])
		var cap_str: String = " [✕%d]" % caps.size() if not caps.is_empty() else ""

		var row := Label.new()
		row.add_theme_font_size_override("font_size", 12)
		row.add_theme_color_override("font_color", VarekColors.PLAYER_CRIMSON.lightened(0.25) if player == "crimson" else VarekColors.PLAYER_JADE.lightened(0.25))
		row.text = "#%d %s %s %s%s" % [i + 1, sym, str(act.get("type", "")), path_str, cap_str]
		_list.add_child(row)
