extends Node3D

var team := 0
var body_mesh: MeshInstance3D

func _ready() -> void:
    var body := MeshInstance3D.new()
    var capsule := CapsuleMesh.new()
    capsule.radius = 0.38
    capsule.height = 1.65
    body.mesh = capsule
    body.position.y = 0.82
    body_mesh = body
    add_child(body)
    var marker := MeshInstance3D.new()
    var marker_mesh := BoxMesh.new()
    marker_mesh.size = Vector3(0.62, 0.12, 0.18)
    marker.mesh = marker_mesh
    marker.position = Vector3(0, 1.72, 0)
    add_child(marker)
    _apply_team_color()

func set_team(value: int) -> void:
    team = value
    _apply_team_color()

func _apply_team_color() -> void:
    if not is_instance_valid(body_mesh):
        return
    var material := StandardMaterial3D.new()
    material.albedo_color = Color(0.16, 0.48, 0.95) if team == 0 else Color(0.88, 0.20, 0.16)
    material.metallic = 0.28
    material.roughness = 0.62
    body_mesh.material_override = material
