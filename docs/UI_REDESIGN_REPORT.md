# VAREK — Oyun İçi Arayüz, Menü Modalları ve Oyuncu Profili Yeniden Tasarım Raporu (v0.4.0)

## Yeni ve Güncellenen Bileşenler
- `client/scripts/core/profile_manager.gd` (`ProfileManager` autoload): `user://profile.cfg` üzerinde kalıcı oyuncu adı, 6 geometrik avatar seçimi, ülke, slogan/biyografi, favori renk, ELO/en yüksek ELO, lig ilerlemesi ve kariyer istatistikleri (toplam maç, G/M/B, kazanma oranı, ele geçirilen taş, dönüşüm, Mühür/Birleşim/Tasfiye zaferleri). Kaydedildiğinde `NetworkClient.username` ile otomatik senkronize olur.
- `client/scripts/ui/components/avatar_crest.gd` (`AvatarCrest`): 6 özgün prosedürel geometrik VAREK amblemi (`gold_hex`, `crimson_breaker`, `jade_bastion`, `nexus_star`, `shaper_seal`, `raider_wing`).
- `client/scripts/ui/components/hex_slot_row.gd` (`HexSlotRow`): Referans görseldeki 6 karanlık altıgen esir yuvasını çizer; dolu yuvalarda gerçek tıklanabilir taş butonları oluşturur.
- `client/scripts/ui/match_screen.gd`: Referans görselle birebir eşleşen tam boy altın çerçeveli sol/sağ birleşik paneller, kızıl/yeşim gradyan başlık şeritleri, ince altın üst/alt ayırıcılar, 2 sütunlu rezerv kartları, `HexSlotRow` esir kutuları, dinamik `PieceInfoPanel` ve maç sonu `ProfileManager` istatistik kaydı.
- `client/scripts/board/hex_board_view.gd`: Parlayan katmanlı metalik altın altıgen dış çerçeve, sıcak parlayan merkez küre, parlayan altın mühür elmasları ve dış köşelerde çift iç içe altın halkalar.
- `client/scripts/ui/main_menu.gd`: Tüm Ana Menü modalları (`Yapay Zekâya Karşı`, `Oyuncu Profili & Kariyer`, `Oyun Modu Seç`, `Dereceli Oyun`, `Bulmacalar`, `Oyun Kuralları`, `Ayarlar`, `Maç Geçmişi`, `Liderlik Tablosu`, `Yapımcılar`, `Çıkış`) ortak Obsidyen + Metalik Altın modal mimarisiyle yeniden tasarlandı.
- `client/scripts/ui/online_lobby.gd`: Profil adını `ProfileManager` üzerinden otomatik doldurur ve `Oda Oluştur` butonunu metalik altın CTA stiliyle sunar.

## Doğrulama Sonuçları
- `res://tests/run_tests.gd`: **123/123 PASS**
- `res://tests/qa_e2e_suite.gd` (OpenGL): **17/17 PASS, FAILED=0** (14/14 Ana Menü butonu, canlı 2 Godot istemcisi online SHA-256 senkronu, 61/61 tıklama × 5 çözünürlük)
- `res://tests/qa_overhaul_suite.gd` (OpenGL): **9/9 PASS** (29/29 Eğitim Akademisi dersi, canlı 2 istemci Battle + Beraberlik + Rövanş, Bağlantı Teşhisi, Hover Önizleme)
- `res://tests/qa_v04_visual_suite.gd` (OpenGL): **7/7 PASS** + 6 gerçek OpenGL ekran görüntüsü (`1280×720` ve `1920×1080`) görsel olarak incelendi ve onaylandı.
- Fiziksel 4K (`3840×2160`) ekran testi: `NOT TESTED`.
