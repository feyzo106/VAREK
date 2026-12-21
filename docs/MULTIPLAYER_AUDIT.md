# VAREK — Online Multiplayer Kapsamlı Denetimi (Multiplayer Audit)

- **Denetim Tarihi:** 2026-12-21
- **Mimari:** `Godot Client A ↔ HTTPS/WSS ↔ Authoritative Game Server (Fastify + WS) ↔ SSL ↔ Neon PostgreSQL`

## 1. Tespit Edilen Gerçek Multiplayer Hataları ve Eksikleri

| ID | Öncelik | Dosya | Kök Neden | Çözüm |
|---|---|---|---|---|
| MP-001 | P0 | `client/scripts/ui/online_lobby.gd` | "Arkadaşlarla Oyna" açıldığında sunucuya otomatik bağlanmıyor; bağlantı kopukken "Oda Oluştur" / "Katıl" sessizce pasif kalıyor, bağlantı zaman aşımı yönetilmiyor ve yeniden deneme rehberi yok. | Lobi açılışında otomatik bağlantı denemesi, zaman aşımı (6 sn) tespiti, açık hata kodu eşlemesi ve tek tıkla "Yeniden Bağlan" + "Bağlantıyı Test Et" teşhis paneli ekle. |
| MP-002 | P0 | `client/scripts/ui/online_lobby.gd`, `server/src/index.ts` | Oda oluşturmada Oda Adı, Oyuncu Rengi seçimi, Hazır/Manuel Dizilim seçimi, Oda Şifresi ve Katılmada "Kodu Yapıştır" + `MATCH_ALREADY_STARTED` / `ROOM_CLOSED` ayrı hata kodları eksikti. | Sunucu `ActiveRoom` modelini ve Godot lobi arayüzünü bu alanlarla genişlet; tüm 8 katılma hata durumunu ayrı Türkçe açıklamalarla işle. |
| MP-003 | P0 | `client/scripts/ui/match_screen.gd`, `client/scripts/networking/network_client.gd` | Rakip `OFFER_DRAW` gönderdiğinde kabul/ret penceresi yoktu; `REMATCH_REQUEST` sonrası yeni `MATCH_STARTED` geldiğinde `MatchScreen` yeni maç durumuna sıfırlanmıyordu. | `NetworkClient`'a `draw_offered` sinyali ekle; `MatchScreen`'e gelen beraberlik teklifi modalı, `MATCH_STARTED` rövanş yenilemesi ve `MATCH_LOADED` onayı ekle. |
| MP-004 | P0 | `server/src/index.ts` | Maç başlarken iki istemcinin de sahneyi yüklemesini bekleyen `MATCH_LOADED` senkronizasyonu ve sunucu taraflı authoritative oyun saatleri (`clocks`) yoktu; ayrıca `VERIFY_HASH` geliştirici senkron doğrulama olayı eksikti. | Sunucuya `MATCH_LOADED`, authoritative saat takibi (`clocks` + increment), `REJECT_DRAW`, `VERIFY_HASH` (sapmada otomatik `STATE_SYNC`) ekle. |
| MP-005 | P0 | `server/`, `docs/DEPLOYMENT_GUIDE.md` | İnternet üzerinden farklı bilgisayarlardan erişilecek public HTTPS/WSS dağıtım manifestleri (`render.yaml`, `railway.json`) ve tek komutluk Neon SQL migration çalıştırıcısı (`npm run db:migrate`) eksikti. | `server/src/database/migrate.ts`, `render.yaml`, `railway.json` ekle; `DEPLOYMENT_GUIDE.md`'yi adım adım güncelle; public endpoint kurulmadan gerçek internet testini `BLOCKED` olarak koru. |
| MP-006 | P1 | `client/scripts/networking/network_client.gd`, `client/scripts/ui/online_lobby.gd` | Bağlantı Teşhis Ekranı (API `/health`, `/ready`, WebSocket durumu, kimlik doğrulama, gecikme, istemci/sunucu/ruleset sürümleri, son hata) eksikti. | Lobi ve Ayarlar içine gerçek HTTP (`HTTPRequest`) + WebSocket teşhis paneli ekle. |
