# VAREK — Bilinen Eksikler ve Engeller (Known Issues — v0.5.0)

1. **Gerçek İnternet Üzerinden 2 Farklı Ağda Canlı Multiplayer Testi (`BLOCKED`):**
   - `server/` v0.5.0 Render (`render.yaml`) ve Railway (`railway.json`) için Docker + Neon otomatik migration + HTTPS/WSS proxy uyumlu olarak hazırlandı ve iki bağımsız `dist/VAREK.exe` istemcisiyle yerel yetkili sunucuda oda kurma, hamle senkronu ve kopma/yeniden bağlanma %100 doğrulandı (`PASS`).
   - Ancak gerçek public internet üzerinde iki farklı ağdan canlı maç testi için Feyzo'nun Render/Railway ve Neon hesabıyla sunucuyu yayınlaması gerekir (`docs/DEPLOYMENT_GUIDE.md`). Bu doğrulama yapılmadan public internet multiplayer "tamamlandı" olarak işaretlenmemiştir.
2. **Godot Kurulu Olmayan Temiz Windows Bilgisayar Testi (`NOT TESTED`):**
   - `VAREK.exe` Embedded PCK ve gerekli `gdplanningai_rust.dll` ile paketlendi ve Godot'u başlatmadan bağımsız çalıştığı doğrulandı; ancak Godot/Node kurulu olmayan harici temiz bir Windows 10/11 bilgisayarda test henüz yapılmadı.
3. **Windows Code Signing (SmartScreen):**
   - `VAREK.exe` imzasız bağımsız geliştirici derlemesidir; yeni bilgisayarlarda Windows Defender SmartScreen uyarısı çıkarsa `Ek bilgi → Yine de çalıştır` gerekir (`dist/README.txt` içinde belgelendi).
4. **Git ve Docker CLI (`BLOCKED`):**
   - Bu Windows makinesinde `git` ve `docker` kurulu değildir; GitHub'a yükleme için Git kurulumu gerekir.
