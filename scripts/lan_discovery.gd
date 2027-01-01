extends Node

signal games_changed(games: Array)

const NetConfig = preload("res://scripts/net_config.gd")

var listener := PacketPeerUDP.new()
var announcer := PacketPeerUDP.new()
var hosting := false
var host_name := "LAN"
var games: Dictionary = {}
var announce_timer := 0.0


func start_listener() -> void:
	listener.close()
	var err := listener.bind(NetConfig.LAN_DISCOVERY_PORT)
	if err != OK:
		listener.bind(0)
	listener.set_broadcast_enabled(true)


func start_host(room_name: String) -> void:
	hosting = true
	host_name = room_name
	announcer.set_broadcast_enabled(true)
	start_listener()


func stop_host() -> void:
	hosting = false


func _process(delta: float) -> void:
	if hosting:
		announce_timer -= delta
		if announce_timer <= 0.0:
			announce_timer = 1.0
			_announce()
	while listener.get_available_packet_count() > 0:
		var packet := listener.get_packet().get_string_from_utf8()
		var ip := listener.get_packet_ip()
		if packet.begins_with("SNOWBALL_LAN|"):
			var parts := packet.split("|")
			if parts.size() >= 3:
				games[ip] = {"ip": ip, "name": parts[1], "port": int(parts[2]), "seen": Time.get_ticks_msec()}
				games_changed.emit(games.values())


func _announce() -> void:
	var payload := "SNOWBALL_LAN|%s|%d" % [host_name, NetConfig.LAN_GAME_PORT]
	announcer.set_dest_address("255.255.255.255", NetConfig.LAN_DISCOVERY_PORT)
	announcer.put_packet(payload.to_utf8_buffer())
	announcer.set_dest_address("127.0.0.1", NetConfig.LAN_DISCOVERY_PORT)
	announcer.put_packet(payload.to_utf8_buffer())
