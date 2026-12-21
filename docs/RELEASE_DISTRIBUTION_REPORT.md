# VAREK — Windows x64 Bağımsız Dağıtım & Yayınlama Raporu (v0.5.0)

## 1. Üretilen Dağıtım Paketleri
- **`dist/VAREK.exe`** (`115.9 MB`): Godot 4.7.2-stable Windows x86_64 Release export (**Embedded PCK** tek dosya; `Cinzel` + `Inter` fontları, `translations.json` TR/EN, `ruleset_v1.0.0.json`, `network_config.json`, tüm SVG ve sahneler gömülü; testler, loglar ve `.env` dosyaları hariç).
- **`dist/gdplanningai_rust.dll`** (`4.4 MB`): Godot proje eklentisi runtime DLL'i (otomatik paketlendi).
- **`dist/server_config.json`**: Canlı Render/Railway HTTPS oyun sunucusu adresi (EXE'yi yeniden derlemeden güncellenebilir; şifre veya gizli anahtar içermez).
- **`dist/README.txt`**: Oyuncular için kurulum gerektirmeyen kullanım ve online bağlantı rehberi.
- **`VAREK-Windows-x64.zip`** (`44.4 MB`, CRC32 doğrulandı): Doğrudan paylaşılabilir arşiv.

## 2. Güvenlik ve Production Doğrulaması
- **Localhost / 127.0.0.1 Kaldırıldı:** Release build (`not OS.has_feature("editor")`) varsayılan olarak `https://varek-authoritative-server.onrender.com` / `wss://varek-authoritative-server.onrender.com/ws` kullanır ve eski geliştirme `settings.cfg` içindeki `127.0.0.1` / `localhost` adreslerini otomatik yok sayar.
- **Sıfır Gizli Anahtar:** `dist/` ve `VAREK.exe` içerisinde `DATABASE_URL`, veritabanı şifresi veya JWT sırrı bulunmaz.
- **Lokalizasyon PCK Hatası Düzeltildi:** İlk EXE duman testinde Godot 4 PCK export'unun ham `.csv` dosyasını çıkardığı yakalandı; `translations.json` (112 TR + 112 EN) üretilip `LocalizationManager` güncellendi ve EXE içinde `loc_ok=true`, sıfır `ERROR:` satırı doğrulandı.

## 3. Test Matrisi (Dürüst Durum Raporu)
| Test | Durum | Kanıt |
|---|---|---|
| Godot 4.7.2 Export Template (Windows x64 Release) | **PASS** | `windows_release_x86_64.exe` (109.2 MB, CRC32 OK) |
| Windows x64 Release Export (Embedded PCK) | **PASS** | `EXPORT3_EXIT: 0`, `dist/VAREK.exe` (115.9 MB) |
| `VAREK-Windows-x64.zip` Paketleme & Bütünlük | **PASS** | `46,551,083` bayt, `ZIP_CRC_CHECK: OK` |
| Bağımsız `VAREK.exe` Duman Testi (Godot olmadan) | **PASS** | `SMOKE3_EXIT: 0`, `release=true`, `loc_ok=true`, HTTPS/WSS |
| 2 Bağımsız `VAREK.exe` İstemcisi Canlı Multiplayer + Kopma/Yeniden Bağlanma | **PASS** | `HOST_EXE_EXIT: 0`, `GUEST_EXE_EXIT: 0`, Oda `Q2TPAL`, eşleşen SHA-256 `6b52c43ca51b`, `reconn=OK` |
| Sunucu v0.5.0 Derleme & Birim/WS Testleri | **PASS** | `tsc` `EXIT 0`, `5/5 PASS` (`trustProxy`, 25 sn WS ping, Neon `AUTO_MIGRATE`, 120 sn `STATE_SYNC`) |
| Godot Çekirdek Kural Testleri | **PASS** | `123/123 PASS` |
| **Gerçek İnternet Üzerinden 2 Farklı Ağda Canlı Maç** | **BLOCKED** | Feyzo'nun Render/Railway + Neon hesabıyla public HTTPS/WSS dağıtımı bekleniyor (`docs/DEPLOYMENT_GUIDE.md`) — bu doğrulanmadan online internet multiplayer "tamamlandı" işaretlenmemiştir |
| **Godot Kurulu Olmayan Temiz Windows PC Testi** | **NOT TESTED** | Harici temiz bir Windows 10/11 bilgisayarda `VAREK-Windows-x64.zip` çalıştırma testi bekleniyor |
