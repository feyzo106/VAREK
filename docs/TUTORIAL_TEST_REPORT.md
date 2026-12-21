# VAREK — Eğitim Kabul Test Raporu (Tutorial Test Report)

- **Tarih:** 2026-12-21 | **Test Betiği:** `client/tests/qa_overhaul_suite.gd` (Godot 4.7.2 OpenGL)

| Kabul Kriteri | Durum | Kanıt |
|---|---|---|
| Eğitim Akademisi (`tutorial_hub.tscn`) 4 kategori + % ilerleme ile açılıyor | **PASS** | `01_tutorial_hub.png` ile doğrulandı |
| 29/29 dersin tamamı gerçek UI tıklamaları ve `RuleEngine` hamleleriyle çözülebiliyor | **PASS** | Tüm 4 kategori (Temel 6, Taş 6, Strateji 11, Uygulamalı 6) doğrulandı |
| Yanlış hücre/taş tıklaması eğitimi ilerletmiyor, açıklayıcı neden gösteriyor | **PASS** | Negatif tıklama testi (`(-4,4)`) adım kilidini korudu |
| 3 seviyeli aşamalı ipucu (Sözel → Vurgu → Parlayan Altın Ok) çalışıyor | **PASS** | `02_tutorial_pressure_hint3.png` ekran görüntüsüyle doğrulandı |
| Eğitim katmanları tahta tıklamalarını engellemiyor (`MOUSE_FILTER_IGNORE`) | **PASS** | Bütün adımlar gerçek `InputEventMouseButton` ile çözüldü |
| Eğitim ilerlemesi yerel olarak (`user://tutorial_progress.cfg`) çevrimdışı kaydediliyor | **PASS** | `%100` kayıt ve geri okuma doğrulandı |
| Hiç VAREK oynamamış gerçek insan kullanıcı ile gözlemsel oynanış testi | **NOT TESTED** | Otomatik kabul testi tamamlandı; canlı insan kullanıcı testi henüz yapılmadı |
