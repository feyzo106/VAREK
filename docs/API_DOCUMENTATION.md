# VAREK — HTTP API Dokümantasyonu

- **Temel Çatı:** Node.js + TypeScript + Fastify
- **İletişim:** HTTPS + JSON (üretimde TLS zorunlu)
- **Kimlik Doğrulama:** `Authorization: Bearer <access_token>` (Access Token + HttpOnly/Body Refresh Token Rotation)

## 1. Sistem & Sağlık
- `GET /health` — Sunucu sağlık kontrolü (`200 OK`, sürüm ve `ruleset_version`).

## 2. Kimlik Doğrulama (`/api/v1/auth`)
- `POST /register` — Benzersiz kullanıcı adı + e-posta + güçlü şifre (Argon2id).
- `POST /login` — Access + Refresh token çifti döner.
- `POST /refresh` — Refresh token rotation (eski token iptal edilir; tekrar kullanım tespitinde oturum zinciri iptal edilir).
- `POST /logout` — Aktif yenileme oturumunu iptal eder.

> **Not:** E-posta doğrulama ve şifre sıfırlama akışları harici e-posta sağlayıcısı (`EMAIL_PROVIDER`) gerektirir; kullanıcı onayı olmadan ücretli servis etkinleştirilmez.

## 3. Profil & Ayarlar (`/api/v1/profile`, `/api/v1/settings`)
- `GET /api/v1/profile/me` / `PATCH /api/v1/profile/me`
- `GET /api/v1/profile/:username` (yalnızca herkese açık alanlar)
- `GET /api/v1/settings` / `PUT /api/v1/settings`

## 4. Arkadaşlar & Engelleme (`/api/v1/friends`)
- `GET /api/v1/friends` — Arkadaş listesi ve çevrimiçi/oyunda durumları.
- `GET /api/v1/friends/search?q=` — Kullanıcı adı veya benzersiz oyuncu kimliğiyle arama.
- `POST /api/v1/friends/requests` — Arkadaşlık isteği gönderme.
- `POST /api/v1/friends/requests/:id/accept|decline`
- `DELETE /api/v1/friends/:userId`
- `POST /api/v1/friends/block/:userId` / `DELETE /api/v1/friends/block/:userId`

## 5. Özel Odalar, Maç Geçmişi ve Liderlik Tablosu
- `POST /api/v1/rooms` — 6 karakterli kriptografik rastgele oda kodu oluşturur.
- `POST /api/v1/rooms/:code/join` — Kod (+ isteğe bağlı şifre) ile katılma.
- `GET /api/v1/matches/history` — Sayfalanmış maç geçmişi.
- `GET /api/v1/matches/:matchId/replay` — Hamle ve anlık görüntü tabanlı replay verisi.
- `GET /api/v1/leaderboard?mode=ranked&page=1` — ELO ve lig sıralaması.

> **Uygulama Durumu:** REST uç noktaları **Aşama 4** ve **Aşama 5–7** kapsamında uygulanacaktır.
