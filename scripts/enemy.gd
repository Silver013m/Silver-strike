extends CharacterBody3D

var game
var hp := 100
var attack_timer := 0.0
var speed := 1.8
var dead := false
var is_boss := false
var is_flanker := false
var is_ranged := false
var ranged_windup := 0.0
var ranged_cooldown := 2.4
var attack_damage := 8
var strafe_phase := 0.0
var anim_time := 0.0
var damage_flash := 0.0
var attack_windup := 0.0
var attack_cooldown := 2.8
var attack_warning: MeshInstance3D
var lunge_time := 0.0
var lunge_direction := Vector3.ZERO
var body_material: StandardMaterial3D
var head_material: StandardMaterial3D
var body_mesh: MeshInstance3D
var head_mesh: MeshInstance3D
var left_arm: Node3D
var right_arm: Node3D
var left_leg: Node3D
var right_leg: Node3D
var vest_mesh: MeshInstance3D
var hit_audio: AudioStreamPlayer3D
var separation_strength := 1.35
var preferred_distance := 1.35
var ranged_warning: MeshInstance3D
var flank_side := 1.0
var hit_reaction := 0.0

const BODY_COLOR := Color(0.16, 0.21, 0.19)
const HEAD_COLOR := Color(0.34, 0.36, 0.34)

func _ready() -> void:
    add_to_group("silver_enemies")
    body_mesh = MeshInstance3D.new()
    var capsule_mesh := CapsuleMesh.new()
    capsule_mesh.radius = 0.38
    capsule_mesh.height = 1.65
    body_mesh.mesh = capsule_mesh
    body_material = StandardMaterial3D.new()
    body_material.albedo_color = BODY_COLOR
    body_material.roughness = 0.92
    body_mesh.material_override = body_material
    add_child(body_mesh)

    var shape := CollisionShape3D.new()
    var capsule := CapsuleShape3D.new()
    capsule.radius = 0.38
    capsule.height = 1.65
    shape.shape = capsule
    add_child(shape)

    head_mesh = MeshInstance3D.new()
    var sphere := SphereMesh.new()
    sphere.radius = 0.23
    sphere.height = 0.46
    head_mesh.mesh = sphere
    head_mesh.position.y = 0.92
    head_material = StandardMaterial3D.new()
    head_material.albedo_color = HEAD_COLOR
    head_mesh.material_override = head_material
    add_child(head_mesh)

    var vest_mat := StandardMaterial3D.new()
    vest_mat.albedo_color = Color(0.075, 0.09, 0.085)
    vest_mat.roughness = 1.0
    vest_mesh = MeshInstance3D.new()
    var vest_box := BoxMesh.new()
    vest_box.size = Vector3(0.62, 0.58, 0.28)
    vest_mesh.mesh = vest_box
    vest_mesh.position.y = 0.12
    vest_mesh.material_override = vest_mat
    add_child(vest_mesh)

    for side in [-1.0, 1.0]:
        var pad := MeshInstance3D.new()
        var pad_mesh := SphereMesh.new()
        pad_mesh.radius = 0.19
        pad_mesh.height = 0.28
        pad.mesh = pad_mesh
        pad.position = Vector3(side * 0.39, 0.48, 0)
        pad.scale = Vector3(1.0, 0.8, 1.0)
        pad.material_override = vest_mat
        add_child(pad)
        var pouch := MeshInstance3D.new()
        var pouch_mesh := BoxMesh.new()
        pouch_mesh.size = Vector3(0.16, 0.2, 0.12)
        pouch.mesh = pouch_mesh
        pouch.position = Vector3(side * 0.2, -0.05, -0.19)
        pouch.material_override = vest_mat
        add_child(pouch)

    left_arm = _make_limb(Vector3(-0.47, 0.35, -0.02), Vector3(0.16, 0.52, 0.17), vest_mat)
    right_arm = _make_limb(Vector3(0.47, 0.35, -0.02), Vector3(0.16, 0.52, 0.17), vest_mat)
    left_leg = _make_limb(Vector3(-0.19, -0.67, 0.0), Vector3(0.2, 0.55, 0.22), body_material)
    right_leg = _make_limb(Vector3(0.19, -0.67, 0.0), Vector3(0.2, 0.55, 0.22), body_material)

    # Tactical helmet, face shield, shoulder plates, belt and rear pack.
    var helmet := MeshInstance3D.new()
    var helmet_mesh := SphereMesh.new()
    helmet_mesh.radius = 0.25
    helmet_mesh.height = 0.54
    helmet.mesh = helmet_mesh
    helmet.position = Vector3(0, 1.08, 0.015)
    var helmet_mat := StandardMaterial3D.new()
    helmet_mat.albedo_color = Color(0.055, 0.07, 0.075)
    helmet_mat.metallic = 0.24
    helmet_mat.roughness = 0.58
    helmet.material_override = helmet_mat
    add_child(helmet)

    var visor := MeshInstance3D.new()
    var visor_mesh := BoxMesh.new()
    visor_mesh.size = Vector3(0.30, 0.09, 0.045)
    visor.mesh = visor_mesh
    visor.position = Vector3(0, 0.96, -0.205)
    var visor_mat := StandardMaterial3D.new()
    visor_mat.albedo_color = Color(0.035, 0.075, 0.09)
    visor_mat.metallic = 0.58
    visor_mat.roughness = 0.22
    visor.material_override = visor_mat
    add_child(visor)

    var backpack := MeshInstance3D.new()
    var pack_mesh := BoxMesh.new()
    pack_mesh.size = Vector3(0.42, 0.50, 0.22)
    backpack.mesh = pack_mesh
    backpack.position = Vector3(0, 0.10, 0.28)
    backpack.material_override = vest_mat
    add_child(backpack)

    var belt := MeshInstance3D.new()
    var belt_mesh := BoxMesh.new()
    belt_mesh.size = Vector3(0.62, 0.12, 0.34)
    belt.mesh = belt_mesh
    belt.position = Vector3(0, -0.37, 0)
    belt.material_override = vest_mat
    add_child(belt)

    for side in [-1.0, 1.0]:
        var shoulder := MeshInstance3D.new()
        var shoulder_mesh := SphereMesh.new()
        shoulder_mesh.radius = 0.20
        shoulder_mesh.height = 0.25
        shoulder.mesh = shoulder_mesh
        shoulder.position = Vector3(side * 0.43, 0.43, 0)
        shoulder.material_override = vest_mat
        add_child(shoulder)
        var knee := MeshInstance3D.new()
        var knee_mesh := BoxMesh.new()
        knee_mesh.size = Vector3(0.24, 0.16, 0.12)
        knee.mesh = knee_mesh
        knee.position = Vector3(side * 0.19, -0.72, -0.12)
        knee.material_override = vest_mat
        add_child(knee)
        var boot := MeshInstance3D.new()
        var boot_mesh := BoxMesh.new()
        boot_mesh.size = Vector3(0.23, 0.16, 0.34)
        boot.mesh = boot_mesh
        boot.position = Vector3(side * 0.19, -0.94, -0.07)
        boot.material_override = vest_mat
        add_child(boot)

    if is_ranged:
        var rifle := Node3D.new()
        rifle.position = Vector3(0.38, 0.22, -0.25)
        add_child(rifle)
        var rifle_body := MeshInstance3D.new()
        var rifle_mesh := BoxMesh.new()
        rifle_mesh.size = Vector3(0.12, 0.11, 0.58)
        rifle_body.mesh = rifle_mesh
        var rifle_mat := StandardMaterial3D.new()
        rifle_mat.albedo_color = Color(0.045, 0.055, 0.06)
        rifle_mat.metallic = 0.72
        rifle_mat.roughness = 0.3
        rifle_body.material_override = rifle_mat
        rifle.add_child(rifle_body)
        var barrel := MeshInstance3D.new()
        var barrel_mesh := CylinderMesh.new()
        barrel_mesh.top_radius = 0.025
        barrel_mesh.bottom_radius = 0.025
        barrel_mesh.height = 0.34
        barrel.mesh = barrel_mesh
        barrel.rotation.x = PI * 0.5
        barrel.position.z = -0.42
        barrel.material_override = rifle_mat
        rifle.add_child(barrel)


    if is_boss:
        scale = Vector3(1.45, 1.45, 1.45)
        hp = 650
        speed = 1.35
        attack_damage = 18
        body_material.albedo_color = Color(0.20, 0.10, 0.085)
        head_material.albedo_color = Color(0.52, 0.20, 0.12)
    elif is_flanker:
        flank_side = -1.0 if global_position.x < 0.0 else 1.0
        speed *= 1.28
        attack_damage = 6
        preferred_distance = 1.7
        separation_strength = 1.7
        body_material.albedo_color = Color(0.12, 0.18, 0.25)
    elif is_ranged:
        speed *= 0.88
        attack_damage = 9
        preferred_distance = 8.5
        separation_strength = 1.5
        ranged_cooldown = randf_range(1.4, 2.2)
        ranged_warning = MeshInstance3D.new()
        var warning_sphere := SphereMesh.new()
        warning_sphere.radius = 0.16
        warning_sphere.height = 0.32
        ranged_warning.mesh = warning_sphere
        ranged_warning.position = Vector3(0, 1.25, 0)
        var ranged_mat := StandardMaterial3D.new()
        ranged_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
        ranged_mat.albedo_color = Color(1.0, 0.18, 0.08)
        ranged_mat.emission_enabled = true
        ranged_mat.emission = Color(0.9, 0.06, 0.02)
        ranged_warning.material_override = ranged_mat
        ranged_warning.visible = false
        add_child(ranged_warning)
    else:
        preferred_distance = 1.4
        separation_strength = 1.35

    if is_boss:
        attack_warning = MeshInstance3D.new()
        var warning_mesh := CylinderMesh.new()
        warning_mesh.top_radius = 3.5
        warning_mesh.bottom_radius = 3.5
        warning_mesh.height = 0.025
        attack_warning.mesh = warning_mesh
        attack_warning.position.y = -0.88
        var warning_mat := StandardMaterial3D.new()
        warning_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
        warning_mat.albedo_color = Color(1.0, 0.12, 0.04, 0.24)
        warning_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
        warning_mat.emission_enabled = true
        warning_mat.emission = Color(0.8, 0.04, 0.01)
        attack_warning.material_override = warning_mat
        attack_warning.visible = false
        add_child(attack_warning)

    attack_timer = randf_range(0.25, 1.1)
    hit_audio = AudioStreamPlayer3D.new()
    hit_audio.stream = load("res://audio/enemy_hit.wav")
    hit_audio.volume_db = -5.0
    add_child(hit_audio)

    # Replace the blocky placeholder meshes with the shared articulated soldier rig.
    # Keep the CharacterBody3D and collision capsule for the existing combat logic.
    for visual_child in get_children():
        if visual_child is MeshInstance3D:
            if visual_child != attack_warning and visual_child != ranged_warning:
                visual_child.visible = false
        elif visual_child is Node3D:
            if visual_child != attack_warning and visual_child != ranged_warning:
                for nested in visual_child.get_children():
                    if nested is MeshInstance3D:
                        nested.visible = false
                # Hide the old articulated placeholder limbs as well; the shared
                # soldier rig below is now the sole visible character mesh.
                if visual_child == left_arm or visual_child == right_arm or visual_child == left_leg or visual_child == right_leg:
                    visual_child.visible = false
    var soldier_visual := Node3D.new()
    soldier_visual.name = "DetailedEnemySoldier"
    soldier_visual.set_script(load("res://scripts/lan_avatar.gd"))
    add_child(soldier_visual)
    soldier_visual.call_deferred("set_team", 1)

func _make_limb(pos: Vector3, size: Vector3, material: Material) -> Node3D:
    var pivot := Node3D.new()
    pivot.position = pos
    add_child(pivot)
    var limb := MeshInstance3D.new()
    var mesh := CapsuleMesh.new()
    mesh.radius = minf(size.x, size.z) * 0.5
    mesh.height = size.y
    limb.mesh = mesh
    limb.position.y = -size.y * 0.36
    limb.material_override = material
    pivot.add_child(limb)
    return pivot

func _physics_process(delta: float) -> void:
    if dead or not is_instance_valid(game.player) or game.game_over:
        return
    anim_time += delta
    hit_reaction = maxf(0.0, hit_reaction - delta)
    attack_timer -= delta
    var target: Vector3 = game.player.global_position
    var flat := Vector3(target.x - global_position.x, 0, target.z - global_position.z)
    var distance := flat.length()
    var moving := distance > (3.6 if is_boss and attack_windup > 0.0 else 1.45)

    if is_ranged:
        ranged_cooldown -= delta
        if ranged_windup > 0.0:
            ranged_windup -= delta
            if ranged_windup <= 0.0:
                ranged_warning.visible = false
                _fire_ranged_attack()
        elif ranged_cooldown <= 0.0 and distance >= 4.0 and distance <= 14.0:
            ranged_windup = 0.72
            ranged_cooldown = randf_range(2.0, 2.8)
            ranged_warning.visible = true
    if is_boss:
        attack_cooldown -= delta
        if attack_cooldown <= 0.0 and attack_windup <= 0.0:
            attack_windup = 0.85
            attack_warning.visible = true
            attack_cooldown = 4.2
        if attack_windup > 0.0:
            attack_windup -= delta
            attack_warning.scale = Vector3.ONE * (1.0 + (0.85 - attack_windup) * 0.16)
            if attack_windup <= 0.0:
                attack_warning.visible = false
                if distance <= 3.8:
                    game.damage_player(attack_damage + 10)
    elif distance <= 1.55 and attack_timer <= 0.0:
        lunge_direction = flat.normalized()
        lunge_time = 0.18
        attack_timer = randf_range(1.0, 1.45)
        game.damage_player(attack_damage)

    if moving and distance > 0.01:
        strafe_phase += delta * (2.4 if is_flanker else 1.8)
        var dir := flat.normalized()
        var side := Vector3(-dir.z, 0, dir.x)
        var orbit_strength := 0.42 if is_flanker else (0.30 if is_ranged else (0.08 if is_boss else 0.18))
        var separation := Vector3.ZERO
        var neighbors := get_tree().get_nodes_in_group("silver_enemies")
        for other in neighbors:
            if other == self or not is_instance_valid(other) or other.dead:
                continue
            var other_node := other as Node3D
            if other_node == null:
                continue
            var away: Vector3 = global_position - other_node.global_position
            away.y = 0.0
            var gap: float = away.length()
            if gap > 0.001 and gap < 1.25:
                separation += away.normalized() * ((1.25 - gap) / 1.25)
        if separation.length() > 0.001:
            separation = separation.normalized() * separation_strength
        var weave := side * sin(strafe_phase) * orbit_strength
        var approach := dir
        if is_flanker:
            var flank_goal := (dir + side * flank_side * 0.72).normalized()
            approach = flank_goal
        if is_ranged:
            if distance < preferred_distance - 1.5:
                approach = -dir
            elif distance > preferred_distance + 1.5:
                approach = dir
            else:
                approach = Vector3.ZERO
        elif distance < preferred_distance:
            approach = -dir * 0.35
        approach = _steer_around_obstacles(approach)
        var desired := (approach + weave + separation).normalized() * speed
        velocity.x = move_toward(velocity.x, desired.x, 5.0 * delta)
        velocity.z = move_toward(velocity.z, desired.z, 5.0 * delta)
        look_at(Vector3(target.x, global_position.y, target.z), Vector3.UP)
    else:
        velocity.x = move_toward(velocity.x, 0.0, 8.0 * delta)
        velocity.z = move_toward(velocity.z, 0.0, 8.0 * delta)

    if lunge_time > 0.0:
        lunge_time -= delta
        velocity.x = lunge_direction.x * 7.0
        velocity.z = lunge_direction.z * 7.0
    move_and_slide()

    var stride := sin(anim_time * (9.0 if moving else 2.0)) * (0.48 if moving else 0.035)
    left_leg.rotation.x = stride if moving else 0.0
    right_leg.rotation.x = -stride if moving else 0.0
    left_arm.rotation.x = -stride * 0.65 if moving else -0.12
    right_arm.rotation.x = stride * 0.65 if moving else -0.12
    body_mesh.position.y = absf(sin(anim_time * 9.0)) * 0.045 if moving else 0.0
    head_mesh.position.y = 0.92 + (body_mesh.position.y * 0.45)
    body_mesh.rotation.z = sin(anim_time * 34.0) * 0.07 if hit_reaction > 0.0 else lerpf(body_mesh.rotation.z, 0.0, delta * 8.0)

    if damage_flash > 0.0:
        damage_flash = maxf(0.0, damage_flash - delta)
        if damage_flash <= 0.0:
            body_material.albedo_color = BODY_COLOR
            head_material.albedo_color = HEAD_COLOR

func _steer_around_obstacles(direction: Vector3) -> Vector3:
    if direction.length_squared() < 0.001:
        return direction
    var forward := direction.normalized()
    var origin := global_position + Vector3(0.0, 0.55, 0.0)
    var forward_query := PhysicsRayQueryParameters3D.create(origin, origin + forward * 1.7)
    forward_query.exclude = [self]
    var forward_hit := get_world_3d().direct_space_state.intersect_ray(forward_query)
    if forward_hit.is_empty():
        return direction
    var preferred_side := -1.0 if sin(strafe_phase) >= 0.0 else 1.0
    for side_sign in [preferred_side, -preferred_side]:
        var side_direction := forward.rotated(Vector3.UP, side_sign * PI * 0.5)
        var candidate := (forward * 0.22 + side_direction).normalized()
        var side_query := PhysicsRayQueryParameters3D.create(origin, origin + candidate * 1.45)
        side_query.exclude = [self]
        if get_world_3d().direct_space_state.intersect_ray(side_query).is_empty():
            return candidate
    return Vector3.ZERO

func _fire_ranged_attack() -> void:
    if dead or not is_instance_valid(game.player) or game.game_over:
        return
    var origin := global_position + Vector3(0, 0.72, 0)
    var target: Vector3 = game.player.global_position + Vector3(0, 0.55, 0)
    var query := PhysicsRayQueryParameters3D.create(origin, target)
    query.exclude = [self]
    var hit := get_world_3d().direct_space_state.intersect_ray(query)
    if hit and hit.collider == game.player:
        game.damage_player(attack_damage)

func take_damage(amount: int) -> void:
    if dead:
        return
    hp -= amount
    damage_flash = 0.12
    hit_reaction = 0.16
    body_material.albedo_color = Color(0.9, 0.24, 0.12)
    head_material.albedo_color = Color(1.0, 0.48, 0.26)
    if is_instance_valid(hit_audio):
        hit_audio.play()
    if hp <= 0:
        dead = true
        game.enemy_killed()
        _death_effect()

func _death_effect() -> void:
    collision_layer = 0
    collision_mask = 0
    for child in get_children():
        if child is CollisionShape3D:
            child.set_deferred("disabled", true)
        elif child is MeshInstance3D and child != body_mesh and child != head_mesh:
            if child == attack_warning or child == ranged_warning:
                child.visible = false
    velocity = Vector3.ZERO
    var fall_tween := create_tween()
    fall_tween.set_parallel(true)
    fall_tween.tween_property(self, "rotation:x", rotation.x + 1.18, 0.38).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
    fall_tween.tween_property(self, "position:y", position.y - 0.34, 0.38).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
    fall_tween.chain().tween_interval(0.72)
    fall_tween.tween_callback(queue_free)
