extends Control

## VAREK Tutorial Academy Hub Screen (Section 4).
## Displays 4 distinct categories (Temel Eğitim, Taş Akademisi, Strateji Akademisi, Uygulamalı Eğitim)
## with live completion percentages, progress bars, lesson cards, replay support, and direct launch.

var _overall_bar: ProgressBar
var _overall_lbl: Label
var _selected_cat: String = "basic"
var _cat_buttons: Dictionary = {}
var _lessons_box: VBoxContainer
var _cat_header_lbl: Label
var _cat_desc_lbl: Label


func _ready() -> void:
	_build_ui()
	_select_category("basic")


func _build_ui() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var bg := HexBackground.new()
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 44)
	margin.add_theme_constant_override("margin_right", 44)
	margin.add_theme_constant_override("margin_top", 26)
	margin.add_theme_constant_override("margin_bottom", 26)
	add_child(margin)

	var root_v := VBoxContainer.new()
	root_v.add_theme_constant_override("separation", 16)
	margin.add_child(root_v)

	# Header
	var hdr := HBoxContainer.new()
	hdr.add_theme_constant_override("separation", 14)
	root_v.add_child(hdr)

	var back_btn := Button.new()
	back_btn.text = "← Ana Menü"
	back_btn.pressed.connect(func() -> void:
		AudioManager.play_ui("ui_click")
		SceneRouter.go_to_scene(SceneRouter.MAIN_MENU_SCENE)
	)
	hdr.add_child(back_btn)

	var title := Label.new()
	title.text = "VAREK EĞİTİM AKADEMİSİ"
	ThemeManager.apply_display_font(title, 32)
	title.add_theme_color_override("font_color", Color("#E8CA8C"))
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr.add_child(title)

	var overall_stats: Dictionary = TutorialProgressManager.get_overall_stats()
	_overall_lbl = Label.new()
	_overall_lbl.text = "Toplam İlerleme: %d/%d (%%%d)" % [int(overall_stats["done"]), int(overall_stats["total"]), int(overall_stats["percent"])]
	ThemeManager.apply_bold_font(_overall_lbl, 17)
	_overall_lbl.add_theme_color_override("font_color", VarekColors.TEXT_PRIMARY)
	hdr.add_child(_overall_lbl)

	_overall_bar = ProgressBar.new()
	_overall_bar.custom_minimum_size = Vector2(220, 20)
	_overall_bar.value = float(overall_stats["percent"])
	hdr.add_child(_overall_bar)

	# Body: Left 4 Category Tabs + Right Lesson List
	var body := HBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 24)
	root_v.add_child(body)

	var left_v := VBoxContainer.new()
	left_v.custom_minimum_size = Vector2(390, 0)
	left_v.add_theme_constant_override("separation", 12)
	body.add_child(left_v)

	for cat: Dictionary in TutorialCurriculum.CATEGORIES:
		var cid: String = str(cat["id"])
		var stats: Dictionary = TutorialProgressManager.get_category_stats(cid)
		var btn := Button.new()
		btn.custom_minimum_size = Vector2(0, 82)
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		ThemeManager.apply_bold_font(btn, 18)
		btn.text = "%s\nTamamlanan: %d/%d (%%%d)" % [str(cat["title_tr"]), int(stats["done"]), int(stats["total"]), int(stats["percent"])]
		btn.pressed.connect(func() -> void:
			AudioManager.play_ui("ui_click")
			_select_category(cid)
		)
		left_v.add_child(btn)
		_cat_buttons[cid] = btn

	var note_lbl := Label.new()
	note_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note_lbl.add_theme_font_size_override("font_size", 15)
	note_lbl.add_theme_color_override("font_color", Color("#AEB4C2"))
	note_lbl.text = "Bütün eğitimler internetsiz çalışır ve ilerlemen yerel olarak kaydedilir. İstediğin eğitimi istediğin zaman tekrar oynayabilirsin."
	left_v.add_child(note_lbl)

	# Right Lesson Cards Panel
	var right_panel := PanelContainer.new()
	right_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right_panel.add_theme_stylebox_override("panel", ThemeManager.create_panel_style(Color("#12161E"), Color("#B59457"), 10, 1))
	body.add_child(right_panel)

	var rv := VBoxContainer.new()
	rv.add_theme_constant_override("separation", 14)
	right_panel.add_child(rv)

	_cat_header_lbl = Label.new()
	ThemeManager.apply_display_font(_cat_header_lbl, 26)
	_cat_header_lbl.add_theme_color_override("font_color", Color("#EDD196"))
	rv.add_child(_cat_header_lbl)

	_cat_desc_lbl = Label.new()
	_cat_desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_cat_desc_lbl.add_theme_font_size_override("font_size", 16)
	_cat_desc_lbl.add_theme_color_override("font_color", Color("#BDC2CF"))
	rv.add_child(_cat_desc_lbl)

	rv.add_child(HSeparator.new())

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	rv.add_child(scroll)

	_lessons_box = VBoxContainer.new()
	_lessons_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lessons_box.add_theme_constant_override("separation", 10)
	scroll.add_child(_lessons_box)


func _select_category(cat_id: String) -> void:
	_selected_cat = cat_id
	for cid: String in _cat_buttons.keys():
		var b: Button = _cat_buttons[cid]
		if cid == cat_id:
			b.add_theme_color_override("font_color", VarekColors.GOLD_ACCENT)
		else:
			b.add_theme_color_override("font_color", VarekColors.TEXT_PRIMARY)

	for cat: Dictionary in TutorialCurriculum.CATEGORIES:
		if str(cat["id"]) == cat_id:
			_cat_header_lbl.text = str(cat["title_tr"])
			_cat_desc_lbl.text = str(cat["desc_tr"])
			break

	for c: Node in _lessons_box.get_children():
		c.queue_free()

	for lesson: Dictionary in TutorialCurriculum.get_lessons_by_category(cat_id):
		var lid: String = str(lesson["id"])
		var done: bool = TutorialProgressManager.is_completed(lid)
		var card := PanelContainer.new()
		card.add_theme_stylebox_override("panel", ThemeManager.create_panel_style(Color("#1A1E26"), VarekColors.GOLD_ACCENT if done else VarekColors.BORDER, 8, 1))
		_lessons_box.add_child(card)

		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 12)
		card.add_child(h)

		var info_v := VBoxContainer.new()
		info_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(info_v)

		var lt := Label.new()
		lt.text = ("%s  %s" % ["✓" if done else "○", str(lesson["title_tr"])])
		ThemeManager.apply_bold_font(lt, 20)
		lt.add_theme_color_override("font_color", VarekColors.VALID_MOVE if done else Color("#EFECE6"))
		info_v.add_child(lt)

		var ls := Label.new()
		ls.text = str(lesson.get("summary_tr", ""))
		ls.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		ls.add_theme_font_size_override("font_size", 15)
		ls.add_theme_color_override("font_color", Color("#B6BCC9"))
		info_v.add_child(ls)

		var start_btn := Button.new()
		start_btn.custom_minimum_size = Vector2(156, 46)
		ThemeManager.apply_bold_font(start_btn, 17)
		start_btn.text = "Tekrar Oyna" if done else "Başla →"
		start_btn.pressed.connect(func() -> void:
			AudioManager.play_ui("ui_click")
			MatchSession.configure_tutorial_lesson(lid)
			SceneRouter.go_to_scene(SceneRouter.MATCH_SCENE)
		)
		h.add_child(start_btn)
