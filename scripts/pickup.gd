extends Area3D

var kind := "health"
var taken := false
var spin := 0.0

func _ready() -> void:
    var mesh := MeshInstance3D.new()
    var box := BoxMesh.new()
    box.size = Vector3(0.48, 0.48, 0.48)
    mesh.mesh = box
    var mat := StandardMaterial3D.new()
    mat.albedo_color = Color(0.12, 0.82, 0.48) if kind == "health" else Color(0.95, 0.62, 0.12)
    mat.emission_enabled = true
    mat.emission = mat.albedo_color * 0.65
    mesh.material_override = mat
    add_child(mesh)
    var shape := CollisionShape3D.new()
    var sphere := SphereShape3D.new()
    sphere.radius = 1.0
    shape.shape = sphere
    add_child(shape)
    body_entered.connect(_on_body_entered)

func _process(delta: float) -> void:
    spin += delta
    rotation.y = spin * 1.4
    position.y = 0.8 + sin(spin * 2.2) * 0.12

func _on_body_entered(body: Node3D) -> void:
    if taken or not body.name == "Player":
        return
    taken = true
    var game = get_parent()
    if kind == "health":
        game.health = mini(100, game.health + 30)
        game.hud.set_message("MEDKIT +30 HP")
    else:
        body.reserve_ammo += 45
        body._store_weapon_ammo()
        game.hud.set_message("AMMO +45")
    game.hud.update_status()
    queue_free()
