# VAREK — Game Design Document (GDD)

- **Sürüm:** 1.0.0 (`ruleset_version: "1.0.0"`)
- **Tarih:** 2026-12-21
- **Tür:** Soyut Strateji / Taktik Masa Oyunu (Abstract Strategy / Tactical Board Game)
- **Slogan:** *Güç, bağlantıdan doğar.* / *Power Through Connection.*

## 1. Vizyon ve Temel Felsefe

VAREK; şans, gizli bilgi, rastgele hasar ve ödeme karşılığı avantaj içermeyen, iki kişilik, sıra tabanlı, rekabetçi bir 2D strateji oyunudur. Go, Shogi, Dokuz Taş, Mangala, Seega, Fanorona ve Tablut gibi geleneksel strateji oyunlarının derinliğinden ilham alır ancak özgün **baskı–direnç**, **aktif bağlantı ağı**, **geometrik formasyon** ve **Öz ekonomisi** mekanikleri üzerine kuruludur.

## 2. Oyun Kimliği ve Hedefler

- **Tahta:** Yarıçapı 4 olan 61 hücreli altıgen (Axial Hex Coordinates: `q, r, s = -q-r`).
- **Taşlar:** Oyuncu başına 15 taş (6 tür), toplam 30 taş.
- **Maç süresi hedefi:** 20–45 dakika (Bullet'tan Classical ve Unlimited'a kadar saat seçenekleri).
- **Dil desteği:** İlk günden Türkçe (`tr`) ve İngilizce (`en`) tam lokalizasyon.
- **Hedef platformlar:** Birincil Windows 10/11; uzun vadede Linux, macOS, Android, iOS, Web ve Steam yayını.

## 3. Görsel Sanat Yönetimi — Obsidian Dark

- **Tema:** Obsidyen koyu yüzeyler, zarif altın vurgular, antik geometrik semboller, modern minimalizm.
- **Oyuncular:** Kızıl (`#B94B4B`) ve Yeşim (`#398B78`); renk körlüğü modlarında yüksek kontrastlı sembol/çerçeve ayrımı.
- **Taş tasarımı:** Figüratif değil, saf geometrik semboller:
  - Kök (`●`), Hisar (`◈`), Akın (`➤`), Kıran (`✕`), Düğüm (`◎`), Eviren (`✧`).
- **Hareket & Animasyon disiplini:** 120–350 ms hızlı geri bildirimler; animasyonlar kural motorunu veya ağ senkronizasyonunu asla kilitlemez.

## 4. Çekirdek Oyun Döngüsü

1. **Deployment Phase (Başlangıç Aşaması):** Boş tahtaya iki oyuncu sırayla kendi 11 hücrelik başlangıç bölgesine 7'şer taş yerleştirir (en az 2 Kök zorunlu; 5 hazır açılış şablonu desteklenir). Kalan 8'er taş rezervde bekler.
2. **Battle Phase (Mücadele Aşaması):** İkinci yerleştiren oyuncu ilk hamleyi yapar. Her tur tek eylem seçilir: hareket, rezerv yerleştirme, esir kurtarma, esir kalıcı yok etme, Eviren dönüşümü, pas veya teslim olma.
3. **Etkileşim:** Baskı/direnç ile eş zamanlı ele geçirme, ele geçirmeden +1 Öz kazanımı, başlangıç bölgesine bağlı aktif ağ oluşturma, Hat/Üçgen/Halka formasyonları ve üç stratejik zafer yolundan birine (Mühür, Birleşim, Tasfiye) ulaşma.

## 5. Oyun Modları ve İlerleme

- **Yerel ve Çevrimdışı:** Yerel 2 oyunculu, 8 kademeli Yapay Zekâ (Novice → Ascendant), 11 bölümlük etkileşimli Eğitim, JSON/Resource tabanlı Bulmacalar.
- **Çevrimiçi:** Özel Oda (6 karakterli kod + isteğe bağlı şifre + arkadaş daveti), Casual, Ranked (ELO 1000 başlangıç, Iron → Ascendant 9 lig), Custom.
- **Ses:** Minimalist, karanlık ve dikkat dağıtmayan enstrümantal ses kimliği; Master/Music/SFX/UI ayrı kanallar.
