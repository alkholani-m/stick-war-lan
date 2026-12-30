extends Node

var selected_skin: String = "classic"
var remote_skin: String = "classic"
signal status_changed(text: String)
signal rooms_updated(rooms: Array)
signal match_ready()
signal peer_left()

const DEFAULT_PORT: int = 7777
const DISCOVERY_PORT: int = 47777
const SAVE_PATH: String = "user://stickwar_upgrades.save"
const MAX_UPGRADE_LVL: int = 3

const STATUES: Array = [
	{"id": 0, "code": "CLASSIC", "hp": 1000, "gold": 500, "passive": 15, "color": Color(0.18, 0.56, 0.96), "accent": Color(0.96, 0.80, 0.24)},
	{"id": 1, "code": "GOLD",    "hp": 900,  "gold": 750, "passive": 22, "color": Color(0.88, 0.68, 0.14), "accent": Color(1.00, 0.92, 0.48)},
	{"id": 2, "code": "AEGIS",   "hp": 1450, "gold": 450, "passive": 15, "color": Color(0.12, 0.76, 0.62), "accent": Color(0.75, 0.98, 0.92)},
]

var upgrade_points: int = 2
var local_upgrades: Dictionary = {"weapon": 0, "armor": 0, "miner": 0, "castle": 0}
var remote_upgrades: Dictionary = {"weapon": 0, "armor": 0, "miner": 0, "castle": 0}
var remote_parts: Dictionary = {}

var part_upgrades: Dictionary = {
	"miner_bag": 0, "miner_pickaxe": 0,
	"sword_blade": 0, "sword_helm": 0,
	"archer_bow": 0, "archer_quiver": 0,
	"spear_shield": 0, "spear_spear": 0, "spear_helm": 0,
	"magikill_staff": 0, "magikill_hat": 0,
	"giant_club": 0, "giant_helm": 0,
}

var mode: String = "solo"
var local_team: int = 0
var local_statue: int = 0
var remote_statue: int = 0
var room_name: String = "ROOM-1"
var active_port: int = DEFAULT_PORT

var peer: ENetMultiplayerPeer = null
var _udp_broadcaster: PacketPeerUDP = null
var _udp_listener: PacketPeerUDP = null
var _broadcast_timer: float = 0.0
var _prune_timer: float = 0.0
var _discovered_rooms: Dictionary = {}

func _ready() -> void:
	load_upgrades()
	multiplayer.peer_connected.connect(_on_peer_connected)
	multiplayer.peer_disconnected.connect(_on_peer_disconnected)
	multiplayer.connected_to_server.connect(_on_connected_to_server)
	multiplayer.connection_failed.connect(_on_connection_failed)
	multiplayer.server_disconnected.connect(_on_server_disconnected)

func load_upgrades() -> void:
	if not FileAccess.file_exists(SAVE_PATH): return
	var f = FileAccess.open(SAVE_PATH, FileAccess.READ)
	if not f: return
	var parsed = JSON.parse_string(f.get_as_text()); f.close()
	if typeof(parsed) == TYPE_DICTIONARY:
		upgrade_points = int(parsed.get("points", 2))
		var u = parsed.get("upgrades", {})
		if typeof(u) == TYPE_DICTIONARY:
			for k in ["weapon", "armor", "miner", "castle"]:
				local_upgrades[k] = clampi(int(u.get(k, 0)), 0, MAX_UPGRADE_LVL)
		var p = parsed.get("parts", {})
		if typeof(p) == TYPE_DICTIONARY:
			for pk in part_upgrades.keys():
				part_upgrades[pk] = clampi(int(p.get(pk, 0)), 0, MAX_UPGRADE_LVL)
		_sync_legacy_upgrades_from_parts()

func save_upgrades() -> void:
	var f = FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if not f: return
	f.store_string(JSON.stringify({
		"points": upgrade_points,
		"upgrades": local_upgrades,
		"parts": part_upgrades
	}))
	f.close()

func buy_upgrade(key: String) -> bool:
	if not local_upgrades.has(key) or upgrade_points <= 0 or int(local_upgrades[key]) >= MAX_UPGRADE_LVL: return false
	local_upgrades[key] = int(local_upgrades[key]) + 1
	upgrade_points -= 1
	save_upgrades()
	return true

func refund_upgrade(key: String) -> bool:
	if not local_upgrades.has(key) or int(local_upgrades[key]) <= 0: return false
	local_upgrades[key] = int(local_upgrades[key]) - 1
	upgrade_points += 1
	save_upgrades()
	return true

func buy_part_upgrade(part_key: String) -> bool:
	if not part_upgrades.has(part_key):
		return false
	if upgrade_points <= 0 or int(part_upgrades[part_key]) >= MAX_UPGRADE_LVL:
		return false
	part_upgrades[part_key] = int(part_upgrades[part_key]) + 1
	upgrade_points -= 1
	_sync_legacy_upgrades_from_parts()
	save_upgrades()
	return true

func refund_part_upgrade(part_key: String) -> bool:
	if not part_upgrades.has(part_key):
		return false
	if int(part_upgrades[part_key]) <= 0:
		return false
	part_upgrades[part_key] = int(part_upgrades[part_key]) - 1
	upgrade_points += 1
	_sync_legacy_upgrades_from_parts()
	save_upgrades()
	return true

func get_remote_part_level(part_key: String) -> int:
	return int(remote_parts.get(part_key, 0))

func get_part_level(part_key: String) -> int:
	return int(part_upgrades.get(part_key, 0))

func _sync_legacy_upgrades_from_parts() -> void:
	local_upgrades["miner"] = int(round((get_part_level("miner_bag") + get_part_level("miner_pickaxe")) * 0.5))
	local_upgrades["weapon"] = int(round((get_part_level("sword_blade") + get_part_level("archer_bow") + get_part_level("spear_spear") + get_part_level("magikill_staff") + get_part_level("giant_club")) / 5.0))
	local_upgrades["armor"] = int(round((get_part_level("sword_helm") + get_part_level("spear_shield") + get_part_level("spear_helm") + get_part_level("magikill_hat") + get_part_level("giant_helm")) / 5.0))

func award_match_points(amount: int = 2) -> void:
	upgrade_points += amount; save_upgrades()

func get_team_upgrades(team: int) -> Dictionary:
	return local_upgrades if team == local_team else remote_upgrades

func get_tier_tint(level: int) -> Color:
	match level:
		1: return Color("#b87333") # برونزي / جلدي
		2: return Color("#cbd5e1") # فضي / فولاذي
		3: return Color("#eab308") # ذهبي ملكي / إمبراطوري
		_: return Color("#1a1a1f") # أسود فحمي (المستوى 0)

func _process(delta: float) -> void:
	if _udp_broadcaster and mode == "host":
		_broadcast_timer -= delta
		if _broadcast_timer <= 0.0: _broadcast_timer = 0.8; _send_room_beacon()
	if _udp_listener:
		while _udp_listener.get_available_packet_count() > 0:
			var pkt: PackedByteArray = _udp_listener.get_packet()
			_handle_beacon(pkt.get_string_from_utf8(), _udp_listener.get_packet_ip())
		_prune_timer -= delta
		if _prune_timer <= 0.0: _prune_timer = 1.0; _prune_old_rooms()

func reset_network() -> void:
	stop_broadcast(); stop_discovery()
	if peer: peer.close(); peer = null
	multiplayer.multiplayer_peer = null; mode = "solo"; local_team = 0; remote_statue = 0

func start_solo(statue_id: int) -> void:
	reset_network(); mode = "solo"; local_team = 0; local_statue = statue_id; remote_statue = 0
	var avg_lvl: int = int((local_upgrades["weapon"] + local_upgrades["armor"] + local_upgrades["castle"]) / 3.0)
	remote_upgrades = {"weapon": maxi(0, avg_lvl - 1), "armor": maxi(0, avg_lvl - 1), "miner": 0, "castle": maxi(0, avg_lvl - 1)}
	get_tree().change_scene_to_file("res://scenes/battlefield.tscn")

func host_game(port: int, statue_id: int, p_room_name: String = "ROOM-1") -> Error:
	reset_network(); local_statue = statue_id; active_port = port
	room_name = p_room_name.strip_edges()
	if room_name == "": room_name = "ROOM-1"
	peer = ENetMultiplayerPeer.new()
	var err: Error = peer.create_server(port, 1)
	if err != OK: peer = null; status_changed.emit("HOST ERROR: %d" % err); return err
	multiplayer.multiplayer_peer = peer; mode = "host"; local_team = 0; start_broadcast()
	status_changed.emit("WAITING  %s:%d" % [get_local_ip(), port]); return OK

func join_game(ip: String, port: int, statue_id: int) -> Error:
	reset_network(); local_statue = statue_id; active_port = port
	var target_ip: String = ip.strip_edges()
	if target_ip == "": target_ip = "127.0.0.1"
	peer = ENetMultiplayerPeer.new()
	var err: Error = peer.create_client(target_ip, port)
	if err != OK: peer = null; status_changed.emit("JOIN ERROR: %d" % err); return err
	multiplayer.multiplayer_peer = peer; mode = "client"; local_team = 1
	status_changed.emit("CONNECTING  %s:%d" % [target_ip, port]); return OK

func start_broadcast() -> void:
	stop_broadcast(); _udp_broadcaster = PacketPeerUDP.new(); _udp_broadcaster.set_broadcast_enabled(true); _broadcast_timer = 0.0

func stop_broadcast() -> void:
	if _udp_broadcaster: _udp_broadcaster.close(); _udp_broadcaster = null

func _send_room_beacon() -> void:
	if not _udp_broadcaster: return
	var my_ip: String = get_local_ip()
	var data: PackedByteArray = ("SWL|%s|%d|%d|%s" % [room_name, active_port, local_statue, my_ip]).to_utf8_buffer()
	_udp_broadcaster.set_dest_address("255.255.255.255", DISCOVERY_PORT); _udp_broadcaster.put_packet(data)
	_udp_broadcaster.set_dest_address("127.0.0.1", DISCOVERY_PORT); _udp_broadcaster.put_packet(data)
	var parts: PackedStringArray = my_ip.split(".")
	if parts.size() == 4:
		var subnet_bcast: String = "%s.%s.%s.255" % [parts[0], parts[1], parts[2]]
		_udp_broadcaster.set_dest_address(subnet_bcast, DISCOVERY_PORT); _udp_broadcaster.put_packet(data)
	for hb in ["192.168.43.255", "192.168.49.255", "172.20.10.255"]:
		_udp_broadcaster.set_dest_address(hb, DISCOVERY_PORT); _udp_broadcaster.put_packet(data)

func start_discovery() -> void:
	stop_discovery(); _discovered_rooms.clear(); _udp_listener = PacketPeerUDP.new()
	if _udp_listener.bind(DISCOVERY_PORT, "0.0.0.0") != OK:
		status_changed.emit("SCAN BUSY (USE MANUAL IP)"); _udp_listener = null; return
	rooms_updated.emit([])

func stop_discovery() -> void:
	if _udp_listener: _udp_listener.close(); _udp_listener = null
	_discovered_rooms.clear()

func _handle_beacon(txt: String, sender_ip: String) -> void:
	var parts: PackedStringArray = txt.split("|")
	if parts.size() < 4 or parts[0] != "SWL": return
	var use_ip: String = sender_ip if sender_ip != "" else (parts[4] if parts.size() >= 5 else "127.0.0.1")
	var key: String = "%s:%d" % [use_ip, int(parts[2])]
	var is_new: bool = not _discovered_rooms.has(key)
	_discovered_rooms[key] = {"name": parts[1], "ip": use_ip, "port": int(parts[2]), "statue": clampi(int(parts[3]), 0, STATUES.size() - 1), "last_seen": Time.get_ticks_msec()}
	if is_new: rooms_updated.emit(_discovered_rooms.values())

func _prune_old_rooms() -> void:
	var now: int = Time.get_ticks_msec(); var changed: bool = false
	for k in _discovered_rooms.keys():
		if now - _discovered_rooms[k]["last_seen"] > 3500: _discovered_rooms.erase(k); changed = true
	if changed: rooms_updated.emit(_discovered_rooms.values())

func get_local_ip() -> String:
	var all_ips: PackedStringArray = IP.get_local_addresses()
	for addr in all_ips:
		if addr == "192.168.43.1" or addr == "192.168.49.1" or addr == "172.20.10.1":
			return addr
	for addr in all_ips:
		if addr.begins_with("192.168.") and ":" not in addr:
			return addr
	for addr in all_ips:
		if (addr.begins_with("172.") or addr.begins_with("10.")) and ":" not in addr:
			return addr
	return "127.0.0.1"

func is_lan() -> bool:
	return mode == "host" or mode == "client"

func get_team_statue_data(team: int) -> Dictionary:
	return STATUES[clampi(local_statue if team == local_team else remote_statue, 0, STATUES.size() - 1)]

func _on_peer_connected(_id: int) -> void:
	if mode == "host": stop_broadcast(); status_changed.emit("CONNECTED"); rpc("rpc_sync_setup", local_statue, local_upgrades, selected_skin, part_upgrades)
func _on_connected_to_server() -> void:
	stop_discovery(); status_changed.emit("CONNECTED"); rpc_id(1, "rpc_sync_setup", local_statue, local_upgrades, selected_skin, part_upgrades)
func _on_connection_failed() -> void:
	status_changed.emit("FAILED"); reset_network()
func _on_peer_disconnected(_id: int) -> void:
	status_changed.emit("DISCONNECTED"); peer_left.emit()
func _on_server_disconnected() -> void:
	status_changed.emit("HOST LOST"); peer_left.emit()

@rpc("any_peer", "reliable")
func rpc_sync_setup(statue_id: int, upg: Dictionary, skin_id: String = "classic", parts: Dictionary = {}) -> void:
	remote_parts = parts.duplicate()
	remote_skin = skin_id
	remote_statue = clampi(statue_id, 0, STATUES.size() - 1); remote_upgrades = upg.duplicate()
	if mode == "host":
		rpc("rpc_start_match", local_statue, remote_statue, local_upgrades, remote_upgrades, selected_skin, remote_skin, part_upgrades, remote_parts)
		_go_to_battlefield(local_statue, remote_statue, local_upgrades, remote_upgrades)

@rpc("authority", "reliable")
func rpc_start_match(host_statue: int, client_statue: int, host_upg: Dictionary, client_upg: Dictionary, host_skin: String = "classic", client_skin: String = "classic", host_parts: Dictionary = {}, client_parts: Dictionary = {}) -> void:
	remote_parts = client_parts.duplicate() if mode == "host" else host_parts.duplicate()
	remote_skin = client_skin if mode == "host" else host_skin
	_go_to_battlefield(host_statue, client_statue, host_upg, client_upg)

func _go_to_battlefield(host_statue: int, client_statue: int, host_upg: Dictionary, client_upg: Dictionary) -> void:
	stop_broadcast(); stop_discovery()
	if local_team == 0:
		local_statue = host_statue; remote_statue = client_statue
		local_upgrades = host_upg.duplicate(); remote_upgrades = client_upg.duplicate()
	else:
		local_statue = client_statue; remote_statue = host_statue
		local_upgrades = client_upg.duplicate(); remote_upgrades = host_upg.duplicate()
	match_ready.emit(); get_tree().change_scene_to_file("res://scenes/battlefield.tscn")

const _SkinDb = preload("res://scripts/utils/skin_db.gd")

func cycle_skin() -> String:
	var idx: int = _SkinDb.SKIN_ORDER.find(selected_skin)
	if idx == -1:
		idx = 0
	idx = (idx + 1) % _SkinDb.SKIN_ORDER.size()
	selected_skin = _SkinDb.SKIN_ORDER[idx]
	return selected_skin
