# VAREK — Yeni Eğitim Akademisi Tasarım Belgesi (Tutorial Design)

## 1. Eğitim Felsefesi
Eski tek listeli eğitim kaldırılarak hayatında hiç strateji oyunu oynamamış bir oyuncunun bile adım adım kavrayabileceği **Göster → Açıkla → Yaptır → Sonucu Göster → Nedenini Açıkla → Bağımsız Uygula** döngüsüyle çalışan 4 kategorili **VAREK Eğitim Akademisi** sıfırdan oluşturuldu.

## 2. Dört Ana Kategori (29 Etkileşimli Ders)
- **I. Temel Eğitim (6 Ders):** VAREK Nedir, Tahtayı Tanıma (boş tahtada tıklamalı keşif), İlk Taşını Hareket Ettir (tek Kök + bağımsız hareket), Hamle Sırası (rakip yanıtı), Baskı ve Ele Geçirme (görsel baskı çizgileri + `1+1=2>=2` matematik kartı + bağımsız kuşatma), Savunma ve Direnç (Hisar +1 korumasını yaşayarak görme ve kırma).
- **II. Taş Akademisi (6 Ders):** Kök, Hisar, Akın, Kıran, Düğüm ve Eviren — her taş için rol/sinerji/zayıf yön özeti ve uygulamalı görevler.
- **III. Strateji Akademisi (11 Ders):** Bağlantı Ağı, Rakip Bağlantıyı Kesme, Öz & Rezerv, Esir Kurtarma & Yok Etme, Hat Formasyonu, Üçgen Formasyonu, Halka Formasyonu, Taş Dönüşümü, Mühür Zaferi, Birleşim Zaferi, Tasfiye Zaferi.
- **IV. Uygulamalı Eğitim (6 Ders):** 4 kademeli rehberlik yoğunluklu (`Tam Rehberlik`, `Önemli İpuçları`, `İstediğimde Yardım`, `Yardımsız`) Rehberli İlk Tam Maç, Saldırı/Savunma/Bağlantı/Zafer senaryoları ve Yardımsız Deneme Maçı.

## 3. Teknik Mimari
- `client/scripts/tutorial/tutorial_curriculum.gd`: Veri odaklı 29 ders / çok adımlı senaryo tanımı.
- `client/scripts/tutorial/tutorial_progress_manager.gd`: Yerel çevrimdışı ilerleme kaydı (`user://tutorial_progress.cfg`) ve kategori tamamlama yüzdeleri.
- `client/scenes/tutorial/tutorial_hub.tscn` + `tutorial_hub.gd`: 4 kategorili Akademi ana ekranı.
- `client/scripts/board/hex_board_view.gd`: Tıklama engellemeyen spotlight karartma, kırmızı baskı çizgileri ve 3. seviye parlayan altın ipucu oku.
- `client/scripts/ui/match_screen.gd`: Tek `RuleEngine` üzerinde gerçek hamle doğrulamalı adım ilerleme, 3 seviyeli aşamalı ipucu (`Sözel → Hücre Vurgusu → Altın Ok`) ve yapıcı hata açıklamaları.
