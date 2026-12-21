# VAREK — Online Multiplayer Test Raporu (Online Test Report)

- **Tarih:** 2026-12-21 | **Sunucu:** `varek-authoritative-server v0.3.0` (`Fastify 5 + @fastify/websocket + Drizzle ORM`)

| Test Maddesi | Durum | Kanıt |
|---|---|---|
| TypeScript sunucu 5/5 birim + canlı 2-WS tam maç testi (`tests/server.test.ts`) | **PASS** | `BUILD_EXIT=0`, `5/5 PASS` (Preset, `MATCH_LOADED`, `VERIFY_HASH`, Draw, Rematch, Reconnect) |
| Godot `OnlineLobby` otomatik bağlanma + Bağlantı Teşhisi (`GET /ready` + WS) | **PASS** | `05_online_lobby_diagnostics.png` (`HTTP 200`, `WS BAĞLI`, `Oturum DOĞRULANDI`) |
| 2 gerçek Godot `NetworkClient` istemcisi: Oda Oluştur (6 karakterli kod + şifre) → Katıl → Hazır → Başlat | **PASS** | `qa_overhaul_suite.gd` doğrulandı |
| 2 gerçek Godot istemcisinde BATTLE hamle + `stateHash` senkronizasyonu | **PASS** | Sunucu SHA-256 == Godot SHA-256 birebir eşit |
| 2 gerçek Godot istemcisinde Beraberlik Teklifi / Kabul ve Rövanş (`MATCH_STARTED`) | **PASS** | Yeni `matchId` iki istemciye yayınlandı |
| İki farklı fiziksel bilgisayar / farklı internet bağlantıları üzerinden public HTTPS/WSS maç testi | **BLOCKED** | Public bulut sunucu dağıtımı (Render/Railway) ve kullanıcı onayı gerekiyor |
| Neon PostgreSQL canlı SSL bağlantısı ve `npm run db:migrate` doğrulaması | **BLOCKED** | `.env` içinde gerçek Neon `DATABASE_URL` bekleniyor |
