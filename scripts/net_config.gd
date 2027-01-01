extends RefCounted

## Single place for the online server address.
## Replace the placeholder after the Railway service has a public domain.
const DEFAULT_SERVER_URL := "wss://snowball-shooter-server.up.railway.app"
const DEFAULT_PORT := 9080
const HEALTH_PORT_OFFSET := 1
const TICK_HZ := 30
const INTERP_DELAY := 0.10
const RECONNECT_SECONDS := 30.0
const MAX_PLAYERS := 10
const LAN_GAME_PORT := 7777
const LAN_DISCOVERY_PORT := 7778
const PROTOCOL := 1


static func server_url(override_url: String = "") -> String:
	var chosen := override_url.strip_edges()
	if chosen.is_empty():
		chosen = DEFAULT_SERVER_URL
	if chosen.begins_with("https://"):
		chosen = "wss://" + chosen.substr(8)
	elif chosen.begins_with("http://"):
		chosen = "ws://" + chosen.substr(7)
	elif not chosen.begins_with("ws://") and not chosen.begins_with("wss://"):
		chosen = "wss://" + chosen
	return chosen


static func local_ws_url(port: int = DEFAULT_PORT) -> String:
	return "ws://127.0.0.1:%d" % port
