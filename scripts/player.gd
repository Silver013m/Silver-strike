extends CharacterBody3D

const WEAPON_MODEL_URLS := [
    "https://cdn.3dassets.dev/assets/28502/v1/model.glb",
    "https://cdn.3dassets.dev/assets/27545/v1/model.glb",
    "https://cdn.3dassets.dev/assets/27548/v1/model.glb"
]

const SPEED := 5.2
const MOUSE_SENS := 0.0022
var camera: Camera3D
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

func _ready() -> void:
    game = get_parent()
    var collision := CollisionShape3D.new()
    var capsule := CapsuleShape3D.new()
    capsule.radius = 0.38
    capsule.height = 1.8
    collision.shape = capsule
    add_child(collision)
    camera = Camera3D.new()
    camera.position = Vector3(0, 0.62, 0)
    camera.fov = 82.0
    camera.current = true
    add_child(camera)
    _make_weapon()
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

var weapon_model_holder: Node3D
var weapon_download_request: HTTPRequest
var loading_weapon_index := -1

func _make_weapon() -> void:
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
    weapon_download_request = HTTPRequest.new()
    weapon_download_request.timeout = 25.0
    add_child(weapon_download_request)
    weapon_download_request.request_completed.connect(_on_weapon_model_downloaded)
    _load_weapon_model(weapon_index)

func _load_weapon_model(index: int) -> void:
    if index < 0 or index >= WEAPON_MODEL_URLS.size():
        return
    if not is_instance_valid(weapon_model_holder):
        return
    for child in weapon_model_holder.get_children():
        child.queue_free()
    var cache_dir := "user://weapon_models"
    DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(cache_dir))
    var cache_path := cache_dir + "/weapon_" + str(index) + ".glb"
    if FileAccess.file_exists(cache_path):
        _instantiate_weapon_model(cache_path, index)
        return
    if loading_weapon_index != -1:
        return
    loading_weapon_index = index
    var error := weapon_download_request.request(WEAPON_MODEL_URLS[index])
    if error != OK:
        loading_weapon_index = -1
        _show_weapon_model_fallback()

func _on_weapon_model_downloaded(result: int, response_code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
    var index := loading_weapon_index
    loading_weapon_index = -1
    if index < 0:
        return
    if result != HTTPRequest.RESULT_SUCCESS or response_code != 200 or body.size() < 16:
        _show_weapon_model_fallback()
        return
    var cache_dir := "user://weapon_models"
    DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(cache_dir))
    var cache_path := cache_dir + "/weapon_" + str(index) + ".glb"
    var file := FileAccess.open(cache_path, FileAccess.WRITE)
    if file == null:
        _show_weapon_model_fallback()
        return
    file.store_buffer(body)
    file.close()
    if index == weapon_index:
        _instantiate_weapon_model(cache_path, index)
    if index != weapon_index:
        _load_weapon_model(weapon_index)

func _instantiate_weapon_model(path: String, index: int) -> void:
    if index != weapon_index or not is_instance_valid(weapon_model_holder):
        return
    var gltf := GLTFDocument.new()
    var state := GLTFState.new()
    var error := gltf.append_from_file(path, state)
    if error != OK:
        _show_weapon_model_fallback()
        return
    var model := gltf.generate_scene(state)
    if model == null:
        _show_weapon_model_fallback()
        return
    weapon_model_holder.add_child(model)
    var target_length := [0.88, 0.58, 0.98][index]
    var source_length := [0.90, 0.584, 0.987][index]
    var model_scale := target_length / source_length
    model.scale = Vector3.ONE * model_scale
    model.position = Vector3(0.0, -0.12, 0.0)
    _position_muzzle_effects(index)

func _position_muzzle_effects(index: int) -> void:
    var muzzle_z := [-1.18, -1.02, -1.24][index]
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
    if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
        rotate_y(-event.relative.x * MOUSE_SENS)
        pitch = clampf(pitch - event.relative.y * MOUSE_SENS, -1.35, 1.35)
        camera.rotation.x = pitch
    if event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
        Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func _process(delta: float) -> void:
    var moving_now := move_input.length() > 0.12
    if moving_now:
        weapon_bob_time += delta * 9.0
    else:
        weapon_bob_time = lerpf(weapon_bob_time, 0.0, minf(1.0, delta * 5.0))
    var bob_x := sin(weapon_bob_time * 0.5) * 0.012 if moving_now else 0.0
    var bob_y := absf(cos(weapon_bob_time)) * 0.014 if moving_now else 0.0
    recoil_offset = move_toward(recoil_offset, 0.0, delta * 0.42)
    if is_instance_valid(weapon_root):
        weapon_root.position = weapon_base_position + Vector3(bob_x, bob_y, recoil_offset)
        weapon_root.rotation.x = lerpf(weapon_root.rotation.x, 0.0, minf(1.0, delta * 12.0))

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
                game.hud.update_status()
    rotate_y(-touch_look.x * MOUSE_SENS * 2.8)
    pitch = clampf(pitch - touch_look.y * MOUSE_SENS * 2.8, -1.35, 1.35)
    camera.rotation.x = pitch
    touch_look = Vector2.ZERO
    var input_dir := move_input
    if not OS.has_feature("mobile"):
        input_dir = Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
    var direction := (transform.basis * Vector3(input_dir.x, 0, input_dir.y)).normalized()
    is_moving = input_dir.length() > 0.12
    velocity.x = direction.x * SPEED
    velocity.z = direction.z * SPEED
    if not is_on_floor():
        velocity.y -= 20.0 * delta
    else:
        velocity.y = 0
    move_and_slide()
    if fire_requested:
        shoot()
        fire_requested = false

func shoot() -> void:
    if fire_cooldown > 0 or reloading:
        return
    if ammo <= 0:
        start_reload()
        return
    var is_lan_match := game.game_mode == "LAN TEAM MATCH" and game.lan_session != null and multiplayer.multiplayer_peer != null
    if not is_lan_match:
        ammo -= 1
        weapon_states[weapon_index]["ammo"] = ammo
    var weapon_data: Dictionary = weapons[weapon_index]
    fire_cooldown = float(weapon_data["cooldown"])
    flash_time = 0.055
    muzzle_flash.visible = true
    muzzle_light.visible = true
    recoil_offset = 0.12
    weapon_root.rotation.x = -0.055
    if is_instance_valid(shot_audio):
        shot_audio.play()
    game.hud.update_status()
    if game.lan_session != null and multiplayer.multiplayer_peer != null:
        game.lan_session.request_shot(weapon_index, pitch)
    var from := camera.global_position
    var shot_count := 6 if weapon_index == 2 else 1
    var hit_any := false
    for pellet in range(shot_count):
        var direction := -camera.global_transform.basis.z
        if weapon_index == 1:
            direction = (direction + camera.global_transform.basis.x * randf_range(-0.012, 0.012) + camera.global_transform.basis.y * randf_range(-0.012, 0.012)).normalized()
        elif weapon_index == 2:
            direction = (direction + camera.global_transform.basis.x * randf_range(-0.075, 0.075) + camera.global_transform.basis.y * randf_range(-0.075, 0.075)).normalized()
        var to := from + direction * float(weapon_data["range"])
        var query := PhysicsRayQueryParameters3D.create(from, to)
        query.exclude = [self]
        var hit := get_world_3d().direct_space_state.intersect_ray(query)
        if hit and hit.collider.has_method("take_damage"):
            hit.collider.take_damage(int(weapon_data["damage"]))
            hit_any = true
    if hit_any:
        game.hud.show_hitmarker()
    pitch = clampf(pitch + 0.008, -1.35, 1.35)
    camera.rotation.x = pitch

func start_reload() -> void:
    if reloading or ammo == max_ammo or reserve_ammo <= 0:
        return
    if game.game_mode == "LAN TEAM MATCH" and game.lan_session != null:
        game.lan_session.request_reload(weapon_index)
    reloading = true
    reload_time = float(weapons[weapon_index]["reload"])
    game.hud.set_message("RELOADING")
    if is_instance_valid(reload_audio):
        reload_audio.play()

func apply_authoritative_ammo(ammo_list: Array, reserve_list: Array, reload_pending: bool) -> void:
    if ammo_list.size() != weapons.size() or reserve_list.size() != weapons.size():
        return
    for index in range(weapons.size()):
        weapon_states[index]["ammo"] = int(ammo_list[index])
        weapon_states[index]["reserve"] = int(reserve_list[index])
    ammo = int(weapon_states[weapon_index]["ammo"])
    reserve_ammo = int(weapon_states[weapon_index]["reserve"])
    reloading = reload_pending
    if not reload_pending:
        reload_time = 0.0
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
