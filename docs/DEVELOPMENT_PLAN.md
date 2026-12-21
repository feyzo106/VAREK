# VAREK — Geliştirme Planı (Development Plan)

Her aşama, çalışan ve otomatik testlerle doğrulanmış bir sürüm üretir. Bir aşamanın temel hedefleri çalışmadan sonraki aşamaya geçilmez.

## Aşama 1 — Foundation (Mevcut Aşama)
- Monorepo klasör yapısı, kök yapılandırma ve tam dokümantasyon seti.
- Makine-okunabilir kurallar (`shared/ruleset/v1.0.0.json`), JSON şemaları ve başlangıç test vektörleri.
- Godot 4 (Compatibility Renderer, 2D) kurulumu, `LocalizationManager` (`tr`/`en`) ve `ThemeManager` (Obsidian Dark).
- 6 taş türü için merkezi `PieceDefinition` Resource sistemi + özgün vektör SVG sembolleri.
- 61 hücreli Axial Hex `HexCoord` / `BoardModel` / `HexBoardView` (özel bölgeler, koordinatlar, hover, seçim, yakınlaştırma, döndürme, renk körlüğü).
- Obsidian Dark ana menü (14 menü öğesi, profil/durum üst barı, yavaş altıgen arka plan).
- Başsız (headless) otomatik Godot test çalıştırıcısı.

## Aşama 2 — Core Gameplay
- `GameState` ve `RuleEngine` temel motoru.
- Deployment Phase (7 taş yerleştirme, min. 2 Kök, 5 hazır açılış şablonu).
- 6 taş türünün hareket doğrulaması (Akın 2-hücre yön değiştirmeli boş yol dahil).
- Baskı/direnç hesaplama, Hisar +1 birikmeyen savunma, eş zamanlı zincirlemesiz ele geçirme.
- Yerel 2 oyunculu oynanabilir maç ekranı (Sol / Orta / Sağ / Alt paneller).

## Aşama 3 — Advanced Rules
- BFS/DFS aktif bağlantı ağı, Düğüm uzak bağlantısı, Hat/Üçgen/Halka formasyonları.
- Öz ekonomisi (başlangıç 3, maks. 6, +1 ele geçirme), rezerv yerleştirme, esir kurtarma ve kalıcı yok etme.
- Eviren dönüşümü ve sahiplik sınırları.
- Mühür, Birleşim, Tasfiye zaferleri ve tüm beraberlik kuralları (`state_hash` 3-tekrar, ardışık 2 pas, 40-tur ilerlemesizlik).
- `shared/test_vectors/` genişletilmiş determinizm testleri.

## Aşama 4 — Backend
- Node.js + TypeScript + Fastify sunucu kurulumu.
- Drizzle ORM + Neon PostgreSQL SSL bağlantısı ve 13 tabloluk migration seti.
- Argon2id şifre hashleme, Access + Refresh Token rotation, rate limiting, giriş doğrulama.
- TypeScript deterministik kural motoru ve Godot ile ortak test vektörü eşitliği.

## Aşama 5 — Online Multiplayer
- WebSocket sunucusu, heartbeat, ping/latency, 120 sn yeniden bağlanma ve tam resync.
- Arkadaş sistemi (arama, istek, engelleme, çevrimiçi/oyunda durumu, davet).
- 6 karakterli güvenli oda kodlarıyla Özel Oda, şifre, hazır olma, saat/kural seçimi, seyirci, rövanş.
- Sunucu yetkili hamle doğrulama, `requestId` tekilleştirme ve `expectedVersion` kontrolü.

## Aşama 6 — AI
- 8 zorluk seviyesi (Novice → Ascendant).
- Minimax + Alpha-Beta → Iterative Deepening, Transposition Table, Zobrist Hashing, MCTS.
- Çok iş parçacıklı (non-blocking) Godot AI çalıştırıcısı ve çevrimdışı tam oyun.

## Aşama 7 — Competitive Features
- Matchmaking, sunucu taraflı ELO (1000 başlangıç, 9 lig, çift güncelleme koruması).
- Liderlik tablosu, oyuncu profili, maç geçmişi, adım adım replay sistemi.

## Aşama 8 — Polish
- Hedeflenen sürelerde (120–800 ms) akıcı görsel geri bildirimler.
- Minimalist ses paketi (Master/Music/SFX/UI mikseri).
- 11 bölümlük etkileşimli Eğitim ve JSON/Resource Bulmaca sistemi.
- Tam TR/EN kontrolü, erişilebilirlik ve performans optimizasyonu.

## Aşama 9 — Release
- Uçtan uca otomatik testler ve güvenlik denetimi.
- Windows 10/11 export, Docker image doğrulaması, üretim dağıtım rehberi ve son dokümantasyon.
