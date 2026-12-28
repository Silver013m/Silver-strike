extends Node

var _built_for_scene: int = 0

func _process(_delta: float) -> void:
    var scene := get_tree().current_scene
    if scene == null or not scene is Node3D:
        return
    var instance_id := scene.get_instance_id()
    if instance_id == _built_for_scene:
        return
    _built_for_scene = instance_id
    _build_industrial_district(scene)

func _mat(color: Color, roughness: float = 0.88, metallic: float = 0.0) -> StandardMaterial3D:
    var material := StandardMaterial3D.new()
    material.albedo_color = color
    material.roughness = roughness
    material.metallic = metallic
    return material

func _box(parent: Node3D, name: String, pos: Vector3, size: Vector3, material: Material) -> void:
    var mesh_instance := MeshInstance3D.new()
    mesh_instance.name = name
    var mesh := BoxMesh.new()
    mesh.size = size
    mesh_instance.mesh = mesh
    mesh_instance.position = pos
    mesh_instance.material_override = material
    parent.add_child(mesh_instance)

func _build_industrial_district(scene: Node3D) -> void:
    var district := Node3D.new()
    district.name = "IndustrialDistrictArtPass"
    scene.add_child(district)
    var concrete := _mat(Color(0.20, 0.21, 0.205))
    var dark_concrete := _mat(Color(0.105, 0.12, 0.13))
    var glass := _mat(Color(0.035, 0.075, 0.09), 0.16, 0.48)
    var rust := _mat(Color(0.24, 0.105, 0.065), 0.94, 0.12)
    var steel := _mat(Color(0.075, 0.09, 0.10), 0.42, 0.78)
    var hazard := _mat(Color(0.72, 0.39, 0.12))
    var lit := _mat(Color(0.58, 0.39, 0.20), 0.38, 0.1)
    lit.emission_enabled = true
    lit.emission = Color(0.24, 0.12, 0.035)
    # Distant warehouse masses extend the port beyond the playable boulevard.
    for i in range(6):
        var side := -1.0 if i % 2 == 0 else 1.0
        var z := -56.0 + float(i) * 21.0
        var x := side * (55.0 + float(i % 3) * 5.0)
        var width := 18.0 + float(i % 2) * 7.0
        var height := 13.0 + float(i % 3) * 3.0
        _box(district, "Warehouse_%02d" % i, Vector3(x, height * 0.5, z),
            Vector3(width, height, 17.0), concrete if i % 2 == 0 else dark_concrete)
        # Recessed clerestory glazing and loading bays break up blank walls.
        for bay in range(4):
            var bx := x - width * 0.38 + float(bay) * width * 0.25
            _box(district, "Clerestory_%d_%d" % [i, bay],
                Vector3(bx, height * 0.72, z - 8.56), Vector3(width * 0.16, 1.05, 0.06), glass)
            _box(district, "LoadingBay_%d_%d" % [i, bay],
                Vector3(bx, 2.1, z - 8.59), Vector3(width * 0.17, 4.0, 0.12), steel)
            _box(district, "BayLintel_%d_%d" % [i, bay],
                Vector3(bx, 4.2, z - 8.72), Vector3(width * 0.19, 0.18, 0.32), rust)
        # Repeated roof vents and exhaust stacks provide a readable industrial skyline.
        for vent in range(3):
            var vx := x - width * 0.3 + float(vent) * width * 0.3
            _box(district, "RoofVent_%d_%d" % [i, vent],
                Vector3(vx, height + 0.8, z), Vector3(1.25, 1.6, 1.1), steel)
            _box(district, "VentCap_%d_%d" % [i, vent],
                Vector3(vx, height + 1.65, z), Vector3(1.7, 0.14, 1.45), rust)
    # Roadside infrastructure: cable gantries, barriers and floodlight towers.
    for side in [-1.0, 1.0]:
        for z in [-47.0, -8.0, 31.0]:
            var x := side * 46.0
            _box(district, "UtilityPole_%s_%s" % [side, z],
                Vector3(x, 5.0, z), Vector3(0.24, 10.0, 0.24), steel)
            _box(district, "UtilityCrossarm_%s_%s" % [side, z],
                Vector3(x, 9.4, z), Vector3(3.2, 0.18, 0.2), rust)
            for cable in range(3):
                _box(district, "CableInsulator_%s_%s_%d" % [side, z, cable],
                    Vector3(x - 1.2 + float(cable) * 1.2, 9.7, z),
                    Vector3(0.12, 0.5, 0.12), hazard)
        _box(district, "ConcreteJersey_%s" % side,
            Vector3(side * 43.5, 0.65, 0), Vector3(0.7, 1.3, 70.0), concrete)
    # Floodlight masts with restrained practical lights.
    for pos in [Vector3(-49, 0, -35), Vector3(49, 0, 35)]:
        _box(district, "FloodlightMast", pos + Vector3(0, 8, 0),
            Vector3(0.35, 16.0, 0.35), steel)
        _box(district, "FloodlightHead", pos + Vector3(0, 16.1, 0),
            Vector3(3.2, 0.35, 1.0), lit)
        var light := OmniLight3D.new()
        light.position = pos + Vector3(0, 15.5, 0)
        light.light_color = Color(0.72, 0.82, 0.92)
        light.light_energy = 1.15
        light.omni_range = 24.0
        district.add_child(light)
    # Small industrial clutter near the perimeter, kept outside main combat lanes.
    for i in range(18):
        var x := -40.0 + float((i * 17) % 80)
        var z := -42.0 + float((i * 29) % 84)
        if absf(x) < 23.0 and absf(z) < 23.0:
            continue
        _box(district, "Pallet_%02d" % i, Vector3(x, 0.18, z),
            Vector3(1.4, 0.36, 1.1), rust if i % 3 == 0 else steel)
