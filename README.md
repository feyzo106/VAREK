# VAREK

> **Güç, bağlantıdan doğar.** / *Power Through Connection.*

VAREK; şans faktörü ve gizli bilgi içermeyen, 61 hücreli altıgen tahta üzerinde oynanan iki kişilik, sıra tabanlı, rekabetçi 2D soyut strateji oyunudur.

## Proje Yapısı

- `client/` — Godot 4 (Compatibility Renderer, Typed GDScript, 2D) istemcisi
- `server/` — Node.js + TypeScript + Fastify + WebSocket + Drizzle ORM + Neon PostgreSQL yetkili sunucusu (Aşama 4+)
- `shared/` — Versiyonlanmış makine-okunabilir kurallar (`ruleset/v1.0.0.json`), JSON şemaları ve ortak test vektörleri
- `docs/` — Tasarım, kural kitabı, mimari, veritabanı, protokol, görev ve denge belgeleri

## Mevcut Aşama

**Aşama 1 — Foundation** tamamlanıyor. Güncel görev takibi için [docs/TASKS.md](docs/TASKS.md) ve [docs/DEVELOPMENT_PLAN.md](docs/DEVELOPMENT_PLAN.md) dosyalarına bakın.

## Hızlı Başlangıç (Client)

1. Godot 4.x (Compatibility Renderer) ile `client/project.godot` projesini açın.
2. Ana sahne olarak `res://scenes/main_menu/main_menu.tscn` çalışır.
3. Başsız (headless) otomatik testleri çalıştırmak için:

```powershell
& "<GODOT_EXE>" --headless --path ".\client" --script "res://tests/run_tests.gd"
```

## Dokümantasyon

- [Oyun Tasarım Belgesi](docs/GAME_DESIGN_DOCUMENT.md)
- [Kural Kitabı](docs/RULEBOOK.md)
- [Teknik Mimari](docs/ARCHITECTURE.md)
- [Veritabanı Şeması](docs/DATABASE_SCHEMA.md)
- [API Dokümantasyonu](docs/API_DOCUMENTATION.md)
- [Multiplayer Protokolü](docs/MULTIPLAYER_PROTOCOL.md)
- [Geliştirme Planı](docs/DEVELOPMENT_PLAN.md)
- [Görev Listesi](docs/TASKS.md)
- [Denge Notları](docs/BALANCE_NOTES.md)
- [Test Raporu](docs/TEST_REPORT.md)
- [Dağıtım Rehberi](docs/DEPLOYMENT_GUIDE.md)
- [Değişiklik Günlüğü](docs/CHANGELOG.md)
