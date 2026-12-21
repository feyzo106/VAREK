extends Node

## Authoritative WebSocket & REST client for VAREK Online Multiplayer (v0.5.0).
## Supports HTTPS/WSS, automatic 120s reconnection with STATE_SYNC match resume,
## 12s connect timeout (Render/Railway cold-start friendly), HTTP /ready diagnostics,
## Room Create/Join/Ready/Start, MATCH_LOADED clock sync, authoritative clocks,
## Draw/Rematch, Heartbeat PING/PONG latency measurement, and VERIFY_HASH auto-resync.

signal connection_changed(connected: bool)
signal authenticated(user_id: String, username: String, is_guest: bool)
signal room_updated(room_data: Dictionary)
signal match_started(match_id: String, room_code: String, your_color: String, opp_name: String, state_dict: Dictionary)
signal game_state_updated(state_dict: Dictionary)
signal clocks_updated(clocks_ms: Dictionary)
signal move_rejected(code: String)
signal chat_received(sender: String, message: String)
signal draw_offered(from_name: String)
signal draw_rejected()
signal match_ended(winner: String, victory_type: String)
signal opponent_disconnected(grace_seconds: int)
signal opponent_reconnected(username: String)
signal reconnecting_tick(seconds_remaining: int)
signal reconnected_to_match(match_id: String)
signal error_received(code: String)
signal diagnostics_completed(report: Dictionary)

const CLIENT_VERSION: String = "0.5.0"
const PING_INTERVAL_SEC: float = 10.0
const RECONNECT_INTERVAL_SEC: float = 3.0
const CONNECT_TIMEOUT_SEC: float = 12.0
const RECONNECT_GRACE_SEC: float = 120.0

var _ws := WebSocketPeer.new()
var _was_connected: bool = false
var _should_reconnect: bool = false
var _connecting_elapsed: float = 0.0
var _reconnect_timer: float = 0.0
var _disconnect_elapsed: float = 0.0
var _last_tick_sent: int = -1
var _ping_timer: float = 0.0
var _last_ping_sent_ms: int = 0

var user_id: String = ""
var username: String = "Stratejist"
var access_token: String = ""
var is_authenticated: bool = false
var current_room: Dictionary = {}
var ping_ms: int = 0
var last_error: String = ""
var server_version: String = "-"
var server_ruleset_version: String = "-"


func is_connected_ws() -> bool:
	return _ws.get_ready_state() == WebSocketPeer.STATE_OPEN


func connect_to_server(guest_name: String = "", token: String = "") -> void:
	if not guest_name.strip_edges().is_empty():
		username = guest_name.strip_edges()
	access_token = token
	last_error = ""
	_disconnect_elapsed = 0.0
	_last_tick_sent = -1
	_should_reconnect = true
	_open_socket()


func disconnect_from_server() -> void:
	_should_reconnect = false
	is_authenticated = false
	current_room.clear()
	_disconnect_elapsed = 0.0
	_last_tick_sent = -1
	if _ws.get_ready_state() == WebSocketPeer.STATE_OPEN or _ws.get_ready_state() == WebSocketPeer.STATE_CONNECTING:
		_ws.close(1000, "client_disconnect")
	_was_connected = false
	connection_changed.emit(false)


func _get_ws_url() -> String:
	if SettingsManager != null and not SettingsManager.server_ws_url.is_empty():
		return SettingsManager.server_ws_url
	return SettingsManager.DEFAULT_PROD_WS if SettingsManager != null else "wss://varek-authoritative-server.onrender.com/ws"


func _get_http_url() -> String:
	if SettingsManager != null and not SettingsManager.server_http_url.is_empty():
		return SettingsManager.server_http_url
	return SettingsManager.DEFAULT_PROD_HTTP if SettingsManager != null else "https://varek-authoritative-server.onrender.com"


func _open_socket() -> void:
	var ws_url: String = _get_ws_url()
	_ws = WebSocketPeer.new()
	_connecting_elapsed = 0.0
	var err: Error = _ws.connect_to_url(ws_url)
	if err != OK:
		last_error = "SERVER_UNREACHABLE"
		error_received.emit("SERVER_UNREACHABLE")


func _process(delta: float) -> void:
	_ws.poll()
	var state: WebSocketPeer.State = _ws.get_ready_state()

	if state == WebSocketPeer.STATE_CONNECTING:
		_connecting_elapsed += delta
		if _connecting_elapsed >= CONNECT_TIMEOUT_SEC:
			_connecting_elapsed = 0.0
			_ws.close(1000, "timeout")
			last_error = "CONNECTION_TIMEOUT"
			error_received.emit("CONNECTION_TIMEOUT")
	elif state == WebSocketPeer.STATE_OPEN:
		_connecting_elapsed = 0.0
		_disconnect_elapsed = 0.0
		_last_tick_sent = -1
		if not _was_connected:
			_was_connected = true
			connection_changed.emit(true)
			_send_authenticate()
		_ping_timer += delta
		if _ping_timer >= PING_INTERVAL_SEC:
			_ping_timer = 0.0
			_last_ping_sent_ms = Time.get_ticks_msec()
			send_ws({"type": "PING", "clientTime": _last_ping_sent_ms})
		while _ws.get_available_packet_count() > 0:
			var raw: String = _ws.get_packet().get_string_from_utf8()
			_handle_message(raw)
	elif state == WebSocketPeer.STATE_CLOSED:
		if _was_connected:
			_was_connected = false
			is_authenticated = false
			connection_changed.emit(false)
		if _should_reconnect:
			_disconnect_elapsed += delta
			var rem: int = maxi(0, int(ceilf(RECONNECT_GRACE_SEC - _disconnect_elapsed)))
			if rem != _last_tick_sent:
				_last_tick_sent = rem
				reconnecting_tick.emit(rem)
			if _disconnect_elapsed >= RECONNECT_GRACE_SEC:
				_should_reconnect = false
				last_error = "RECONNECT_WINDOW_EXPIRED"
				error_received.emit("RECONNECT_WINDOW_EXPIRED")
				return
			_reconnect_timer += delta
			if _reconnect_timer >= RECONNECT_INTERVAL_SEC:
				_reconnect_timer = 0.0
				_open_socket()


func _send_authenticate() -> void:
	var payload: Dictionary = {"type": "AUTHENTICATE", "guestName": username}
	if not access_token.is_empty():
		payload["token"] = access_token
	if not user_id.is_empty():
		payload["userId"] = user_id
	send_ws(payload)


func send_ws(payload: Dictionary) -> bool:
	if not is_connected_ws():
		last_error = "SERVER_UNREACHABLE"
		error_received.emit("SERVER_UNREACHABLE")
		return false
	var err: Error = _ws.send_text(JSON.stringify(payload))
	return err == OK


func create_room(
	password: String = "",
	time_control: String = "rapid",
	room_name: String = "",
	host_color: String = "crimson",
	deployment_mode: String = "manual"
) -> void:
	send_ws({
		"type": "CREATE_ROOM",
		"roomName": room_name,
		"password": password,
		"timeControl": time_control,
		"hostColor": host_color,
		"deploymentMode": deployment_mode,
	})


func join_room(room_code: String, password: String = "") -> void:
	send_ws({"type": "JOIN_ROOM", "roomCode": room_code.strip_edges().to_upper(), "password": password})


func leave_room() -> void:
	if is_connected_ws():
		send_ws({"type": "PLAYER_LEFT"})
	current_room.clear()


func set_ready(ready_flag: bool) -> void:
	send_ws({"type": "PLAYER_READY", "roomCode": str(current_room.get("roomCode", "")), "ready": ready_flag})


func start_match() -> void:
	send_ws({"type": "START_MATCH", "roomCode": str(current_room.get("roomCode", ""))})


func send_match_loaded(match_id: String) -> void:
	if is_connected_ws():
		send_ws({"type": "MATCH_LOADED", "matchId": match_id})


func send_verify_hash(match_id: String, state_hash: String) -> void:
	if is_connected_ws():
		send_ws({"type": "VERIFY_HASH", "matchId": match_id, "stateHash": state_hash})


func request_sync(match_id: String) -> void:
	if is_connected_ws():
		send_ws({"type": "REQUEST_SYNC", "matchId": match_id})


func send_move(match_id: String, expected_version: int, action: Dictionary) -> void:
	var req_id: String = "%s_%d_%d" % [user_id.substr(0, 8), Time.get_ticks_msec(), randi() % 100000]
	send_ws({
		"type": "MAKE_MOVE",
		"matchId": match_id,
		"requestId": req_id,
		"expectedVersion": expected_version,
		"action": action,
	})


func send_chat(match_id: String, message: String) -> void:
	send_ws({"type": "CHAT_MESSAGE", "matchId": match_id, "message": message})


func run_connection_diagnostics() -> void:
	var base_http: String = _get_http_url()
	var req := HTTPRequest.new()
	req.timeout = 8.0
	add_child(req)
	var start_ms: int = Time.get_ticks_msec()
	req.request_completed.connect(func(result: int, code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
		var rtt: int = maxi(1, Time.get_ticks_msec() - start_ms)
		var report: Dictionary = {
			"http_ok": result == HTTPRequest.RESULT_SUCCESS and code == 200,
			"http_code": code,
			"ws_connected": is_connected_ws(),
			"authenticated": is_authenticated,
			"ping_ms": ping_ms if ping_ms > 0 else rtt,
			"client_version": CLIENT_VERSION,
			"server_version": server_version,
			"ruleset_version": server_ruleset_version,
			"database_status": "unknown",
			"last_error": last_error,
			"server_url": base_http,
		}
		if report["http_ok"]:
			var parsed: Variant = JSON.parse_string(body.get_string_from_utf8())
			if typeof(parsed) == TYPE_DICTIONARY:
				var d := parsed as Dictionary
				server_version = str(d.get("serverVersion", "-"))
				server_ruleset_version = str(d.get("rulesetVersion", "1.0.0"))
				report["server_version"] = server_version
				report["ruleset_version"] = server_ruleset_version
				report["database_status"] = str(d.get("database", "unknown"))
		else:
			report["last_error"] = "HTTP_UNREACHABLE (code=%d)" % code
		req.queue_free()
		diagnostics_completed.emit(report)
	)
	var err: Error = req.request(base_http + "/ready")
	if err != OK:
		req.queue_free()
		diagnostics_completed.emit({
			"http_ok": false,
			"http_code": 0,
			"ws_connected": is_connected_ws(),
			"authenticated": is_authenticated,
			"ping_ms": 0,
			"client_version": CLIENT_VERSION,
			"server_version": "-",
			"ruleset_version": "-",
			"database_status": "unreachable",
			"last_error": "HTTP_REQUEST_INIT_FAILED",
			"server_url": base_http,
		})


func _handle_message(raw: String) -> void:
	var parsed: Variant = JSON.parse_string(raw)
	if typeof(parsed) != TYPE_DICTIONARY:
		return
	var msg: Dictionary = parsed as Dictionary
	var mtype: String = str(msg.get("type", ""))
	match mtype:
		"PONG":
			if _last_ping_sent_ms > 0:
				ping_ms = maxi(1, Time.get_ticks_msec() - _last_ping_sent_ms)
		"AUTHENTICATED":
			user_id = str(msg.get("userId", ""))
			username = str(msg.get("username", username))
			is_authenticated = true
			last_error = ""
			authenticated.emit(user_id, username, bool(msg.get("isGuest", true)))
		"ROOM_CREATED", "PLAYER_JOINED", "ROOM_UPDATED":
			current_room = msg.get("room", {})
			room_updated.emit(current_room)
		"MATCH_STARTED":
			var mid: String = str(msg.get("matchId", ""))
			var rcode: String = str(msg.get("roomCode", ""))
			var my_col: String = str(msg.get("yourColor", "crimson"))
			var opp_n: String = str(msg.get("opponentName", "Rakip"))
			var st: Dictionary = msg.get("state", {})
			MatchSession.configure_online(mid, rcode, my_col, opp_n, st)
			if msg.has("clocksMs"):
				clocks_updated.emit(msg["clocksMs"])
			match_started.emit(mid, rcode, my_col, opp_n, st)
		"GAME_STATE_UPDATED":
			if msg.has("clocksMs"):
				clocks_updated.emit(msg["clocksMs"])
			game_state_updated.emit(msg.get("state", {}))
		"STATE_SYNC":
			var st: Dictionary = msg.get("state", {})
			var mid: String = str(msg.get("matchId", ""))
			if msg.has("yourColor") and not mid.is_empty():
				MatchSession.configure_online(
					mid,
					str(msg.get("roomCode", MatchSession.online_room_code)),
					str(msg.get("yourColor", MatchSession.player_color)),
					str(msg.get("opponentName", MatchSession.online_opponent_name)),
					st
				)
				reconnected_to_match.emit(mid)
			if msg.has("clocksMs"):
				clocks_updated.emit(msg["clocksMs"])
			game_state_updated.emit(st)
		"MOVE_REJECTED":
			var code: String = str(msg.get("code", "MOVE_REJECTED"))
			last_error = code
			move_rejected.emit(code)
		"CHAT_MESSAGE":
			chat_received.emit(str(msg.get("sender", "")), str(msg.get("message", "")))
		"OFFER_DRAW":
			draw_offered.emit(str(msg.get("from", "Rakip")))
		"REJECT_DRAW":
			draw_rejected.emit()
		"PLAYER_DISCONNECTED":
			opponent_disconnected.emit(int(msg.get("graceSeconds", 120)))
		"PLAYER_RECONNECTED":
			opponent_reconnected.emit(str(msg.get("username", "Rakip")))
		"MATCH_ENDED":
			match_ended.emit(str(msg.get("winner", "")), str(msg.get("victoryType", "")))
		"ERROR":
			last_error = str(msg.get("code", "ERROR"))
			error_received.emit(last_error)
