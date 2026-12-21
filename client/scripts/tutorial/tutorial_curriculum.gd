class_name TutorialCurriculum
extends RefCounted

## Data-driven 4-Category, 29-Lesson Interactive VAREK Tutorial Curriculum (Sections 2-19).
## Every lesson uses multi-step Show -> Explain -> Do -> Result -> Why -> Practice Alone flow
## and runs directly on RuleEngine (zero fake rules). Every interactive step has 3-level hints
## and constructive failure explanations.

const CATEGORIES: Array[Dictionary] = [
	{
		"id": "basic",
		"title_tr": "I. Temel Eğitim",
		"title_en": "I. Core Basics",
		"desc_tr": "İlk kez oynayanlar için sıfırdan VAREK: tahta, seçim, hareket, sıra, baskı ve savunma.",
		"desc_en": "VAREK from scratch: board, selection, movement, turns, pressure, and defense.",
	},
	{
		"id": "pieces",
		"title_tr": "II. Taş Akademisi",
		"title_en": "II. Piece Academy",
		"desc_tr": "6 taşın her birinin rolü, sinerjisi, zayıf yönü ve uygulamalı görevleri.",
		"desc_en": "Dedicated deep dives and hands-on drills for all 6 unique VAREK pieces.",
	},
	{
		"id": "strategy",
		"title_tr": "III. Strateji Akademisi",
		"title_en": "III. Strategy Academy",
		"desc_tr": "Bağlantı ağı, Öz ekonomisi, esirler, formasyonlar, dönüşüm ve 3 zafer yolu.",
		"desc_en": "Active networks, Essence economy, captives, formations, transformation, and all 3 victory paths.",
	},
	{
		"id": "practice",
		"title_tr": "IV. Uygulamalı Eğitim",
		"title_en": "IV. Applied Mastery",
		"desc_tr": "Rehberli ilk tam maç, saldırı/savunma/bağlantı senaryoları ve deneme maçı.",
		"desc_en": "Guided full match, tactical attack/defense/network drills, and unassisted match.",
	},
]


static func get_all_lessons() -> Array[Dictionary]:
	return [
		# ==================== I. TEMEL EĞİTİM (6 DERS) ====================
		{
			"id": "basic_01_what_is_varek", "category": "basic",
			"title_tr": "1. VAREK Nedir?", "title_en": "1. What is VAREK?",
			"summary_tr": "Oyunun felsefesi: Hareket et, birlikte saldır, bağlantı kur.",
			"steps": [
				{
					"id": "b1_s1", "req": "acknowledge",
					"prompt_tr": "VAREK, iki oyuncunun taşlarını hareket ettirerek rakibini kuşattığı, bağlantılar kurduğu ve önemli bölgeleri kontrol ettiği bir strateji oyunudur.\n\nBu oyunda tek başına güçlü bir taş yeterli değildir. Taşlarını birlikte kullanarak üstünlük kurmalısın.",
					"hint1_tr": "Devam etmek için aşağıdaki 'Anladım — Devam' butonuna bas.",
					"spotlight": [Vector2i(0, 0), Vector2i(1, 0), Vector2i(-1, 0)],
				},
				{
					"id": "b1_s2", "req": "acknowledge",
					"prompt_tr": "VAREK'te 3 temel davranış vardır:\n1) HAREKET ET — Taşlarını boş altıgenlere kaydır.\n2) BİRLİKTE SALDIR — En az 2 taşla rakibe komşu olup baskı kur.\n3) BAĞLANTI KUR — Taşlarını başlangıç bölgene bağlı bir ağda tut.",
					"hint1_tr": "Temel mantığı anladıysan 'Eğitimi Tamamla' butonuna bas.",
					"spotlight": [Vector2i(0, -3), Vector2i(0, -2), Vector2i(0, -1), Vector2i(0, 0)],
				},
			],
		},
		{
			"id": "basic_02_board_zones", "category": "basic",
			"title_tr": "2. Tahtayı Tanıma", "title_en": "2. Knowing the Board",
			"summary_tr": "61 hücreli altıgen tahtanın 5 özel bölgesini tıklayarak keşfet.",
			"steps": [
				{
					"id": "b2_s1", "req": "click_coord", "target": Vector2i(0, -3),
					"prompt_tr": "Burası SENİN BAŞLANGIÇ BÖLGEN (üstteki Kızıl 11 hücre). Yeni taşlarını bu bölgeye yerleştirirsin. İşaretli (0,-3) hücresine tıkla.",
					"fail_tr": "Kızıl başlangıç bölgesindeki vurgulanan (0,-3) hücresine tıklamalısın.",
					"hint1_tr": "Üst kısımdaki altın çerçeveli (0,-3) hücresine sol tıkla.",
					"spotlight": [Vector2i(0, -4), Vector2i(1, -4), Vector2i(2, -4), Vector2i(0, -3), Vector2i(1, -3)],
					"highlight": [Vector2i(0, -3)],
				},
				{
					"id": "b2_s2", "req": "click_coord", "target": Vector2i(0, 0),
					"prompt_tr": "Harika! Şimdi tahtanın kalbine bak: (0,0) MERKEZ HÜCRESİ. Altın sembollü Merkez hücresine tıkla.",
					"fail_tr": "Tahtanın tam ortasındaki altın Merkez (0,0) hücresine tıkla.",
					"hint1_tr": "Tam ortadaki parlak altın daireli (0,0) hücresine tıkla.",
					"spotlight": [Vector2i(0, 0)],
					"highlight": [Vector2i(0, 0)],
				},
				{
					"id": "b2_s3", "req": "click_coord", "target": Vector2i(0, -1),
					"prompt_tr": "Merkezin etrafındaki 6 elmaslı hücre MÜHÜRLER'dir. Oyunda bunlardan 4'ünü aktif ağınla kontrol ederek Mühür Zaferi kazanabilirsin. (0,-1) Mührüne tıkla.",
					"fail_tr": "Merkezin hemen üstündeki (0,-1) Mühür hücresine tıkla.",
					"hint1_tr": "(0,0)'ın hemen üstündeki elmaslı (0,-1) hücresine tıkla.",
					"spotlight": [Vector2i(1, 0), Vector2i(1, -1), Vector2i(0, -1), Vector2i(-1, 0), Vector2i(-1, 1), Vector2i(0, 1)],
					"highlight": [Vector2i(0, -1)],
				},
				{
					"id": "b2_s4", "req": "click_coord", "target": Vector2i(4, 0),
					"prompt_tr": "Son olarak: Dış kenarlardaki halkalı 6 hücre DIŞ KÖŞELER'dir. Merkezden 4 dış köşeye aktif ağ ulaştırmak Birleşim Zaferi getirir. Sağdaki (4,0) köşesine tıkla!",
					"fail_tr": "En sağ uçtaki halkalı (4,0) dış köşesine tıkla.",
					"hint1_tr": "Tahtanın en sağ köşesindeki (4,0) hücresine tıkla.",
					"spotlight": [Vector2i(4, 0), Vector2i(4, -4), Vector2i(0, -4), Vector2i(-4, 0), Vector2i(-4, 4), Vector2i(0, 4)],
					"highlight": [Vector2i(4, 0)],
				},
			],
		},
		{
			"id": "basic_03_first_move", "category": "basic",
			"title_tr": "3. İlk Taşını Hareket Ettir", "title_en": "3. Move Your First Piece",
			"summary_tr": "Tek bir Kök taşıyla seçme, hareket etme ve bağımsız uygulama.",
			"steps": [
				{
					"id": "b3_s1", "req": "select_coord", "target": Vector2i(0, -2),
					"prompt_tr": "Bu senin Kök (●) taşın. Seçmek için üzerine sol tıkla. Altın halka açılacak ve gidebileceğin hücreler yeşille yanacak.",
					"fail_tr": "Taşı seçmek için doğrudan (0,-2) hücresindeki Kızıl Kök taşına tıkla.",
					"hint1_tr": "(0,-2) konumundaki kırmızı daireli taşa sol tıkla.",
					"highlight": [Vector2i(0, -2)],
				},
				{
					"id": "b3_s2", "req": "move_to", "from": Vector2i(0, -2), "target": Vector2i(0, -1),
					"prompt_tr": "Yeşil hücreler taşının gidebileceği boş komşulardır. Şimdi (0,-1) hücresine tıklayarak ilk hareketini yap!",
					"fail_tr": "Kök taşı yalnızca 1 adım komşu boş hücreye gider. Vurgulanan (0,-1) hücresine tıkla.",
					"hint1_tr": "Seçili taşın hemen altındaki yeşil (0,-1) hücresine sol tıkla.",
					"highlight": [Vector2i(0, -1)],
					"arrow": [Vector2i(0, -2), Vector2i(0, -1)],
				},
				{
					"id": "b3_s3", "req": "any_move",
					"prompt_tr": "Harika! Şimdi yardım almadan Kök taşını seçip istediğin herhangi bir komşu boş hücreye kendin taşı.",
					"fail_tr": "Önce Kök taşına tıkla, sonra açılan yeşil hücrelerden birini seç.",
					"hint1_tr": "Taşına tıkla ve etrafındaki yeşil hücrelerden birine sol tıkla.",
				},
			],
		},
		{
			"id": "basic_04_turn_order", "category": "basic",
			"title_tr": "4. Hamle Sırası", "title_en": "4. Turn Order",
			"summary_tr": "Sırayla oynama, rakip taş yasağı ve rakip yanıtını izleme.",
			"steps": [
				{
					"id": "b4_s1", "req": "any_move", "ai_reply": true,
					"prompt_tr": "VAREK sıra tabanlıdır. Yalnızca KENDİ (Kızıl) taşlarını oynatabilirsin — Yeşim taşa tıklarsan sistem seni uyarır. Şimdi (0,-2)'deki taşını bir adım ilerlet ve rakibin yanıtını izle.",
					"fail_tr": "Kendi Kızıl Kök taşını (0,-2) seçip boş bir komşu hücreye taşı.",
					"hint1_tr": "(0,-2)'deki Kızıl taşa tıkla ve (0,-1)'e götür.",
					"arrow": [Vector2i(0, -2), Vector2i(0, -1)],
				},
				{
					"id": "b4_s2", "req": "any_move",
					"prompt_tr": "Rakibin hamlesini yaptı ve sıra tekrar SANA geçti! Alt çubuktaki sıra göstergesini kontrol et ve bir hamle daha yap.",
					"fail_tr": "Kendi Kızıl taşına tıklayıp geçerli bir yeşil hücreye hareket ettir.",
					"hint1_tr": "Kızıl taşını seç ve boş bir komşusuna tıkla.",
				},
			],
		},
		{
			"id": "basic_05_pressure_capture", "category": "basic",
			"title_tr": "5. Baskı ve Taş Ele Geçirme", "title_en": "5. Pressure & Capture",
			"summary_tr": "En az 2 taşla kuşatma, baskı >= direnç görsel hesabı ve bağımsız uygulama.",
			"steps": [
				{
					"id": "b5_s1", "req": "capture",
					"prompt_tr": "VAREK'te rakibin üstüne çıkamazsın; bunun yerine en az 2 dost taşla ona KOMŞU olarak baskı kurarsın!\n(-1,0) Kök'ün zaten rakibin yanında (1 baskı). (1,-2)'deki ikinci Kök'ü (0,-1)'e getir: 1 + 1 = 2 Baskı >= 2 Direnç!",
					"fail_tr": "Rakibi ele geçirmek için (1,-2)'deki Kök'ü (0,0)'daki rakibin hemen üstündeki (0,-1) hücresine getir.",
					"hint1_tr": "(1,-2) Kök taşını seç ve (0,-1) hücresine tıkla.",
					"highlight": [Vector2i(1, -2), Vector2i(0, -1)],
					"arrow": [Vector2i(1, -2), Vector2i(0, -1)],
					"pressure_lines": [[Vector2i(-1, 0), Vector2i(0, 0)], [Vector2i(0, -1), Vector2i(0, 0)]],
					"math_card": "Kök (1) + Kök (1) = Toplam Baskı 2  |  Rakip Direnci: 2  →  ELE GEÇİRİLİR (+1 Öz)!",
				},
				{
					"id": "b5_s2", "req": "capture", "reload_sub": "b5_solo",
					"prompt_tr": "Başarılı! Rakip esir havuzuna gitti ve +1 Öz kazandın. Şimdi yardım oku olmadan (1,1)'deki Yeşim Kökünü iki Kök'ünle kendin ele geçir!",
					"fail_tr": "Tek taş yetmez; ikinci Kök taşını (1,1)'e komşu bir boş hücreye getirerek 2 baskıya ulaş.",
					"hint1_tr": "(2,-1)'deki Kök'ü (2,0)'a veya (1,0)'a getirerek (0,1)'deki dostunla çift baskı kur.",
					"arrow": [Vector2i(2, -1), Vector2i(2, 0)],
				},
			],
		},
		{
			"id": "basic_06_defense_bastion", "category": "basic",
			"title_tr": "6. Savunma ve Direnç (Hisar)", "title_en": "6. Defense & Resistance",
			"summary_tr": "Hisar +1 direnç korumasını gör ve güçlü baskıyla savunmayı kır.",
			"steps": [
				{
					"id": "b6_s1", "req": "move_to", "from": Vector2i(0, -2), "target": Vector2i(0, -1),
					"prompt_tr": "(0,0)'daki Yeşim Kök'ün yanında bir Hisar (◈) var — ona +1 direnç verip toplam direnci 3 yapıyor! Önce (0,-2) Kök'ünü (0,-1)'e getirip 2 baskının neden YETMEDİĞİNİ gör.",
					"fail_tr": "(0,-2)'deki Kök taşını (0,-1)'e götürerek 2'ye karşı 3 direnç durumunu test et.",
					"hint1_tr": "(0,-2) Kök taşını (0,-1) hücresine hareket ettir.",
					"arrow": [Vector2i(0, -2), Vector2i(0, -1)],
					"math_card": "2 Kök Baskısı = 2  <  Kök (2) + Hisar Bonusu (+1) = 3 Direnç  →  KORUNDU!",
				},
				{
					"id": "b6_s2", "req": "capture", "keep_turn": true,
					"prompt_tr": "Gördün mü? Toplam baskı 2, direnç 3 olduğu için taş alınamadı! Şimdi (2,-1)'deki Kıran (✕, 2 baskı) taşını (1,-1)'e getirip 4 baskı ile Hisar savunmasını kır!",
					"fail_tr": "(2,-1)'deki Kıran taşını (0,0)'a komşu olan (1,-1) hücresine getir.",
					"hint1_tr": "(2,-1) hücresindeki çarpı sembollü Kıran taşını (1,-1)'e taşı.",
					"arrow": [Vector2i(2, -1), Vector2i(1, -1)],
					"pressure_lines": [[Vector2i(-1, 0), Vector2i(0, 0)], [Vector2i(0, -1), Vector2i(0, 0)], [Vector2i(1, -1), Vector2i(0, 0)]],
					"math_card": "Kök (1) + Kök (1) + Kıran (2) = 4 Baskı >= 3 Direnç  →  SAVUNMA KIRILDI!",
				},
			],
		},

		# ==================== II. TAŞ AKADEMİSİ (6 DERS) ====================
		{
			"id": "piece_01_root", "category": "pieces",
			"title_tr": "Kök (●) Akademisi", "title_en": "Root (●) Academy",
			"summary_tr": "Temel bağlantı ve kuşatma taşı | Hareket 1, Baskı 1, Direnç 2.",
			"piece_brief": "NE İŞE YARAR: Ağının omurgasıdır ve Eviren ile dönüşebilir.\nSİNERJİ: Hisar korumasıyla kırılmaz hat kurar, Kıran'a destek verir.\nZAYIF YÖN: 2 dirençle tek başına savunmasızdır.",
			"steps": [
				{
					"id": "p1_s1", "req": "capture",
					"prompt_tr": "Görev 1 (Ortak Saldırı): İki Kök'ünle (0,0)'daki rakip Kök'ü ele geçir. (1,-2)'deki Kök'ü (0,-1)'e taşı.",
					"fail_tr": "(1,-2) Kök taşını (0,-1)'e getirerek (-1,0) Kök'üyle çift baskı kur.",
					"hint1_tr": "(1,-2) -> (0,-1) hamlesiyle rakibi kuşat.",
					"arrow": [Vector2i(1, -2), Vector2i(0, -1)],
				},
				{
					"id": "p1_s2", "req": "move_to", "from": Vector2i(1, -2), "target": Vector2i(0, -2), "reload_sub": "p1_net",
					"prompt_tr": "Görev 2 (Bağlantı Omurgası): (0,-3) başlangıç taşını (0,-1)'deki mühür taşına bağlamak için (1,-2) Kök'ünü aradaki (0,-2) hücresine yerleştir!",
					"fail_tr": "(1,-2) Kök'ünü (0,-2)'ye getirerek 3 Kök'ü tek aktif zincirde birleştir.",
					"hint1_tr": "(1,-2)'deki Kök taşını seçip (0,-2)'ye tıkla.",
					"arrow": [Vector2i(1, -2), Vector2i(0, -2)],
				},
			],
		},
		{
			"id": "piece_02_bastion", "category": "pieces",
			"title_tr": "Hisar (◈) Akademisi", "title_en": "Bastion (◈) Academy",
			"summary_tr": "Savunma uzmanı | Direnç 3, komşu dostlara +1 direnç (birikmez).",
			"piece_brief": "NE İŞE YARAR: 3 temel dirençle mühürleri tutar ve komşu dostlara +1 direnç verir.\nDİKKAT: İki Hisar bonusu birikmez; kendi bonusunu kendisine vermez.\nZAYIF YÖN: Yavaştır ve iki Kıran'a (4 baskı) karşı düşebilir.",
			"steps": [
				{
					"id": "p2_s1", "req": "move_to", "from": Vector2i(1, -2), "target": Vector2i(0, -1),
					"prompt_tr": "Görev 1 (Dostu Koru): (0,0)'daki Kök'ün rakip baskısı altında! (1,-2)'deki Hisar'ı (0,-1)'e çekerek ona +1 direnç ver ve koru!",
					"fail_tr": "(1,-2) Hisar taşını (0,0)'a komşu olan (0,-1) hücresine getir.",
					"hint1_tr": "Elmas sembollü Hisar'ı (1,-2) -> (0,-1) oyna.",
					"arrow": [Vector2i(1, -2), Vector2i(0, -1)],
				},
				{
					"id": "p2_s2", "req": "capture", "reload_sub": "p2_break",
					"prompt_tr": "Görev 2 (Hisar Kırma): İki Hisar birikmez (en fazla +1). (1,-2) Kıran'ını (0,-1)'e getirip 3 baskıyla korunan rakibi ele geçir!",
					"fail_tr": "(1,-2) Kıran taşını (0,-1)'e getirerek 2+1=3 baskıyla direnci aş.",
					"hint1_tr": "(1,-2) -> (0,-1) oyna.",
					"arrow": [Vector2i(1, -2), Vector2i(0, -1)],
				},
			],
		},
		{
			"id": "piece_03_raider", "category": "pieces",
			"title_tr": "Akın (➤) Akademisi", "title_en": "Raider (➤) Academy",
			"summary_tr": "Hareketlilik uzmanı | 2 boş hücre gider, yolda yön değiştirir, atlayamaz.",
			"piece_brief": "NE İŞE YARAR: Hızlı kanat kuşatması ve ani mühür baskını yapar.\nKURAL: Boş hücrelerden 2 adım gider ve dönebilir ama dolu hücreden atlayamaz.\nZAYIF YÖN: 2 dirençlidir; ileri atıldığında izole kalabilir.",
			"steps": [
				{
					"id": "p3_s1", "req": "move_to", "from": Vector2i(0, -2), "target": Vector2i(1, -1),
					"prompt_tr": "Görev 1 (2 Adım + Dönüş): (0,-2)'deki Akın (➤) taşı yön değiştirerek 2 adımda (1,-1) Mührüne ulaşabilir. Onu (1,-1)'e taşı!",
					"fail_tr": "(0,-2) Akın'ını seçip 2 adım ötedeki (1,-1) hücresine tıkla.",
					"hint1_tr": "(0,-2) -> (1,-1) yeşil hücresine tıkla.",
					"arrow": [Vector2i(0, -2), Vector2i(1, -1)],
				},
				{
					"id": "p3_s2", "req": "capture", "reload_sub": "p3_flank",
					"prompt_tr": "Görev 2 (Engelden Dolanıp Kuşat): (0,-1) dolu olduğu için düz geçemezsin, ama Akın yan boşluktan dolanıp 2 adımda (1,0)'a ulaşarak (0,0)'daki rakibi ele geçirebilir!",
					"fail_tr": "(1,-2)'deki Akın taşını boş hücreden dolandırıp (1,0)'a götür.",
					"hint1_tr": "(1,-2) Akın -> (1,0) hamlesi (1,-1) üzerinden dolanarak rakibi ele geçirir.",
					"arrow": [Vector2i(1, -2), Vector2i(1, 0)],
				},
			],
		},
		{
			"id": "piece_04_breaker", "category": "pieces",
			"title_tr": "Kıran (✕) Akademisi", "title_en": "Breaker (✕) Academy",
			"summary_tr": "Saldırı uzmanı | Baskı 2, ancak tek başına taş ele geçiremez.",
			"piece_brief": "NE İŞE YARAR: 2 baskı gücüyle Hisar'ları ve korunan hedefleri yıkar.\nALTIN KURAL: Baskısı 2 olsa bile TEK BAŞINA hiçbir taşı alamaz — mutlaka ikinci bir dost taş komşu olmalıdır!",
			"steps": [
				{
					"id": "p4_s1", "req": "capture",
					"prompt_tr": "Görev 1 (Hisar Yıkıcı): Tek Kıran yetmez ama (-1,0) Kök'ünle birleşirse 2 + 1 = 3 baskı olur! (1,-2) Kıran'ı (0,-1)'e getirip Yeşim Hisar'ını ele geçir!",
					"fail_tr": "(1,-2) Kıran taşını (0,-1)'e taşı.",
					"hint1_tr": "(1,-2) -> (0,-1) hamlesiyle 3 baskıya ulaş.",
					"arrow": [Vector2i(1, -2), Vector2i(0, -1)],
				},
				{
					"id": "p4_s2", "req": "capture", "reload_sub": "p4_double",
					"prompt_tr": "Görev 2 (Çifte Kıran): Korunan bir Hisar'ın direnci 3 + 1 = 4'tür! İkinci Kıran'ını (1,-2) -> (0,-1) getirip 2 + 2 = 4 baskıyla kır!",
					"fail_tr": "(1,-2) Kıran taşını (0,-1)'e götürerek 4 baskı kur.",
					"hint1_tr": "İki Kıran = 4 Baskı >= 4 Direnç! (1,-2) -> (0,-1).",
					"arrow": [Vector2i(1, -2), Vector2i(0, -1)],
				},
			],
		},
		{
			"id": "piece_05_nexus", "category": "pieces",
			"title_tr": "Düğüm (◎) Akademisi", "title_en": "Nexus (◎) Academy",
			"summary_tr": "Ağ uzmanı | Arası boşsa aynı doğrultuda 2 hücre uzaktan bağ kurar.",
			"piece_brief": "NE İŞE YARAR: Kopuk taş gruplarını 1 boş hücre üstünden kesikli altın hatla birleştirir.\nSINIR: Uzak bağlantı yalnızca AĞ içindir; baskı veya savunma bonusu vermez.",
			"steps": [
				{
					"id": "p5_s1", "req": "move_to", "from": Vector2i(1, -3), "target": Vector2i(0, -3),
					"prompt_tr": "Görev 1 (Uzak Köprü): (0,-1)'deki Kök'ün şu an izole! (1,-3)'teki Düğüm'ü (0,-3)'e kaydır; aradaki boş (0,-2) üzerinden kesikli altın bağlantı kurup mührü aktifleştir!",
					"fail_tr": "(1,-3)'teki Düğüm (◎) taşını (0,-3)'e taşı ki (0,-1) ile aynı doğrultuda olsun.",
					"hint1_tr": "(1,-3) Düğüm -> (0,-3) hamlesiyle (0,-1)'e 2 hücrelik köprü aç.",
					"arrow": [Vector2i(1, -3), Vector2i(0, -3)],
				},
			],
		},
		{
			"id": "piece_06_shaper", "category": "pieces",
			"title_tr": "Eviren (✧) Akademisi", "title_en": "Shaper (✧) Academy",
			"summary_tr": "Dönüşüm uzmanı | Aktif üçgendeki dost Kök'ü 2 Öz ile dönüştürür.",
			"piece_brief": "NE İŞE YARAR: Oyunun gidişatına göre Kök taşlarını Hisar, Akın, Kıran veya Düğüm'e dönüştürür.\nŞARTLAR: Aktif Üçgen formasyonu + 2 Öz + maksimum sahiplik sınırı.",
			"steps": [
				{
					"id": "p6_s1", "req": "move_to", "from": Vector2i(2, -3), "target": Vector2i(1, -3),
					"prompt_tr": "Görev 1 (Aktif Üçgen Kur): (0,-3) Kök ve (1,-4) Eviren birbirine komşu. (2,-3)'teki Kök'ü (1,-3)'e getirerek aktif Üçgeni tamamla!",
					"fail_tr": "(2,-3) Kök'ünü (1,-3)'e kaydırarak üçgen formasyonunu tamamla.",
					"hint1_tr": "(2,-3) -> (1,-3) oyna.",
					"arrow": [Vector2i(2, -3), Vector2i(1, -3)],
				},
				{
					"id": "p6_s2", "req": "transform", "keep_turn": true,
					"prompt_tr": "Görev 2 (Dönüştür): Harika, aktif üçgen hazır! Şimdi (1,-3) Kök'üne tıkla ve sol panelde açılan '✧ Eviren Dönüşümü (2 Öz)' menüsünden onu bir Kıran veya Hisar'a dönüştür!",
					"fail_tr": "(1,-3) Kök taşını seç, ardından sol paneldeki dönüşüm butonlarından birine bas.",
					"hint1_tr": "(1,-3)'e tıkla, sonra sol paneldeki Kıran (✕) butonuna bas.",
					"highlight": [Vector2i(1, -3)],
				},
			],
		},

		# ==================== III. STRATEJİ AKADEMİSİ (11 DERS) ====================
		{
			"id": "strat_01_network", "category": "strategy",
			"title_tr": "Bağlantı Ağı (Aktif vs İzole)", "title_en": "Connection Network",
			"summary_tr": "Başlangıç bölgesi bağı olmayan taşlar izoledir ve mühür açamaz.",
			"steps": [
				{
					"id": "s1_s1", "req": "move_to", "from": Vector2i(1, -2), "target": Vector2i(0, -2),
					"prompt_tr": "(0,-1)'deki mühür taşın başlangıç bölgesinden kopuk (izole). (1,-2) Kök'ünü (0,-2)'ye getirerek ağı başlangıç bölgesine bağla ve parlak altın çizgiyi gör!",
					"fail_tr": "(1,-2) Kök taşını (0,-2)'ye taşıyarak (0,-3) ile (0,-1) arasında köprü kur.",
					"hint1_tr": "(1,-2) -> (0,-2) oyna.",
					"arrow": [Vector2i(1, -2), Vector2i(0, -2)],
				},
			],
		},
		{
			"id": "strat_02_cut_network", "category": "strategy",
			"title_tr": "Rakip Bağlantıyı Kesme", "title_en": "Severing Enemy Links",
			"summary_tr": "Rakibin köprü taşını alarak ileri taşlarını izole bırak.",
			"steps": [
				{
					"id": "s2_s1", "req": "capture",
					"prompt_tr": "Yeşim'in (0,2) taşı mühürdeki (0,1) taşını aktif tutuyor! (1,0) Kök'ünü (1,1)'e getirip (-1,2) dostunla (0,2) köprü taşını ele geçir ve rakibin ağını kopar!",
					"fail_tr": "(1,0) Kök'ünü (0,2)'ye komşu olan (1,1) hücresine getir.",
					"hint1_tr": "(1,0) -> (1,1) hamlesiyle (0,2)'yi ele geçir.",
					"arrow": [Vector2i(1, 0), Vector2i(1, 1)],
				},
			],
		},
		{
			"id": "strat_03_essence", "category": "strategy",
			"title_tr": "Öz Ekonomisi & Rezerv", "title_en": "Essence Economy & Reserve",
			"summary_tr": "Başlangıç 3 Öz, maks. 6 Öz. Rezervden taş indirmek 1 Öz harcar.",
			"steps": [
				{
					"id": "s3_s1", "req": "deploy_reserve",
					"prompt_tr": "Öz, yeni taş indirmek ve özel hamleler yapmak için tek kaynağındır (pasif üretim yoktur). Sol paneldeki Rezerv'den bir taş seç ve 1 Öz harcayarak kendi başlangıç bölgene yerleştir!",
					"fail_tr": "Sol panelden bir Rezerv taş butonuna tıkla, sonra üstteki Kızıl başlangıç bölgesinde boş bir hücreye tıkla.",
					"hint1_tr": "Sol panelde '● Kök' butonuna bas, ardından (0,-4) hücresine tıkla.",
					"highlight": [Vector2i(0, -4), Vector2i(1, -4)],
				},
			],
		},
		{
			"id": "strat_04_captives", "category": "strategy",
			"title_tr": "Esir Kurtarma ve Kalıcı Yok Etme", "title_en": "Captive Rescue & Destruction",
			"summary_tr": "Esir Kök kurtarma 2 Öz (özel 3 Öz); rakip esiri kalıcı yok etme 2 Öz.",
			"steps": [
				{
					"id": "s4_s1", "req": "rescue_captive",
					"prompt_tr": "Adım 1 (Kurtar): Sol paneldeki 'Kurtarılabilir Esirler' bölümünde 1 Kök taşın var. Ona tıkla ve 2 Öz harcayarak kendi başlangıç bölgene geri getir!",
					"fail_tr": "Sol paneldeki Kurtarılabilir Esirler butonuna bas ve Kızıl başlangıç bölgendeki boş bir hücreye tıkla.",
					"hint1_tr": "Sol panelde '● (2 Öz)' butonuna bas, sonra (0,-4)'e tıkla.",
					"highlight": [Vector2i(0, -4)],
				},
				{
					"id": "s4_s2", "req": "destroy_captive", "keep_turn": true,
					"prompt_tr": "Adım 2 (Kalıcı Yok Et): Şimdi sol paneldeki 'Rakip Esirler (Yok Et)' butonuna tıklayarak 2 Öz karşılığında rakip esiri oyundan KALICI olarak sil!",
					"fail_tr": "Sol panelde '✕ ● (2 Öz)' butonuna tıkla.",
					"hint1_tr": "Sol paneldeki 'Rakip Esirler (Yok Et)' altındaki butona bas.",
				},
			],
		},
		{
			"id": "strat_05_line_formation", "category": "strategy",
			"title_tr": "Hat Formasyonu", "title_en": "Line Formation",
			"summary_tr": "Aynı doğrultuda 3 bitişik taş, uçtan 1 boş hücre öteye bağ kurar.",
			"steps": [
				{
					"id": "s5_s1", "req": "move_to", "from": Vector2i(1, -1), "target": Vector2i(0, -1),
					"prompt_tr": "(0,-3) ve (0,-2) aynı dikey hatta duruyor. (1,-1) Kök'ünü (0,-1)'e getirip 3'lü HAT FORMASYONU oluştur — böylece (0,0) boşluğu üzerinden (0,1)'deki dostuna otomatik uzak bağlantı açılacak!",
					"fail_tr": "(1,-1) Kök'ünü (0,-1)'e getirerek 3'lü hattı tamamla.",
					"hint1_tr": "(1,-1) -> (0,-1) oyna ve kesikli altın bağlantının açıldığını gör.",
					"arrow": [Vector2i(1, -1), Vector2i(0, -1)],
				},
			],
		},
		{
			"id": "strat_06_triangle_formation", "category": "strategy",
			"title_tr": "Üçgen Formasyonu", "title_en": "Triangle Formation",
			"summary_tr": "Birbirine komşu 3 dost taş aktif üçgen kurar ve Eviren'i açar.",
			"steps": [
				{
					"id": "s6_s1", "req": "move_to", "from": Vector2i(2, -3), "target": Vector2i(1, -3),
					"prompt_tr": "Üç birbirine komşu dost taş ÜÇGEN formasyonu oluşturur. (2,-3) Kök'ünü (1,-3)'e taşıyarak Eviren'le aktif üçgeni kur!",
					"fail_tr": "(2,-3) Kök taşını (1,-3)'e getir.",
					"hint1_tr": "(2,-3) -> (1,-3) oyna.",
					"arrow": [Vector2i(2, -3), Vector2i(1, -3)],
				},
			],
		},
		{
			"id": "strat_07_ring_formation", "category": "strategy",
			"title_tr": "Halka Formasyonu", "title_en": "Ring Formation",
			"summary_tr": "Bir hücrenin 6 komşusunu çevrelemek direnci tamamen yok sayar!",
			"steps": [
				{
					"id": "s7_s1", "req": "capture",
					"prompt_tr": "(0,0)'daki Yeşim Hisarı başka bir Hisarla korunuyor (4 direnç)! Ama 5 komşusu seninle dolu — (0,-2) Kök'ünü (0,-1)'e indirip 6'lı HALKA formasyonuyla direnci yok sayarak ele geçir!",
					"fail_tr": "(0,-2) Kök taşını boş kalan tek komşu (0,-1) hücresine indir.",
					"hint1_tr": "(0,-2) -> (0,-1) oyna ve Halka ele geçirmesini izle.",
					"arrow": [Vector2i(0, -2), Vector2i(0, -1)],
				},
			],
		},
		{
			"id": "strat_08_transformation", "category": "strategy",
			"title_tr": "Taş Dönüşümü & Sınırlar", "title_en": "Transformation & Caps",
			"summary_tr": "Aktif üçgende 2 Öz ile Kök'ü ihtiyaç duyduğun özel taşa dönüştür.",
			"steps": [
				{
					"id": "s8_s1", "req": "transform",
					"prompt_tr": "Taş dönüşümü yeni taş üretmez, var olan Kök'ün türünü değiştirir (2 Öz). (1,-3) Kök'ünü seç ve sol panelden Düğüm (◎) veya Kıran (✕) yap!",
					"fail_tr": "(1,-3) Kök'ünü seçip sol paneldeki Eviren Dönüşümü butonlarından birine bas.",
					"hint1_tr": "(1,-3)'e tıkla, sonra sol paneldeki dönüşüm butonuna bas.",
					"highlight": [Vector2i(1, -3)],
				},
			],
		},
		{
			"id": "strat_09_seal_victory", "category": "strategy",
			"title_tr": "Zafer 1: Mühür Zaferi", "title_en": "Victory 1: Seal Victory",
			"summary_tr": "6 mühürden 4'ünü aktif ağınla kontrol edip 2 rakip turu koru.",
			"steps": [
				{
					"id": "s9_s1", "req": "move_to", "from": Vector2i(1, -2), "target": Vector2i(0, -1),
					"prompt_tr": "3 mühür zaten aktif ağında! (1,-2) Kök'ünü 4. mühür olan (0,-1)'e getir. Rakibin 2 tur üst üste bunu bozamazsa Mühür Zaferi kazanırsın! (Strateji: Merkez üstünlüğü kurduğunda en güvenli zafer yoludur.)",
					"fail_tr": "(1,-2) Kök taşını 4. mühür olan (0,-1) hücresine taşı.",
					"hint1_tr": "(1,-2) -> (0,-1) oyna.",
					"arrow": [Vector2i(1, -2), Vector2i(0, -1)],
				},
			],
		},
		{
			"id": "strat_10_convergence_victory", "category": "strategy",
			"title_tr": "Zafer 2: Birleşim Zaferi", "title_en": "Victory 2: Convergence Victory",
			"summary_tr": "Merkezi (0,0) işgal eden aktif ağı 4 dış köşeye ulaştır ve 1 tur koru.",
			"steps": [
				{
					"id": "s10_s1", "req": "move_to", "from": Vector2i(3, 0), "target": Vector2i(4, 0),
					"prompt_tr": "Merkez (0,0) ve 3 dış köşe ((0,-4), (4,-4), (-4,0)) aktif ağında bağlı! (3,0) Kök'ünü 4. dış köşe (4,0)'a ilerletip Birleşim Zaferi sayacını başlat! (Strateji: Geniş tahta kontrolü kurduğunda rakibi tek hamlede çaresiz bırakır.)",
					"fail_tr": "(3,0) taşını hemen sağındaki (4,0) dış köşesine ilerlet.",
					"hint1_tr": "(3,0) -> (4,0) oyna.",
					"arrow": [Vector2i(3, 0), Vector2i(4, 0)],
				},
			],
		},
		{
			"id": "strat_11_elimination_victory", "category": "strategy",
			"title_tr": "Zafer 3: Tasfiye Zaferi", "title_en": "Victory 3: Elimination Victory",
			"summary_tr": "Rakibin toplam kalan taşını (tahta+rezerv+esir) 4 veya altına indir.",
			"steps": [
				{
					"id": "s11_s1", "req": "win",
					"prompt_tr": "Rakibin şu an tam 5 taşı kaldı (1'i senin esir havuzunda). Sol paneldeki 'Rakip Esirler (Yok Et)' butonuna basıp 2 Öz harcayarak rakibi 4 taşa düşür ve ANINDA Tasfiye Zaferi kazan!",
					"fail_tr": "Sol paneldeki 'Rakip Esirler (Yok Et)' butonuna tıklayarak rakip esiri kalıcı yok et.",
					"hint1_tr": "Sol panelde '✕' ile başlayan Rakip Esir yok etme butonuna bas.",
				},
			],
		},

		# ==================== IV. UYGULAMALI EĞİTİM (6 DERS) ====================
		{
			"id": "prac_01_guided_match", "category": "practice",
			"title_tr": "Rehberli İlk Tam Maç", "title_en": "Guided First Match",
			"summary_tr": "Ayarlanabilir yardım yoğunluğuyla (4 seviye) gerçek VAREK maçı oyna.",
			"is_guided_match": true,
			"ai_level": 1,
			"steps": [
				{
					"id": "pr1_s1", "req": "play_match",
					"prompt_tr": "Gerçek kurallarla rehberli ilk maçın! Üstteki menüden rehberlik yoğunluğunu seçebilirsin. Kararları sen ver — rehber yalnızca tehditleri, fırsatları ve kural hatırlatmalarını gösterir.",
					"hint1_tr": "Önce başlangıç taşlarını yerleştir (veya sol panelden hazır dizilim seç), ardından mühürlere ilerle!",
				},
			],
		},
		{
			"id": "prac_02_attack", "category": "practice",
			"title_tr": "Saldırı Senaryosu", "title_en": "Attack Drill",
			"summary_tr": "Kanat manevrasıyla rakip savunmasını yar ve taş ele geçir.",
			"steps": [
				{
					"id": "pr2_s1", "req": "capture",
					"prompt_tr": "Saldırı Görevi: Akın'ını kullanarak engelin etrafından dolaş ve (0,0)'daki rakip taşı tek hamlede ele geçir!",
					"fail_tr": "(1,-2) Akın'ını (1,0)'a getirerek çift baskı oluştur.",
					"hint1_tr": "(1,-2) -> (1,0) hamlesi rakip Kök'ü ele geçirir.",
					"arrow": [Vector2i(1, -2), Vector2i(1, 0)],
				},
			],
		},
		{
			"id": "prac_03_defense", "category": "practice",
			"title_tr": "Savunma Senaryosu", "title_en": "Defense Drill",
			"summary_tr": "Tehdit altındaki mühür savunucunu Hisar ile koru.",
			"steps": [
				{
					"id": "pr3_s1", "req": "move_to", "from": Vector2i(1, -2), "target": Vector2i(0, -1),
					"prompt_tr": "Savunma Görevi: Merkezdeki (0,0) taşın rakip tehdit altında! Hisar'ını (0,-1)'e getirip +1 dirençle kurtar.",
					"fail_tr": "(1,-2) Hisar taşını (0,-1)'e taşı.",
					"hint1_tr": "(1,-2) -> (0,-1) oyna.",
					"arrow": [Vector2i(1, -2), Vector2i(0, -1)],
				},
			],
		},
		{
			"id": "prac_04_network", "category": "practice",
			"title_tr": "Bağlantı Kurma Senaryosu", "title_en": "Network Repair Drill",
			"summary_tr": "Kopmuş mühür ağını Düğüm ile tek hamlede onar.",
			"steps": [
				{
					"id": "pr4_s1", "req": "move_to", "from": Vector2i(1, -3), "target": Vector2i(0, -3),
					"prompt_tr": "Bağlantı Görevi: (0,-1)'deki mühür taşın izole kaldı. (1,-3) Düğüm'ünü (0,-3)'e kaydırıp uzak bağlantıyla mührü aktifleştir!",
					"fail_tr": "(1,-3) Düğüm taşını (0,-3)'e taşı.",
					"hint1_tr": "(1,-3) -> (0,-3) oyna.",
					"arrow": [Vector2i(1, -3), Vector2i(0, -3)],
				},
			],
		},
		{
			"id": "prac_05_victory_puzzle", "category": "practice",
			"title_tr": "Zafer Bulmacası", "title_en": "Victory Finisher",
			"summary_tr": "Son hamleyle Tasfiye Zaferini garantile.",
			"steps": [
				{
					"id": "pr5_s1", "req": "win",
					"prompt_tr": "Zafer Bulmacası: Rakibin 5 taşı kaldı ve 1 esiri sende. Doğru Öz hamlesiyle maçı hemen bitir!",
					"fail_tr": "Sol panelden rakip esiri 2 Öz ile kalıcı yok et.",
					"hint1_tr": "Sol panelde 'Rakip Esirler (Yok Et)' butonuna bas.",
				},
			],
		},
		{
			"id": "prac_06_solo_match", "category": "practice",
			"title_tr": "Yardımsız Deneme Maçı", "title_en": "Unassisted Trial Match",
			"summary_tr": "Öğrendiğin tüm kurallarla Apprentice YZ'ye karşı tam maç oyna.",
			"is_guided_match": true,
			"ai_level": 2,
			"default_guidance": 3,
			"steps": [
				{
					"id": "pr6_s1", "req": "play_match",
					"prompt_tr": "Yardımsız Deneme Maçı! Artık tüm VAREK temellerini biliyorsun — kendi stratejinle zafere ulaş.",
					"hint1_tr": "Dengeli bir açılış yap, aktif bağlantı ağını koru ve mühürler için baskı kur.",
				},
			],
		},
	]


static func get_lessons_by_category(cat_id: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for l: Dictionary in get_all_lessons():
		if str(l["category"]) == cat_id:
			out.append(l)
	return out


static func get_lesson_by_id(lesson_id: String) -> Dictionary:
	for l: Dictionary in get_all_lessons():
		if str(l["id"]) == lesson_id:
			return l
	return get_all_lessons()[0]


static func build_state_for_lesson(lesson_id: String, sub_key: String = "") -> GameState:
	if lesson_id == "prac_01_guided_match" or lesson_id == "prac_06_solo_match":
		var live := RuleEngine.create_standard_game("crimson")
		return live

	var st := RuleEngine.create_standard_game("crimson")
	st.phase = GameState.Phase.BATTLE
	st.active_player = "crimson"
	st.deployment_counts = {"crimson": 7, "jade": 7}
	st.essence = {"crimson": 4, "jade": 3}

	var key: String = sub_key if not sub_key.is_empty() else lesson_id
	match key:
		"basic_01_what_is_varek":
			_place(st, "crimson_root_01", Vector2i(0, -3))
			_place(st, "crimson_root_02", Vector2i(0, -2))
			_place(st, "crimson_raider_01", Vector2i(1, -2))
			_place(st, "crimson_bastion_01", Vector2i(-1, -1))
			_place(st, "jade_root_01", Vector2i(0, 3))
			_place(st, "jade_root_02", Vector2i(0, 2))
			_place(st, "jade_bastion_01", Vector2i(1, 1))
		"basic_02_board_zones":
			pass # Completely empty 61-cell board as required by Section 6!
		"basic_03_first_move":
			_place(st, "crimson_root_01", Vector2i(0, -2))
		"basic_04_turn_order":
			_place(st, "crimson_root_01", Vector2i(0, -2))
			_place(st, "jade_root_01", Vector2i(0, 2))
		"basic_05_pressure_capture", "piece_01_root":
			_place(st, "crimson_root_01", Vector2i(0, -4))
			_place(st, "crimson_root_02", Vector2i(-1, 0))
			_place(st, "crimson_root_03", Vector2i(1, -2))
			_place(st, "jade_root_01", Vector2i(0, 0))
			_place(st, "jade_root_02", Vector2i(0, 4))
		"b5_solo":
			_place(st, "crimson_root_01", Vector2i(0, 1))
			_place(st, "crimson_root_02", Vector2i(2, -1))
			_place(st, "jade_root_01", Vector2i(1, 1))
			_place(st, "jade_root_02", Vector2i(0, 4))
		"basic_06_defense_bastion":
			_place(st, "crimson_root_01", Vector2i(-1, 0))
			_place(st, "crimson_root_02", Vector2i(0, -2))
			_place(st, "crimson_breaker_01", Vector2i(2, -1))
			_place(st, "jade_root_01", Vector2i(0, 0))
			_place(st, "jade_bastion_01", Vector2i(0, 1))
			_place(st, "jade_root_02", Vector2i(0, 4))
		"p1_net":
			_place(st, "crimson_root_01", Vector2i(0, -3))
			_place(st, "crimson_root_02", Vector2i(0, -1))
			_place(st, "crimson_root_03", Vector2i(1, -2))
			_place(st, "jade_root_01", Vector2i(0, 4))
		"piece_02_bastion", "prac_03_defense":
			_place(st, "crimson_root_01", Vector2i(0, 0))
			_place(st, "crimson_bastion_01", Vector2i(1, -2))
			_place(st, "jade_root_01", Vector2i(-1, 1))
			_place(st, "jade_root_02", Vector2i(1, 0))
		"p2_break":
			_place(st, "crimson_root_01", Vector2i(-1, 0))
			_place(st, "crimson_breaker_01", Vector2i(1, -2))
			_place(st, "jade_root_01", Vector2i(0, 0))
			_place(st, "jade_bastion_01", Vector2i(0, 1))
			_place(st, "jade_bastion_02", Vector2i(1, 0))
		"piece_03_raider":
			_place(st, "crimson_raider_01", Vector2i(0, -2))
			_place(st, "crimson_root_01", Vector2i(1, -4))
			_place(st, "jade_root_01", Vector2i(0, 3))
		"p3_flank", "prac_02_attack":
			_place(st, "crimson_raider_01", Vector2i(1, -2))
			_place(st, "crimson_breaker_01", Vector2i(-1, 0)) # 2 pressure + Raider 1 = 3 breaks Bastion bonus!
			_place(st, "jade_bastion_01", Vector2i(0, -1)) # obstacle blocking straight path
			_place(st, "jade_root_01", Vector2i(0, 0))
			_place(st, "jade_root_02", Vector2i(0, 4))
		"piece_04_breaker":
			_place(st, "crimson_root_01", Vector2i(-1, 0))
			_place(st, "crimson_breaker_01", Vector2i(1, -2))
			_place(st, "jade_bastion_01", Vector2i(0, 0))
			_place(st, "jade_root_01", Vector2i(0, 4))
		"p4_double":
			_place(st, "crimson_breaker_01", Vector2i(-1, 0))
			_place(st, "crimson_breaker_02", Vector2i(1, -2))
			_place(st, "jade_bastion_01", Vector2i(0, 0))
			_place(st, "jade_bastion_02", Vector2i(0, 1))
		"piece_05_nexus", "prac_04_network":
			_place(st, "crimson_nexus_01", Vector2i(1, -3))
			_place(st, "crimson_root_01", Vector2i(0, -1))
			_place(st, "jade_root_01", Vector2i(0, 4))
		"piece_06_shaper", "strat_06_triangle_formation":
			_place(st, "crimson_root_01", Vector2i(0, -3))
			_place(st, "crimson_root_02", Vector2i(2, -3))
			_place(st, "crimson_shaper_01", Vector2i(1, -4))
			_place(st, "jade_root_01", Vector2i(0, 4))
		"strat_01_network":
			_place(st, "crimson_root_01", Vector2i(0, -3))
			_place(st, "crimson_root_02", Vector2i(1, -2))
			_place(st, "crimson_root_03", Vector2i(0, -1))
			_place(st, "jade_root_01", Vector2i(0, 4))
		"strat_02_cut_network":
			_place(st, "crimson_root_01", Vector2i(-1, 2))
			_place(st, "crimson_root_02", Vector2i(1, 0))
			_place(st, "jade_root_01", Vector2i(0, 3))
			_place(st, "jade_root_02", Vector2i(0, 2))
			_place(st, "jade_root_03", Vector2i(0, 1))
		"strat_03_essence":
			_place(st, "crimson_root_01", Vector2i(2, -3))
			_place(st, "jade_root_01", Vector2i(0, 3))
		"strat_04_captives":
			_place(st, "crimson_root_01", Vector2i(2, -3))
			_place(st, "jade_root_01", Vector2i(0, 3))
			st.pieces["crimson_root_02"]["zone"] = "captive"
			st.pieces["jade_root_02"]["zone"] = "captive"
			st.essence["crimson"] = 6
		"strat_05_line_formation":
			_place(st, "crimson_root_01", Vector2i(0, -3))
			_place(st, "crimson_root_02", Vector2i(0, -2))
			_place(st, "crimson_root_03", Vector2i(1, -1))
			_place(st, "crimson_root_04", Vector2i(0, 1))
			_place(st, "jade_root_01", Vector2i(0, 4))
		"strat_07_ring_formation":
			_place(st, "crimson_root_01", Vector2i(1, 0))
			_place(st, "crimson_root_02", Vector2i(1, -1))
			_place(st, "crimson_root_03", Vector2i(-1, 0))
			_place(st, "crimson_root_04", Vector2i(-1, 1))
			_place(st, "crimson_bastion_01", Vector2i(0, 1))
			_place(st, "crimson_root_05", Vector2i(0, -2))
			_place(st, "jade_bastion_01", Vector2i(0, 0))
			_place(st, "jade_bastion_02", Vector2i(1, 1))
			_place(st, "jade_root_01", Vector2i(0, 4))
		"strat_08_transformation":
			_place(st, "crimson_root_01", Vector2i(0, -3))
			_place(st, "crimson_root_02", Vector2i(1, -3))
			_place(st, "crimson_shaper_01", Vector2i(1, -4))
			_place(st, "jade_root_01", Vector2i(0, 4))
		"strat_09_seal_victory":
			_place(st, "crimson_root_01", Vector2i(0, -3))
			_place(st, "crimson_root_02", Vector2i(0, -2))
			_place(st, "crimson_root_03", Vector2i(1, -2))
			_place(st, "crimson_root_04", Vector2i(1, -1))
			_place(st, "crimson_bastion_01", Vector2i(1, 0))
			_place(st, "crimson_raider_01", Vector2i(0, 1))
			_place(st, "jade_root_01", Vector2i(0, 4))
		"strat_10_convergence_victory":
			# Connected active chain linking (0,-4), (4,-4), (-4,0), (0,0), and (3,0) ready to step onto (4,0)!
			_place(st, "crimson_root_01", Vector2i(0, -4))
			_place(st, "crimson_root_02", Vector2i(0, -3))
			_place(st, "crimson_nexus_01", Vector2i(0, -2)) # bridges to (0,0) and (2,-4)
			_place(st, "crimson_root_03", Vector2i(2, -4))
			_place(st, "crimson_root_04", Vector2i(3, -4))
			_place(st, "crimson_root_05", Vector2i(4, -4))
			_place(st, "crimson_bastion_01", Vector2i(0, 0))
			_place(st, "crimson_bastion_02", Vector2i(-1, 0))
			_place(st, "crimson_bastion_03", Vector2i(-2, 0))
			_place(st, "crimson_raider_01", Vector2i(-3, 0))
			_place(st, "crimson_raider_02", Vector2i(-4, 0))
			_place(st, "crimson_breaker_01", Vector2i(1, 0))
			_place(st, "crimson_breaker_02", Vector2i(2, 0))
			_place(st, "crimson_raider_03", Vector2i(3, 0))
			_place(st, "jade_root_01", Vector2i(0, 4))
		"strat_11_elimination_victory", "prac_05_victory_puzzle":
			_place(st, "crimson_root_01", Vector2i(0, -3))
			var destroyed: int = 0
			for p: Dictionary in st.pieces.values():
				if str(p["owner"]) == "jade" and destroyed < 10:
					p["zone"] = "destroyed"
					destroyed += 1
			for p: Dictionary in st.pieces.values():
				if str(p["owner"]) == "jade" and str(p["zone"]) == "reserve":
					p["zone"] = "captive"
					break
			st.essence["crimson"] = 4

	NetworkGraph.recompute_all(st)
	st.last_state_hash = st.compute_state_hash()
	return st


static func _place(st: GameState, pid: String, coord: Vector2i) -> void:
	if not st.pieces.has(pid):
		return
	st.pieces[pid]["zone"] = "board"
	st.pieces[pid]["coord"] = coord
	st.board_map[coord] = pid
