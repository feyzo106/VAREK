# VAREK — Test Raporu (Test Report)

## Aşama 1 — Foundation Doğrulaması (2026-12-21)

- **Motor:** Godot Engine v4.7.2-stable (`gl_compatibility`, headless)
- **Kural Sürümü:** `1.0.0`

### 1. Varlık İçe Aktarım Doğrulaması (`--import --quit`)
- **Sonuç:** `EXIT 0` (Tüm 7 SVG vektör varlığı, `translations.csv`, `obsidian_dark.tres` ve 13 GDScript sınıfı hatasız kaydedildi.)

### 2. Başsız Otomatik Test Paketi (`res://tests/run_tests.gd`)
- **Sonuç:** `EXIT 0` — **105 PASSED / 0 FAILED**
- **Kapsam:**
  - `shared/ruleset/v1.0.0.json` ile `client/resources/ruleset_v1.0.0.json` birebir eşitlik doğrulaması
  - `shared/test_vectors/stage1_board_vectors.json` vektör doğrulamaları:
    - 61 toplam hücre, 1 Merkez, 6 Mühür, 11 Kızıl başlangıç, 11 Yeşim başlangıç, 32 Tarafsız, 6 Dış Köşe
    - Axial sınır geçerliliği (`max(|q|, |r|, |q+r|) <= 4`) ve `s = -q-r`
    - Komşu sayıları (merkez: 6, dış köşe: 3, kenar: 4)
    - Axial mesafe hesaplamaları
  - Tüm 61 hücre için `axial_to_pixel -> pixel_to_axial` birebir dönüşüm testi
  - 6 `PieceDefinition` `.tres` kaynağının `v1.0.0.json` ile birebir özellik/sembol/adet (15/oyuncu, 30 toplam) ve SVG varlık doğrulaması
  - `LocalizationManager` TR ve EN çeviri testleri
  - `ThemeManager` Obsidian Dark HEX paleti ve renk körlüğü palet geçiş testi
  - `main_menu.tscn` ve `board_sandbox.tscn` SceneTree yükleme testleri

### 3. Ana Sahne Açılış Doğrulaması (`--headless --quit-after 3`)
- **Sonuç:** `BOOT_EXIT=0` (4 autoload + `main_menu.tscn` sıfır hata ve sıfır uyarı ile açıldı.)
