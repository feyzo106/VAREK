# VAREK — Bağımsız QA ve Oynanış Test Raporu (Gameplay & E2E QA Report)

- **QA Tarihi:** 2026-12-21 | **Motor:** Godot 4.7.2-stable (OpenGL Compatibility) + Canlı Fastify/WS Sunucu (`127.0.0.1:8080`)
- **Birim Test Paketi (`res://tests/run_tests.gd`):** **123 PASS / 0 FAIL**
- **Canlı Etkileşimli E2E QA (`res://tests/qa_e2e_suite.gd`):** **17/17 PASS / 0 FAIL** + Görsel Referans Karşılaştırması **PASS**

## Bağımsız QA Sırasında Yakalanıp Anında Onarılan 3 Gerçek Hata
- **`BUG-008` (P0 — Fixed):** `HexBoardView`, `HexBackground`, `VarekConstellation` autoload derleme sırasından bağımsızlaştırıldı (`VarekColors` + `get_node_or_null("/root/...")`).
- **`BUG-009` (P0 — Fixed):** `BoardInputController.clear_selection()` içinde tiplenmemiş `[]` nedeniyle Godot 4.7'nin `selection_changed(String, Array[Vector2i])` sinyalini reddetmesi ve boş hücreye tıklayınca eski yeşil hedeflerin ekranda kalması giderildi.
- **`BUG-010` (P1 — Fixed):** Eğitim 4'te (Akın taşı) başlangıç `(0,-3)` → hedef `(1,-1)` arası mesafe 3'tü (Akın maks. 2 adım); başlangıç `(0,-2)` olarak düzeltilip gerçek 2 adımlık yön değiştiren mühür hamlesi doğrulandı.

## 18 Maddelik Bağımsız QA Sonuç Tablosu

| # | Test Adımı | Sonuç | Kanıt / Not |
|---|---|---|---|
| 1 | Yerel oyun başlat | **PASS** | `DEPLOYMENT` aşamasında 30 taş rezervde başladı |
| 2 | Başlangıç taşlarını yerleştir | **PASS** | 14 gerçek Rezerv + Tahta mouse tıklamasıyla 7 Kızıl + 7 Yeşim yerleşti, `BATTLE` başladı |
| 3 | Kendi taşına tıkla | **PASS** | Gerçek `InputEventMouseButton` ile `jade_root_04` seçildi; boş hücre hayalet hedefi = `0` |
| 4 | Geçerli hareket hücreleri | **PASS** | 3 geçerli hedef hücresi (`(0,2)` dahil) tahtada işaretlendi |
| 5 | Geçerli hedef hücreye tıkla | **PASS** | `(0,3) -> (0,2)` tıklaması hatasız algılandı |
| 6 | Taşın gerçekten hareket etmesi | **PASS** | `jade_root_04` `(0,2)` hücresine geçti, `(0,3)` boşaldı |
| 7 | Hamle sırasının değişmesi | **PASS** | Sıra `Yeşim -> Kızıl` geçti (`Tur 15`) |
| 8 | Taş ele geçirme sistemi | **PASS** | Gerçek tıklama hamlesiyle `jade_root_01` esir havuzuna alındı, Öz `4 -> 5` arttı |
| 9 | Ana menüye dön | **PASS** | `MatchScreen` temizlendi, `MainMenu` hatasız açıldı |
| 10 | Arkadaşlarla Oyna butonu | **PASS** | `online_lobby.tscn` hatasız açıldı |
| 11 | Özel oda oluştur | **PASS** | Canlı Godot `NetworkClient` 1 üzerinden 6 karakterli oda kodu üretildi (`M3FEPU`) |
| 12 | İkinci istemciyle oda koduyla katıl | **PASS** | Bağımsız Godot `NetworkClient` 2 aynı odaya bağlandı (2/2 oyuncu) |
| 13 | Online maç başlat | **PASS** | İki istemci hazır oldu, sunucu `MATCH_STARTED` (`matchId=bd716060`) yayınladı |
| 14 | İki istemcide hamle senkronizasyonu | **PASS** | `stateVersion=1`; TypeScript sunucu SHA-256 == Godot GDScript SHA-256 (`931128d987c5...`) |
| 15 | Eğitim bölümü (12 dersin tamamı) | **PASS** | 12/12 etkileşimli eğitim adımı gerçek tıklama/eylemlerle tamamlandı |
| 16 | Bütün 14 menü butonu | **PASS** | 14/14 buton sinyal, modal ve sahne tepkisi tek tek doğrulandı |
| 17 | Farklı çözünürlüklerde arayüz & tıklama | **PASS** | `1280×720`, `1366×768`, `1600×900`, `1920×1080`, `2560×1440`: 0 taşma, 61/61 kesin tıklama |
| 18 | Ana menü vs Referans görsel | **PASS** | `qa_menu_1280x720.png` ve `qa_match_1920x1080.png` görsel olarak incelendi; yatay bant pürüzü giderildi |

## Harici Erişim / Altyapı Nedeniyle Engelli (BLOCKED) veya Test Edilmemiş (NOT TESTED) Maddeler

| Madde | Durum | Gerekçe |
|---|---|---|
| Neon PostgreSQL canlı SSL veritabanı & migration | **BLOCKED** | `.env` içinde gerçek Neon `DATABASE_URL` kimlik bilgisi henüz sağlanmadı |
| İki farklı fiziksel bilgisayar / farklı internet bağlantıları arası maç | **BLOCKED** | `server/` uygulamasının harici HTTPS/WSS sunucusuna dağıtımı için kullanıcı onayı ve ortam gerekli |
| GitHub'a push ve Docker konteyner imajı | **BLOCKED** | Windows PATH'inde `git` ve `docker` kurulu değil |
| `3840×2160` (4K) yerel fiziksel ekran ve Windows `.exe` export | **NOT TESTED** | 2560×1440'a kadar doğrulandı; Godot export şablonları kurulu değil |
