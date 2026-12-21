# VAREK — Görev Takibi (Tasks — v0.5.0)

## Tamamlanan Sistemler (PASS ✓)
- [x] **P0 Bağımsız Windows x64 Dağıtım Paketi (`dist/VAREK.exe` + `VAREK-Windows-x64.zip`):** Embedded PCK, `translations.json` TR/EN, `Cinzel` + `Inter` fontları, `server_config.json`, `README.txt`, sıfır gizli anahtar, sıfır release `localhost` — **Export, Smoke (`loc_ok=true`), ZIP CRC ve 2 Bağımsız `VAREK.exe` Multiplayer + Reconnect Testi PASS**
- [x] **P0 Production-Ready Authoritative Server v0.5.0:** Fastify 5 (`trustProxy`), WebSocket (25 sn keepalive), Drizzle ORM + Neon SSL otomatik idempotent migration (`AUTO_MIGRATE=true`), `render.yaml`, `railway.json`, `Dockerfile`, 120 sn yeniden bağlanma `STATE_SYNC` — **TS `tsc` + `5/5` Test PASS**
- [x] **P0 Temel Oynanış, 1080p Referans Arayüz, Profil & 29 Derslik Eğitim Akademisi:** `123/123` birim + `17/17` E2E + `9/9` Overhaul + `9/9` 1080p Görsel QA PASS

## Harici Hesap / Makine Bekleyenler (BLOCKED / NOT TESTED)
- [ ] **Gerçek İnternet Üzerinden 2 Farklı Ağda Canlı Maç (`BLOCKED`):** Feyzo'nun Render.com veya Railway.app + Neon PostgreSQL (`DATABASE_URL`) hesabıyla sunucuyu yayına alması, canlı HTTPS adresini `dist/server_config.json`'a yazması ve iki farklı internet bağlantısından canlı maç doğrulaması bekleniyor (`docs/DEPLOYMENT_GUIDE.md`)
- [ ] **Godot Kurulu Olmayan Temiz Windows PC Testi (`NOT TESTED`):** `VAREK-Windows-x64.zip` paketinin geliştirici araçları olmayan harici bir Windows 10/11 bilgisayarda çalıştırılıp doğrulanması bekleniyor
- [ ] **Git & GitHub Kaydı (`BLOCKED`):** Windows PATH'te `git` kurulu değil; kurulduktan sonra proje GitHub'a gönderilebilir
