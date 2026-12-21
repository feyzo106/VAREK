# VAREK — Resmî Kural Kitabı (Rulebook)

- **Kural Sürümü (`ruleset_version`):** `1.0.0`
- **Makine-Okunabilir Kaynak:** `shared/ruleset/v1.0.0.json`

## 1. Tahta ve Bölgeler

- Tahta, `max(|q|, |r|, |q + r|) <= 4` şartını sağlayan tam **61** altıgen hücreden oluşur (`s = -q - r`).
- **Altı komşu yön:** `(1,0)`, `(1,-1)`, `(0,-1)`, `(-1,0)`, `(-1,1)`, `(0,1)`.
- **Merkez:** `(0, 0)` (1 hücre).
- **Altı Mühür:** Merkezin altı komşusu: `(1,0)`, `(1,-1)`, `(0,-1)`, `(-1,0)`, `(-1,1)`, `(0,1)`.
- **Kızıl (Crimson) başlangıç bölgesi:** `r <= -3` (11 hücre).
- **Yeşim (Jade) başlangıç bölgesi:** `r >= 3` (11 hücre).
- **Dış köşeler (6 adet):** `(4,0)`, `(4,-4)`, `(0,-4)`, `(-4,0)`, `(-4,4)`, `(0,4)`.
- **Tarafsız alan:** Başlangıç bölgeleri, merkez ve mühürler dışında kalan **32** hücre.

## 2. Taş Türleri (Oyuncu Başına 15 Taş)

| ID | Türkçe | İngilizce | Sembol | Başlangıç Adedi | Maks. Sahiplik | Hareket | Baskı | Temel Direnç |
|---|---|---|---|---:|---:|---:|---:|---:|
| `root` | Kök | Root | `●` | 5 | 5 | 1 | 1 | 2 |
| `bastion` | Hisar | Bastion | `◈` | 3 | 4 | 1 | 1 | 3 |
| `raider` | Akın | Raider | `➤` | 3 | 4 | 2 | 1 | 2 |
| `breaker` | Kıran | Breaker | `✕` | 2 | 3 | 1 | 2 | 2 |
| `nexus` | Düğüm | Nexus | `◎` | 1 | 2 | 1 | 1 | 2 |
| `shaper` | Eviren | Shaper | `✧` | 1 | 1 | 1 | 1 | 2 |

- **Kök:** 1 hücre komşu boş hücreye gider; Eviren ile dönüştürülebilir.
- **Hisar:** Komşu dost taşlara `+1` direnç verir (birikmez; kendi bonusunu kendisine vermez; başka Hisar onu koruyabilir).
- **Akın:** Boş hücrelerden geçerek en fazla 2 hücre gider, yolda yön değiştirebilir, dolu hücreden atlayamaz, rakip taş üstüne çıkamaz.
- **Kıran:** Komşu rakibe `2` baskı uygular; tek başına hiçbir taşı ele geçiremez.
- **Düğüm:** Aradaki tek hücre boşsa aynı eksende 2 hücre uzaktaki dost taşla ağ bağlantısı kurar (baskı/savunma bonusu vermez).
- **Eviren:** Kendisiyle aynı aktif Üçgen formasyonundaki dost Kök'ü `2 Öz` ve 1 tam tur karşılığında dönüştürür (kendisi dönüşemez).

## 3. Aşamalar

### 3.1 Deployment Phase (Başlangıç Aşaması)
- Tahta boş başlar; her oyuncu sırayla kendi başlangıç bölgesine 7 taş yerleştirir (toplam 14 yerleştirme turu).
- Yerleştirme ücretsizdir (0 Öz) ve bu aşamada baskı/ele geçirme yapılmaz.
- Her oyuncu başlangıçta en az **2 Kök** yerleştirmelidir.
- Kalan 8 taş oyuncunun **rezerv** havuzunda kalır.
- İkinci yerleştiren oyuncu, **Battle Phase** ilk hamlesini yapar.

### 3.2 Battle Phase (Mücadele Aşaması) — Tur Sırası
Her turda tek eylem seçilir: `MOVE`, `DEPLOY_RESERVE`, `RESCUE_CAPTIVE`, `DESTROY_CAPTIVE`, `TRANSFORM`, `PASS`, `RESIGN`.

Deterministik çözüm sırası:
1. Eylemi al ve kurallara uygunluğunu doğrula (geçersiz eylem durumu değiştirmez).
2. Eylemi uygula.
3. Yalnızca hamleyi yapan oyuncunun rakibine uyguladığı baskı ve rakip dirençlerini hesapla.
4. Ele geçirilen tüm rakip taşları eş zamanlı belirle ve kaldır (aynı turda zincirleme 2. baskı hesabı yapılmaz).
5. Ele geçirilen her taş için saldıran oyuncuya `+1 Öz` ekle (maks. 6).
6. Her iki oyuncunun bağlantı ağlarını yeniden hesapla.
7. Mühür ve Birleşim sayaçlarını güncelle.
8. Önce zafer koşullarını, ardından beraberlik koşullarını değerlendir.
9. Hamle geçmişini ve `state_hash` kaydını ekle.
10. Sırayı rakibe geçir.

## 4. Baskı, Direnç ve Ele Geçirme

Bir rakip taşın normal baskıyla ele geçirilmesi için **ikisi birden** gerekir:
1. Hedefin en az **2 farklı komşu dost saldıran taşı** bulunması,
2. `Toplam Baskı >= Temel Direnç + (komşu dost başka Hisar varsa 1, yoksa 0)`.

- Ele geçirilen taşlar saldıranın kontrolündeki **esir havuzuna** (rakibin kurtarılabilir esirleri) taşınır.
- **Halka Formasyonu istisnası:** Bir rakip taşın 6 komşusu da dost taşla çevrelenirse direnç dikkate alınmadan ele geçirilir.

## 5. Bağlantı Ağı ve Formasyonlar

- **Aktif ağ:** BFS/DFS grafında (komşu dost taşlar + Düğüm 2-mesafe köprüleri + Hat formasyonu uç uzantıları) oyuncunun kendi başlangıç bölgesindeki en az bir dost taşa ulaşan bileşenler aktiftir.
- **Aktif olmayan taşlar:** Hareket edebilir, baskı uygulayabilir, Hisar savunması verebilir; ancak **mühür etkinleştiremez** ve **Eviren dönüşümü yapamaz**.
- **Hat formasyonu:** Aynı eksende 3 bitişik dost taş → uç taşlar, hattın devam yönünde 1 boş hücre üzerinden dost taşla uzak ağ bağlantısı kurar.
- **Üçgen formasyonu:** Birbirine karşılıklı komşu 3 dost taş → aktif üçgen içindeki Eviren aynı üçgendeki dost Kök'ü dönüştürebilir.
- **Halka formasyonu:** Bir hücrenin 6 komşusunun tamamı dost taş → ortadaki rakip taş dirençten bağımsız ele geçirilir.
- Formasyonlar otomatik Öz üretmez.

## 6. Öz Ekonomisi

- Başlangıç: **3 Öz** | Kapasite: **6 Öz** | Pasif üretim: **0** | Ele geçirme ödülü: **+1 Öz** (kapasiteyi aşmaz).
- Maliyetler: Hareket `0`, Rezerv yerleştirme `1`, Kök esiri kurtarma `2`, Özel taş esiri kurtarma `3`, Taş dönüştürme `2`, Rakip esiri kalıcı yok etme `2`.
- Rezerv ve kurtarılan esirler yalnızca kendi başlangıç bölgesindeki boş hücrelere yerleştirilir.

## 7. Zafer ve Beraberlik Koşulları

Zafer her zaman beraberlikten önce kontrol edilir:
1. **Mühür Zaferi:** 6 mühürden en az 4'ünü aktif ağdaki taşlarla kontrol et ve rakibin art arda 2 turunun sonuna kadar koru (bozulursa sayaç sıfırlanır).
2. **Birleşim Zaferi:** `(0,0)` merkezini işgal eden aktif ağı 6 dış köşeden en az 4'üne ulaştır ve rakibin 1 tam tur boyunca bozamamasını sağla.
3. **Tasfiye Zaferi:** Rakibin tahta + rezerv + kurtarılabilir esir toplam taş sayısını `<= 4` seviyesine indir.
4. **Ek Zaferler:** Teslim olma, sürenin bitmesi, 120 sn yeniden bağlanma süresinin dolması.
5. **Beraberlik:** 3 kez aynı tam oyun durumu (`state_hash`), art arda 2 pas, 40 bireysel tur boyunca ilerleme olmaması (ele geçirme, dönüşüm, yerleştirme veya mühür sahipliği değişimi yok), karşılıklı anlaşma.
