# VAREK — Online Multiplayer Onarım Raporu (Multiplayer Fix Report)

## Düzeltilen Kök Nedenler ve Değişen Dosyalar
1. **`MP-001` & `MP-006` (`online_lobby.gd`, `network_client.gd`):** Lobi açıldığında otomatik bağlantı, 6 sn zaman aşımı koruması ve gerçek `/ready` HTTP + WebSocket ping testi yapan **Bağlantı Teşhisi** paneli eklendi.
2. **`MP-002` (`server/src/index.ts`, `server/src/game/ruleEngine.ts`, `online_lobby.gd`):** Oda Adı, Renk seçimi, Süre ayarı, Manuel/Hazır açılış dizilimi, isteğe bağlı Şifre, Kodu Yapıştır ve 8 ayrı Türkçe hata kodu (`ROOM_NOT_FOUND`, `ROOM_FULL`, `MATCH_ALREADY_STARTED`, `ROOM_CLOSED`, `INVALID_ROOM_PASSWORD`, `SERVER_UNREACHABLE`, `UNAUTHORIZED`, `CONNECTION_TIMEOUT`) eklendi.
3. **`MP-003` & `MP-004` (`server/src/index.ts`, `match_screen.gd`, `network_client.gd`):** `MATCH_LOADED` saat senkron el sıkışması, sunucu taraflı authoritative saatler (`clocksMs`), gelen Beraberlik Teklifi Kabul/Ret modalı, `REMATCH_REQUEST` sonrası canlı sahne yenilemesi ve `VERIFY_HASH` otomatik senkron doğrulaması eklendi.
4. **`BUG-011` (`server/src/index.ts`):** `CREATE_ROOM` içinde boş `deploymentMode` alanının `"undefined"` olarak okunup manuel yerleştirmeyi atlaması düzeltildi.
5. **`MP-005` (`server/src/database/migrate.ts`, `render.yaml`, `railway.json`, `docs/DEPLOYMENT_GUIDE.md`):** Tek komutluk Neon SSL migration (`npm run db:migrate`) ve Render/Railway HTTPS+WSS dağıtım manifestleri eklendi.
