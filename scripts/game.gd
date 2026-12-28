extends Node3D

const PLAYER_SCRIPT = preload("res://scripts/player.gd")
const ENEMY_SCRIPT = preload("res://scripts/enemy.gd")
const HUD_SCRIPT = preload("res://scripts/hud.gd")
const BARREL_SCRIPT = preload("res://scripts/explosive_barrel.gd")
const PICKUP_SCRIPT = preload("res://scripts/pickup.gd")
const LAN_SCRIPT = preload("res://scripts/lan_multiplayer.gd")
const LAN_AVATAR_SCRIPT = preload("res://scripts/lan_avatar.gd")
const GRAPHICS_SCRIPT = preload("res://scripts/graphics_quality.gd")

var player: CharacterBody3D
var hud: CanvasLayer
var wave := 0
var enemies_left := 0
var score := 0
var health := 100
var game_over := false
var spawn_timer := 0.0
var game_mode := "SURVIVAL"
var campaign_complete := false
var campaign_mission := 0
var unlocked_mission := 0
const CAMPAIGN_DATA := [
    {"title": "PERIMETER BREACH", "objective": "Clear the outer perimeter", "waves": 2, "boss_final": false},
    {"title": "DEPOT RAID", "objective": "Eliminate hostiles inside the depot", "waves": 2, "boss_final": false},
    {"title": "ARMORED THREAT", "objective": "Defeat the heavy target", "waves": 2, "boss_final": true},
    {"title": "NIGHT WATCH", "objective": "Secure the night-shift sector", "waves": 3, "boss_final": false},
    {"title": "LAST CHECKPOINT", "objective": "Push through the final defense", "waves": 3, "boss_final": false},
    {"title": "SILVER STRIKE", "objective": "Defeat the final commander", "waves": 3, "boss_final": true}
]
var best_score := 0
var pickup_counter := 0
var active_environment: Environment
var sun_light: DirectionalLight3D
var mission_setpiece: Node3D
var lan_session: Node
var remote_avatars: Dictionary = {}
var lan_state_timer := 0.0
var graphics_quality: Node

func _ready() -> void:
    lan_session = Node.new()
    lan_session.name = "LANMultiplayer"
    lan_session.set_script(LAN_SCRIPT)
    add_child(lan_session)
    _load_progress()
    _build_environment()
    graphics_quality = Node.new()
    graphics_quality.name = "GraphicsQuality"
    graphics_quality.set_script(GRAPHICS_SCRIPT)
    add_child(graphics_quality)
    graphics_quality.setup(active_environment, sun_light)
    _build_arena()
    _build_environment_details()
    _build_tactical_cover()
    _build_battlefield_dressing()
    _build_mission_setpiece(0)
    _spawn_player()
    hud = CanvasLayer.new()
    hud.set_script(HUD_SCRIPT)
    add_child(hud)
    hud.setup(self)
    lan_session.remote_player_state.connect(_on_remote_player_state)
    lan_session.remote_player_action.connect(_on_remote_player_action)
    lan_session.roster_changed.connect(_on_lan_roster_changed)
    lan_session.pvp_message.connect(_on_pvp_event)
    lan_session.match_started.connect(_start_lan_match)
    lan_session.match_state_changed.connect(_on_lan_match_state)
    lan_session.score_changed.connect(_on_lan_scores_changed)
    lan_session.match_finished.connect(_on_lan_match_finished)
    game_over = true
    hud.show_main_menu()

func _process(delta: float) -> void:
    if lan_session != null and multiplayer.multiplayer_peer != null and is_instance_valid(player) and not game_over:
        lan_state_timer += delta
        if lan_state_timer >= 0.05:
            lan_state_timer = 0.0
            lan_session.publish_player_state(player.global_position, player.rotation.y)
    if game_over:
        return
    if enemies_left <= 0:
        spawn_timer += delta
        if spawn_timer > 3.0:
            spawn_timer = 0.0
            if game_mode == "MISSION" and wave >= int(CAMPAIGN_DATA[campaign_mission]["waves"]):
                game_over = true
                unlocked_mission = maxi(unlocked_mission, campaign_mission + 1)
                _save_progress()
                if campaign_mission >= CAMPAIGN_DATA.size() - 1:
                    campaign_complete = true
                    hud.show_campaign_complete()
                else:
                    hud.show_mission_complete(
                        str(CAMPAIGN_DATA[campaign_mission]["title"]),
                        str(CAMPAIGN_DATA[campaign_mission]["objective"])
                    )
            else:
                start_next_wave()

func _build_environment() -> void:
    var world := WorldEnvironment.new()
    var env := Environment.new()
    env.background_mode = Environment.BG_SKY
    env.sky = Sky.new()
    var sky_mat := ProceduralSkyMaterial.new()
    sky_mat.sky_top_color = Color(0.035, 0.045, 0.06)
    sky_mat.sky_horizon_color = Color(0.16, 0.18, 0.20)
    sky_mat.ground_bottom_color = Color(0.025, 0.028, 0.03)
    sky_mat.ground_horizon_color = Color(0.10, 0.11, 0.12)
    env.sky.sky_material = sky_mat
    env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    env.ambient_light_color = Color(0.35, 0.38, 0.42)
    env.ambient_light_energy = 0.55
    env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
    env.fog_enabled = true
    env.fog_light_color = Color(0.19, 0.22, 0.25)
    env.fog_density = 0.0045
    world.environment = env
    active_environment = env
    add_child(world)
    var sun := DirectionalLight3D.new()
    sun.rotation_degrees = Vector3(-48, -28, 0)
    sun.light_energy = 1.15
    sun.shadow_enabled = true
    sun_light = sun
    add_child(sun)

func _build_arena() -> void:
    _box(Vector3(0, -0.5, 0), Vector3(34, 1, 34), Color(0.16, 0.17, 0.18), true)
    _box(Vector3(0, 2, -17), Vector3(34, 4, 1), Color(0.22, 0.23, 0.24), true)
    _box(Vector3(0, 2, 17), Vector3(34, 4, 1), Color(0.22, 0.23, 0.24), true)
    _box(Vector3(-17, 2, 0), Vector3(1, 4, 34), Color(0.20, 0.21, 0.22), true)
    _box(Vector3(17, 2, 0), Vector3(1, 4, 34), Color(0.20, 0.21, 0.22), true)
    for i in range(8):
        var x := -12.0 + float(i % 4) * 8.0
        var z := -9.0 + float(i / 4) * 18.0
        _box(Vector3(x, 1.0, z), Vector3(1.6, 2.0, 1.6), Color(0.27, 0.28, 0.29), true)
    for z in [-14.0, 14.0]:
        _box(Vector3(0, 0.012, z), Vector3(22.0, 0.025, 0.12), Color(0.78, 0.56, 0.16), false)
    for x in [-15.0, 15.0]:
        _box(Vector3(x, 0.012, 0), Vector3(0.12, 0.025, 22.0), Color(0.78, 0.56, 0.16), false)
    for x in [-15.8, 15.8]:
        for z in [-11.0, 0.0, 11.0]:
            _box(Vector3(x, 2.0, z), Vector3(0.32, 4.0, 0.32), Color(0.11, 0.13, 0.15), true)
    for x in [-10.0, 0.0, 10.0]:
        var light := OmniLight3D.new()
        light.position = Vector3(x, 3.6, 0)
        light.light_color = Color(0.58, 0.68, 0.78)
        light.light_energy = 1.3
        light.omni_range = 10
        add_child(light)
        var strip := MeshInstance3D.new()
        var strip_mesh := BoxMesh.new()
        strip_mesh.size = Vector3(2.4, 0.06, 0.18)
        strip.mesh = strip_mesh
        strip.position = Vector3(x, 3.78, 0)
        var strip_mat := StandardMaterial3D.new()
        strip_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
        strip_mat.albedo_color = Color(0.62, 0.78, 0.92)
        strip_mat.emission_enabled = true
        strip_mat.emission = Color(0.35, 0.58, 0.82)
        strip.material_override = strip_mat
        add_child(strip)


func _build_environment_details() -> void:
    var pipe_material := StandardMaterial3D.new()
    pipe_material.albedo_color = Color(0.075, 0.09, 0.105)
    pipe_material.metallic = 0.82
    pipe_material.roughness = 0.34
    var trim_material := StandardMaterial3D.new()
    trim_material.albedo_color = Color(0.31, 0.34, 0.36)
    trim_material.metallic = 0.66
    trim_material.roughness = 0.48
    var hazard_material := StandardMaterial3D.new()
    hazard_material.albedo_color = Color(0.86, 0.48, 0.10)
    hazard_material.metallic = 0.18
    hazard_material.roughness = 0.72

    # Exposed service pipes along the perimeter walls.
    for y in [0.72, 1.02, 3.18]:
        var pipe := MeshInstance3D.new()
        var pipe_mesh := CylinderMesh.new()
        pipe_mesh.top_radius = 0.055 if y < 2.0 else 0.085
        pipe_mesh.bottom_radius = pipe_mesh.top_radius
        pipe_mesh.height = 30.0
        pipe.mesh = pipe_mesh
        pipe.rotation.z = PI * 0.5
        pipe.position = Vector3(0, y, -16.38)
        pipe.material_override = pipe_material
        add_child(pipe)
    for x in [-16.38, 16.38]:
        var pipe := MeshInstance3D.new()
        var pipe_mesh := CylinderMesh.new()
        pipe_mesh.top_radius = 0.06
        pipe_mesh.bottom_radius = 0.06
        pipe_mesh.height = 30.0
        pipe.mesh = pipe_mesh
        pipe.rotation.x = PI * 0.5
        pipe.position = Vector3(x, 0.86, 0)
        pipe.material_override = pipe_material
        add_child(pipe)

    # Overhead steel trusses and wall reinforcement.
    for z in [-12.0, -4.0, 4.0, 12.0]:
        _box(Vector3(0, 4.12, z), Vector3(32.0, 0.16, 0.18), Color(0.095, 0.11, 0.13), false)
        for x in [-14.0, -7.0, 0.0, 7.0, 14.0]:
            _box(Vector3(x, 3.92, z), Vector3(0.12, 0.42, 0.12), Color(0.18, 0.20, 0.22), false)

    # Floor expansion joints, drainage channels and hazard markings.
    for x in [-12.0, -6.0, 0.0, 6.0, 12.0]:
        _box(Vector3(x, 0.012, 0), Vector3(0.035, 0.018, 30.0), Color(0.075, 0.085, 0.09), false)
    for z in [-12.0, -6.0, 6.0, 12.0]:
        _box(Vector3(0, 0.013, z), Vector3(30.0, 0.018, 0.035), Color(0.075, 0.085, 0.09), false)
    for z in [-14.2, 14.2]:
        _box(Vector3(0, 0.025, z), Vector3(24.0, 0.035, 0.18), hazard_material.albedo_color, false)
        for x in range(-11, 12, 2):
            var slash := MeshInstance3D.new()
            var slash_mesh := BoxMesh.new()
            slash_mesh.size = Vector3(0.55, 0.025, 0.13)
            slash.mesh = slash_mesh
            slash.position = Vector3(float(x), 0.052, z)
            slash.rotation.y = -0.55
            slash.material_override = hazard_material
            add_child(slash)

    # Reinforced storage crates with visible steel bands.
    for pos in [Vector3(-13.2, 0.82, -7.0), Vector3(13.2, 0.82, 7.0), Vector3(-13.2, 0.82, 7.0), Vector3(13.2, 0.82, -7.0)]:
        var crate := StaticBody3D.new()
        crate.position = pos
        var crate_mesh := MeshInstance3D.new()
        var crate_box := BoxMesh.new()
        crate_box.size = Vector3(1.45, 1.64, 1.25)
        crate_mesh.mesh = crate_box
        var crate_material := StandardMaterial3D.new()
        crate_material.albedo_color = Color(0.19, 0.22, 0.23)
        crate_material.metallic = 0.42
        crate_material.roughness = 0.78
        crate_mesh.material_override = crate_material
        crate.add_child(crate_mesh)
        for y in [-0.48, 0.48]:
            var band := MeshInstance3D.new()
            var band_mesh := BoxMesh.new()
            band_mesh.size = Vector3(1.49, 0.07, 1.29)
            band.mesh = band_mesh
            band.position.y = y
            band.material_override = trim_material
            crate.add_child(band)
        var crate_collision := CollisionShape3D.new()
        var crate_shape := BoxShape3D.new()
        crate_shape.size = crate_box.size
        crate_collision.shape = crate_shape
        crate.add_child(crate_collision)
        add_child(crate)

    # Ventilation grilles and warning lamps.
    for x in [-10.5, 10.5]:
        var vent := MeshInstance3D.new()
        var vent_mesh := BoxMesh.new()
        vent_mesh.size = Vector3(2.8, 1.15, 0.08)
        vent.mesh = vent_mesh
        vent.position = Vector3(x, 2.45, -16.42)
        vent.material_override = pipe_material
        add_child(vent)
        for row in range(5):
            _box(Vector3(x - 1.1 + row * 0.55, 2.45, -16.34), Vector3(0.045, 0.96, 0.035), trim_material.albedo_color, false)

    for x in [-14.0, 0.0, 14.0]:
        var lamp := OmniLight3D.new()
        lamp.position = Vector3(x, 3.55, -15.9)
        lamp.light_color = Color(0.68, 0.78, 0.88)
        lamp.light_energy = 0.72
        lamp.omni_range = 7.0
        add_child(lamp)
        var housing := MeshInstance3D.new()
        var housing_mesh := BoxMesh.new()
        housing_mesh.size = Vector3(0.75, 0.18, 0.30)
        housing.mesh = housing_mesh
        housing.position = lamp.position + Vector3(0, 0.20, 0)
        housing.material_override = trim_material
        add_child(housing)

    # Small floor debris adds scale without obstructing the main combat lanes.
    for i in range(18):
        var debris := MeshInstance3D.new()
        var debris_mesh := BoxMesh.new()
        debris_mesh.size = Vector3(randf_range(0.08, 0.24), 0.025, randf_range(0.12, 0.32))
        debris.mesh = debris_mesh
        debris.position = Vector3(randf_range(-14.0, 14.0), 0.035, randf_range(-14.0, 14.0))
        debris.rotation.y = randf_range(-PI, PI)
        debris.material_override = pipe_material
        add_child(debris)

func _build_mission_setpiece(index: int) -> void:
    if is_instance_valid(mission_setpiece):
        mission_setpiece.queue_free()
    mission_setpiece = Node3D.new()
    mission_setpiece.name = "MissionSetpiece_%02d" % (index + 1)
    add_child(mission_setpiece)

    var palettes := [
        [Color(0.30, 0.34, 0.37), Color(0.92, 0.58, 0.16), Color(0.20, 0.24, 0.28)],
        [Color(0.38, 0.29, 0.19), Color(0.78, 0.62, 0.34), Color(0.22, 0.20, 0.17)],
        [Color(0.22, 0.27, 0.31), Color(0.72, 0.76, 0.78), Color(0.12, 0.16, 0.20)],
        [Color(0.10, 0.17, 0.23), Color(0.18, 0.62, 0.78), Color(0.08, 0.12, 0.18)],
        [Color(0.31, 0.25, 0.20), Color(0.84, 0.36, 0.18), Color(0.18, 0.16, 0.15)],
        [Color(0.16, 0.19, 0.23), Color(0.88, 0.72, 0.34), Color(0.07, 0.10, 0.14)]
    ]
    var palette: Array = palettes[clampi(index, 0, palettes.size() - 1)]
    var sky_material := active_environment.sky.sky_material as ProceduralSkyMaterial
    sky_material.sky_top_color = palette[2]
    sky_material.sky_horizon_color = palette[0].lightened(0.22)
    active_environment.ambient_light_color = palette[0].lightened(0.18)
    if is_instance_valid(sun_light):
        sun_light.light_color = palette[1].lightened(0.25)
        sun_light.light_energy = 0.82 if index == 3 else 1.05

    match index:
        0:
            _mission_prop(Vector3(-11, 1.4, -11), Vector3(3.0, 2.8, 2.2), palette[0], true)
            _mission_prop(Vector3(11, 1.2, 11), Vector3(3.4, 2.4, 2.4), palette[0], true)
            _mission_prop(Vector3(0, 2.4, -15.0), Vector3(8.0, 4.8, 0.35), palette[1], false)
        1:
            for pos in [Vector3(-11, 1.1, -5), Vector3(11, 1.1, -5), Vector3(-11, 1.1, 7), Vector3(11, 1.1, 7)]:
                _mission_prop(pos, Vector3(3.0, 2.2, 3.0), palette[0], true)
            _mission_prop(Vector3(0, 2.2, -15.0), Vector3(10.0, 4.4, 0.4), palette[1], false)
        2:
            _mission_prop(Vector3(-12, 2.0, 0), Vector3(2.0, 4.0, 10.0), palette[0], true)
            _mission_prop(Vector3(12, 2.0, 0), Vector3(2.0, 4.0, 10.0), palette[0], true)
            _mission_prop(Vector3(0, 0.8, -13), Vector3(5.0, 1.6, 2.0), palette[1], true)
        3:
            for x in [-12.0, 12.0]:
                for z in [-10.0, 10.0]:
                    _mission_prop(Vector3(x, 2.0, z), Vector3(1.2, 4.0, 1.2), palette[1], false)
            _mission_prop(Vector3(0, 3.0, -15.0), Vector3(12.0, 0.25, 0.25), palette[1], false)
        4:
            _mission_prop(Vector3(-10, 1.6, -12), Vector3(4.0, 3.2, 2.0), palette[0], true)
            _mission_prop(Vector3(10, 1.6, 12), Vector3(4.0, 3.2, 2.0), palette[0], true)
            _mission_prop(Vector3(-13, 1.0, 7), Vector3(2.0, 2.0, 5.0), palette[1], true)
            _mission_prop(Vector3(13, 1.0, -7), Vector3(2.0, 2.0, 5.0), palette[1], true)
        5:
            _mission_prop(Vector3(-11, 2.0, -11), Vector3(2.0, 4.0, 2.0), palette[1], false)
            _mission_prop(Vector3(11, 2.0, -11), Vector3(2.0, 4.0, 2.0), palette[1], false)
            _mission_prop(Vector3(-11, 2.0, 11), Vector3(2.0, 4.0, 2.0), palette[1], false)
            _mission_prop(Vector3(11, 2.0, 11), Vector3(2.0, 4.0, 2.0), palette[1], false)
            _mission_prop(Vector3(0, 2.0, -15.0), Vector3(9.0, 4.0, 0.5), palette[0], true)

func _mission_prop(pos: Vector3, dimensions: Vector3, tint: Color, solid: bool) -> void:
    var holder: Node3D
    if solid:
        var body := StaticBody3D.new()
        var collision := CollisionShape3D.new()
        var shape := BoxShape3D.new()
        shape.size = dimensions
        collision.shape = shape
        body.add_child(collision)
        holder = body
    else:
        holder = Node3D.new()
    holder.position = pos
    var mesh_instance := MeshInstance3D.new()
    var mesh := BoxMesh.new()
    mesh.size = dimensions
    mesh_instance.mesh = mesh
    var material := StandardMaterial3D.new()
    material.albedo_color = tint
    material.metallic = 0.38
    material.roughness = 0.62
    mesh_instance.material_override = material
    holder.add_child(mesh_instance)
    mission_setpiece.add_child(holder)

func _build_tactical_cover() -> void:
    var cover_points := [
        Vector3(-7.0, 0.0, 2.5), Vector3(7.0, 0.0, 2.5),
        Vector3(-7.0, 0.0, -5.5), Vector3(7.0, 0.0, -5.5),
        Vector3(0.0, 0.0, -9.0), Vector3(0.0, 0.0, 6.0)
    ]
    for i in range(cover_points.size()):
        var pos: Vector3 = cover_points[i]
        var barricade := StaticBody3D.new()
        barricade.position = pos + Vector3(0, 0.62, 0)
        var block := MeshInstance3D.new()
        var block_mesh := BoxMesh.new()
        block_mesh.size = Vector3(2.8, 1.24, 0.72)
        block.mesh = block_mesh
        var metal := StandardMaterial3D.new()
        metal.albedo_color = Color(0.19, 0.22, 0.24)
        metal.metallic = 0.62
        metal.roughness = 0.48
        block.material_override = metal
        barricade.add_child(block)
        var collision := CollisionShape3D.new()
        var shape := BoxShape3D.new()
        shape.size = block_mesh.size
        collision.shape = shape
        barricade.add_child(collision)
        add_child(barricade)
        var stripe := MeshInstance3D.new()
        var stripe_mesh := BoxMesh.new()
        stripe_mesh.size = Vector3(2.45, 0.10, 0.035)
        stripe.mesh = stripe_mesh
        stripe.position = pos + Vector3(0, 0.72, 0.38)
        var stripe_mat := StandardMaterial3D.new()
        stripe_mat.albedo_color = Color(0.95, 0.58, 0.12)
        stripe_mat.emission_enabled = true
        stripe_mat.emission = Color(0.32, 0.12, 0.015)
        stripe.material_override = stripe_mat
        add_child(stripe)
    for pos in [Vector3(-12.0, 0.62, -3.0), Vector3(12.0, 0.62, -3.0), Vector3(-12.0, 0.62, 8.0), Vector3(12.0, 0.62, 8.0)]:
        var drum := StaticBody3D.new()
        drum.position = pos
        drum.set_script(BARREL_SCRIPT)
        drum.game = self
        add_child(drum)

func _build_battlefield_dressing() -> void:
    var concrete := StandardMaterial3D.new()
    concrete.albedo_color = Color(0.24, 0.25, 0.24)
    concrete.roughness = 0.96
    var chipped := StandardMaterial3D.new()
    chipped.albedo_color = Color(0.34, 0.32, 0.28)
    chipped.roughness = 1.0
    var sandbag_mat := StandardMaterial3D.new()
    sandbag_mat.albedo_color = Color(0.34, 0.31, 0.23)
    sandbag_mat.roughness = 1.0
    var rust := StandardMaterial3D.new()
    rust.albedo_color = Color(0.22, 0.105, 0.055)
    rust.metallic = 0.42
    rust.roughness = 0.88

    # Low sandbag firing positions along the perimeter; the center lane stays open.
    for side in [-1.0, 1.0]:
        for row in range(2):
            for i in range(5):
                var bag := MeshInstance3D.new()
                var bag_mesh := CapsuleMesh.new()
                bag_mesh.radius = 0.23
                bag_mesh.height = 0.82
                bag.mesh = bag_mesh
                bag.position = Vector3(side * (11.4 + row * 0.48), 0.22 + (i % 2) * 0.035, -8.0 + i * 0.82)
                bag.rotation.z = PI * 0.5
                bag.material_override = sandbag_mat
                add_child(bag)

    # Broken concrete wall fragments and exposed reinforcement.
    var broken_positions := [
        Vector3(-14.2, 0.9, -3.2), Vector3(14.1, 0.72, 4.8),
        Vector3(-10.8, 0.55, 13.2), Vector3(10.6, 0.62, -13.1)
    ]
    for i in range(broken_positions.size()):
        var slab := MeshInstance3D.new()
        var slab_mesh := BoxMesh.new()
        slab_mesh.size = Vector3(2.4 + float(i % 2) * 0.8, 1.15 + float(i % 3) * 0.25, 0.34)
        slab.mesh = slab_mesh
        slab.position = broken_positions[i]
        slab.rotation = Vector3(0.08 * float(i), 0.0, [-0.16, 0.12, -0.22, 0.18][i])
        slab.material_override = concrete if i % 2 == 0 else chipped
        add_child(slab)
        for rod_index in range(3):
            var rod := MeshInstance3D.new()
            var rod_mesh := CylinderMesh.new()
            rod_mesh.top_radius = 0.025
            rod_mesh.bottom_radius = 0.025
            rod_mesh.height = 0.95
            rod.mesh = rod_mesh
            rod.position = slab.position + Vector3(-0.65 + rod_index * 0.58, 0.72, 0.12)
            rod.rotation_degrees = Vector3(0, 0, 72.0 + rod_index * 9.0)
            rod.material_override = rust
            add_child(rod)

    # Scattered rubble clusters kept outside the main player approach.
    var rng := RandomNumberGenerator.new()
    rng.seed = 41327
    for i in range(34):
        var rubble := MeshInstance3D.new()
        var rubble_mesh := BoxMesh.new()
        rubble_mesh.size = Vector3(rng.randf_range(0.16, 0.62), rng.randf_range(0.08, 0.28), rng.randf_range(0.18, 0.58))
        rubble.mesh = rubble_mesh
        rubble.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        var edge := -1.0 if i % 2 == 0 else 1.0
        rubble.position = Vector3(edge * rng.randf_range(8.8, 15.4), rubble_mesh.size.y * 0.5, rng.randf_range(-15.0, 15.0))
        rubble.rotation = Vector3(rng.randf_range(-0.2, 0.2), rng.randf_range(-PI, PI), rng.randf_range(-0.18, 0.18))
        rubble.material_override = concrete if i % 3 == 0 else chipped
        add_child(rubble)

    # Subtle ground wear patches add visual breakup without expensive textures.
    for i in range(12):
        var stain := MeshInstance3D.new()
        var stain_mesh := CylinderMesh.new()
        stain_mesh.top_radius = rng.randf_range(0.45, 1.15)
        stain_mesh.bottom_radius = stain_mesh.top_radius
        stain_mesh.height = 0.012
        stain.mesh = stain_mesh
        stain.position = Vector3(rng.randf_range(-14.0, 14.0), 0.018, rng.randf_range(-14.0, 14.0))
        stain.scale = Vector3(1.0, 1.0, rng.randf_range(0.45, 1.0))
        var stain_material := StandardMaterial3D.new()
        stain_material.albedo_color = Color(0.105, 0.105, 0.095, 0.48)
        stain_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
        stain_material.roughness = 1.0
        stain.material_override = stain_material
        add_child(stain)

func _box(pos: Vector3, size: Vector3, color: Color, collision: bool) -> void:
    var body := StaticBody3D.new() if collision else Node3D.new()
    body.position = pos
    var mesh := MeshInstance3D.new()
    var box := BoxMesh.new()
    box.size = size
    mesh.mesh = box
    var mat := StandardMaterial3D.new()
    mat.albedo_color = color
    mat.roughness = 0.88
    mesh.material_override = mat
    body.add_child(mesh)
    if collision:
        var shape := CollisionShape3D.new()
        var box_shape := BoxShape3D.new()
        box_shape.size = size
        shape.shape = box_shape
        body.add_child(shape)
    add_child(body)

func _spawn_player() -> void:
    player = CharacterBody3D.new()
    player.name = "Player"
    player.position = Vector3(0, 1, 10)
    player.set_script(PLAYER_SCRIPT)
    add_child(player)

func start_next_wave() -> void:
    if game_over:
        return
    wave += 1
    var boss_wave := wave % 5 == 0
    var mission_data: Dictionary = {}
    if game_mode == "MISSION":
        mission_data = CAMPAIGN_DATA[campaign_mission]
        boss_wave = bool(mission_data["boss_final"]) and wave >= int(mission_data["waves"])
    var enemy_limit := 12 if OS.has_feature("mobile") else 18
    var regular_count := mini(3 + wave * 2 + (campaign_mission * 2 if game_mode == "MISSION" else 0), enemy_limit)
    var count := regular_count + (1 if boss_wave else 0)
    hud.set_message("BOSS WAVE %02d" % wave if boss_wave else "WAVE %02d INCOMING" % wave)
    enemies_left = count
    hud.update_status()
    for i in range(regular_count):
        var angle := TAU * float(i) / float(regular_count)
        var enemy := CharacterBody3D.new()
        enemy.set_script(ENEMY_SCRIPT)
        enemy.position = Vector3(cos(angle) * 13.0, 0.95, sin(angle) * 13.0)
        enemy.game = self
        enemy.speed = minf(1.8 + float(wave - 1) * 0.10, 3.0)
        enemy.hp = 100 + mini(wave - 1, 8) * 8
        enemy.is_flanker = i % 3 == 2
        enemy.is_ranged = i % 4 == 1 and not enemy.is_flanker
        add_child(enemy)
    if boss_wave:
        var boss := CharacterBody3D.new()
        boss.set_script(ENEMY_SCRIPT)
        boss.position = Vector3(0, 0.95, -13.0)
        boss.game = self
        boss.is_boss = true
        add_child(boss)

func enemy_killed() -> void:
    enemies_left = maxi(0, enemies_left - 1)
    score += 100
    best_score = maxi(best_score, score)
    pickup_counter += 1
    if pickup_counter % 3 == 0 and is_instance_valid(player):
        _spawn_pickup(player.global_position + Vector3(randf_range(-3.0, 3.0), 0.0, randf_range(-3.0, 3.0)))
    hud.update_status()

func _spawn_pickup(pos: Vector3) -> void:
    var item := Area3D.new()
    item.set_script(PICKUP_SCRIPT)
    item.kind = "health" if randf() < 0.5 else "ammo"
    item.position = Vector3(clampf(pos.x, -14.0, 14.0), 0.8, clampf(pos.z, -14.0, 14.0))
    add_child(item)

func _load_progress() -> void:
    var cfg := ConfigFile.new()
    if cfg.load("user://silver_strike.cfg") == OK:
        best_score = int(cfg.get_value("stats", "best_score", 0))
        unlocked_mission = clampi(int(cfg.get_value("campaign", "unlocked_mission", 0)), 0, CAMPAIGN_DATA.size() - 1)

func _save_progress() -> void:
    best_score = maxi(best_score, score)
    var cfg := ConfigFile.new()
    cfg.set_value("stats", "best_score", best_score)
    cfg.set_value("campaign", "unlocked_mission", unlocked_mission)
    cfg.save("user://silver_strike.cfg")

func damage_player(amount: int) -> void:
    if game_over:
        return
    health = maxi(0, health - amount)
    hud.show_damage()
    hud.update_status()
    if health <= 0:
        game_over = true
        _save_progress()
        hud.show_game_over()

func set_mode(mode_name: String, mission_index: int = 0) -> void:
    for child in get_children():
        if child is CharacterBody3D and child != player:
            child.queue_free()
    game_mode = mode_name
    wave = 0
    enemies_left = 0
    score = 0
    health = 100
    game_over = false
    campaign_complete = false
    campaign_mission = clampi(mission_index, 0, unlocked_mission) if mode_name == "MISSION" else 0
    if mode_name == "MISSION":
        _build_mission_setpiece(campaign_mission)
    spawn_timer = 0.0
    if is_instance_valid(hud):
        hud.message_label.text = ""
        hud.update_status()
    start_next_wave()

func start_next_mission() -> void:
    if campaign_mission >= CAMPAIGN_DATA.size() - 1:
        return
    campaign_mission += 1
    _build_mission_setpiece(campaign_mission)
    wave = 0
    enemies_left = 0
    health = 100
    game_over = false
    campaign_complete = false
    spawn_timer = 0.0
    if is_instance_valid(hud):
        hud.update_status()
        hud.set_message("MISSION %02d: %s" % [campaign_mission + 1, CAMPAIGN_DATA[campaign_mission]["title"]])
    start_next_wave()

func restart_game() -> void:
    get_tree().reload_current_scene()


func _on_remote_player_state(peer_id: int, world_position: Vector3, yaw: float) -> void:
    if not remote_avatars.has(peer_id) or not is_instance_valid(remote_avatars[peer_id]):
        var avatar := Node3D.new()
        avatar.name = "RemotePlayer_%d" % peer_id
        avatar.set_script(LAN_AVATAR_SCRIPT)
        avatar.set("team", lan_session.get_team_for_peer(peer_id))
        add_child(avatar)
        remote_avatars[peer_id] = avatar
    var remote: Node3D = remote_avatars[peer_id]
    if remote.has_method("set_network_state"):
        remote.call("set_network_state", world_position, yaw)
    else:
        remote.global_position = world_position
        remote.rotation.y = yaw

func _on_remote_player_action(peer_id: int, action: String, active: bool) -> void:
    if not remote_avatars.has(peer_id) or not is_instance_valid(remote_avatars[peer_id]):
        return
    var avatar: Node = remote_avatars[peer_id]
    match action:
        "shoot":
            if active and avatar.has_method("play_shot"):
                avatar.call("play_shot")
        "reload":
            if avatar.has_method("set_reloading"):
                avatar.call("set_reloading", active)
        "crouch":
            if avatar.has_method("set_crouched"):
                avatar.call("set_crouched", active)
        "jump":
            if active and avatar.has_method("play_jump"):
                avatar.call("play_jump")

func _on_lan_roster_changed(roster: Dictionary) -> void:
    if is_instance_valid(hud) and hud.has_method("update_lan_roster"):
        hud.update_lan_roster(roster)
    for peer_id in remote_avatars.keys():
        if not roster.has(peer_id):
            if is_instance_valid(remote_avatars[peer_id]):
                remote_avatars[peer_id].queue_free()
            remote_avatars.erase(peer_id)
    for peer_id in roster.keys():
        if peer_id == lan_session.local_player_id:
            continue
        if remote_avatars.has(peer_id) and is_instance_valid(remote_avatars[peer_id]):
            remote_avatars[peer_id].set_team(int(roster[peer_id].get("team", 0)))


func _start_lan_match() -> void:
    for child in get_children():
        if child is CharacterBody3D and child != player:
            child.queue_free()
    game_mode = "LAN TEAM MATCH"
    wave = 0
    enemies_left = 0
    score = 0
    health = 100
    game_over = false
    campaign_complete = false
    spawn_timer = 0.0
    var team: int = int(lan_session.call("get_team_for_peer", int(lan_session.get("local_player_id"))))
    if is_instance_valid(player):
        var local_visual: Node = player.get("third_person_visual")
        if is_instance_valid(local_visual) and local_visual.has_method("set_team"):
            local_visual.set_team(team)
    var side := 1.0 if team == 0 else -1.0
    var lane := float((lan_session.local_player_id % 3) - 1) * 1.8
    player.global_position = Vector3(lane, 1.0, side * 11.0)
    player.rotation.y = 0.0 if team == 0 else PI
    lan_state_timer = 0.0
    if is_instance_valid(hud):
        hud.close_lan_lobby()
        hud.mode_button.text = "LAN MATCH"
        hud.set_message("BLUE TEAM" if team == 0 else "RED TEAM")
        hud.show_lan_scoreboard()
        hud.update_lan_roster(lan_session.player_roster)
        hud.update_lan_match_state(lan_session._make_match_state())
        hud.update_status()

func _on_lan_match_state(state: Dictionary) -> void:
    if is_instance_valid(hud):
        hud.update_lan_match_state(state)

func _on_lan_scores_changed(scores: Dictionary) -> void:
    var health_data: Dictionary = scores.get("health", {})
    if health_data.has(lan_session.local_player_id):
        health = int(health_data[lan_session.local_player_id])
    if is_instance_valid(hud):
        hud.update_lan_scores(scores)
        hud.update_status()

func _on_lan_match_finished(winner_team: int, reason: String) -> void:
    game_over = true
    if is_instance_valid(hud):
        hud.show_lan_match_result(winner_team, reason)

func _on_pvp_event(message: String) -> void:
    if is_instance_valid(hud):
        hud.set_message(message)


func set_graphics_quality(profile_name: String, adaptive: bool = true) -> void:
    if is_instance_valid(graphics_quality):
        graphics_quality.set_profile(profile_name, adaptive)
