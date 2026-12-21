# VAREK — Hata Onarım Raporu (Bug Fix Report)

- **Tarih:** 2026-12-21
- **Doğrulama:** Godot 4.7.2 Headless Suite (`123/123 PASS`) + TypeScript Server Suite (`4/4 PASS`) + OpenGL Görsel Doğrulama (`3/3 PNG`)

## Düzeltilen Kritik Hatalar ve Değişen Dosyalar

1. **BUG-001 & BUG-002 & BUG-003 (P0 — Taş Seçimi, Boş Hücre Hayalet Göstergesi ve Hareket):**
   - `client/scripts/rules/game_state.gd`: Merkezi serileştirilebilir oyun durumu ve SHA-256 `compute_state_hash()`.
   - `client/scripts/rules/network_graph.gd`: BFS aktif bağlantı ağı, Düğüm uzak köprüsü ve Hat formasyonu uç köprüleri.
   - `client/scripts/rules/formation_detector.gd`: Hat, Üçgen, Halka tespiti ve Eviren dönüşüm doğrulaması.
   - `client/scripts/rules/rule_engine.gd`: Tam deterministik kural motoru (Deployment + 5 hazır dizilim, Akın 2-adım yön değiştirme, Baskı/Direnç, birikmeyen Hisar bonusu, eş zamanlı zincirlemesiz ele geçirme, Öz ekonomisi, Rezerv/Esir/Dönüşüm, Mühür/Birleşim/Tasfiye zaferleri ve beraberlikler).
   - `client/scripts/rules/board_input_controller.gd`: 12 durumlu merkezi durum makinesi ve 10 adımlı tıklama hattı; boş hücre tıklaması artık 0 hayalet hedef üretir, rakip taşı seçilemez, varsayılan tek-tıkla-seç + tek-tıkla-oyna ve isteğe bağlı Hamle Onayı desteklenir.
   - `client/scripts/board/hex_board_view.gd`: `Geometry2D.is_point_in_polygon` ile kesin altıgen tıklama doğrulaması, sağ tık ve `ESC` iptali, bloke etmeyen taş hareket/ele geçirme animasyonları ve geliştirilmiş geometrik taş sembolleri.
2. **BUG-004 (P0 — Arkadaşlarla Oyna & Online Multiplayer):**
   - `server/src/index.ts`, `server/src/game/ruleEngine.ts`, `server/src/auth/security.ts` (Argon2id), `server/src/database/schema.ts`, `server/src/database/db.ts`, `server/migrations/0001_initial_schema.sql`, `server/src/ratings/elo.ts`.
   - `client/scripts/networking/network_client.gd`, `client/scripts/ui/online_lobby.gd`, `client/scenes/lobby/online_lobby.tscn`.
3. **BUG-005 & BUG-006 (P0/P1 — Menü Yeniden Tasarımı ve 14 Buton):**
   - `client/scripts/ui/varek_constellation.gd`, `client/scripts/ui/hex_background.gd`, `client/scripts/ui/main_menu.gd`, `client/scripts/ui/match_screen.gd`.
4. **BUG-007 (P1 — Eğitim, AI, Bulmacalar, Ses, Ayarlar, F3 Debug):**
   - `client/scripts/rules/tutorial_catalog.gd` (12 etkileşimli ders), `client/scripts/rules/puzzle_catalog.gd`, `client/scripts/ai/varek_ai.gd` (8 zorluk, `WorkerThreadPool` arka plan yürütme), `client/scripts/core/audio_manager.gd`, `client/scripts/core/settings_manager.gd`, `client/scripts/core/match_session.gd`.
