# VAREK — Değişiklik Günlüğü (Changelog)

## [0.5.0] - 2026-12-21
### Release Distribution, Standalone Windows x64 EXE & Production Backend
- **Bağımsız Windows 64-bit Export (`dist/VAREK.exe` & `VAREK-Windows-x64.zip`):** Godot 4.7.2 resmi Windows Release şablonu kuruldu, `client/export_presets.cfg` (Embedded PCK, x86_64) oluşturuldu, `dist/VAREK.exe` (`115.9 MB`), `dist/README.txt`, `dist/server_config.json` ve CRC doğrulamalı `VAREK-Windows-x64.zip` (`44.4 MB`) üretildi.
- **Release `localhost` Bağımlılığının Kaldırılması (`settings_manager.gd`, `network_client.gd`, `network_config.json`):** Release sürümünde `127.0.0.1`/`localhost` varsayılanı tamamen kaldırıldı; HTTPS/WSS (`https://varek-authoritative-server.onrender.com` / `wss://.../ws`) ve EXE yanındaki `server_config.json` desteği eklendi.
- **Release PCK Lokalizasyon Düzeltmesi (`localization_manager.gd`, `translations.json`):** Godot 4 PCK export'ta ham CSV'nin çıkarılması yakalanarak `translations.json` (112 TR + 112 EN) eklendi ve `VAREK.exe` içinde sıfır hatayla doğrulandı.
- **Backend v0.5.0 Production Sertleştirme (`server/src/index.ts`, `db.ts`, `render.yaml`, `railway.json`):** Fastify `trustProxy: true`, 25 sn WebSocket proxy keepalive ping, Neon PostgreSQL otomatik idempotent migration (`AUTO_MIGRATE=true`), zenginleştirilmiş `STATE_SYNC` (`yourColor`, `opponentName`, `clocksMs`) ve 120 sn yeniden bağlanma geri sayım arayüzü eklendi.
- **Doğrulama:** `123/123` Godot testi, `5/5` TS sunucu testi, bağımsız `VAREK.exe` duman testi (`loc_ok=true`, HTTPS/WSS) ve **2 bağımsız `VAREK.exe` istemcisiyle** oda kurma, hamle SHA-256 senkronu ve kopma/yeniden bağlanma testi geçti (`EXIT 0`). Public internet ve temiz PC testleri dürüstçe `BLOCKED` / `NOT TESTED` olarak kaydedildi.

## [0.4.1] - 2026-12-21
### Typography, 1080p Quality & Readability Overhaul
- **Varsayılan 1080p Full HD Kalite (`project.godot`, `settings_manager.gd`):** Pencere boyutu `1280×720` yerine tam `1920×1080` (Tam Boyutlu / Maximized) olarak ayarlandı; `use_oversampling=true` etkinleştirildi. Ayarlara canlı **Çözünürlük** (`1280×720`..`1920×1080`) ve **Yazı Boyutu / Arayüz Ölçeği** (`%100 / %112 / %125`) düğmeleri eklendi.
- **Özgün Tipografi Sistemi (`Cinzel` + `Inter` — SIL OFL 1.1):** `client/assets/fonts/` içine tam Türkçe karakter destekli (`ÇĞİÖŞÜçğıöşüÂâ`) `Cinzel-Variable.ttf` (başlıklar, logo, fraksiyon adları) ve `Inter-Variable.ttf` (gövde/butonlar) + geometrik sembol fallback zinciri (`ThemeManager`) eklendi; varsayılan tema font boyutu `18px`'e çıkarıldı.
- **Düzenli ve Okunaklı Oyun İçi Yerleşim (`match_screen.gd`, `hex_board_view.gd`, `hex_slot_row.gd`, `piece_info_panel.gd`):** Sol ve sağ yan paneller `292px` → `384px`'e genişletildi; saatler `40px`, fraksiyon başlıkları `27px Cinzel`, rezerv kartları `16px / 46px` yüksekliğe, `HexSlotRow` `56px` yüksekliğe çıkarıldı; Hamle Geçmişi ham İngilizce eylem kodları yerine okunaklı Türkçe adlarla (`Yerleşim`, `Hareket`, `Kurtarma`, `Dönüşüm` vb.) biçimlendirildi.
- **Ana Menü, Modallar, Eğitim Akademisi & Lobi (`main_menu.gd`, `tutorial_hub.gd`, `online_lobby.gd`):** Ana Menü sol sütunu `440px`, `VAREK` logosu `68px Cinzel`, tüm modallar `820–1020px` genişlik ve `15–30px` okunaklı font hiyerarşisiyle yenilendi.
- **Doğrulama:** `123/123` birim testi + `17/17` E2E + `9/9` Overhaul + `9/9` 1080p Görsel QA + 6 adet `1920×1080` OpenGL ekran görüntüsü doğrulandı (`EXIT 0`).

## [0.4.0] - 2026-12-21
### Added & Redesigned
- **Oyun İçi Yan Paneller & Tahta Görsel Birebir Uyarlaması (`match_screen.gd`, `hex_board_view.gd`, `hex_slot_row.gd`):** Yüklenen referans görsele birebir uygun olarak tam boy altın çerçeveli birleşik sol/sağ paneller, kızıl/yeşim gradyan başlıklar, ince altın üst/alt ayırıcılar, 2 sütunlu rezerv kartları, 6 altıgen yuvalı `HexSlotRow` esir kutuları, parlayan altın çerçeveli altıgen tahta, sıcak merkez küre ve çift halkalı dış köşeler entegre edildi.
- **Tüm Menü Modallarının Yeniden Tasarımı (`main_menu.gd`, `online_lobby.gd`):** `Yapay Zekâya Karşı` (2×4 zorluk kartları, kızıl/yeşim taraf kartları, bölümlü süre çubuğu, altın çerçeveli CTA), `Oyun Modu Seç`, `Dereceli`, `Bulmacalar`, `Oyun Kuralları`, `Ayarlar`, `Maç Geçmişi`, `Liderlik Tablosu`, `Yapımcılar` ve `Çıkış` modalları Ana Menü ile %100 uyumlu Obsidyen + Metalik Altın dile taşındı; gereksiz dikey boşluklar kaldırıldı.
- **Geliştirilmiş Kalıcı Oyuncu Profili (`ProfileManager`, `AvatarCrest`):** `user://profile.cfg` kalıcılığı, 6 seçilebilir geometrik VAREK avatarı, düzenlenebilir ad/ülke/slogan/favori taraf, ELO lig ilerleme çubuğu, 8 kartlık kariyer istatistik ızgarası, Eğitim Akademisi ilerleme kartı ve Online Lobi kullanıcı adı senkronizasyonu eklendi.
- **Doğrulama (`qa_v04_visual_suite.gd` + güncellenmiş `qa_e2e_suite.gd`):** 123 birim testi + 17 E2E + 9 Overhaul (29/29 eğitim + canlı 2 istemci) + 7 v0.4.0 Görsel/Profil testi sıfır hatayla geçti (`EXIT 0`).

## [0.3.0] - 2026-12-21
### Added & Repaired
- **Eğitim Sisteminin Sıfırdan Yenilenmesi (`TutorialHub`, `TutorialCurriculum`, `TutorialProgressManager`):** 4 kategorili 29 derslik etkileşimli Akademi (`29/29 PASS`).
- **Online Multiplayer v0.3.0 Onarımı (`MP-001..006`, `BUG-011`):** Otomatik bağlanan lobi, Bağlantı Teşhisi, oda ayarları, authoritative saatler, Beraberlik/Rövanş, `VERIFY_HASH`, `render.yaml`/`railway.json` (`5/5 TS + 2 Godot Client PASS`).
- **Oyun İçi Yan Panel & Hover Önizleme (`BUG-013` dahil):** `PieceInfoPanel` ve dinamik hamle önizlemesi eklendi.

## [0.2.0] - 2026-12-21
- Tam kural motoru, merkezi `BoardInputController`, Fastify/WS sunucu, referans Ana Menü, 8 seviyeli YZ, prosedürel SFX ve bağımsız 18 adımlı E2E QA.

## [0.1.0-stage1] - 2026-12-21
- Monorepo, ilk dokümantasyon, `ruleset v1.0.0`, Godot 4 istemci ve 61 hücreli altıgen tahta temeli.
