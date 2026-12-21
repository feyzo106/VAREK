class_name TutorialCatalog
extends RefCounted

## 12-Lesson Interactive Tutorial Scenarios (Section 14).
## Each lesson loads a controlled GameState and advances ONLY when the real user action succeeds.


static func get_lessons() -> Array[Dictionary]:
	return [
		{
			"id": 1, "requirement": "info",
			"title_tr": "Tahtayı Tanıma", "title_en": "Knowing the Board",
			"task_tr": "VAREK 61 hücreli altıgen tahtada oynanır. Altın Merkez (0,0), 6 Mühür ve Kızıl/Yeşim başlangıç bölgelerini incele; hazır olunca sağdaki → tuşuna bas.",
			"task_en": "VAREK is played on a 61-cell hex board. Inspect the gold Center (0,0), 6 Seals, and Crimson/Jade deploy zones, then press →.",
			"highlights": [Vector2i(0, 0), Vector2i(1, 0), Vector2i(-1, 0)],
		},
		{
			"id": 2, "requirement": "select_coord", "target_coord": Vector2i(0, -3),
			"title_tr": "Taş Seçimi", "title_en": "Selecting a Piece",
			"task_tr": "(0,-3) hücresindeki Kızıl Kök (●) taşına sol tıkla. Taş seçilince geçerli hedefler yeşille yanacaktır.",
			"task_en": "Left-click your Crimson Root (●) at (0,-3). Valid targets will highlight in green.",
			"highlights": [Vector2i(0, -3)],
		},
		{
			"id": 3, "requirement": "move_to", "target_coord": Vector2i(0, -2),
			"title_tr": "Hareket", "title_en": "Movement",
			"task_tr": "(0,-3) hücresindeki Kök taşını seç ve (0,-2) hücresine hareket ettir.",
			"task_en": "Select the Root at (0,-3) and move it to (0,-2).",
			"highlights": [Vector2i(0, -3), Vector2i(0, -2)],
		},
		{
			"id": 4, "requirement": "move_to", "target_coord": Vector2i(1, -1),
			"title_tr": "Akın Taşı (2 Hücre + Dönüş)", "title_en": "Raider (2-Step & Turn)",
			"task_tr": "(0,-2) hücresindeki Akın (➤) taşı boş hücrelerden yön değiştirerek 2 adım gidebilir. Onu (1,-1) mührüne taşı!",
			"task_en": "The Raider (➤) at (0,-2) can move 2 empty hexes and turn mid-move. Move it onto the Seal at (1,-1)!",
			"highlights": [Vector2i(0, -2), Vector2i(1, -1)],
		},
		{
			"id": 5, "requirement": "capture",
			"title_tr": "Baskı ile Ele Geçirme", "title_en": "Capture by Pressure",
			"task_tr": "En az 2 komşu dost taş ve Toplam Baskı >= Direnç gerekir. (1,-2) Kökünü (0,-1)'e getirip (0,0)'daki Yeşim Kökünü ele geçir!",
			"task_en": "Capture needs >= 2 adjacent allies and Pressure >= Resistance. Move Root (1,-2) to (0,-1) to capture the Jade Root at (0,0)!",
			"highlights": [Vector2i(0, -1), Vector2i(0, 0)],
		},
		{
			"id": 6, "requirement": "capture",
			"title_tr": "Hisar Savunmasını Aşma", "title_en": "Breaking Bastion Defense",
			"task_tr": "Yeşim Hisarı komşu Kök'e +1 direnç (toplam 3) veriyor. Kıran (✕, 2 baskı) taşını (0,-1)'e getirerek +1 Kök ile 3 baskıya ulaşıp ele geçir!",
			"task_en": "The Jade Bastion grants +1 resistance (total 3) to its Root. Move your Breaker (✕, pressure 2) to (0,-1) to reach 3 pressure!",
			"highlights": [Vector2i(0, -1), Vector2i(0, 0)],
		},
		{
			"id": 7, "requirement": "move_to", "target_coord": Vector2i(0, -2),
			"title_tr": "Bağlantı Ağı & Düğüm", "title_en": "Connection Network & Nexus",
			"task_tr": "Taşlar başlangıç bölgesine bağlıysa aktiftir. Düğüm (◎) aradaki 1 boş hücre üzerinden bağ kurar. (1,-2) Kökünü (0,-2)'ye getirerek ağı merkezle bağla!",
			"task_en": "Pieces linked to your deploy zone are active. Move the Root at (1,-2) to (0,-2) to activate the forward line!",
			"highlights": [Vector2i(0, -2)],
		},
		{
			"id": 8, "requirement": "capture",
			"title_tr": "Formasyonlar (Halka)", "title_en": "Formations (Ring)",
			"task_tr": "Bir rakibin 6 komşusunu tamamen çevirmek (Halka) direnci yok sayar. Boş kalan (0,-1) hücresine Kök'ünü koyup ortadaki Hisar'ı ele geçir!",
			"task_en": "Surrounding all 6 neighbors (Ring) ignores resistance. Move your Root into (0,-1) to complete the Ring and capture the center Bastion!",
			"highlights": [Vector2i(0, -1), Vector2i(0, 0)],
		},
		{
			"id": 9, "requirement": "deploy_reserve",
			"title_tr": "Öz Ekonomisi & Rezerv", "title_en": "Essence Economy & Reserve",
			"task_tr": "Sol panelden bir Rezerv taşına tıkla ve 1 Öz harcayarak kendi başlangıç bölgendeki boş bir hücreye yerleştir.",
			"task_en": "Click a Reserve piece in the left panel and spend 1 Essence to deploy it into your deploy zone.",
			"highlights": [Vector2i(0, -4), Vector2i(1, -4)],
		},
		{
			"id": 10, "requirement": "transform",
			"title_tr": "Eviren ile Taş Dönüşümü", "title_en": "Shaper Transformation",
			"task_tr": "Aktif üçgen içindeki (1,-3) Kök taşını seç; sol panelde açılan Eviren Dönüşümü ile 2 Öz harcayarak yeni bir taşa dönüştür!",
			"task_en": "Select the Root at (1,-3) inside your active Shaper triangle, then transform it in the left panel for 2 Essence!",
			"highlights": [Vector2i(1, -3)],
		},
		{
			"id": 11, "requirement": "win_or_seal",
			"title_tr": "Zafer Koşulları (Mühür / Birleşim / Tasfiye)", "title_en": "Victory Conditions",
			"task_tr": "4. Mühür olan (0,-1) hücresine aktif ağındaki Kök'ü yerleştirerek Mühür Zaferi sayacını başlat!",
			"task_en": "Move your active Root onto the 4th Seal at (0,-1) to arm the Seal Victory counter!",
			"highlights": [Vector2i(0, -1)],
		},
		{
			"id": 12, "requirement": "info",
			"title_tr": "Örnek Karşılaşma (AI)", "title_en": "Guided Practice Match (AI)",
			"task_tr": "Tebrikler! Hazır dengeli açılışla Yapay Zekâya karşı gerçek bir maç oynayabilir veya → tuşuyla eğitimi tamamlayabilirsin.",
			"task_en": "Congratulations! Play a live practice match against AI or press → to complete the tutorial.",
			"highlights": [],
		},
	]


static func build_lesson_state(idx: int) -> GameState:
	if idx == 11:
		var live := RuleEngine.create_standard_game("crimson")
		RuleEngine.apply_deployment_preset_for_both(live, "balanced", "balanced")
		live.active_player = "crimson"
		return live

	var st := RuleEngine.create_standard_game("crimson")
	st.phase = GameState.Phase.BATTLE
	st.active_player = "crimson"
	st.deployment_counts = {"crimson": 7, "jade": 7}
	st.essence = {"crimson": 4, "jade": 3}

	match idx:
		0, 1, 2:
			_place(st, "crimson_root_01", Vector2i(0, -3))
			_place(st, "crimson_root_02", Vector2i(1, -4))
			_place(st, "jade_root_01", Vector2i(0, 3))
		3:
			_place(st, "crimson_raider_01", Vector2i(0, -2))
			_place(st, "crimson_root_01", Vector2i(1, -4))
			_place(st, "jade_root_01", Vector2i(0, 3))
		4:
			_place(st, "crimson_root_01", Vector2i(0, -4))
			_place(st, "crimson_root_02", Vector2i(-1, 0))
			_place(st, "crimson_root_03", Vector2i(1, -2))
			_place(st, "jade_root_01", Vector2i(0, 0))
			_place(st, "jade_root_02", Vector2i(0, 4))
		5:
			_place(st, "crimson_root_01", Vector2i(-1, 0))
			_place(st, "crimson_breaker_01", Vector2i(1, -2))
			_place(st, "jade_root_01", Vector2i(0, 0))
			_place(st, "jade_bastion_01", Vector2i(0, 1))
			_place(st, "jade_root_02", Vector2i(0, 4))
		6:
			_place(st, "crimson_root_01", Vector2i(0, -3))
			_place(st, "crimson_root_02", Vector2i(1, -2))
			_place(st, "crimson_nexus_01", Vector2i(0, -1))
			_place(st, "jade_root_01", Vector2i(0, 4))
		7:
			_place(st, "crimson_root_01", Vector2i(1, 0))
			_place(st, "crimson_root_02", Vector2i(1, -1))
			_place(st, "crimson_root_03", Vector2i(-1, 0))
			_place(st, "crimson_root_04", Vector2i(-1, 1))
			_place(st, "crimson_bastion_01", Vector2i(0, 1))
			_place(st, "crimson_root_05", Vector2i(0, -2))
			_place(st, "jade_bastion_01", Vector2i(0, 0))
			_place(st, "jade_bastion_02", Vector2i(1, 1))
			_place(st, "jade_root_01", Vector2i(0, 4))
		8:
			_place(st, "crimson_root_01", Vector2i(2, -3))
			_place(st, "jade_root_01", Vector2i(0, 3))
		9:
			_place(st, "crimson_root_01", Vector2i(0, -3))
			_place(st, "crimson_root_02", Vector2i(1, -3))
			_place(st, "crimson_shaper_01", Vector2i(1, -4))
			_place(st, "jade_root_01", Vector2i(0, 4))
		10:
			_place(st, "crimson_root_01", Vector2i(0, -3))
			_place(st, "crimson_root_02", Vector2i(0, -2))
			_place(st, "crimson_root_03", Vector2i(1, -2))
			_place(st, "crimson_root_04", Vector2i(1, -1))
			_place(st, "crimson_bastion_01", Vector2i(1, 0))
			_place(st, "crimson_raider_01", Vector2i(0, 1))
			_place(st, "jade_root_01", Vector2i(0, 4))

	NetworkGraph.recompute_all(st)
	st.last_state_hash = st.compute_state_hash()
	return st


static func _place(state: GameState, pid: String, coord: Vector2i) -> void:
	if not state.pieces.has(pid):
		return
	state.pieces[pid]["zone"] = "board"
	state.pieces[pid]["coord"] = coord
	state.board_map[coord] = pid
