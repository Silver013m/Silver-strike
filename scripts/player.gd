extends CharacterBody3D

const WEAPON_MODEL_URLS := [
    "https://cdn.3dassets.dev/assets/28502/v1/model.glb",
    "https://cdn.3dassets.dev/assets/27545/v1/model.glb",
    "https://cdn.3dassets.dev/assets/27548/v1/model.glb"
]
const WEAPON_MODEL_LENGTHS := [0.901, 0.584, 0.987]

const SPEED := 5.2
const MOUSE_SENS := 0.0022
var camera: Camera3D
var camera_rig: SpringArm3D
var third_person_visual: Node3D
var third_person_enabled := false
var pitch := 0.0
var move_input := Vector2.ZERO
var touch_look := Vector2.ZERO
var fire_requested := false
var fire_cooldown := 0.0
var ammo := 30
var max_ammo := 30
var reserve_ammo := 120
var weapon_index := 0
var weapon_states := [
    {"ammo": 30, "reserve": 120},
    {"ammo": 40, "reserve": 160},
    {"ammo": 8, "reserve": 48}
]
var weapons := [
    {"name": "RIFLE", "mag": 30, "reserve": 120, "damage": 34, "cooldown": 0.13, "reload": 1.5, "range": 80.0, "spread": 0.0},
    {"name": "SMG", "mag": 40, "reserve": 160, "damage": 20, "cooldown": 0.075, "reload": 1.35, "range": 62.0, "spread": 0.012},
    {"name": "SHOTGUN", "mag": 8, "reserve": 48, "damage": 17, "cooldown": 0.62, "reload": 1.8, "range": 42.0, "spread": 0.075}
]
var reloading := false
var reload_time := 0.0
var muzzle_flash: MeshInstance3D
var muzzle_light: OmniLight3D
var flash_time := 0.0
var weapon_root: Node3D
var game
var shot_audio: AudioStreamPlayer
var reload_audio: AudioStreamPlayer
var weapon_base_position := Vector3(0.0, 0.0, 0.0)
var weapon_bob_time := 0.0
var recoil_offset := 0.0
var is_moving := false
var weapon_kick := 0.0
var camera_kick := 0.0
var reload_animation := 0.0
var reload_duration := 1.5
var aiming := false
var aim_blend := 0.0
var body_collision: CollisionShape3D
var crouching := false
var sprinting := false
var jump_requested := false
var footstep_timer := 0.0
var footstep_audio: AudioStreamPlayer3D

func _ready() -> void:
    game = get_parent()
    var collision := CollisionShape3D.new()
    var capsule := CapsuleShape3D.new()
    capsule.radius = 0.38
    capsule.height = 1.8
    collision.shape = capsule
    body_collision = collision
    add_child(collision)
    footstep_audio = AudioStreamPlayer3D.new()
    footstep_audio.name = "ProceduralFootsteps"
    footstep_audio.stream = _make_footstep_stream()
    footstep_audio.volume_db = -9.0
    add_child(footstep_audio)
    camera_rig = SpringArm3D.new()
    camera_rig.position = Vector3(0.0, 0.62, 0.0)
    camera_rig.spring_length = 0.0
    camera_rig.margin = 0.12
    camera_rig.collision_mask = 1
    add_child(camera_rig)
    camera = Camera3D.new()
    camera.position = Vector3.ZERO
    camera.fov = 82.0
    camera.current = true
    camera_rig.add_child(camera)
    _make_weapon()
    _make_first_person_arms()
    _make_third_person_visual()
    _apply_weapon_stats(false)
    shot_audio = AudioStreamPlayer.new()
    shot_audio.stream = load("res://audio/rifle_shot.wav")
    shot_audio.volume_db = -4.0
    add_child(shot_audio)
    reload_audio = AudioStreamPlayer.new()
    reload_audio.stream = load("res://audio/reload_mech.wav")
    reload_audio.volume_db = -7.0
    add_child(reload_audio)
    if not OS.has_feature("mobile"):
        Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

var first_person_arms: Node3D


func _make_footstep_stream() -> AudioStreamWAV:
    var stream := AudioStreamWAV.new()
    stream.mix_rate = 22050
    stream.format = AudioStreamWAV.FORMAT_16_BITS
    stream.stereo = false
    var bytes := PackedByteArray()
    var sample_count := 3307
    for index in range(sample_count):
        var time := float(index) / float(stream.mix_rate)
        var envelope := exp(-time * 34.0)
        var low_thump := sin(TAU * 68.0 * time) * 0.16
        var texture := randf_range(-0.10, 0.10)
        var sample := clampf((low_thump + texture) * envelope, -1.0, 1.0)
        var pcm := int(sample * 32767.0)
        bytes.append(pcm & 0xff)
        bytes.append((pcm >> 8) & 0xff)
    stream.data = bytes
    return stream

func _make_third_person_visual() -> void:
    third_person_visual = Node3D.new()
    third_person_visual.name = "ThirdPersonSoldier"
    third_person_visual.set_script(load("res://scripts/lan_avatar.gd"))
    add_child(third_person_visual)
    _set_visual_layer_recursive(third_person_visual, 2)

func _set_visual_layer_recursive(node: Node, layer_mask: int) -> void:
    if node is VisualInstance3D:
        node.layers = layer_mask
    for child in node.get_children():
        _set_visual_layer_recursive(child, layer_mask)

func toggle_view() -> void:
    third_person_enabled = not third_person_enabled
    if third_person_enabled:
        camera_rig.spring_length = 3.8
        camera_rig.position = Vector3(0.0, 1.08 if crouching else 1.42, 0.0)
        camera.cull_mask = 3
        weapon_root.visible = false
        camera.fov = 76.0
        game.hud.set_message("THIRD PERSON")
    else:
        camera_rig.spring_length = 0.0
        camera_rig.position = Vector3(0.0, 0.30 if crouching else 0.62, 0.0)
        camera.cull_mask = 1
        weapon_root.visible = true
        camera.fov = 82.0
        game.hud.set_message("FIRST PERSON")
    camera.rotation.x = pitch
    if is_instance_valid(game.hud) and game.hud.has_method("set_view_mode_label"):
        game.hud.set_view_mode_label(third_person_enabled)

func toggle_aim() -> void:
    aiming = not aiming
    if aiming:
        sprinting = false
        if is_instance_valid(game.hud) and game.hud.has_method("set_sprint_label"):
            game.hud.set_sprint_label(false)
    if is_instance_valid(game.hud) and game.hud.has_method("set_aim_label"):
        game.hud.set_aim_label(aiming)

func _make_first_person_arms() -> void:
    first_person_arms = Node3D.new()
    first_person_arms.name = "FirstPersonArms"
    first_person_arms.position = Vector3(0.0, -0.43, -0.66)
    weapon_root.add_child(first_person_arms)
    weapon_root.move_child(first_person_arms, 0)

    # The CC0 GLB is stored as base64 text so it can be bundled in the APK
    # without relying on an online download or editor-side import cache.
    var asset_path := "res://assets/characters/arms.glb.base64"
    if not FileAccess.file_exists(asset_path):
        push_warning("First-person arms asset is missing.")
        return

    var encoded := FileAccess.get_file_as_string(asset_path).strip_edges()
    var glb_bytes := Marshalls.base64_to_raw(encoded)
    if glb_bytes.is_empty():
        push_warning("First-person arms asset could not be decoded.")
        return

    var gltf := GLTFDocument.new()
    var state := GLTFState.new()
    var parse_error := gltf.append_from_buffer(glb_bytes, "", state)
    if parse_error != OK:
        push_warning("First-person arms GLB parse failed: %s" % parse_error)
        return

    var arms_model := gltf.generate_scene(state)
    if arms_model == null:
        push_warning("First-person arms scene could not be generated.")
        return

    arms_model.name = "WRAD_Arms_Rig"
    arms_model.scale = Vector3.ONE * 0.75
    first_person_arms.add_child(arms_model)

var weapon_model_holder: Node3D
var weapon_model_request: HTTPRequest
var weapon_model_request_index := -1

func _make_weapon() -> void:
    weapon_model_request = HTTPRequest.new()
    weapon_model_request.name = "WeaponModelDownload"
    weapon_model_request.timeout = 25.0
    add_child(weapon_model_request)
    weapon_model_request.request_completed.connect(_on_weapon_model_request_completed)
    weapon_root = Node3D.new()
    camera.add_child(weapon_root)
    weapon_base_position = Vector3.ZERO
    weapon_model_holder = Node3D.new()
    weapon_model_holder.position = Vector3(0.34, -0.31, -0.72)
    weapon_model_holder.rotation.y = PI
    weapon_root.add_child(weapon_model_holder)
    muzzle_flash = MeshInstance3D.new()
    var flash_mesh := SphereMesh.new()
    flash_mesh.radius = 0.12
    flash_mesh.height = 0.24
    muzzle_flash.mesh = flash_mesh
    muzzle_flash.position = Vector3(0.34, -0.25, -1.30)
    var flash_mat := StandardMaterial3D.new()
    flash_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    flash_mat.albedo_color = Color(1.0, 0.62, 0.18)
    flash_mat.emission_enabled = true
    flash_mat.emission = Color(1.0, 0.42, 0.08)
    muzzle_flash.material_override = flash_mat
    muzzle_flash.visible = false
    weapon_root.add_child(muzzle_flash)
    muzzle_light = OmniLight3D.new()
    muzzle_light.position = Vector3(0.34, -0.25, -1.30)
    muzzle_light.light_color = Color(1.0, 0.55, 0.22)
    muzzle_light.light_energy = 2.2
    muzzle_light.omni_range = 3.0
    muzzle_light.visible = false
    weapon_root.add_child(muzzle_light)
    _load_weapon_model(weapon_index)

func _load_weapon_model(index: int) -> void:
    if index < 0 or index >= WEAPON_MODEL_URLS.size():
        return
    if not is_instance_valid(weapon_model_holder):
        return
    for child in weapon_model_holder.get_children():
        child.queue_free()

    var cache_dir := OS.get_user_data_dir().path_join("weapon_models")
    DirAccess.make_dir_recursive_absolute(cache_dir)
    var cache_path := cache_dir.path_join("weapon_%d.glb" % index)
    if FileAccess.file_exists(cache_path):
        var cached_file := FileAccess.open(cache_path, FileAccess.READ)
        if cached_file != null:
            _instantiate_weapon_model_bytes(cached_file.get_buffer(cached_file.get_length()), index)
            return

    _show_weapon_model_fallback()
    weapon_model_request_index = index
    if weapon_model_request.get_http_client_status() != HTTPClient.STATUS_DISCONNECTED:
        weapon_model_request.cancel_request()
    var error := weapon_model_request.request(WEAPON_MODEL_URLS[index])
    if error != OK:
        push_warning("Weapon model download could not start: %s" % error)

func _on_weapon_model_request_completed(result: int, response_code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
    var index := weapon_model_request_index
    weapon_model_request_index = -1
    if result != HTTPRequest.RESULT_SUCCESS or response_code != 200 or body.is_empty():
        push_warning("Weapon model download failed; using the local fallback.")
        return
    var cache_dir := OS.get_user_data_dir().path_join("weapon_models")
    DirAccess.make_dir_recursive_absolute(cache_dir)
    var cache_file := FileAccess.open(cache_dir.path_join("weapon_%d.glb" % index), FileAccess.WRITE)
    if cache_file != null:
        cache_file.store_buffer(body)
        cache_file.close()
    if index == weapon_index:
        _instantiate_weapon_model_bytes(body, index)

func _instantiate_weapon_model_bytes(glb_bytes: PackedByteArray, index: int) -> void:
    if index != weapon_index or not is_instance_valid(weapon_model_holder) or glb_bytes.is_empty():
        return
    var gltf := GLTFDocument.new()
    var state := GLTFState.new()
    var parse_error := gltf.append_from_buffer(glb_bytes, "", state)
    if parse_error != OK:
        push_warning("Weapon GLB parse failed: %s" % parse_error)
        _show_weapon_model_fallback()
        return
    var model := gltf.generate_scene(state)
    if model == null:
        _show_weapon_model_fallback()
        return
    for child in weapon_model_holder.get_children():
        child.queue_free()
    weapon_model_holder.add_child(model)
    var target_length: float = [0.88, 0.58, 0.98][index]
    var model_scale: float = target_length / WEAPON_MODEL_LENGTHS[index]
    model.scale = Vector3.ONE * model_scale
    model.position = Vector3(0.0, -0.12, 0.0)
    _position_muzzle_effects(index)

func _position_muzzle_effects(index: int) -> void:
    var muzzle_z: float = [-1.18, -1.02, -1.24][index]
    muzzle_flash.position = Vector3(0.34, -0.25, muzzle_z)
    muzzle_light.position = muzzle_flash.position

func _show_weapon_model_fallback() -> void:
    # Keep a visible placeholder if the first download fails; gameplay remains available.
    if weapon_model_holder.get_child_count() == 0:
        var placeholder := MeshInstance3D.new()
        var mesh := BoxMesh.new()
        mesh.size = Vector3(0.16, 0.16, 0.62)
        placeholder.mesh = mesh
        var material := StandardMaterial3D.new()
        material.albedo_color = Color(0.12, 0.14, 0.16)
        material.metallic = 0.75
        material.roughness = 0.32
        placeholder.material_override = material
        weapon_model_holder.add_child(placeholder)

func _unhandled_input(event: InputEvent) -> void:
    if event is InputEventKey and event.pressed and not event.echo:
        if event.keycode == KEY_1:
            switch_weapon(0)
        elif event.keycode == KEY_2:
            switch_weapon(1)
        elif event.keycode == KEY_3:
            switch_weapon(2)
        elif event.keycode == KEY_Q:
            cycle_weapon()
        elif event.keycode == KEY_R:
            start_reload()
        elif event.keycode == KEY_V:
            toggle_view()
        elif event.keycode == KEY_F:
            toggle_aim()
        elif event.keycode == KEY_SPACE:
            jump_requested = true
        elif event.keycode == KEY_C or event.keycode == KEY_CTRL:
            set_crouching(not crouching)
    if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_RIGHT:
        aiming = event.pressed
        if is_instance_valid(game.hud) and game.hud.has_method("set_aim_label"):
            game.hud.set_aim_label(aiming)
    if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
        rotate_y(-event.relative.x * MOUSE_SENS)
        pitch = clampf(pitch - event.relative.y * MOUSE_SENS, -1.35, 1.35)
        camera.rotation.x = pitch
    if event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
        Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func _process(delta: float) -> void:
    if is_moving:
        weapon_bob_time += delta * 9.2
    else:
        weapon_bob_time = lerpf(weapon_bob_time, 0.0, minf(1.0, delta * 5.0))
    var bob_x := sin(weapon_bob_time * 0.5) * 0.014 if is_moving else 0.0
    var bob_y := absf(cos(weapon_bob_time)) * 0.018 if is_moving else 0.0
    recoil_offset = move_toward(recoil_offset, 0.0, delta * 0.62)
    weapon_kick = move_toward(weapon_kick, 0.0, delta * 2.8)
    camera_kick = move_toward(camera_kick, 0.0, delta * 1.7)
    aim_blend = move_toward(aim_blend, 1.0 if aiming else 0.0, delta * 5.5)
    var target_fov := 60.0 if aiming else (76.0 if third_person_enabled else 82.0)
    camera.fov = lerpf(camera.fov, target_fov, 1.0 - exp(-delta * 8.0))
    if reloading:
        reload_animation = minf(1.0, reload_animation + delta / maxf(reload_duration, 0.1))
    else:
        reload_animation = move_toward(reload_animation, 0.0, delta * 4.5)
    var reload_curve := sin(reload_animation * PI)
    if is_instance_valid(weapon_root):
        var aim_offset := Vector3(-0.095, 0.055, 0.12) * aim_blend
        weapon_root.position = weapon_base_position + Vector3(bob_x, bob_y - reload_curve * 0.105, recoil_offset) + aim_offset
        weapon_root.rotation.x = -weapon_kick + reload_curve * 0.38
        weapon_root.rotation.y = sin(weapon_bob_time * 0.5) * 0.012 if is_moving else 0.0
        weapon_root.rotation.z = -bob_x * 0.8
    if is_instance_valid(camera):
        camera.rotation.x = pitch + camera_kick

func _physics_process(delta: float) -> void:
    if game.game_over or (game.game_mode == "LAN TEAM MATCH" and game.health <= 0):
        return
    fire_cooldown = maxf(0.0, fire_cooldown - delta)
    if flash_time > 0.0:
        flash_time = maxf(0.0, flash_time - delta)
        if flash_time <= 0.0:
            muzzle_flash.visible = false
            muzzle_light.visible = false
    if reload_time > 0:
        reload_time -= delta
        if reload_time <= 0:
            if game.game_mode != "LAN TEAM MATCH":
                var needed := max_ammo - ammo
                var loaded := mini(needed, reserve_ammo)
                ammo += loaded
                reserve_ammo -= loaded
                weapon_states[weapon_index]["ammo"] = ammo
                weapon_states[weapon_index]["reserve"] = reserve_ammo
                reloading = false
                if is_instance_valid(third_person_visual) and third_person_visual.has_method("set_reloading"):
                    third_person_visual.set_reloading(false)
                game.hud.update_status()
    rotate_y(-touch_look.x * MOUSE_SENS * 4.0)
    pitch = clampf(pitch - touch_look.y * MOUSE_SENS * 4.0, -1.35, 1.35)
    camera.rotation.x = pitch
    touch_look = Vector2.ZERO
    var input_dir := move_input
    if not OS.has_feature("mobile"):
        input_dir = Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
    var direction := (transform.basis * Vector3(input_dir.x, 0, input_dir.y)).normalized()
    is_moving = input_dir.length() > 0.12
    var movement_speed := SPEED * (0.48 if crouching else (0.78 if aiming else 1.0))
    if (sprinting or Input.is_key_pressed(KEY_SHIFT)) and not crouching and not aiming and input_dir.length() > 0.1:
        movement_speed *= 1.28
    velocity.x = direction.x * movement_speed
    velocity.z = direction.z * movement_speed
    if not is_on_floor():
        velocity.y -= 20.0 * delta
    else:
        if jump_requested and not crouching:
            velocity.y = 6.2
            if game.game_mode == "LAN TEAM MATCH" and game.lan_session != null:
                game.lan_session.publish_player_action("jump", true)
        else:
            velocity.y = 0.0
    jump_requested = false
    move_and_slide()
    if is_moving and is_on_floor():
        footstep_timer -= delta
        if footstep_timer <= 0.0 and is_instance_valid(footstep_audio):
            footstep_audio.volume_db = -15.0 if crouching else (-7.5 if (sprinting or Input.is_key_pressed(KEY_SHIFT)) else -10.0)
            footstep_audio.pitch_scale = randf_range(0.92, 1.08)
            footstep_audio.play()
            footstep_timer = 0.66 if crouching else (0.34 if (sprinting or Input.is_key_pressed(KEY_SHIFT)) else 0.48)
    else:
        footstep_timer = minf(footstep_timer, 0.08)
    if fire_requested:
        shoot()
        fire_requested = false

func set_crouching(value: bool) -> void:
    if crouching == value:
        return
    crouching = value
    if crouching:
        sprinting = false
        if is_instance_valid(game.hud) and game.hud.has_method("set_sprint_label"):
            game.hud.set_sprint_label(false)
    if is_instance_valid(body_collision) and body_collision.shape is CapsuleShape3D:
        body_collision.shape.height = 1.28 if crouching else 1.8
        body_collision.position.y = -0.26 if crouching else 0.0
    if is_instance_valid(camera_rig):
        camera_rig.position.y = (1.08 if third_person_enabled else 0.30) if crouching else (1.42 if third_person_enabled else 0.62)
    if is_instance_valid(third_person_visual) and third_person_visual.has_method("set_crouched"):
        third_person_visual.call("set_crouched", crouching)
    if game.game_mode == "LAN TEAM MATCH" and game.lan_session != null:
        game.lan_session.publish_player_action("crouch", crouching)

func set_sprinting(value: bool) -> void:
    sprinting = value and not crouching and not aiming
    if is_instance_valid(game.hud) and game.hud.has_method("set_sprint_label"):
        game.hud.set_sprint_label(sprinting)

func request_jump() -> void:
    jump_requested = true

func shoot() -> void:
    if fire_cooldown > 0 or reloading:
        return
    if ammo <= 0:
        start_reload()
        return
    var is_lan_match: bool = game.game_mode == "LAN TEAM MATCH" and game.lan_session != null and multiplayer.multiplayer_peer != null
    if not is_lan_match:
        ammo -= 1
        weapon_states[weapon_index]["ammo"] = ammo
    var weapon_data: Dictionary = weapons[weapon_index]
    fire_cooldown = float(weapon_data["cooldown"])
    flash_time = 0.055
    muzzle_flash.visible = true
    muzzle_light.visible = not OS.has_feature("mobile")
    recoil_offset = 0.105 if weapon_index != 2 else 0.17
    weapon_kick = 0.075 if weapon_index == 0 else (0.045 if weapon_index == 1 else 0.16)
    if is_instance_valid(third_person_visual) and third_person_visual.has_method("play_shot"):
        third_person_visual.play_shot()
    if game.game_mode == "LAN TEAM MATCH" and game.lan_session != null:
        game.lan_session.publish_player_action("shoot", true)
    camera_kick = minf(camera_kick + (0.012 if weapon_index != 2 else 0.032), 0.12)
    _spawn_brass_casing()
    if is_instance_valid(shot_audio):
        shot_audio.pitch_scale = randf_range(0.96, 1.04) if weapon_index == 0 else randf_range(1.04, 1.12)
        shot_audio.play()
    game.hud.update_status()
    if game.lan_session != null and multiplayer.multiplayer_peer != null:
        game.lan_session.request_shot(weapon_index, pitch)
    var from := camera.global_position
    var shot_count := 8 if weapon_index == 2 else 1
    var hit_any := false
    for pellet in range(shot_count):
        var direction := -camera.global_transform.basis.z
        var spread := float(weapon_data.get("spread", 0.0)) * (0.32 if aiming else 1.0)
        if spread > 0.0:
            direction = (direction + camera.global_transform.basis.x * randf_range(-spread, spread) + camera.global_transform.basis.y * randf_range(-spread, spread)).normalized()
        var to := from + direction * float(weapon_data["range"])
        var query := PhysicsRayQueryParameters3D.create(from, to)
        query.exclude = [self]
        var hit := get_world_3d().direct_space_state.intersect_ray(query)
        _spawn_bullet_tracer(from, hit.position if hit else to)
        if hit:
            if hit.collider.has_method("take_damage"):
                var hit_distance := from.distance_to(hit.position)
                var falloff := clampf(1.0 - maxf(0.0, hit_distance - 18.0) * 0.006, 0.68, 1.0)
                hit.collider.take_damage(maxi(1, int(round(float(weapon_data["damage"]) * falloff))))
                hit_any = true
            else:
                _spawn_bullet_impact(hit.position, hit.normal)
    if hit_any:
        game.hud.show_hitmarker()
    pitch = clampf(pitch + 0.008, -1.35, 1.35)
    camera.rotation.x = pitch


func _spawn_bullet_tracer(start: Vector3, finish: Vector3) -> void:
    var tracer := MeshInstance3D.new()
    var line := ImmediateMesh.new()
    var material := StandardMaterial3D.new()
    material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    material.albedo_color = Color(1.0, 0.72, 0.32, 0.88)
    material.emission_enabled = true
    material.emission = Color(1.0, 0.48, 0.12)
    material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
    line.surface_begin(Mesh.PRIMITIVE_LINES, material)
    line.surface_add_vertex(start)
    line.surface_add_vertex(finish)
    line.surface_end()
    tracer.mesh = line
    game.add_child(tracer)
    var timer := get_tree().create_timer(0.055)
    timer.timeout.connect(tracer.queue_free)

func _spawn_brass_casing() -> void:
    if OS.has_feature("mobile"):
        return
    var casing := MeshInstance3D.new()
    var mesh := CylinderMesh.new()
    mesh.top_radius = 0.018
    mesh.bottom_radius = 0.018
    mesh.height = 0.075
    casing.mesh = mesh
    var material := StandardMaterial3D.new()
    material.albedo_color = Color(0.72, 0.48, 0.16)
    material.metallic = 0.78
    material.roughness = 0.28
    casing.material_override = material
    game.add_child(casing)
    casing.global_position = camera.global_position + camera.global_transform.basis.x * 0.22 + camera.global_transform.basis.y * -0.16 + camera.global_transform.basis.z * 0.48
    casing.global_rotation = camera.global_rotation
    var side := camera.global_transform.basis.x
    var destination := casing.global_position + side * randf_range(0.55, 0.85) + Vector3(0.0, -0.75, 0.0) + camera.global_transform.basis.z * 0.35
    var tween := create_tween()
    tween.set_parallel(true)
    tween.tween_property(casing, "global_position", destination, 0.42).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
    tween.tween_property(casing, "rotation", casing.rotation + Vector3(5.0, 7.0, 4.0), 0.42)
    tween.chain().tween_callback(casing.queue_free)

func _spawn_bullet_impact(world_position: Vector3, normal: Vector3) -> void:
    var spark := MeshInstance3D.new()
    var sphere := SphereMesh.new()
    sphere.radius = 0.035
    sphere.height = 0.07
    spark.mesh = sphere
    var material := StandardMaterial3D.new()
    material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    material.albedo_color = Color(1.0, 0.62, 0.22)
    material.emission_enabled = true
    material.emission = Color(1.0, 0.34, 0.07)
    spark.material_override = material
    game.add_child(spark)
    spark.global_position = world_position + normal * 0.025
    var tween := create_tween()
    tween.set_parallel(true)
    tween.tween_property(spark, "scale", Vector3(0.15, 0.15, 0.15), 0.12)
    tween.tween_property(material, "albedo_color:a", 0.0, 0.12)
    tween.chain().tween_callback(spark.queue_free)

func start_reload() -> void:
    if reloading or ammo == max_ammo or reserve_ammo <= 0:
        return
    if game.game_mode == "LAN TEAM MATCH" and game.lan_session != null:
        game.lan_session.request_reload(weapon_index)
        game.lan_session.publish_player_action("reload", true)
    reloading = true
    if is_instance_valid(third_person_visual) and third_person_visual.has_method("set_reloading"):
        third_person_visual.set_reloading(true)
    reload_time = float(weapons[weapon_index]["reload"])
    reload_duration = reload_time
    reload_animation = 0.0
    game.hud.set_message("RELOADING")
    if is_instance_valid(reload_audio):
        reload_audio.pitch_scale = randf_range(0.94, 1.06)
        reload_audio.play()

func apply_authoritative_ammo(ammo_list: Array, reserve_list: Array, reload_pending: bool) -> void:
    if ammo_list.size() != weapons.size() or reserve_list.size() != weapons.size():
        return
    for index in range(weapons.size()):
        weapon_states[index]["ammo"] = int(ammo_list[index])
        weapon_states[index]["reserve"] = int(reserve_list[index])
    ammo = int(weapon_states[weapon_index]["ammo"])
    reserve_ammo = int(weapon_states[weapon_index]["reserve"])
    var was_reloading := reloading
    reloading = reload_pending
    if was_reloading and not reload_pending and game.game_mode == "LAN TEAM MATCH" and game.lan_session != null:
        game.lan_session.publish_player_action("reload", false)
    if is_instance_valid(third_person_visual) and third_person_visual.has_method("set_reloading"):
        third_person_visual.set_reloading(reload_pending)
    if not reload_pending:
        reload_time = 0.0
    elif game.game_mode == "LAN TEAM MATCH":
        reload_time = float(weapons[weapon_index]["reload"])
    if is_instance_valid(game) and is_instance_valid(game.hud):
        game.hud.update_status()

func set_move(v: Vector2) -> void:
    move_input = v.limit_length(1.0)

func look_drag(v: Vector2) -> void:
    touch_look += v

func request_fire() -> void:
    fire_requested = true

func request_reload() -> void:
    start_reload()

func cycle_weapon() -> void:
    switch_weapon((weapon_index + 1) % weapons.size())

func switch_weapon(index: int) -> void:
    if index < 0 or index >= weapons.size() or index == weapon_index or reloading:
        return
    weapon_states[weapon_index]["ammo"] = ammo
    weapon_states[weapon_index]["reserve"] = reserve_ammo
    weapon_index = index
    _apply_weapon_stats(false)
    if is_instance_valid(game.hud):
        game.hud.set_message(str(weapons[weapon_index]["name"]))
        game.hud.update_status()

func _apply_weapon_stats(refill: bool) -> void:
    var data: Dictionary = weapons[weapon_index]
    max_ammo = int(data["mag"])
    if refill:
        weapon_states[weapon_index]["ammo"] = max_ammo
    ammo = int(weapon_states[weapon_index]["ammo"])
    reserve_ammo = int(weapon_states[weapon_index]["reserve"])
    fire_cooldown = 0.0
    if is_instance_valid(weapon_root):
        weapon_root.scale = Vector3.ONE
        if is_instance_valid(weapon_model_holder):
            _load_weapon_model(weapon_index)
