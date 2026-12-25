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
    attack_timer -= delta
    var target := game.player.global_position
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
            var away := global_position - other.global_position
            away.y = 0.0
            var gap := away.length()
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

    if damage_flash > 0.0:
        damage_flash = maxf(0.0, damage_flash - delta)
        if damage_flash <= 0.0:
            body_material.albedo_color = BODY_COLOR
            head_material.albedo_color = HEAD_COLOR

func _fire_ranged_attack() -> void:
    if dead or not is_instance_valid(game.player) or game.game_over:
        return
    var origin := global_position + Vector3(0, 0.72, 0)
    var target := game.player.global_position + Vector3(0, 0.55, 0)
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
    body_material.albedo_color = Color(0.9, 0.24, 0.12)
    head_material.albedo_color = Color(1.0, 0.48, 0.26)
    if is_instance_valid(hit_audio):
        hit_audio.play()
    if hp <= 0:
        dead = true
        game.enemy_killed()
        _death_effect()

func _death_effect() -> void:
    for child in get_children():
        if child is MeshInstance3D:
            child.visible = false
    var burst := MeshInstance3D.new()
    var sphere := SphereMesh.new()
    sphere.radius = 0.32
    sphere.height = 0.64
    burst.mesh = sphere
    var mat := StandardMaterial3D.new()
    mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    mat.albedo_color = Color(1.0, 0.28, 0.12, 0.8)
    mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
    mat.emission_enabled = true
    mat.emission = Color(0.9, 0.12, 0.04)
    burst.material_override = mat
    burst.position = Vector3(0, 0.1, 0)
    add_child(burst)
    var tween := create_tween()
    tween.set_parallel(true)
    tween.tween_property(burst, "scale", Vector3(2.8, 2.8, 2.8), 0.22)
    tween.tween_property(mat, "albedo_color:a", 0.0, 0.22)
    tween.chain().tween_callback(queue_free)
