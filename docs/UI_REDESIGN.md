# VAREK — Arayüz Yeniden Tasarım Raporu (UI Redesign)

## Referans Görsel Analizi ve Godot Uyarlaması

Yüklenen referans görsel, arka plana resim yapıştırmadan tamamen gerçek, ölçeklenebilir Godot 4 UI bileşenleri ve 2D vektör çizimleriyle yeniden oluşturuldu:

- **Sol Menü Sütunu (`client/scripts/ui/main_menu.gd`):**
  - Üstte ortalanmış altıgen-küp VAREK amblemi, metalik altın `VAREK` başlığı ve `Güç, bağlantıdan doğar.` alt başlığı.
  - Dış ince altın çerçeveli, yatay metalik altın geçişli (`GradientTexture2D`) `Oyna` birincil aksiyon butonu (koyu obsidyen metin).
  - Referans sırayla 6 ince kenarlıklı obsidyen mod butonu (`Dereceli Oyun`, `Yapay Zekâya Karşı`, `Arkadaşlarla Oyna`, `Yerel Oyun`, `Bulmacalar`, `Oyun Kuralları`).
  - Altta 4 kompakt araç butonu (`Eğitim`, `Ayarlar`, `Yapımcılar`, `Çıkış`).
- **Sağ Üst Kapsül Çubuğu:** Yuvarlatılmış koyu kapsül içinde `Profil`, `Maç Geçmişi`, `Liderlik Tablosu` + hızlı `TR/EN` dil anahtarı.
- **Sağ Hero Görseli (`client/scripts/ui/varek_constellation.gd`):** 3 katmanlı iç içe parlayan altın altıgen ağı, 18 ışık düğümü, ince çapraz enerji çizgileri ve azaltılmış hareket (`reduced_motion`) ayarına saygılı yavaş parçacık hareketi (`MOUSE_FILTER_IGNORE`).
- **Oyun Ekranı (`client/scripts/ui/match_screen.gd`):** Üst bar + Sol Oyuncu/Rezerv/Esir/Dönüşüm paneli + Büyük Merkezi 61 Hücreli Altıgen Tahta + Sağ Rakip/Zafer/Taş İnceleme/Geçmiş/Sohbet paneli + Alt Aksiyon/Geri Bildirim çubuğu + `F3` Debug Overlay + bloke etmeyen hover tooltip.
- **Görsel Doğrulama:** `1280×720` OpenGL Compatibility ekran görüntüleri alınıp incelendi; `HexBackground` üst/alt bant çizgisi tespit edilerek kaldırıldı.
