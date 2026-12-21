# VAREK — İnternete Açık Sunucu Dağıtım ve Yayınlama Rehberi (v0.5.0)

Bu rehber, iki farklı bilgisayardaki ve farklı internet bağlantılarındaki oyuncuların **port yönlendirme, Hamachi veya VPN olmadan** `VAREK.exe` üzerinden canlı maç yapabilmesi için gereken sunucu dağıtım adımlarını adım adım açıklar.

## Mimari
```text
VAREK.exe (Oyuncu A) ──HTTPS / WSS──► Authoritative Game Server (Render/Railway) ──SSL──► Neon PostgreSQL
VAREK.exe (Oyuncu B) ──HTTPS / WSS──►
```
- **Güvenlik kuralı:** `VAREK.exe` içinde kesinlikle `DATABASE_URL`, veritabanı şifresi veya JWT imzalama anahtarı bulunmaz. Tüm gizli anahtarlar yalnızca bulut sunucunun ortam değişkenlerinde (Environment Variables) tutulur.

---

## Adım 1 — Neon PostgreSQL Veritabanı (Ücretsiz Katman)
1. [neon.tech](https://neon.tech) üzerinden ücretsiz hesap açıp yeni bir proje (`varek-prod`) oluşturun.
2. **Connection Details** panelinden `sslmode=require` içeren PostgreSQL bağlantı adresini (`DATABASE_URL`) kopyalayın.
3. Sunucuda `AUTO_MIGRATE=true` etkin olduğundan, sunucu ilk başladığında `server/migrations/0001_initial_schema.sql` içindeki **13 tabloyu otomatik ve güvenli şekilde (`IF NOT EXISTS`)** oluşturur. (İsterseniz elle `npm run db:migrate:prod` de çalıştırabilirsiniz.)

---

## Adım 2 — Oyunu GitHub'a Yükleme
1. Bilgisayarınıza Git kurduktan sonra `VAREK/` klasörünü özel/açık bir GitHub deposuna gönderin (`.gitignore` sayesinde `.env` ve `dist/` hariç tutulur veya yalnızca kaynak kodlar gönderilir).

---

## Adım 3A — Render.com ile Tek Tıkla Dağıtım (Ücretsiz Katman Destekli)
Proje kökündeki `render.yaml` hazırdır:
1. [render.com](https://render.com) → **New +** → **Blueprint** → GitHub deponuzu seçin.
2. Render, `render.yaml` dosyasını otomatik okuyarak `varek-authoritative-server` Docker servisini oluşturur (`JWT_ACCESS_SECRET` ve `JWT_REFRESH_SECRET` otomatik üretilir, `AUTO_MIGRATE=true` ayarlıdır).
3. Render panelinde **Environment** kısmına Neon'dan kopyaladığınız `DATABASE_URL` değerini ekleyin.
4. Dağıtım tamamlandığında Render size otomatik **HTTPS + WSS** destekli bir adres verir:
   `https://varek-authoritative-server.onrender.com`
5. Doğrulama: Tarayıcıda `https://<adresiniz>/health` ve `https://<adresiniz>/ready` adreslerini açın (`"status": "ready"`, `"database": "connected"`).
> **Ücretsiz Katman Notu:** Render Free planı 15 dakika trafik olmazsa uyku moduna geçer; ilk bağlantıda uyanması 15–30 saniye sürebilir. `VAREK.exe` bu durumu Türkçe uyarıyla bildirir ve otomatik yeniden bağlanır. Kesintisiz 7/24 çalışma için ücretli plan gerekir (kullanıcı onayı olmadan etkinleştirilmez).

## Adım 3B — Railway.app ile Alternatif Dağıtım
Proje kökündeki `railway.json` hazırdır:
1. [railway.app](https://railway.app) → **New Project → Deploy from GitHub Repo** → `VAREK` deposunu seçin.
2. Railway, `railway.json` + `server/Dockerfile` ile servisi derler.
3. **Variables** bölümüne ekleyin:
   - `NODE_ENV=production`
   - `HOST=0.0.0.0`
   - `AUTO_MIGRATE=true`
   - `DATABASE_URL=<Neon SSL URL>`
   - `JWT_ACCESS_SECRET=<en az 32 karakter rastgele>`
   - `JWT_REFRESH_SECRET=<en az 32 karakter rastgele>`
   - `WS_RECONNECT_GRACE_SECONDS=120`
4. **Settings → Networking → Generate Domain** ile HTTPS/WSS alan adınızı oluşturun.

---

## Adım 4 — `VAREK.exe` Dağıtım Paketini Canlı Sunucuya Bağlama
Sunucunuzun canlı HTTPS adresini aldıktan sonra **VAREK.exe'yi yeniden derlemenize bile gerek yoktur**:
1. `dist/server_config.json` dosyasını açıp `server_http_url` değerini kendi canlı HTTPS adresinizle güncelleyin.
2. `VAREK-Windows-x64.zip` paketini arkadaşınızla paylaşın.
3. Arkadaşınız ZIP'i açıp `VAREK.exe`'yi çalıştırır → **Arkadaşlarla Oyna** → **Bağlantıyı Test Et** ile `HTTP 200 + WS BAĞLI` görür → 6 karakterli oda koduyla gerçek internet üzerinden maç oynarsınız!
