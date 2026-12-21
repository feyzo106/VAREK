# VAREK — Teknik Mimari (Architecture)

## 1. Üst Düzey Sistem Topolojisi

```text
Godot 4 Client (2D, Compatibility Renderer, Typed GDScript)
   │  HTTPS (REST API: Auth, Profile, Friends, History, Leaderboard)
   │  WSS   (Real-time: Rooms, Matchmaking, Moves, Clocks, Chat, Resync)
   ▼
Authoritative Game Server (Node.js + TypeScript + Fastify + WebSocket)
   │  Drizzle ORM (Parameterized Queries, Migrations, SSL)
   ▼
Neon PostgreSQL
```

### Güvenlik ve Yetki Sınırı
- Godot istemcisi **asla** doğrudan PostgreSQL'e bağlanmaz.
- Bütün sırlar (`DATABASE_URL`, `JWT_ACCESS_SECRET`, `JWT_REFRESH_SECRET`) yalnızca sunucu ortamında yaşar.
- Online maçlarda oyun durumu, saat, ELO ve hamle geçerliliğinin tek otoritesi sunucudur.

## 2. Monorepo Yapısı

- `shared/` — Tek gerçeklik kaynağı:
  - `shared/ruleset/v1.0.0.json`: Tahta, taşlar, maliyetler, sınırlar, zafer/beraberlik sabitleri.
  - `shared/schemas/`: Hamle eylemleri, WS mesajları ve oyun durumu JSON şemaları.
  - `shared/test_vectors/`: Hem Godot (GDScript) hem Node.js (TypeScript) kural motorlarının birebir aynı sonucu üretmesi gereken ortak test vektörleri.
- `client/` — Godot 4.x 2D istemcisi:
  - `scripts/core/`: `GameConfig`, `LocalizationManager`, `ThemeManager`, `SceneRouter`.
  - `scripts/board/`: `HexCoord` (saf axial matematik), `BoardModel` (61 hücreli salt veri modeli), `HexBoardView` (çözünürlükten bağımsız 2D vektör çizim, kamera pan/zoom/döndürme, etkileşim).
  - `scripts/pieces/`: `PieceDefinition` (`Resource` sınıfı) + `resources/pieces/*.tres` veri varlıkları.
  - `scripts/rules/`: UI'dan tamamen ayrık deterministik kural motoru (`GameState`, `RuleEngine`, `NetworkGraph`, `FormationDetector`, `VictoryEvaluator`).
  - `scripts/ai/`: Arka plan thread üzerinde çalışan Minimax/Alpha-Beta/Zobrist/MCTS motoru (Aşama 6).
  - `scripts/networking/`: REST & WebSocket istemci katmanı (Aşama 5).
- `server/` — TypeScript + Fastify + WebSocket + Drizzle ORM yetkili sunucusu (Aşama 4–5).

## 3. İstemci İç Mimarisi (Godot 4)

- **Renderer:** `gl_compatibility` (Windows 10/11 başta olmak üzere Linux, macOS, Android, iOS ve Web uyumluluğu).
- **UI/Mantık Ayrımı:** `scripts/board/` ve `scripts/rules/` içindeki sınıflar `Node` bağımlılığı olmayan saf `RefCounted`/`Resource` sınıflarıdır; böylece başsız (`--headless`) birim testlerinde doğrudan çalışırlar.
- **Lokalizasyon:** `client/localization/translations.csv` + `LocalizationManager` autoload'u ile anlık `tr`/`en` geçişi; kod içine sabit metin gömülmez.
- **Tema & Erişilebilirlik:** `ThemeManager` autoload'u Obsidian Dark renk paletini ve 3 renk körlüğü modunu (Standart, Yüksek Kontrast, Sembol+Desen Destekli) yönetir.
- **Çözünürlük Bağımsızlığı:** 1920×1080 temel alınır (`canvas_items` + `expand`), 1280×720 dahil tüm oranlarda tahta dinamik ölçeklenir.

## 4. Determinizm ve Çift Motor Doğrulaması

- Hem GDScript hem TypeScript motorları `shared/ruleset/v1.0.0.json` parametrelerini referans alır.
- Taş kimlikleri, koordinat sıralaması ve `state_hash` üretimi deterministik kanonik sıralama ile yapılır.
- `shared/test_vectors/` altındaki JSON senaryoları her iki motorun CI/yerel testlerinde ortak doğrulama olarak çalıştırılır.
