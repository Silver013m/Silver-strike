extends Node
class_name SilverStrikeLAN

signal session_changed(active: bool, is_host: bool)
signal roster_changed(roster: Dictionary)
signal connection_status(message: String)
signal remote_player_state(peer_id: int, position: Vector3, yaw: float)
signal remote_player_action(peer_id: int, action: String, active: bool)
signal pvp_message(message: String)
signal score_changed(scores: Dictionary)
signal match_started
signal match_state_changed(state: Dictionary)
signal match_finished(winner_team: int, reason: String)
signal player_respawned(peer_id: int, world_position: Vector3)

const DEFAULT_PORT := 24560
const PLAYER_CAPACITIES := [2, 4, 6, 8]

var is_host := false
var selected_capacity := 4
var player_roster: Dictionary = {}
var local_player_id := 1
var player_positions: Dictionary = {}
var player_yaws: Dictionary = {}
var player_health: Dictionary = {}
var player_scores: Dictionary = {}
var shot_cooldowns: Dictionary = {}
var match_active := false
var match_duration := 300.0
var match_time_left := 300.0
var score_limit := 15
var team_scores := {0: 0, 1: 0}
var movement_times: Dictionary = {}
var respawn_timers: Dictionary = {}
var spawn_protection: Dictionary = {}
var state_broadcast_timer := 0.0
var player_ammo: Dictionary = {}
var reload_finish_times: Dictionary = {}

func _ready() -> void:
    set_process(true)
    multiplayer.peer_connected.connect(_on_peer_connected)
    multiplayer.peer_disconnected.connect(_on_peer_disconnected)
    multiplayer.connected_to_server.connect(_on_connected_to_server)
    multiplayer.connection_failed.connect(_on_connection_failed)
    multiplayer.server_disconnected.connect(_on_server_disconnected)

func _process(delta: float) -> void:
    if not is_host or not match_active:
        return
    match_time_left = maxf(0.0, match_time_left - delta)
    for peer_id in respawn_timers.keys():
        respawn_timers[peer_id] = float(respawn_timers[peer_id]) - delta
        if float(respawn_timers[peer_id]) <= 0.0:
            respawn_timers.erase(peer_id)
            _respawn_peer(int(peer_id))
    for peer_id in reload_finish_times.keys():
        var reload_data: Dictionary = reload_finish_times[peer_id]
        if Time.get_ticks_msec() / 1000.0 >= float(reload_data.get("finish", 0.0)):
            reload_finish_times.erase(peer_id)
            var weapon_index := int(reload_data.get("weapon", 0))
            var ammo_state: Dictionary = player_ammo.get(peer_id, {"ammo": [30, 40, 8], "reserve": [120, 160, 48]})
            var mags := [30, 40, 8]
            var ammo_list: Array = ammo_state.get("ammo", [30, 40, 8])
            var reserve_list: Array = ammo_state.get("reserve", [120, 160, 48])
            var needed := maxi(0, int(mags[weapon_index]) - int(ammo_list[weapon_index]))
            var loaded := mini(needed, int(reserve_list[weapon_index]))
            ammo_list[weapon_index] = int(ammo_list[weapon_index]) + loaded
            reserve_list[weapon_index] = int(reserve_list[weapon_index]) - loaded
            ammo_state["ammo"] = ammo_list
            ammo_state["reserve"] = reserve_list
            player_ammo[peer_id] = ammo_state
            _sync_ammo_to_peer(int(peer_id), false)
    for peer_id in spawn_protection.keys():
        spawn_protection[peer_id] = maxf(0.0, float(spawn_protection[peer_id]) - delta)
        if float(spawn_protection[peer_id]) <= 0.0:
            spawn_protection.erase(peer_id)
    state_broadcast_timer += delta
    if state_broadcast_timer >= 1.0:
        state_broadcast_timer = 0.0
        _broadcast_scores()
        sync_match_state.rpc(_make_match_state())
    if match_time_left <= 0.0:
        _finish_match("TIME LIMIT")

func _make_match_state() -> Dictionary:
    return {"time_left": match_time_left, "team_scores": team_scores.duplicate(true), "score_limit": score_limit, "active": match_active}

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
    player_positions.clear()
    player_yaws.clear()
    player_health.clear()
    player_scores.clear()
    shot_cooldowns.clear()
    player_ammo.clear()
    reload_finish_times.clear()
    movement_times.clear()
    respawn_timers.clear()
    spawn_protection.clear()
    match_active = false
    match_time_left = match_duration
    team_scores = {0: 0, 1: 0}
    player_roster[local_player_id] = {"team": 0, "name": "HOST"}
    player_health[local_player_id] = 100
    player_scores[local_player_id] = 0
    _initialize_player_ammo(local_player_id)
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
    player_positions.clear()
    player_yaws.clear()
    player_health.clear()
    player_scores.clear()
    shot_cooldowns.clear()
    player_ammo.clear()
    reload_finish_times.clear()
    movement_times.clear()
    respawn_timers.clear()
    spawn_protection.clear()
    match_active = false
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
    player_health[peer_id] = 100
    player_scores[peer_id] = 0
    _initialize_player_ammo(peer_id)
    _broadcast_roster()
    connection_status.emit("PLAYER %d JOINED" % peer_id)

func _on_peer_disconnected(peer_id: int) -> void:
    if not multiplayer.is_server():
        return
    player_roster.erase(peer_id)
    player_positions.erase(peer_id)
    player_yaws.erase(peer_id)
    player_health.erase(peer_id)
    player_scores.erase(peer_id)
    shot_cooldowns.erase(peer_id)
    player_ammo.erase(peer_id)
    reload_finish_times.erase(peer_id)
    movement_times.erase(peer_id)
    respawn_timers.erase(peer_id)
    spawn_protection.erase(peer_id)
    _broadcast_roster()
    _broadcast_scores()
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


func publish_player_state(world_position: Vector3, yaw: float) -> void:
    if multiplayer.multiplayer_peer == null:
        return
    if multiplayer.is_server():
        _store_player_state(local_player_id, world_position, yaw)
        relay_player_state.rpc(local_player_id, world_position, yaw)
    else:
        request_player_state.rpc_id(1, world_position, yaw)

@rpc("any_peer", "call_remote", "unreliable")
func request_player_state(world_position: Vector3, yaw: float) -> void:
    if not multiplayer.is_server():
        return
    var sender := multiplayer.get_remote_sender_id()
    if not player_roster.has(sender) or (match_active and int(player_health.get(sender, 100)) <= 0):
        return
    var safe_position := Vector3(
        clampf(world_position.x, -15.0, 15.0),
        clampf(world_position.y, 0.8, 2.2),
        clampf(world_position.z, -15.0, 15.0)
    )
    var now_ms := Time.get_ticks_msec()
    var previous_ms := int(movement_times.get(sender, now_ms - 100))
    var elapsed := clampf(float(now_ms - previous_ms) / 1000.0, 0.0, 0.25)
    movement_times[sender] = now_ms
    if match_active and player_positions.has(sender):
        var previous_position: Vector3 = player_positions[sender]
        var max_distance := 5.2 * elapsed + 0.9
        if previous_position.distance_to(safe_position) > max_distance:
            safe_position = previous_position.move_toward(safe_position, max_distance)
    _store_player_state(sender, safe_position, yaw)
    relay_player_state.rpc(sender, safe_position, yaw)

@rpc("authority", "call_local", "unreliable")
func relay_player_state(peer_id: int, world_position: Vector3, yaw: float) -> void:
    if peer_id == multiplayer.get_unique_id():
        return
    if not player_roster.has(peer_id):
        return
    remote_player_state.emit(peer_id, world_position, yaw)


func publish_player_action(action: String, active: bool) -> void:
    if multiplayer.multiplayer_peer == null or action not in ["shoot", "reload", "crouch", "jump"]:
        return
    if multiplayer.is_server():
        relay_player_action.rpc(local_player_id, action, active)
    else:
        request_player_action.rpc_id(1, action, active)

@rpc("any_peer", "call_remote", "reliable")
func request_player_action(action: String, active: bool) -> void:
    if not multiplayer.is_server() or action not in ["shoot", "reload", "crouch", "jump"]:
        return
    var sender := multiplayer.get_remote_sender_id()
    if not player_roster.has(sender) or not match_active:
        return
    relay_player_action.rpc(sender, action, active)

@rpc("authority", "call_local", "reliable")
func relay_player_action(peer_id: int, action: String, active: bool) -> void:
    if peer_id == multiplayer.get_unique_id() or not player_roster.has(peer_id):
        return
    remote_player_action.emit(peer_id, action, active)

func _store_player_state(peer_id: int, world_position: Vector3, yaw: float) -> void:
    player_positions[peer_id] = world_position
    player_yaws[peer_id] = wrapf(yaw, -PI, PI)

func _initialize_player_ammo(peer_id: int) -> void:
    player_ammo[peer_id] = {"ammo": [30, 40, 8], "reserve": [120, 160, 48]}

func _sync_ammo_to_peer(peer_id: int, reload_pending: bool) -> void:
    var ammo_state: Dictionary = player_ammo.get(peer_id, {"ammo": [30, 40, 8], "reserve": [120, 160, 48]})
    var ammo_list: Array = ammo_state.get("ammo", [30, 40, 8])
    var reserve_list: Array = ammo_state.get("reserve", [120, 160, 48])
    sync_player_ammo.rpc(peer_id, ammo_list.duplicate(), reserve_list.duplicate(), reload_pending)

@rpc("authority", "call_local", "reliable")
func sync_player_ammo(peer_id: int, ammo_list: Array, reserve_list: Array, reload_pending: bool) -> void:
    if peer_id != multiplayer.get_unique_id():
        return
    var game_node := get_parent()
    if game_node == null:
        return
    var local_player = game_node.get("player")
    if local_player != null and is_instance_valid(local_player):
        local_player.apply_authoritative_ammo(ammo_list, reserve_list, reload_pending)

func request_reload(weapon_index: int) -> void:
    if multiplayer.multiplayer_peer == null or weapon_index < 0 or weapon_index > 2:
        return
    if multiplayer.is_server():
        _process_reload_request(local_player_id, weapon_index)
    else:
        submit_reload.rpc_id(1, weapon_index)

@rpc("any_peer", "call_remote", "reliable")
func submit_reload(weapon_index: int) -> void:
    if multiplayer.is_server() and weapon_index >= 0 and weapon_index <= 2:
        _process_reload_request(multiplayer.get_remote_sender_id(), weapon_index)

func _process_reload_request(peer_id: int, weapon_index: int) -> void:
    if not match_active or not player_roster.has(peer_id) or reload_finish_times.has(peer_id):
        _sync_ammo_to_peer(peer_id, false)
        return
    var ammo_state: Dictionary = player_ammo.get(peer_id, {"ammo": [30, 40, 8], "reserve": [120, 160, 48]})
    var mags := [30, 40, 8]
    var ammo_list: Array = ammo_state.get("ammo", [30, 40, 8])
    var reserve_list: Array = ammo_state.get("reserve", [120, 160, 48])
    if int(ammo_list[weapon_index]) >= int(mags[weapon_index]) or int(reserve_list[weapon_index]) <= 0:
        _sync_ammo_to_peer(peer_id, false)
        return
    var reloads := [1.5, 1.35, 1.8]
    reload_finish_times[peer_id] = {"weapon": weapon_index, "finish": Time.get_ticks_msec() / 1000.0 + float(reloads[weapon_index])}
    _sync_ammo_to_peer(peer_id, true)

func request_shot(weapon_index: int, pitch: float) -> void:
    if multiplayer.multiplayer_peer == null:
        return
    if multiplayer.is_server():
        _process_authoritative_shot(local_player_id, weapon_index, pitch)
    else:
        submit_shot.rpc_id(1, weapon_index, pitch)

@rpc("any_peer", "call_remote", "reliable")
func submit_shot(weapon_index: int, pitch: float) -> void:
    if not multiplayer.is_server():
        return
    _process_authoritative_shot(multiplayer.get_remote_sender_id(), weapon_index, pitch)

func _process_authoritative_shot(shooter_id: int, weapon_index: int, pitch: float) -> void:
    if not match_active or not player_roster.has(shooter_id) or not player_positions.has(shooter_id):
        return
    if weapon_index < 0 or weapon_index > 2:
        return
    if int(player_health.get(shooter_id, 100)) <= 0 or reload_finish_times.has(shooter_id):
        return
    var now := Time.get_ticks_msec() / 1000.0
    var previous := float(shot_cooldowns.get(shooter_id, 0.0))
    var cooldowns := [0.22, 0.105, 0.72]
    if now - previous < cooldowns[weapon_index]:
        return
    shot_cooldowns[shooter_id] = now
    var ammo_state: Dictionary = player_ammo.get(shooter_id, {"ammo": [30, 40, 8], "reserve": [120, 160, 48]})
    var ammo_list: Array = ammo_state.get("ammo", [30, 40, 8])
    if int(ammo_list[weapon_index]) <= 0:
        return
    ammo_list[weapon_index] = int(ammo_list[weapon_index]) - 1
    ammo_state["ammo"] = ammo_list
    player_ammo[shooter_id] = ammo_state
    _sync_ammo_to_peer(shooter_id, false)
    var shooter_team := get_team_for_peer(shooter_id)
    var origin: Vector3 = player_positions[shooter_id] + Vector3(0.0, 1.45, 0.0)
    var yaw := float(player_yaws.get(shooter_id, 0.0))
    var safe_pitch := clampf(pitch, -1.25, 1.25)
    var direction := Vector3(sin(yaw) * cos(safe_pitch), -sin(safe_pitch), -cos(yaw) * cos(safe_pitch)).normalized()
    var ranges := [65.0, 42.0, 18.0]
    var damage := [34, 20, 14]
    var best_peer := -1
    var best_distance: float = float(ranges[weapon_index]) + 1.0
    for target_id in player_roster.keys():
        if int(target_id) == shooter_id or get_team_for_peer(int(target_id)) == shooter_team:
            continue
        if not player_positions.has(target_id) or int(player_health.get(target_id, 100)) <= 0 or respawn_timers.has(target_id):
            continue
        if float(spawn_protection.get(target_id, 0.0)) > 0.0:
            continue
        var target_position: Vector3 = player_positions[target_id] + Vector3(0.0, 0.9, 0.0)
        var offset := target_position - origin
        var along := offset.dot(direction)
        if along <= 0.0 or along > ranges[weapon_index]:
            continue
        var closest := origin + direction * along
        var miss_distance := closest.distance_to(target_position)
        if miss_distance <= 0.78 and along < best_distance:
            var ray_query := PhysicsRayQueryParameters3D.create(origin, target_position)
            var game_node := get_parent()
            if game_node is Node3D:
                var shooter_node = game_node.get("player")
                if shooter_node is CollisionObject3D:
                    ray_query.exclude = [shooter_node.get_rid()]
                var obstruction: Dictionary = game_node.get_world_3d().direct_space_state.intersect_ray(ray_query)
                if not obstruction.is_empty():
                    continue
            best_distance = along
            best_peer = int(target_id)
    if best_peer < 0:
        return
    player_health[best_peer] = maxi(0, int(player_health.get(best_peer, 100)) - damage[weapon_index])
    if int(player_health[best_peer]) <= 0:
        player_scores[shooter_id] = int(player_scores.get(shooter_id, 0)) + 1
        var scoring_team := get_team_for_peer(shooter_id)
        team_scores[scoring_team] = int(team_scores.get(scoring_team, 0)) + 1
        respawn_timers[best_peer] = 3.0
        player_health[best_peer] = 0
        broadcast_pvp_event.rpc("PLAYER %d ELIMINATED — POINT TO %d" % [best_peer, shooter_id])
        _broadcast_scores()
        if int(team_scores[scoring_team]) >= score_limit:
            _finish_match("SCORE LIMIT")
    else:
        broadcast_pvp_event.rpc("HIT — PLAYER %d: %d HP" % [best_peer, int(player_health[best_peer])])
        _broadcast_scores()

func start_team_match() -> bool:
    if not multiplayer.is_server() or multiplayer.multiplayer_peer == null:
        return false
    if player_roster.size() < 2:
        connection_status.emit("NEED AT LEAST 2 PLAYERS")
        return false
    var blue_count := 0
    var red_count := 0
    for entry in player_roster.values():
        if int(entry.get("team", 0)) == 0:
            blue_count += 1
        else:
            red_count += 1
    if blue_count == 0 or red_count == 0:
        connection_status.emit("BOTH TEAMS NEED A PLAYER")
        return false
    begin_team_match.rpc()
    return true

@rpc("authority", "call_local", "reliable")
func begin_team_match() -> void:
    match_active = true
    match_time_left = match_duration
    team_scores = {0: 0, 1: 0}
    player_scores.clear()
    player_health.clear()
    for peer_id in player_roster.keys():
        player_scores[peer_id] = 0
        player_health[peer_id] = 100
        _initialize_player_ammo(int(peer_id))
        _sync_ammo_to_peer(int(peer_id), false)
    respawn_timers.clear()
    reload_finish_times.clear()
    spawn_protection.clear()
    movement_times.clear()
    match_started.emit()
    sync_match_state.rpc(_make_match_state())
    _broadcast_scores()

func _respawn_peer(peer_id: int) -> void:
    if not match_active or not player_roster.has(peer_id):
        return
    var team := get_team_for_peer(peer_id)
    var side := 1.0 if team == 0 else -1.0
    var lane := float((peer_id % 3) - 1) * 1.8
    var spawn_position := Vector3(lane, 1.0, side * 11.0)
    player_health[peer_id] = 100
    spawn_protection[peer_id] = 2.0
    _store_player_state(peer_id, spawn_position, 0.0 if team == 0 else PI)
    apply_respawn.rpc(peer_id, spawn_position)
    _broadcast_scores()

@rpc("authority", "call_local", "reliable")
func apply_respawn(peer_id: int, spawn_position: Vector3) -> void:
    var game_node = get_parent()
    if peer_id == multiplayer.get_unique_id() and game_node != null and is_instance_valid(game_node.get("player")):
        var local_player = game_node.get("player")
        local_player.global_position = spawn_position
        local_player.velocity = Vector3.ZERO
        local_player.rotation.y = 0.0 if get_team_for_peer(peer_id) == 0 else PI
        local_player.fire_requested = false
        game_node.set("health", 100)
    elif game_node != null and game_node.get("remote_avatars").has(peer_id):
        game_node.get("remote_avatars")[peer_id].global_position = spawn_position
        game_node.get("remote_avatars")[peer_id].rotation.y = 0.0 if get_team_for_peer(peer_id) == 0 else PI
    player_respawned.emit(peer_id, spawn_position)

func _finish_match(reason: String) -> void:
    if not is_host or not match_active:
        return
    match_active = false
    var blue := int(team_scores.get(0, 0))
    var red := int(team_scores.get(1, 0))
    var winner := 0 if blue > red else (1 if red > blue else -1)
    finish_match.rpc(winner, reason)

@rpc("authority", "call_local", "reliable")
func finish_match(winner_team: int, reason: String) -> void:
    # This RPC runs on every peer. Only the host may call authority-only sync RPCs.
    match_active = false
    match_finished.emit(winner_team, reason)

@rpc("authority", "call_local", "reliable")
func sync_match_state(state: Dictionary) -> void:
    match_time_left = float(state.get("time_left", match_time_left))
    team_scores = state.get("team_scores", team_scores).duplicate(true)
    match_active = bool(state.get("active", match_active))
    match_state_changed.emit(_make_match_state())

func _broadcast_scores() -> void:
    sync_scores.rpc({"players": player_scores, "teams": team_scores, "health": player_health})

@rpc("authority", "call_local", "reliable")
func sync_scores(scores: Dictionary) -> void:
    player_scores = scores.get("players", scores).duplicate(true)
    if scores.has("teams"):
        team_scores = scores["teams"].duplicate(true)
    if scores.has("health"):
        player_health = scores["health"].duplicate(true)
    score_changed.emit(scores.duplicate(true))

@rpc("authority", "call_local", "reliable")
func broadcast_pvp_event(message: String) -> void:
    pvp_message.emit(message)
