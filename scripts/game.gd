extends Node3D

const PLAYER_SCRIPT = preload("res://scripts/player.gd")
const ENEMY_SCRIPT = preload("res://scripts/enemy.gd")
const HUD_SCRIPT = preload("res://scripts/hud.gd")
const BARREL_SCRIPT = preload("res://scripts/explosive_barrel.gd")
const PICKUP_SCRIPT = preload("res://scripts/pickup.gd")
const LAN_SCRIPT = preload("res://scripts/lan_multiplayer.gd")
const LAN_AVATAR_SCRIPT = preload("res://scripts/lan_avatar.gd")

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
    {"title": "SIGNAL LOST", "objective": "Secure the relay approach", "waves": 2, "boss_final": false},
    {"title": "FREIGHT YARD", "objective": "Clear the abandoned freight yard", "waves": 2, "boss_final": false},
    {"title": "IRON WALL", "objective": "Neutralize the armored unit", "waves": 2, "boss_final": true},
    {"title": "NIGHTFALL", "objective": "Push through the blackout district", "waves": 3, "boss_final": false},
    {"title": "BLACK SITE", "objective": "Breach the command compound", "waves": 3, "boss_final": false},
    {"title": "LAST SIGNAL", "objective": "Defeat the commander and restore the relay", "waves": 3, "boss_final": true}
]
const MISSION_RADIO := [
    {"speaker": "SWITCH", "line": "Rook, do you read? The port is dark. I have one weak channel left. Find the relay access road. Do not trust the security perimeter."},
    {"speaker": "SWITCH", "line": "The freight manifests were altered before the blackout. Someone wanted this yard empty. Check the loading office and find the recorder."},
    {"speaker": "ROOK", "line": "Convoy in sight. I am cutting its communications and recovering the field recorder. Keep the extraction channel open."},
    {"speaker": "SWITCH", "line": "The residential evacuation channel was jammed from inside the port network. Civilians were moved, but nobody told the responders why."},
    {"speaker": "SWITCH", "line": "The control building has the relay key. Rook... I found your unit's report. They refused to falsify the shipment record."},
    {"speaker": "ROOK", "line": "This is the last relay. I am transmitting the evidence on the emergency band. Whatever happens next, the city gets the truth."}
]
var best_score := 0
var pickup_counter := 0
var active_environment: Environment
var sun_light: DirectionalLight3D
var mission_setpiece: Node3D
var lan_session: Node
var remote_avatars: Dictionary = {}
var lan_state_timer := 0.0

func _ready() -> void:
    lan_session = Node.new()
    lan_session.name = "LANMultiplayer"
    lan_session.set_script(LAN_SCRIPT)
    add_child(lan_session)
    _load_progress()
    _build_environment()
    _build_arena()
    _build_environment_details()
    _build_port_skyline()
    _build_industrial_district()
    _build_rain()
    _build_tactical_cover()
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
    var panorama_texture := load("res://assets/environment/overcast_soil_puresky_1k.hdr") as Texture2D
    if panorama_texture != null:
        var panorama_sky := PanoramaSkyMaterial.new()
        panorama_sky.panorama = panorama_texture
        env.sky.sky_material = panorama_sky
    else:
        var fallback_sky := ProceduralSkyMaterial.new()
        fallback_sky.sky_top_color = Color(0.035, 0.045, 0.06)
        fallback_sky.sky_horizon_color = Color(0.16, 0.18, 0.20)
        fallback_sky.ground_bottom_color = Color(0.025, 0.028, 0.03)
        fallback_sky.ground_horizon_color = Color(0.10, 0.11, 0.12)
        env.sky.sky_material = fallback_sky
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

func _build_wet_road_surface() -> void:
    var road := StaticBody3D.new()
    road.name = "WetAsphaltRoad"
    road.position = Vector3(0, -0.55, 0)
    var road_mesh := MeshInstance3D.new()
    var slab := BoxMesh.new()
    slab.size = Vector3(92, 1.1, 92)
    road_mesh.mesh = slab
    var asphalt := StandardMaterial3D.new()
    asphalt.albedo_color = Color(0.075, 0.085, 0.095)
    asphalt.roughness = 0.34
    asphalt.metallic = 0.16
    asphalt.metallic_specular = 0.72
    road_mesh.material_override = asphalt
    road.add_child(road_mesh)
    var collision := CollisionShape3D.new()
    var shape := BoxShape3D.new()
    shape.size = slab.size
    collision.shape = shape
    road.add_child(collision)
    add_child(road)

    # Irregular shallow puddles catch practical street lights on the asphalt.
    var puddle_mat := StandardMaterial3D.new()
    puddle_mat.albedo_color = Color(0.055, 0.075, 0.09, 0.58)
    puddle_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
    puddle_mat.roughness = 0.12
    puddle_mat.metallic = 0.24
    for i in range(22):
        var puddle := MeshInstance3D.new()
        var patch := PlaneMesh.new()
        patch.size = Vector2(randf_range(0.8, 3.8), randf_range(0.35, 1.7))
        puddle.mesh = patch
        puddle.position = Vector3(randf_range(-40.0, 40.0), 0.012, randf_range(-40.0, 40.0))
        puddle.rotation.y = randf_range(-PI, PI)
        puddle.material_override = puddle_mat
        add_child(puddle)

    # Asphalt repairs and drainage seams break up the otherwise uniform surface.
    var repair_mat := StandardMaterial3D.new()
    repair_mat.albedo_color = Color(0.105, 0.11, 0.115)
    repair_mat.roughness = 0.78
    for i in range(16):
        var repair := MeshInstance3D.new()
        var patch := BoxMesh.new()
        patch.size = Vector3(randf_range(1.0, 4.0), 0.018, randf_range(0.35, 1.1))
        repair.mesh = patch
        repair.position = Vector3(randf_range(-39.0, 39.0), 0.018, randf_range(-39.0, 39.0))
        repair.rotation.y = randf_range(-PI, PI)
        repair.material_override = repair_mat
        add_child(repair)


func _build_rain() -> void:
    var rain := GPUParticles3D.new()
    rain.name = "ColdRain"
    rain.amount = 280
    rain.lifetime = 1.35
    rain.preprocess = 0.8
    rain.position = Vector3(0, 11, 0)
    rain.visibility_aabb = AABB(Vector3(-48, -12, -48), Vector3(96, 26, 96))
    var process := ParticleProcessMaterial.new()
    process.direction = Vector3(0.0, -1.0, 0.0)
    process.spread = 4.0
    process.initial_velocity_min = 17.0
    process.initial_velocity_max = 21.0
    process.gravity = Vector3(0.0, -1.5, 0.0)
    process.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
    process.emission_box_extents = Vector3(44, 12, 44)
    rain.process_material = process
    var streak := QuadMesh.new()
    streak.size = Vector2(0.018, 0.34)
    var rain_material := StandardMaterial3D.new()
    rain_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    rain_material.albedo_color = Color(0.58, 0.68, 0.76, 0.34)
    rain_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
    streak.material = rain_material
    rain.draw_pass_1 = streak
    add_child(rain)


func _build_arena() -> void:
    # Open, traversable combat boulevard: no artificial arena walls.
    _build_wet_road_surface()

    var asphalt := StandardMaterial3D.new()
    asphalt.albedo_color = Color(0.105, 0.115, 0.125)
    asphalt.roughness = 0.96
    var concrete := StandardMaterial3D.new()
    concrete.albedo_color = Color(0.29, 0.30, 0.29)
    concrete.roughness = 0.92

    # Main road markings and drainage cuts.
    for z in [-42.0, -30.0, 30.0, 42.0]:
        _box(Vector3(0, 0.012, z), Vector3(88, 0.025, 0.16), Color(0.66, 0.56, 0.34), false)
    for x in [-42.0, -30.0, 30.0, 42.0]:
        _box(Vector3(x, 0.013, 0), Vector3(0.16, 0.025, 88), Color(0.66, 0.56, 0.34), false)
    for z in range(-40, 41, 8):
        _box(Vector3(0, 0.014, float(z)), Vector3(1.7, 0.028, 0.12), Color(0.76, 0.70, 0.53), false)
    for x in range(-40, 41, 8):
        _box(Vector3(float(x), 0.014, 0), Vector3(0.12, 0.028, 1.7), Color(0.76, 0.70, 0.53), false)

    # Concrete sidewalks frame the combat lanes.
    for x in [-21.0, 21.0]:
        _box(Vector3(x, 0.10, 0), Vector3(1.6, 0.20, 84), concrete.albedo_color, false)
    for z in [-21.0, 21.0]:
        _box(Vector3(0, 0.10, z), Vector3(84, 0.20, 1.6), concrete.albedo_color, false)

    # Low street furniture gives the player readable cover without sealing the map.
    for pos in [Vector3(-18, 0.55, -10), Vector3(18, 0.55, 10), Vector3(-10, 0.55, 18), Vector3(10, 0.55, -18)]:
        _box(pos, Vector3(2.2, 1.1, 0.75), Color(0.19, 0.21, 0.22), true)
    for z in [-18.0, 18.0]:
        for x in [-18.0, 18.0]:
            _box(Vector3(x, 0.018, z), Vector3(2.0, 0.035, 0.12), Color(0.82, 0.55, 0.18), false)

    # Damaged road plates and scattered debris, kept outside the central firing lane.
    for i in range(28):
        var debris := MeshInstance3D.new()
        var slab := BoxMesh.new()
        slab.size = Vector3(randf_range(0.18, 0.72), randf_range(0.04, 0.12), randf_range(0.16, 0.55))
        debris.mesh = slab
        debris.position = Vector3(randf_range(-19.0, 19.0), 0.04, randf_range(-19.0, 19.0))
        debris.rotation.y = randf_range(-PI, PI)
        var debris_mat := StandardMaterial3D.new()
        debris_mat.albedo_color = Color(0.18, 0.19, 0.19).lerp(Color(0.32, 0.30, 0.27), randf())
        debris_mat.roughness = 1.0
        debris.material_override = debris_mat
        add_child(debris)


func _build_environment_details() -> void:
    # Modular industrial-city blocks. The central 34 m combat zone stays open;
    # buildings create streets, sightlines and vertical scale around it.
    var blocks := [
        [Vector3(-26.0, 0.0, -12.0), Vector3(10.0, 13.0, 16.0), 0],
        [Vector3(26.0, 0.0, -12.0), Vector3(10.0, 15.0, 16.0), 1],
        [Vector3(-26.0, 0.0, 12.0), Vector3(10.0, 11.0, 16.0), 2],
        [Vector3(26.0, 0.0, 12.0), Vector3(10.0, 17.0, 16.0), 1],
        [Vector3(-12.0, 0.0, -26.0), Vector3(16.0, 12.0, 10.0), 2],
        [Vector3(12.0, 0.0, -26.0), Vector3(16.0, 16.0, 10.0), 0],
        [Vector3(-12.0, 0.0, 26.0), Vector3(16.0, 10.0, 10.0), 1],
        [Vector3(12.0, 0.0, 26.0), Vector3(16.0, 14.0, 10.0), 2],
        [Vector3(-37.0, 0.0, -30.0), Vector3(12.0, 18.0, 12.0), 0],
        [Vector3(37.0, 0.0, 30.0), Vector3(12.0, 20.0, 12.0), 1],
        [Vector3(37.0, 0.0, -30.0), Vector3(12.0, 14.0, 12.0), 2],
        [Vector3(-37.0, 0.0, 30.0), Vector3(12.0, 16.0, 12.0), 1]
    ]
    for block in blocks:
        _build_city_building(block[0], block[1], int(block[2]))

    # Street lamps with warm sodium spill and visible metal poles.
    for pos in [Vector3(-20, 0, -18), Vector3(20, 0, -18), Vector3(-20, 0, 18), Vector3(20, 0, 18),
        Vector3(-18, 0, -40), Vector3(18, 0, 40), Vector3(-40, 0, 18), Vector3(40, 0, -18)]:
        var pole := MeshInstance3D.new()
        var pole_mesh := CylinderMesh.new()
        pole_mesh.top_radius = 0.055
        pole_mesh.bottom_radius = 0.09
        pole_mesh.height = 6.2
        pole.mesh = pole_mesh
        pole.position = pos + Vector3(0, 3.1, 0)
        var steel := StandardMaterial3D.new()
        steel.albedo_color = Color(0.075, 0.085, 0.095)
        steel.metallic = 0.78
        steel.roughness = 0.34
        pole.material_override = steel
        add_child(pole)
        _box(pos + Vector3(0.55, 6.0, 0), Vector3(1.1, 0.12, 0.24), Color(0.12, 0.13, 0.13), false)
        var lamp := OmniLight3D.new()
        lamp.position = pos + Vector3(0.55, 5.85, 0)
        lamp.light_color = Color(1.0, 0.69, 0.38)
        lamp.light_energy = 0.8
        lamp.omni_range = 9.0
        add_child(lamp)

    # Roadside military barriers and damaged vehicle silhouettes.
    for pos in [Vector3(-18.5, 0.0, -7.0), Vector3(18.5, 0.0, 7.0), Vector3(-7.0, 0.0, 18.5), Vector3(7.0, 0.0, -18.5)]:
        _urban_barrier(pos)

func _build_port_skyline() -> void:
    var steel := StandardMaterial3D.new()
    steel.albedo_color = Color(0.085, 0.105, 0.12)
    steel.metallic = 0.72
    steel.roughness = 0.48
    var weathered_red := StandardMaterial3D.new()
    weathered_red.albedo_color = Color(0.28, 0.105, 0.075)
    weathered_red.metallic = 0.22
    weathered_red.roughness = 0.86
    var weathered_blue := StandardMaterial3D.new()
    weathered_blue.albedo_color = Color(0.10, 0.17, 0.21)
    weathered_blue.metallic = 0.24
    weathered_blue.roughness = 0.84
    var warning := StandardMaterial3D.new()
    warning.albedo_color = Color(0.82, 0.32, 0.075)
    warning.emission_enabled = true
    warning.emission = Color(0.22, 0.045, 0.008)

    # Two distant gantry cranes establish the port silhouette beyond the combat blocks.
    for crane_index in range(2):
        var crane_x := -34.0 if crane_index == 0 else 34.0
        var crane_z := -43.0 if crane_index == 0 else 43.0
        for side in [-1.0, 1.0]:
            _box(Vector3(crane_x + side * 7.0, 10.8, crane_z),
                Vector3(0.58, 21.6, 0.62), steel.albedo_color, false)
            _box(Vector3(crane_x + side * 7.0, 2.2, crane_z),
                Vector3(2.2, 0.5, 2.0), Color(0.11, 0.13, 0.14), false)
            var brace := MeshInstance3D.new()
            var brace_mesh := BoxMesh.new()
            brace_mesh.size = Vector3(0.24, 14.0, 0.28)
            brace.mesh = brace_mesh
            brace.position = Vector3(crane_x + side * 3.8, 10.0, crane_z)
            brace.rotation.z = side * -0.55
            brace.material_override = steel
            add_child(brace)
        _box(Vector3(crane_x, 22.0, crane_z), Vector3(16.0, 0.72, 0.82), steel.albedo_color, false)
        _box(Vector3(crane_x + 9.0, 21.5, crane_z), Vector3(8.0, 0.42, 0.48), steel.albedo_color, false)
        _box(Vector3(crane_x + 2.0, 21.2, crane_z), Vector3(1.7, 1.1, 1.5), Color(0.12, 0.14, 0.15), false)
        _box(Vector3(crane_x + 2.0, 16.8, crane_z), Vector3(0.055, 8.0, 0.055), steel.albedo_color, false)
        _box(Vector3(crane_x + 2.0, 12.6, crane_z), Vector3(1.0, 0.22, 0.7), steel.albedo_color, false)
        for side in [-1.0, 1.0]:
            var beacon := OmniLight3D.new()
            beacon.position = Vector3(crane_x + side * 7.0, 22.8, crane_z)
            beacon.light_color = Color(1.0, 0.22, 0.10)
            beacon.light_energy = 0.42
            beacon.omni_range = 5.0
            add_child(beacon)
            _box(beacon.position, Vector3(0.18, 0.24, 0.18), warning.albedo_color, false)

    # Weathered freight containers in staggered stacks at the edge of the yard.
    var container_specs := [
        [Vector3(-39.0, 1.3, -18.0), weathered_red],
        [Vector3(-39.0, 1.3, -10.0), weathered_blue],
        [Vector3(39.0, 1.3, 17.0), weathered_blue],
        [Vector3(39.0, 1.3, 9.0), weathered_red],
        [Vector3(-30.0, 3.9, -18.0), weathered_blue],
        [Vector3(30.0, 3.9, 17.0), weathered_red]
    ]
    for spec in container_specs:
        var pos: Vector3 = spec[0]
        var material: StandardMaterial3D = spec[1]
        var container := MeshInstance3D.new()
        var container_mesh := BoxMesh.new()
        container_mesh.size = Vector3(7.6, 2.55, 2.55)
        container.mesh = container_mesh
        container.position = pos
        container.material_override = material
        add_child(container)
        for rib_index in range(15):
            var rib_x := pos.x - 3.55 + float(rib_index) * 0.51
            _box(Vector3(rib_x, pos.y, pos.z - 1.29), Vector3(0.055, 2.34, 0.06), steel.albedo_color, false)
        for side in [-1.0, 1.0]:
            _box(pos + Vector3(side * 3.82, 0, 0), Vector3(0.12, 2.6, 2.62), steel.albedo_color, false)


func _build_city_building(center: Vector3, footprint: Vector3, style: int) -> void:
    var height := footprint.y
    var body := StaticBody3D.new()
    body.position = center + Vector3(0, height * 0.5, 0)
    var shell := MeshInstance3D.new()
    var shell_mesh := BoxMesh.new()
    shell_mesh.size = footprint
    shell.mesh = shell_mesh
    var facade_colors := [Color(0.25, 0.27, 0.28), Color(0.31, 0.29, 0.25), Color(0.22, 0.25, 0.27)]
    var facade := StandardMaterial3D.new()
    facade.albedo_color = facade_colors[style]
    facade.roughness = 0.88
    facade.metallic = 0.12
    shell.material_override = facade
    body.add_child(shell)
    var collision := CollisionShape3D.new()
    var shape := BoxShape3D.new()
    shape.size = footprint
    collision.shape = shape
    body.add_child(collision)
    add_child(body)

    var trim := StandardMaterial3D.new()
    trim.albedo_color = Color(0.075, 0.085, 0.09)
    trim.metallic = 0.62
    trim.roughness = 0.48
    var glass := StandardMaterial3D.new()
    glass.albedo_color = Color(0.055, 0.105, 0.14)
    glass.metallic = 0.68
    glass.roughness = 0.22
    glass.emission_enabled = true
    glass.emission = Color(0.025, 0.065, 0.09)

    # Recessed horizontal window bands on both street-facing sides.
    for floor_index in range(maxi(2, int(height / 3.2))):
        var y := 1.8 + float(floor_index) * 3.0
        if y > height - 0.8:
            continue
        for side in [-1.0, 1.0]:
            var window := MeshInstance3D.new()
            var window_mesh := BoxMesh.new()
            window_mesh.size = Vector3(footprint.x * 0.72, 0.92, 0.07)
            window.mesh = window_mesh
            window.position = center + Vector3(0, y, side * (footprint.z * 0.5 + 0.045))
            window.material_override = glass
            add_child(window)
            _box(center + Vector3(0, y - 0.54, side * (footprint.z * 0.5 + 0.10)),
                Vector3(footprint.x * 0.78, 0.12, 0.18), trim.albedo_color, false)
        for side in [-1.0, 1.0]:
            var side_window := MeshInstance3D.new()
            var side_mesh := BoxMesh.new()
            side_mesh.size = Vector3(0.07, 0.92, footprint.z * 0.62)
            side_window.mesh = side_mesh
            side_window.position = center + Vector3(side * (footprint.x * 0.5 + 0.045), y, 0)
            side_window.material_override = glass
            add_child(side_window)

    # Street-facing industrial frontage: loading shutter, service door,
    # lintels, vertical mullions, pipework and wall-mounted plant.
    var front_z := center.z - footprint.z * 0.5 - 0.13
    var loading_width := minf(footprint.x * 0.42, 4.6)
    _box(Vector3(center.x, 1.55, front_z), Vector3(loading_width, 2.75, 0.16), Color(0.105, 0.12, 0.13), false)
    for slat in range(9):
        var slat_y := 0.28 + float(slat) * 0.29
        _box(Vector3(center.x, slat_y, front_z - 0.095), Vector3(loading_width - 0.18, 0.045, 0.035), Color(0.25, 0.28, 0.29), false)
    var door_x := center.x + footprint.x * 0.31
    _box(Vector3(door_x, 1.12, front_z - 0.02), Vector3(1.15, 2.2, 0.13), Color(0.075, 0.085, 0.09), false)
    _box(Vector3(door_x, 2.28, front_z - 0.11), Vector3(1.32, 0.12, 0.16), trim.albedo_color, false)

    # Repeated mullions and slab edges give each floor a readable construction rhythm.
    for floor_index in range(maxi(2, int(height / 3.2))):
        var floor_y := 1.8 + float(floor_index) * 3.0
        if floor_y > height - 0.8:
            continue
        for mullion_index in range(1, 5):
            var mullion_x := center.x - footprint.x * 0.34 + float(mullion_index) * footprint.x * 0.17
            _box(Vector3(mullion_x, floor_y, front_z + 0.015), Vector3(0.055, 1.02, 0.10), trim.albedo_color, false)
        _box(Vector3(center.x, floor_y + 0.66, front_z + 0.025), Vector3(footprint.x * 0.84, 0.075, 0.12), trim.albedo_color, false)

    # External rainwater downpipes and electrical conduit.
    for side in [-1.0, 1.0]:
        var pipe := MeshInstance3D.new()
        var pipe_mesh := CylinderMesh.new()
        pipe_mesh.top_radius = 0.045
        pipe_mesh.bottom_radius = 0.055
        pipe_mesh.height = height
        pipe.mesh = pipe_mesh
        pipe.position = center + Vector3(side * (footprint.x * 0.46), height * 0.5, -footprint.z * 0.5 - 0.19)
        pipe.material_override = trim
        add_child(pipe)
        _box(center + Vector3(side * (footprint.x * 0.5 + 0.16), height * 0.42, -footprint.z * 0.5 - 0.16),
            Vector3(0.22, 0.18, 0.22), Color(0.14, 0.15, 0.15), false)

    # Weathered service units, brackets and warning placard.
    for unit_index in range(2):
        var unit_x := center.x - footprint.x * 0.22 + float(unit_index) * footprint.x * 0.44
        _box(Vector3(unit_x, 2.85, front_z - 0.32), Vector3(1.25, 0.72, 0.62), Color(0.16, 0.18, 0.18), false)
        for vent in range(5):
            _box(Vector3(unit_x - 0.42 + float(vent) * 0.21, 2.85, front_z - 0.65),
                Vector3(0.035, 0.48, 0.025), trim.albedo_color, false)
    _box(Vector3(center.x - footprint.x * 0.28, 4.0, front_z - 0.10),
        Vector3(minf(footprint.x * 0.34, 3.4), 0.62, 0.12), Color(0.12, 0.15, 0.16), false)
    _box(Vector3(center.x - footprint.x * 0.28, 4.0, front_z - 0.18),
        Vector3(minf(footprint.x * 0.28, 2.8), 0.055, 0.035), Color(0.72, 0.42, 0.17), false)

    # Roof parapet, HVAC housings and rooftop antenna.
    _box(center + Vector3(0, height + 0.18, 0), Vector3(footprint.x + 0.25, 0.35, footprint.z + 0.25), trim.albedo_color, false)
    for i in range(2):
        _box(center + Vector3(-footprint.x * 0.22 + float(i) * footprint.x * 0.44, height + 0.75, 0),
            Vector3(1.8, 1.1, 1.5), Color(0.14, 0.16, 0.17), false)
    var antenna := MeshInstance3D.new()
    var antenna_mesh := CylinderMesh.new()
    antenna_mesh.top_radius = 0.025
    antenna_mesh.bottom_radius = 0.035
    antenna_mesh.height = 2.4
    antenna.mesh = antenna_mesh
    antenna.position = center + Vector3(footprint.x * 0.32, height + 1.35, footprint.z * 0.25)
    antenna.material_override = trim
    add_child(antenna)

func _urban_barrier(pos: Vector3) -> void:
    var barrier := StaticBody3D.new()
    barrier.position = pos + Vector3(0, 0.58, 0)
    var mesh_instance := MeshInstance3D.new()
    var mesh := BoxMesh.new()
    mesh.size = Vector3(2.8, 1.16, 0.72)
    mesh_instance.mesh = mesh
    var material := StandardMaterial3D.new()
    material.albedo_color = Color(0.22, 0.24, 0.24)
    material.metallic = 0.42
    material.roughness = 0.82
    mesh_instance.material_override = material
    barrier.add_child(mesh_instance)
    var collision := CollisionShape3D.new()
    var shape := BoxShape3D.new()
    shape.size = mesh.size
    collision.shape = shape
    barrier.add_child(collision)
    add_child(barrier)
    for offset in [-0.75, 0.0, 0.75]:
        _box(pos + Vector3(offset, 0.62, 0.38), Vector3(0.24, 0.82, 0.035), Color(0.86, 0.48, 0.12), false)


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
    if sky_material != null:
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
    _build_mission_evidence(index)

func _build_mission_evidence(index: int) -> void:
    var headings := [
        "PORT AUTHORITY // RELAY OFFLINE",
        "FREIGHT MANIFEST 07-B // SEALED",
        "FIELD RECORDER // UNIT 04",
        "EVACUATION ROUTE // JAMMED",
        "AEGIS MERIDIAN // AUDIT PURGED",
        "EMERGENCY RELAY // TRANSMISSION READY"
    ]
    var details := [
        "EMERGENCY CHANNEL LOST  |  ACCESS ROAD REQUIRED",
        "DECLARED CARGO DOES NOT MATCH THE LOAD RECORD",
        "ENCRYPTED FIELD LOG RECOVERED  |  VERIFY SOURCE",
        "RESPONDER CHANNEL DISABLED FROM INSIDE THE PORT",
        "UNIT REPORT WITHHELD  |  CONTROL ROOM KEY REQUIRED",
        "EVIDENCE BROADCASTING  |  PUBLIC CHANNEL RESTORED"
    ]
    var panel := StaticBody3D.new()
    panel.name = "MissionEvidencePanel"
    panel.position = Vector3(0, 2.05, -12.2)
    var panel_mesh := MeshInstance3D.new()
    var panel_box := BoxMesh.new()
    panel_box.size = Vector3(8.4, 1.65, 0.18)
    panel_mesh.mesh = panel_box
    var panel_material := StandardMaterial3D.new()
    panel_material.albedo_color = Color(0.035, 0.048, 0.055)
    panel_material.metallic = 0.58
    panel_material.roughness = 0.54
    panel_mesh.material_override = panel_material
    panel.add_child(panel_mesh)
    var collision := CollisionShape3D.new()
    var collision_box := BoxShape3D.new()
    collision_box.size = panel_box.size
    collision.shape = collision_box
    panel.add_child(collision)
    mission_setpiece.add_child(panel)

    var display := Label3D.new()
    display.name = "MissionEvidenceText"
    display.text = headings[index] + "\\n" + details[index]
    display.position = Vector3(0, 0.0, -0.105)
    display.font_size = 30
    display.pixel_size = 0.0065
    display.outline_size = 7
    display.modulate = Color(0.78, 0.86, 0.86)
    display.no_depth_test = false
    panel.add_child(display)

    var status_light := OmniLight3D.new()
    status_light.position = Vector3(3.75, 0.55, -0.28)
    status_light.light_color = Color(0.92, 0.19, 0.08) if index < 5 else Color(0.18, 0.78, 0.42)
    status_light.light_energy = 0.65
    status_light.omni_range = 4.5
    panel.add_child(status_light)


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
        if mode_name == "MISSION":
            var radio: Dictionary = MISSION_RADIO[campaign_mission]
            hud.show_radio_transmission(str(radio["speaker"]), str(radio["line"]), 6.5)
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
        var radio: Dictionary = MISSION_RADIO[campaign_mission]
        hud.show_radio_transmission(str(radio["speaker"]), str(radio["line"]), 6.5)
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


func _build_industrial_district() -> void:
    # Large, clearly visible warehouse blocks placed just beyond the existing street buildings.
    var concrete := StandardMaterial3D.new()
    concrete.albedo_color = Color(0.19, 0.205, 0.20)
    concrete.roughness = 0.94
    var dark := StandardMaterial3D.new()
    dark.albedo_color = Color(0.075, 0.09, 0.10)
    dark.roughness = 0.82
    var glass := StandardMaterial3D.new()
    glass.albedo_color = Color(0.025, 0.07, 0.085)
    glass.metallic = 0.42
    glass.roughness = 0.18
    var rust := StandardMaterial3D.new()
    rust.albedo_color = Color(0.27, 0.105, 0.065)
    rust.roughness = 0.9

    # Warehouse facades occupy the rear sightlines, not distant off-map coordinates.
    var sites := [
        [Vector3(-34.0, 0.0, -31.0), Vector3(19.0, 15.0, 13.0)],
        [Vector3(34.0, 0.0, -31.0), Vector3(19.0, 17.0, 13.0)],
        [Vector3(-34.0, 0.0, 31.0), Vector3(19.0, 14.0, 13.0)],
        [Vector3(34.0, 0.0, 31.0), Vector3(19.0, 16.0, 13.0)]
    ]
    for i in range(sites.size()):
        var pos: Vector3 = sites[i][0]
        var size: Vector3 = sites[i][1]
        _box(pos + Vector3(0, size.y * 0.5, 0), size, concrete, true)
        # Recessed loading doors and upper factory windows on the road-facing wall.
        for bay in range(4):
            var x := pos.x - size.x * 0.37 + float(bay) * size.x * 0.245
            _box(Vector3(x, 2.0, pos.z - 6.62), Vector3(3.0, 3.8, 0.16), dark.albedo_color, false)
            _box(Vector3(x, 2.0, pos.z - 6.73), Vector3(2.55, 3.35, 0.08), dark.albedo_color, false)
            _box(Vector3(x, size.y * 0.72, pos.z - 6.66), Vector3(2.8, 1.15, 0.10), glass.albedo_color, false)
            _box(Vector3(x, 4.05, pos.z - 6.82), Vector3(3.2, 0.18, 0.32), rust.albedo_color, false)
        for vent in range(3):
            var vx := pos.x - 5.0 + float(vent) * 5.0
            _box(Vector3(vx, size.y + 0.85, pos.z), Vector3(1.3, 1.7, 1.2), dark.albedo_color, false)
            _box(Vector3(vx, size.y + 1.75, pos.z), Vector3(1.8, 0.16, 1.5), rust.albedo_color, false)

    # Power poles and crossarms silhouette against the sky along both flanks.
    for side in [-1.0, 1.0]:
        for z in [-38.0, 0.0, 38.0]:
            _box(Vector3(side * 43.0, 5.0, z), Vector3(0.28, 10.0, 0.28), dark.albedo_color, false)
            _box(Vector3(side * 43.0, 9.5, z), Vector3(3.2, 0.18, 0.22), rust.albedo_color, false)
        _box(Vector3(side * 43.0, 0.65, 0), Vector3(0.8, 1.3, 72.0), concrete.albedo_color, true)

    # Visible floodlight towers add scale and practical illumination.
    for pos in [Vector3(-41.0, 0.0, -28.0), Vector3(41.0, 0.0, 28.0)]:
        _box(pos + Vector3(0, 7.0, 0), Vector3(0.42, 14.0, 0.42), dark.albedo_color, false)
        _box(pos + Vector3(0, 14.1, 0), Vector3(3.4, 0.4, 1.1), rust.albedo_color, false)
        var flood := OmniLight3D.new()
        flood.position = pos + Vector3(0, 13.7, 0)
        flood.light_color = Color(0.72, 0.82, 0.92)
        flood.light_energy = 1.0
        flood.omni_range = 22.0
        add_child(flood)
