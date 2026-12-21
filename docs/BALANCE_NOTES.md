# VAREK — Denge Notları ve Kural Netleştirmeleri (Balance Notes)

- **Kural Sürümü:** `1.0.0`

Bu belge, oyunun sayısal denge parametrelerini ve kural metinlerinde belirsizlik doğurabilecek uç durumlar için alınan kararları gerekçeleriyle kaydeder.

## 1. Denge Sabitleri Kaynağı

Tüm sayısal değerler merkezi olarak `shared/ruleset/v1.0.0.json` içinde tutulur; istemci (`client/resources/`) ve sunucu bu tek kaynağı yansıtır.

## 2. Kural Netleştirmeleri (Edge Cases)

### BN-001 — Başlangıç Bölgeleri ve Tarafsız Hücre Sayımı
- **Durum:** `r <= -3` (Kızıl) için satırlar: `r=-4` (5 hücre), `r=-3` (6 hücre) → toplam **11 hücre**. `r >= 3` (Yeşim) için satırlar: `r=3` (6 hücre), `r=4` (5 hücre) → toplam **11 hücre**.
- **Özel hücreler:** Merkez `(0,0)` (1) + Altı Mühür (6) = **7 hücre**.
- **Kalan tarafsız hücre:** `61 - 11 - 11 - 7 = 32 hücre`. Şartnameyle birebir uyumludur.

### BN-002 — Dış Köşeler ve Başlangıç Bölgesi Kesişimi
- **Gözlem:** 6 dış köşeden `(4,-4)` ve `(0,-4)` Kızıl başlangıç bölgesinde (`r=-4`), `(-4,4)` ve `(0,4)` Yeşim başlangıç bölgesinde (`r=4`), `(4,0)` ve `(-4,0)` ise tarafsız alandadır.
- **Karar:** Birleşim Zaferi için köşelerin tamamı koordinat listesi üzerinden değerlendirilir; başlangıç bölgesinde bulunan köşeler ekstra özel muafiyet almaz. Aktif ağ `(0,0)` merkezini işgal edip bu 6 köşeden en az 4'üne ulaşmalıdır.

### BN-003 — Mühür Zaferi Sayacı ("Rakibin Art Arda İki Turunun Sonuna Kadar")
- **Karar:** Oyuncu P kendi turunun sonunda 6 mühürden >= 4'ünü aktif ağdaki taşlarla kontrol ediyorsa `seal_hold_turns[P]` sayacı başlar. Rakibin 1. turunun sonunda koşul hâlâ sağlanıyorsa sayaç `1`, rakibin 2. turunun sonunda hâlâ sağlanıyorsa sayaç `2` olur ve P **Mühür Zaferi** kazanır. Ara herhangi bir anda koşul bozulursa sayaç `0`'a sıfırlanır.

### BN-004 — Birleşim Zaferi Sayacı ("Rakibin Bir Tam Tur Boyunca Bozamaması")
- **Karar:** Oyuncu P kendi turunun sonunda merkez `(0,0)` dahil aktif ağını >= 4 dış köşeye ulaştırdığında `convergence_pending[P] = true` olur. Rakibin takip eden turunun sonunda koşul hâlâ bozulmamışsa P **Birleşim Zaferi** kazanır; aksi halde bayrak sıfırlanır.

### BN-005 — Hat Formasyonu Uzak Bağlantı Zincirleme Sınırı
- **Karar:** Aynı eksende 3+ bitişik dost taştan oluşan her Hat formasyonunun iki ucundan yalnızca hattın kendi ekseni boyunca 1 boş hücre atlayarak (`uzaklık = 2`) dost taşa ağ bağlantısı eklenir. Bu köprü Düğüm bağlantısı gibi yalnızca bağlantı ağı (BFS/DFS) için geçerlidir; baskı, savunma veya üçgen/halka sayımına katılmaz.

### BN-006 — Taş Dönüşümü Sonrası Hisar / Baskı Değerlendirmesi
- **Karar:** Eviren bir dost Kök'ü dönüştürdüğünde (ör. Kök → Kıran), dönüşüm o turun eylemi olarak hemen uygulanır ve aynı turun baskı/direnç adımında yeni türün baskı değeri geçerli olur. Dönüşüm yeni taş üretmez, var olan taşın `piece_id` kimliğini koruyarak türünü değiştirir.
