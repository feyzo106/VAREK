# VAREK — Tam Proje Denetimi (Project Audit)

- **Denetim Tarihi:** 2026-12-21
- **Godot Sürümü:** Godot Engine v4.7.2-stable (`GL Compatibility`, 2D, Godot 4 API — Godot 3 API karışımı yok)
- **Node.js / npm:** Node.js `v26.15.0`, `npm.cmd 11.21.3`
- **Etkin Godot Eklentileri:** `GdPlanningAI`, `curved_lines_2d`, `godoban`, `godot_ai` (korunuyor)

## 1. İncelenen Bileşenler

| Bileşen | Durum | Bulgu |
|---|---|---|
| `client/project.godot` | OK | Godot 4.7, `gl_compatibility`, `canvas_items`/`expand`, 6 autoload aktif |
| `client/scripts/core/*` | Kısmi | `GameConfig`, `LocalizationManager`, `ThemeManager`, `SceneRouter` çalışıyor; ayar kalıcılığı (`user://settings.cfg`), ses yöneticisi ve ağ istemcisi eksik |
| `client/scripts/board/*` | Kısmi | `HexCoord` ve `BoardModel` doğru (61 hücre); `HexBoardView` yalnızca görsel önizleme yapıyor, `BoardInputController` ve kural motoru bağlantısı yok |
| `client/scripts/rules/*` | EKSİK | Klasör boş — deterministik kural motoru, durum makinesi, baskı/ele geçirme, bağlantı ağı, formasyonlar, Öz ekonomisi ve zafer/beraberlik yok |
| `client/scripts/ai/*` | EKSİK | Klasör boş — çevrimdışı YZ motoru yok |
| `client/scripts/networking/*` | EKSİK | Klasör boş — REST/WebSocket istemcisi yok |
| `client/scenes/main_menu/*` | YETERSİZ | Referans görsele uymuyor; 9 buton "Geliştirme Aşamasında" modalına gidiyor |
| `client/scenes/game/*` | YETERSİZ | Yalnızca `board_sandbox.tscn` mevcut; oynanabilir maç ekranı yok |
| `client/scenes/lobby/*`, `tutorial/*`, `settings/*`, `profile/*` | EKSİK | Klasörler boş |
| `server/*` | EKSİK | Klasörler boş — Fastify API, WebSocket sunucusu, Drizzle ORM/Neon şema ve migration dosyaları yok |
| `.env` / Neon PostgreSQL | ENGELLİ (Harici Bilgi) | `.env.example` mevcut; gerçek `DATABASE_URL` henüz kullanıcı tarafından sağlanmadı |

## 2. Tespit Edilen Hatalar ve Kök Nedenler

### BUG-001 (P0) — Taşlara tıklandığında taşlar hareket ettirilemiyor
- **Dosya:** `client/scripts/ui/board_sandbox.gd`, `client/scripts/board/hex_board_view.gd`
- **Kök Neden:** `board_sandbox.gd` yalnızca Aşama 1 geometri inceleme sahnesidir; oyun durum makinesi (`GameState`), kural motoru (`RuleEngine`) ve merkezi `BoardInputController` henüz uygulanmadığından ikinci tıklamada `execute_move()` çağrılmamaktadır.
- **Çözüm:** Merkezi `GameState`, `RuleEngine`, `NetworkGraph`, `FormationDetector`, `VictoryEvaluator` ve `BoardInputController` sınıflarını oluşturup tam oynanabilir `match_screen.tscn` sahnesine bağla.
- **Test Yöntemi:** Godot headless birim ve senaryo testleri + canlı tıklama simülasyonu.
- **Durum:** ONARIMDA

### BUG-002 (P0) — Boş hücreye tıklandığında hareket göstergeleri çıkıyor
- **Dosya:** `client/scripts/ui/board_sandbox.gd` (`_on_cell_clicked`)
- **Kök Neden:** `_on_cell_clicked` tıklanan hücrede taş veya aktif oyuncu sahipliği kontrol etmeden tüm boş komşuları `valid_move_coords` olarak işaretlemektedir.
- **Çözüm:** `BoardInputController` içinde katı 10 adımlı tıklama akışı uygula: boş hücre tıklaması (aktif hedef değilse) seçimi temizler, geçersiz gösterge üretmez.
- **Test Yöntemi:** Otomatik test (`empty cell click yields 0 legal moves and clears selection`).
- **Durum:** ONARIMDA

### BUG-003 (P0) — Hücre tıklama sınırı, ESC / sağ tık iptal ve durum makinesi eksikliği
- **Dosya:** `client/scripts/board/hex_board_view.gd`
- **Kök Neden:** Tahta dışı kenar bölgelerinde exact hex-radius doğrulaması yapılmıyor; sağ tık ve `ESC` ile seçim iptali, hamle onayı ayarı ve açık oyun durum makinesi (`DEPLOYMENT`, `SELECTING_PIECE`, `SELECTING_TARGET`, `CONFIRMING_MOVE`, `WAITING_FOR_TURN`, `AI_THINKING`, `GAME_OVER`) yok.
- **Çözüm:** Exact hex-hit testi + `BoardInputController` durum makinesi + `ESC`/sağ tık iptali + isteğe bağlı Hamle Onayı ayarı ekle.
- **Durum:** ONARIMDA

### BUG-004 (P0) — Arkadaşlarla Oyna ve Online Multiplayer çalışmıyor
- **Dosya:** `client/scripts/ui/main_menu.gd`, `client/scripts/networking/`, `server/`
- **Kök Neden:** Node.js/TypeScript yetkili sunucusu (`Fastify` + `WebSocket` + `Drizzle ORM`) ve Godot `NetworkClient` + `OnlineLobby` sahneleri henüz yazılmadı.
- **Çözüm:** `server/` altında tam TypeScript yetkili sunucu (HTTP API + WebSocket oda/maç/hamle doğrulama/senkronizasyon/120 sn yeniden bağlanma + Drizzle ORM 13 tabloluk Neon PostgreSQL şeması ve migration'ları) ve Godot tarafında `NetworkClient` + `online_lobby.tscn` geliştir.
- **Durum:** ONARIMDA

### BUG-005 (P0) — Çalışmayan Ana Menü butonları
- **Dosya:** `client/scripts/ui/main_menu.gd`
- **Kök Neden:** 14 menü butonundan yalnızca 5'i (Oyna, Yerel, Kurallar, Ayarlar, Krediler, Çıkış) gerçek aksiyona bağlıydı; geri kalanlar genel "Geliştirme Aşamasında" penceresi açıyordu.
- **Çözüm:** Bütün 14 butonu gerçek, çalışan ekranlara bağla (Oyun Modu Seçimi, Dereceli/Eşleştirme, YZ Zorluk Seçimi, Arkadaşlarla Oyna Lobi, Yerel Maç, 12 Bölümlük Etkileşimli Eğitim, Bulmacalar, Ayrıntılı Kural Kitabı, Maç Geçmişi, Profil, Liderlik Tablosu, Kalıcı Ayarlar, Yapımcılar, Onaylı Çıkış).
- **Durum:** ONARIMDA

### BUG-006 (P1) — Ana Menü ve Oyun Ekranı görsel kalitesi referans tasarıma uymuyor
- **Dosya:** `client/scripts/ui/main_menu.gd`, `client/assets/themes/obsidian_dark.tres`
- **Kök Neden:** Aşama 1'de geçici ortalanmış 2 sütunlu yerleşim kullanıldı; referans görseldeki sol hizalı logo + altın çerçeveli `Oyna` + 6 koyu mod butonu + alt 4 küçük araç butonu + sağ üst 3'lü kapsül çubuğu + sağda 3 katmanlı parlayan altın altıgen takımyıldızı yok.
- **Çözüm:** Gerçek, ölçeklenebilir Godot bileşenleri (`VarekButton`, `VarekPanel`, `VarekConstellation`, `HexBackground`, vb.) ile referans görseli yüksek sadakatle yeniden oluştur ve 3 panelli profesyonel maç ekranını kur.
- **Durum:** ONARIMDA

### BUG-007 (P1) — Etkileşimli Eğitim, Yapay Zekâ, Bulmacalar ve Ses/Ayar Kalıcılığı eksik
- **Dosya:** `client/scenes/tutorial/`, `client/scripts/ai/`, `client/resources/puzzles/`, `client/scripts/core/`
- **Kök Neden:** Aşama 3–8 kapsamındaki modüller henüz oluşturulmamıştı.
- **Çözüm:** 12 bölümlük gerçek hamle doğrulamalı etkileşimli eğitim, 8 zorluk seviyeli (Minimax + Alpha-Beta + Zobrist) çevrimdışı YZ, JSON tabanlı Bulmaca sistemi, prosedürel telifsiz ses efektleri (`AudioManager`), `F3` Debug Overlay ve kalıcı `SettingsManager` ekle.
- **Durum:** ONARIMDA
