extends Node3D

var team := 0
var target_position := Vector3.ZERO
var target_yaw := 0.0
var animation_time := 0.0
var moving_amount := 0.0
var body_root: Node3D
var realistic_model_root: Node3D
var left_arm: Node3D
var right_arm: Node3D
var left_leg: Node3D
var right_leg: Node3D
var weapon_root: Node3D
var torso_material: StandardMaterial3D
var armor_material: StandardMaterial3D
var team_material: StandardMaterial3D
var boot_material: StandardMaterial3D
var follows_parent := false
var action_kick := 0.0
var is_reloading := false
var is_crouched := false
var jump_pose := 0.0

func _ready() -> void:
    follows_parent = get_parent() is CharacterBody3D
    target_position = global_position
    target_yaw = rotation.y
    _build_soldier()

func _make_material(color: Color, metallic: float = 0.0, roughness: float = 0.82) -> StandardMaterial3D:
    var material := StandardMaterial3D.new()
    material.albedo_color = color
    material.metallic = metallic
    material.roughness = roughness
    return material

func _add_box(parent: Node3D, size: Vector3, pos: Vector3, material: Material, bevel_scale: Vector3 = Vector3.ONE) -> MeshInstance3D:
    var mesh_instance := MeshInstance3D.new()
    var mesh := BoxMesh.new()
    mesh.size = size
    mesh_instance.mesh = mesh
    mesh_instance.position = pos
    mesh_instance.scale = bevel_scale
    mesh_instance.material_override = material
    parent.add_child(mesh_instance)
    return mesh_instance

func _add_capsule(parent: Node3D, radius: float, height: float, pos: Vector3, material: Material) -> MeshInstance3D:
    var mesh_instance := MeshInstance3D.new()
    var mesh := CapsuleMesh.new()
    mesh.radius = radius
    mesh.height = maxf(height, radius * 2.05)
    mesh_instance.mesh = mesh
    mesh_instance.position = pos
    mesh_instance.material_override = material
    parent.add_child(mesh_instance)
    return mesh_instance

func _build_soldier() -> void:
    body_root = Node3D.new()
    body_root.name = "SoldierRig"
    add_child(body_root)

    torso_material = _make_material(Color(0.105, 0.135, 0.145), 0.12)
    armor_material = _make_material(Color(0.045, 0.060, 0.068), 0.24, 0.68)
    boot_material = _make_material(Color(0.025, 0.030, 0.034), 0.08)
    team_material = _make_material(Color(0.16, 0.48, 0.95), 0.18, 0.58)

    # Torso, plate carrier and waist rig.
    _add_capsule(body_root, 0.31, 0.86, Vector3(0, 0.02, 0), torso_material)
    _add_box(body_root, Vector3(0.57, 0.62, 0.20), Vector3(0, 0.10, -0.045), armor_material)
    _add_box(body_root, Vector3(0.49, 0.10, 0.23), Vector3(0, -0.34, -0.035), boot_material)
    _add_box(body_root, Vector3(0.12, 0.54, 0.035), Vector3(-0.16, 0.10, -0.155), torso_material)
    _add_box(body_root, Vector3(0.12, 0.54, 0.035), Vector3(0.16, 0.10, -0.155), torso_material)

    # Pouches and utility belt.
    _add_box(body_root, Vector3(0.64, 0.12, 0.24), Vector3(0, -0.31, 0), boot_material)
    for x in [-0.22, 0.0, 0.22]:
        _add_box(body_root, Vector3(0.13, 0.17, 0.12), Vector3(x, -0.25, -0.16), armor_material)
    _add_box(body_root, Vector3(0.18, 0.10, 0.035), Vector3(0, -0.31, -0.14), team_material)

    # Backpack is deliberately prominent from behind.
    _add_box(body_root, Vector3(0.42, 0.48, 0.23), Vector3(0, 0.12, 0.245), armor_material)
    _add_box(body_root, Vector3(0.30, 0.18, 0.08), Vector3(0, 0.36, 0.36), torso_material)
    for x in [-0.16, 0.16]:
        _add_box(body_root, Vector3(0.09, 0.44, 0.07), Vector3(x, 0.12, 0.37), torso_material)
    _add_box(body_root, Vector3(0.18, 0.09, 0.035), Vector3(0, 0.08, 0.38), team_material)

    # Neck, helmet, visor and headset.
    _add_capsule(body_root, 0.105, 0.20, Vector3(0, 0.55, 0), boot_material)
    _add_capsule(body_root, 0.22, 0.38, Vector3(0, 0.78, 0.015), torso_material)
    _add_box(body_root, Vector3(0.34, 0.08, 0.30), Vector3(0, 0.96, 0.015), armor_material)
    _add_box(body_root, Vector3(0.29, 0.10, 0.035), Vector3(0, 0.79, -0.20), boot_material)
    for x in [-0.22, 0.22]:
        _add_capsule(body_root, 0.045, 0.14, Vector3(x, 0.78, 0), boot_material)
    _add_box(body_root, Vector3(0.08, 0.14, 0.04), Vector3(0, 0.75, -0.22), team_material)

    # Articulated arms with shoulder armor.
    left_arm = Node3D.new()
    left_arm.position = Vector3(-0.39, 0.31, 0)
    body_root.add_child(left_arm)
    _add_capsule(left_arm, 0.105, 0.48, Vector3(0, -0.20, 0), torso_material)
    _add_capsule(left_arm, 0.075, 0.24, Vector3(0, -0.43, -0.015), boot_material)
    _add_capsule(left_arm, 0.13, 0.18, Vector3(0, -0.035, 0), armor_material)

    right_arm = Node3D.new()
    right_arm.position = Vector3(0.39, 0.31, 0)
    body_root.add_child(right_arm)
    _add_capsule(right_arm, 0.105, 0.48, Vector3(0, -0.20, 0), torso_material)
    _add_capsule(right_arm, 0.075, 0.24, Vector3(0, -0.43, -0.015), boot_material)
    _add_capsule(right_arm, 0.13, 0.18, Vector3(0, -0.035, 0), armor_material)

    # Team shoulder identifiers.
    _add_box(left_arm, Vector3(0.18, 0.11, 0.035), Vector3(0, -0.10, -0.105), team_material)
    _add_box(right_arm, Vector3(0.18, 0.11, 0.035), Vector3(0, -0.10, -0.105), team_material)

    # Legs, knee pads and boots.
    left_leg = Node3D.new()
    left_leg.position = Vector3(-0.17, -0.38, 0)
    body_root.add_child(left_leg)
    _add_capsule(left_leg, 0.12, 0.52, Vector3(0, -0.23, 0), torso_material)
    _add_box(left_leg, Vector3(0.23, 0.12, 0.10), Vector3(0, -0.34, -0.105), armor_material)
    _add_capsule(left_leg, 0.085, 0.30, Vector3(0, -0.55, 0), boot_material)
    _add_box(left_leg, Vector3(0.20, 0.12, 0.34), Vector3(0, -0.70, -0.07), boot_material)

    right_leg = Node3D.new()
    right_leg.position = Vector3(0.17, -0.38, 0)
    body_root.add_child(right_leg)
    _add_capsule(right_leg, 0.12, 0.52, Vector3(0, -0.23, 0), torso_material)
    _add_box(right_leg, Vector3(0.23, 0.12, 0.10), Vector3(0, -0.34, -0.105), armor_material)
    _add_capsule(right_leg, 0.085, 0.30, Vector3(0, -0.55, 0), boot_material)
    _add_box(right_leg, Vector3(0.20, 0.12, 0.34), Vector3(0, -0.70, -0.07), boot_material)

    # Compact rifle silhouette held across the chest.
    weapon_root = Node3D.new()
    weapon_root.position = Vector3(0.27, 0.02, -0.28)
    weapon_root.rotation = Vector3(0.08, 0.0, -0.10)
    body_root.add_child(weapon_root)
    _add_box(weapon_root, Vector3(0.13, 0.12, 0.56), Vector3(0, 0, -0.10), boot_material)
    _add_box(weapon_root, Vector3(0.09, 0.08, 0.42), Vector3(0, 0.035, -0.43), armor_material)
    _add_box(weapon_root, Vector3(0.10, 0.22, 0.12), Vector3(0, -0.14, 0.02), boot_material)
    _add_box(weapon_root, Vector3(0.12, 0.10, 0.12), Vector3(0, 0.12, -0.12), team_material)

    _apply_team_color()
    _attach_realistic_character()

func _attach_realistic_character() -> void:
    var model_scene := load("res://assets/characters/special-forces-soldier.glb") as PackedScene
    if model_scene == null:
        return
    var model_instance := model_scene.instantiate() as Node3D
    if model_instance == null:
        return
    realistic_model_root = Node3D.new()
    realistic_model_root.name = "CC0_Realistic_Tactical_Soldier"
    add_child(realistic_model_root)
    realistic_model_root.add_child(model_instance)

    # Query render-backed mesh bounds only on a real display server.
    # Godot's dummy renderer cannot provide mesh surface bounds in headless CI.
    if DisplayServer.get_name() != "headless":
        var lowest_y := INF
        var mesh_nodes := realistic_model_root.find_children("*", "MeshInstance3D", true, false)
        for mesh_node in mesh_nodes:
            var mesh_instance := mesh_node as MeshInstance3D
            if mesh_instance != null and mesh_instance.mesh != null:
                var world_bounds: AABB = mesh_instance.get_aabb() * mesh_instance.global_transform
                lowest_y = minf(lowest_y, world_bounds.position.y)
        if lowest_y != INF:
            realistic_model_root.global_position.y += global_position.y - lowest_y
    body_root.visible = false


func set_network_state(world_position: Vector3, yaw: float) -> void:
    target_position = world_position
    target_yaw = yaw

func _process(delta: float) -> void:
    var target_motion := 0.0
    if follows_parent:
        var parent_body := get_parent() as CharacterBody3D
        if is_instance_valid(parent_body):
            target_motion = clampf(Vector2(parent_body.velocity.x, parent_body.velocity.z).length() / 4.8, 0.0, 1.0)
    else:
        var previous_position := global_position
        global_position = global_position.lerp(target_position, 1.0 - exp(-delta * 14.0))
        rotation.y = lerp_angle(rotation.y, target_yaw, 1.0 - exp(-delta * 12.0))
        var distance := previous_position.distance_to(global_position)
        target_motion = clampf(distance / maxf(delta, 0.001) / 4.8, 0.0, 1.0)
    moving_amount = lerpf(moving_amount, target_motion, 1.0 - exp(-delta * 9.0))
    action_kick = move_toward(action_kick, 0.0, delta * 1.9)
    jump_pose = move_toward(jump_pose, 0.0, delta * 2.8)
    animation_time += delta * lerpf(1.5, 9.5, moving_amount)
    var stride := sin(animation_time) * 0.48 * moving_amount
    left_leg.rotation.x = stride
    right_leg.rotation.x = -stride
    var reload_pose := 1.0 if is_reloading else 0.0
    left_arm.rotation.x = -stride * 0.55 - 0.12 - reload_pose * 0.22
    right_arm.rotation.x = stride * 0.55 - 0.12 - reload_pose * 0.52
    body_root.position.y = absf(sin(animation_time * 2.0)) * 0.035 * moving_amount + jump_pose - (0.22 if is_crouched else 0.0)
    body_root.scale.y = 0.88 if is_crouched else 1.0
    weapon_root.position.y = 0.02 + absf(sin(animation_time * 2.0)) * 0.018 * moving_amount + reload_pose * 0.07
    weapon_root.rotation.x = action_kick + reload_pose * 0.34
    weapon_root.rotation.z = -0.10 + sin(animation_time * 0.5) * 0.025 * moving_amount
    if is_instance_valid(realistic_model_root):
        realistic_model_root.position.y = absf(sin(animation_time * 2.0)) * 0.035 * moving_amount + jump_pose - (0.18 if is_crouched else 0.0)
        realistic_model_root.rotation.z = sin(animation_time) * 0.018 * moving_amount + action_kick * 0.08
        realistic_model_root.scale.y = 0.90 if is_crouched else 1.0

func play_shot() -> void:
    action_kick = minf(action_kick + 0.085, 0.22)

func set_reloading(value: bool) -> void:
    is_reloading = value

func set_crouched(value: bool) -> void:
    is_crouched = value

func play_jump() -> void:
    jump_pose = 0.16

func set_team(value: int) -> void:
    team = value
    _apply_team_color()

func _apply_team_color() -> void:
    if not is_instance_valid(team_material):
        return
    team_material.albedo_color = Color(0.16, 0.48, 0.95) if team == 0 else Color(0.88, 0.20, 0.16)
