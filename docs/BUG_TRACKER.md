# VAREK — Hata Takip Listesi (Bug Tracker — Güncel)

| ID | Öncelik | Bileşen | Özet | Durum |
|---|---|---|---|---|
| BUG-001 | P0 | `rules/` / `match_screen.gd` | Taşlara tıklayınca hareket ettirilemiyor | FIXED (PASS — 123/123 Godot testi) |
| BUG-002 | P0 | `board_input_controller.gd` | Boş hücreye tıklayınca hayalet hareket göstergeleri çıkıyor | FIXED (PASS) |
| BUG-003 | P0 | `hex_board_view.gd` / `board_input_controller.gd` | Exact hex-hit, ESC/sağ tık iptal, Hamle Onayı ayarı ve durum makinesi eksikti | FIXED (PASS) |
| BUG-004 | P0 | `server/` / `network_client.gd` / `online_lobby.gd` | Arkadaşlarla Oyna & Online Multiplayer (Fastify + WS + Drizzle/Neon) eksikti | FIXED (PASS — 2 canlı WS istemcili sunucu testi 4/4 PASS) |
| BUG-005 | P0 | `main_menu.gd` | Çalışmayan menü butonları | FIXED (PASS — 14/14 buton gerçek sistemlere bağlı) |
| BUG-006 | P1 | `main_menu.gd` / `varek_constellation.gd` / `match_screen.gd` | Ana menü ve oyun ekranı referans görsele uygun değildi | FIXED (PASS — ekran görüntüsü ile doğrulandı) |
| BUG-007 | P1 | `tutorial_catalog.gd` / `varek_ai.gd` / `puzzle_catalog.gd` / `audio_manager.gd` / `settings_manager.gd` | 12 bölümlük eğitim, 8 seviyeli YZ, bulmacalar, prosedürel SFX, kalıcı ayarlar ve F3 Debug Overlay eksikti | FIXED (PASS) |
| ENV-001 | P2 | Ortam | Sistem PATH'inde `git` ve `docker` kurulu değil | BLOCKED (Kullanıcı Kurulumu Gerekli) |
| ENV-002 | P1 | Veritabanı | Neon PostgreSQL `DATABASE_URL` henüz `.env` içine girilmedi | BLOCKED (Kullanıcı Bağlantı Bilgisi Gerekli) |
