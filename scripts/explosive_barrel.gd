extends StaticBody3D

var game
var exploded := false
var blast_radius := 5.5
var blast_damage := 85
var barrel_mesh: MeshInstance3D
var glow: OmniLight3D

func _ready() -> void:
    var cylinder := CylinderMesh.new()
    cylinder.top_radius = 0.43
    cylinder.bottom_radius = 0.43
    cylinder.height = 1.25
    barrel_mesh = MeshInstance3D.new()
    barrel_mesh.mesh = cylinder
    var material := StandardMaterial3D.new()
    material.albedo_color = Color(0.48, 0.055, 0.025)
    material.metallic = 0.68
    material.roughness = 0.38
    barrel_mesh.material_override = material
    add_child(barrel_mesh)

    var band := MeshInstance3D.new()
    var band_mesh := CylinderMesh.new()
    band_mesh.top_radius = 0.445
    band_mesh.bottom_radius = 0.445
    band_mesh.height = 0.12
    band.mesh = band_mesh
    band.position.y = 0.25
    var band_mat := StandardMaterial3D.new()
    band_mat.albedo_color = Color(0.95, 0.58, 0.12)
    band_mat.emission_enabled = true
    band_mat.emission = Color(0.3, 0.09, 0.01)
    band.material_override = band_mat
    add_child(band)

    var collision := CollisionShape3D.new()
    var shape := CylinderShape3D.new()
    shape.radius = 0.44
    shape.height = 1.25
    collision.shape = shape
    add_child(collision)

    glow = OmniLight3D.new()
    glow.position.y = 0.55
    glow.light_color = Color(1.0, 0.18, 0.04)
    glow.light_energy = 0.45
    glow.omni_range = 2.5
    add_child(glow)

func take_damage(_amount: int) -> void:
    if exploded:
        return
    exploded = true
    _detonate()

func _detonate() -> void:
    collision_layer = 0
    collision_mask = 0
    barrel_mesh.visible = false
    for child in get_children():
        if child is CollisionShape3D:
            child.set_deferred("disabled", true)

    var center := global_position
    var parent := get_parent()
    for target in parent.get_children():
        if target == self or not is_instance_valid(target):
            continue
        if target is Node3D and target.global_position.distance_to(center) <= blast_radius:
            var distance: float = target.global_position.distance_to(center)
            var scaled_damage := int(round(float(blast_damage) * (1.0 - distance / blast_radius)))
            if scaled_damage > 0 and target.has_method("take_damage"):
                target.take_damage(scaled_damage)
            elif target == game.player and scaled_damage > 0:
                game.damage_player(scaled_damage)

    var blast := MeshInstance3D.new()
    var sphere := SphereMesh.new()
    sphere.radius = 0.35
    sphere.height = 0.7
    blast.mesh = sphere
    var blast_mat := StandardMaterial3D.new()
    blast_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    blast_mat.albedo_color = Color(1.0, 0.24, 0.035, 0.8)
    blast_mat.emission_enabled = true
    blast_mat.emission = Color(1.0, 0.16, 0.015)
    blast_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
    blast.material_override = blast_mat
    parent.add_child(blast)
    blast.global_position = center
    var tween := create_tween()
    tween.tween_property(blast, "scale", Vector3.ONE * 12.0, 0.32)
    tween.parallel().tween_property(blast_mat, "albedo_color", Color(1, 0.2, 0.02, 0), 0.32)
    tween.tween_callback(blast.queue_free)
    game.score += 25
    game.hud.set_message("BARREL DETONATED +25")
    game.hud.update_status()
    queue_free()
