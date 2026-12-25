extends Node
class_name SilverStrikeLAN

signal session_changed(active: bool, is_host: bool)
signal roster_changed(roster: Dictionary)
signal connection_status(message: String)

const DEFAULT_PORT := 24560
const PLAYER_CAPACITIES := [2, 4, 6, 8]

var is_host := false
var selected_capacity := 4
var player_roster: Dictionary = {}
var local_player_id := 1

func _ready() -> void:
    multiplayer.peer_connected.connect(_on_peer_connected)
    multiplayer.peer_disconnected.connect(_on_peer_disconnected)
    multiplayer.connected_to_server.connect(_on_connected_to_server)
    multiplayer.connection_failed.connect(_on_connection_failed)
    multiplayer.server_disconnected.connect(_on_server_disconnected)

func host_match(capacity: int, port: int = DEFAULT_PORT) -> Error:
    if not PLAYER_CAPACITIES.has(capacity):
        return ERR_INVALID_PARAMETER
    leave_match()
    selected_capacity = capacity
    var peer := ENetMultiplayerPeer.new()
    var result := peer.create_server(port, capacity - 1)
    if result != OK:
        connection_status.emit("HOST FAILED: %s" % error_string(result))
        return result
    multiplayer.multiplayer_peer = peer
    is_host = true
    local_player_id = multiplayer.get_unique_id()
    player_roster.clear()
    player_roster[local_player_id] = {"team": 0, "name": "HOST"}
    roster_changed.emit(player_roster.duplicate(true))
    session_changed.emit(true, true)
    connection_status.emit("ROOM READY — PORT %d — %d PLAYERS" % [port, capacity])
    return OK

func join_match(address: String, port: int = DEFAULT_PORT) -> Error:
    if address.strip_edges().is_empty():
        return ERR_INVALID_PARAMETER
    leave_match()
    var peer := ENetMultiplayerPeer.new()
    var result := peer.create_client(address.strip_edges(), port)
    if result != OK:
        connection_status.emit("JOIN FAILED: %s" % error_string(result))
        return result
    multiplayer.multiplayer_peer = peer
    is_host = false
    connection_status.emit("CONNECTING TO %s:%d" % [address, port])
    return OK

func leave_match() -> void:
    if multiplayer.multiplayer_peer != null:
        multiplayer.multiplayer_peer.close()
    multiplayer.multiplayer_peer = null
    is_host = false
    player_roster.clear()
    roster_changed.emit(player_roster.duplicate(true))
    session_changed.emit(false, false)

func get_team_for_peer(peer_id: int) -> int:
    if player_roster.has(peer_id):
        return int(player_roster[peer_id].get("team", 0))
    return 0

func _on_peer_connected(peer_id: int) -> void:
    if not multiplayer.is_server():
        return
    if player_roster.size() >= selected_capacity:
        multiplayer.multiplayer_peer.disconnect_peer(peer_id)
        return
    var blue_count := 0
    var red_count := 0
    for entry in player_roster.values():
        if int(entry.get("team", 0)) == 0:
            blue_count += 1
        else:
            red_count += 1
    var team := 0 if blue_count <= red_count else 1
    player_roster[peer_id] = {"team": team, "name": "PLAYER %02d" % peer_id}
    _broadcast_roster()
    connection_status.emit("PLAYER %d JOINED" % peer_id)

func _on_peer_disconnected(peer_id: int) -> void:
    if not multiplayer.is_server():
        return
    player_roster.erase(peer_id)
    _broadcast_roster()
    connection_status.emit("PLAYER %d LEFT" % peer_id)

func _on_connected_to_server() -> void:
    local_player_id = multiplayer.get_unique_id()
    session_changed.emit(true, false)
    connection_status.emit("CONNECTED — WAITING FOR ROOM DATA")
    request_roster.rpc_id(1)

func _on_connection_failed() -> void:
    connection_status.emit("CONNECTION FAILED")
    leave_match()

func _on_server_disconnected() -> void:
    connection_status.emit("HOST DISCONNECTED")
    leave_match()

func _broadcast_roster() -> void:
    roster_changed.emit(player_roster.duplicate(true))
    sync_roster.rpc(player_roster)

@rpc("any_peer", "call_remote", "reliable")
func request_roster() -> void:
    if not multiplayer.is_server():
        return
    var sender := multiplayer.get_remote_sender_id()
    sync_roster.rpc_id(sender, player_roster)

@rpc("authority", "call_remote", "reliable")
func sync_roster(roster: Dictionary) -> void:
    player_roster = roster.duplicate(true)
    roster_changed.emit(player_roster.duplicate(true))
    if player_roster.has(multiplayer.get_unique_id()):
        local_player_id = multiplayer.get_unique_id()
    session_changed.emit(true, multiplayer.is_server())

@rpc("any_peer", "call_remote", "reliable")
func request_team(team: int) -> void:
    if not multiplayer.is_server() or team not in [0, 1]:
        return
    var sender := multiplayer.get_remote_sender_id()
    if not player_roster.has(sender):
        return
    var entry: Dictionary = player_roster[sender]
    entry["team"] = team
    player_roster[sender] = entry
    _broadcast_roster()

func choose_team(team: int) -> void:
    if team not in [0, 1] or multiplayer.multiplayer_peer == null:
        return
    if multiplayer.is_server():
        var entry: Dictionary = player_roster.get(local_player_id, {"name": "HOST"})
        entry["team"] = team
        player_roster[local_player_id] = entry
        _broadcast_roster()
    else:
        request_team.rpc_id(1, team)


signal remote_player_state(peer_id: int, position: Vector3, yaw: float)

func publish_player_state(world_position: Vector3, yaw: float) -> void:
    if multiplayer.multiplayer_peer == null:
        return
    if multiplayer.is_server():
        relay_player_state.rpc(local_player_id, world_position, yaw)
    else:
        request_player_state.rpc_id(1, world_position, yaw)

@rpc("any_peer", "call_remote", "unreliable")
func request_player_state(world_position: Vector3, yaw: float) -> void:
    if not multiplayer.is_server():
        return
    var sender := multiplayer.get_remote_sender_id()
    if not player_roster.has(sender):
        return
    var safe_position := Vector3(
        clampf(world_position.x, -15.0, 15.0),
        clampf(world_position.y, 0.8, 2.2),
        clampf(world_position.z, -15.0, 15.0)
    )
    relay_player_state.rpc(sender, safe_position, yaw)

@rpc("authority", "call_local", "unreliable")
func relay_player_state(peer_id: int, world_position: Vector3, yaw: float) -> void:
    if peer_id == multiplayer.get_unique_id():
        return
    if not player_roster.has(peer_id):
        return
    remote_player_state.emit(peer_id, world_position, yaw)
