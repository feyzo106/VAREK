====================================================================
  VAREK — Güç, bağlantıdan doğar. / Power Through Connection
  Standalone Windows 64-bit Dağıtım Paketi (v0.5.0)
====================================================================

1. KURULUM GEREKTİRMEZ
----------------------
Bu paket tamamen bağımsızdır. Oyuncuların bilgisayarında Godot Engine,
Node.js, PostgreSQL, Docker, Hamachi veya VPN kurulu olması GEREKMEZ.

Başlatmak için:
  1) ZIP arşivini bir klasöre çıkartın.
  2) VAREK.exe dosyasına çift tıklayın.

Not: Windows Defender SmartScreen imzasız bağımsız oyun uyarısı verirse
"Ek bilgi" -> "Yine de çalıştır" seçeneğini kullanabilirsiniz.

2. İNTERNETSİZ ÇALIŞAN MODLAR
-----------------------------
- Yerel İki Oyunculu Maç (aynı bilgisayarda)
- Yapay Zekâya Karşı (8 zorluk seviyesi: Novice -> Ascendant)
- VAREK Eğitim Akademisi (4 kategori, 29 etkileşimli ders)
- Taktik Bulmacalar
- Kalıcı Oyuncu Profili, Avatar Seçimi ve Kariyer İstatistikleri

3. ARKADAŞLARLA İNTERNET ÜZERİNDEN OYNAMA
-----------------------------------------
Port yönlendirme, Hamachi veya VPN GEREKMEZ. İki oyuncu farklı internet
bağlantılarından merkezi HTTPS/WSS VAREK sunucusuna bağlanır:

  1) Ana Menüden "Arkadaşlarla Oyna" ekranını açın.
  2) Birinci oyuncu "Oda Oluştur" der ve 6 karakterli oda kodunu kopyalar.
  3) İkinci oyuncu "Oda Koduyla Katıl" kutusuna kodu yapıştırıp katılır.
  4) İki oyuncu da "Hazır Ol" dediğinde oda sahibi "Maçı Başlat"a basar.

Bağlantı kopması durumunda sunucu 120 saniye boyunca maçı korur ve istemci
otomatik olarak yeniden bağlanıp oyun durumunu senkronize eder.

4. CANLI OYUN SUNUCUSU ADRESİNİ GÜNCELLEME
------------------------------------------
Kendi Render veya Railway sunucunuzu yayınladığınızda:
- Bu klasördeki `server_config.json` dosyasındaki `server_http_url`
  değerini canlı HTTPS adresinizle (ör. https://varek-oyun.onrender.com)
  değiştirin; `VAREK.exe`'yi yeniden derlemenize gerek yoktur.
- Alternatif olarak oyun içindeki Ayarlar veya Arkadaşlarla Oyna
  ekranından sunucu adresini doğrudan kaydedip "Bağlantıyı Test Et"
  butonuyla doğrulayabilirsiniz.

5. SİSTEM GEREKSİNİMLERİ
------------------------
- Windows 10 veya Windows 11 (64-bit)
- OpenGL 3.3 uyumlu ekran kartı
- Önerilen çözünürlük: 1920x1080 (Ayarlar'dan 1280x720..1920x1080 ve
  %100 / %112 / %125 yazı boyutu seçilebilir)

6. LİSANS VE GÜVENLİK
---------------------
- Tipografi: Cinzel & Inter (SIL Open Font License 1.1)
- Bu dağıtım paketinde hiçbir veritabanı şifresi veya gizli anahtar bulunmaz.
