# VAREK — Gerçek Zamanlı Multiplayer Protokolü (WebSocket)

- **Aktarım:** WSS (`wss://<host>/ws`)
- **Kimlik Doğrulama:** İlk el sıkışma / `AUTH` çerçevesi ile geçerli Access Token doğrulaması.
- **Yetki Modeli:** Tamamen Sunucu Yetkili (Authoritative Server). İstemci asla nihai oyun durumu göndermez; yalnızca eylem niyetini gönderir.

## 1. İstemci → Sunucu Mesajları

- `PING` `{ "type": "PING", "clientTime": 1700000000000 }`
- `ROOM_READY` `{ "type": "ROOM_READY", "roomCode": "A7K9Q2", "ready": true }`
- `ROOM_INVITE` `{ "type": "ROOM_INVITE", "roomCode": "A7K9Q2", "targetUserId": "uuid" }`
- `MAKE_MOVE`:
```json
{
  "type": "MAKE_MOVE",
  "matchId": "uuid",
  "requestId": "uuid",
  "expectedVersion": 12,
  "action": {
    "type": "MOVE",
    "pieceId": "crimson_root_01",
    "target": { "q": 1, "r": -2 }
  }
}
```
- `OFFER_DRAW` / `RESPOND_DRAW` / `RESIGN` / `REMATCH_REQUEST`
- `CHAT_MESSAGE` `{ "type": "CHAT_MESSAGE", "matchId": "uuid", "message": "..." }` (rate limit + spam korumalı)
- `SYNC_REQUEST` `{ "type": "SYNC_REQUEST", "matchId": "uuid", "lastKnownVersion": 12 }`

## 2. Sunucu → İstemci Mesajları

- `PONG` (ping/latency hesabı için)
- `ROOM_STATE` (oyuncular, hazır durumu, renk, süre, kural seti, seyirci izni)
- `MATCH_STARTED` (başlangıç durumu, başlangıç oyuncusu, saatler, `stateVersion: 0`)
- `STATE_UPDATE` (doğrulanmış hamle, yeni `stateVersion`, yeni `stateHash`, güncel saatler, ele geçirilen taşlar, zafer/beraberlik durumu)
- `MOVE_REJECTED` (`requestId`, deterministik hata kodu, güncel `stateVersion`)
- `PLAYER_DISCONNECTED` (`userId`, `graceSeconds: 120`) / `PLAYER_RECONNECTED`
- `MATCH_ENDED` (`winnerId`, `victoryType`, varsa sunucu hesaplı ELO değişimi)

## 3. Güvenilirlik Garantileri

- **Duplicate Request Koruması:** Sunucu maç başına işlenen `requestId` değerlerini önbellekte tutar; tekrarlanan istek ikinci kez uygulanmaz.
- **Sürüm Çakışması:** `expectedVersion != serverVersion` durumunda hamle reddedilir ve istemciye güncel durum senkronize edilir.
- **Yeniden Bağlanma:** Bağlantı koptuğunda 120 saniye tolerans tanınır; dönüşte tam sunucu durumu yeniden gönderilir.
