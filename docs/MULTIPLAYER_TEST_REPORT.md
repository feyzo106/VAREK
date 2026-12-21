# VAREK — Multiplayer Test Raporu (Multiplayer Test Report)

- **Tarih:** 2026-12-21 | **Sunucu:** `server/` (Node.js v26.15.0, TypeScript, Fastify 5, `@fastify/websocket`, Drizzle ORM)
- **Komut:** `npm run build` (`EXIT 0`) ve `node --test --import tsx tests/server.test.ts` (**4/4 PASS**)

| Test Senaryosu | Durum | Not |
|---|---|---|
| `GET /health` ve `GET /ready` uç noktaları | PASS | HTTP 200; DB bağlı değilse dürüstçe `not_configured` raporlar |
| `shared/test_vectors` TS kural motoru eşitliği | PASS | 61 hücre, komşuluk, mesafe, baskı/Hisar/Akın/Düğüm doğrulandı |
| Argon2id şifre hashleme + 6 karakterli kriptografik oda kodu + ELO | PASS | Node 26 yerleşik `crypto.argon2Sync` ile doğrulandı |
| Canlı 2 WebSocket istemcisi: Auth → Oda Oluştur → Katıl → Hazır → Başlat | PASS | Aynı `matchId` ve başlangıç durumu iki istemciye yayınlandı |
| Sunucu taraflı hamle senkronizasyonu (`GAME_STATE_UPDATED`, `stateHash`) | PASS | İki istemci birebir aynı `stateVersion` ve `stateHash` aldı |
| Sıra dışı hamle (`NOT_YOUR_TURN`) ve tekrarlanan istek (`DUPLICATE_REQUEST`) reddi | PASS | Sunucu her iki geçersiz isteği reddetti |
| Bağlantı kopması (`PLAYER_DISCONNECTED`) ve yeniden bağlanma (`STATE_SYNC`, `PLAYER_RECONNECTED`) | PASS | İstemci yeniden bağlandığında güncel maç durumu geri yüklendi |
| Neon PostgreSQL canlı SSL bağlantısı ve migration uygulaması | BLOCKED | `.env` içinde gerçek `DATABASE_URL` bekleniyor |
| İki farklı fiziksel bilgisayar / farklı internet bağlantıları üzerinden üretim testi | BLOCKED | Harici sunucu dağıtımı (Render/Fly.io/Railway/VPS) ve kullanıcı onayı bekleniyor |
