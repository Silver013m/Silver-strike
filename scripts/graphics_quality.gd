extends Node

const CONFIG_PATH := "user://graphics_settings.cfg"
const PROFILES := {
    "LOW": {"scale": 0.75, "shadows": false, "fog": 0.0015, "ambient": 0.42, "fps": 45},
    "MEDIUM": {"scale": 0.85, "shadows": true, "fog": 0.0025, "ambient": 0.48, "fps": 60},
    "HIGH": {"scale": 1.0, "shadows": true, "fog": 0.0035, "ambient": 0.55, "fps": 60},
    "ULTRA": {"scale": 1.0, "shadows": true, "fog": 0.0045, "ambient": 0.62, "fps": 60}
}

var target_environment: Environment
var key_light: DirectionalLight3D
var current_profile := "HIGH"
var adaptive_quality := true
var _sample_time := 0.0
var _sample_frames := 0
var _low_fps_time := 0.0
var _stable_fps_time := 0.0
var _cooldown := 0.0

func setup(environment: Environment, directional_light: DirectionalLight3D) -> void:
    target_environment = environment
    key_light = directional_light
    _load_settings()
    apply_profile(current_profile)

func _process(delta: float) -> void:
    if not adaptive_quality or _cooldown > 0.0:
        _cooldown = maxf(0.0, _cooldown - delta)
        return
    _sample_time += delta
    _sample_frames += 1
    if _sample_time < 2.0:
        return
    var average_fps := float(_sample_frames) / maxf(_sample_time, 0.001)
    _sample_time = 0.0
    _sample_frames = 0
    if average_fps < 34.0:
        _low_fps_time += 2.0
        _stable_fps_time = 0.0
    elif average_fps > 53.0:
        _stable_fps_time += 2.0
        _low_fps_time = 0.0
    else:
        _low_fps_time = 0.0
        _stable_fps_time = 0.0
    if _low_fps_time >= 6.0 and current_profile != "LOW":
        _step_profile(-1)
    elif _stable_fps_time >= 18.0 and current_profile != "ULTRA":
        _step_profile(1)

func set_profile(profile_name: String, use_adaptive: bool = true) -> void:
    adaptive_quality = use_adaptive
    apply_profile(profile_name)

func apply_profile(profile_name: String) -> void:
    var normalized := profile_name.to_upper()
    if not PROFILES.has(normalized):
        normalized = "HIGH"
    current_profile = normalized
    var settings: Dictionary = PROFILES[current_profile]
    var viewport := get_viewport()
    viewport.scaling_3d_scale = float(settings["scale"])
    Engine.max_fps = int(settings["fps"])
    if is_instance_valid(target_environment):
        target_environment.fog_enabled = current_profile != "LOW"
        target_environment.fog_density = float(settings["fog"])
        target_environment.ambient_light_energy = float(settings["ambient"])
        target_environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
    if is_instance_valid(key_light):
        key_light.shadow_enabled = bool(settings["shadows"])
    _save_settings()

func _step_profile(direction: int) -> void:
    var names: Array = ["LOW", "MEDIUM", "HIGH", "ULTRA"]
    var index := names.find(current_profile)
    index = clampi(index + direction, 0, names.size() - 1)
    apply_profile(str(names[index]))
    _low_fps_time = 0.0
    _stable_fps_time = 0.0
    _cooldown = 20.0

func _load_settings() -> void:
    var config := ConfigFile.new()
    if config.load(CONFIG_PATH) == OK:
        current_profile = str(config.get_value("graphics", "profile", "HIGH"))
        adaptive_quality = bool(config.get_value("graphics", "adaptive", true))

func _save_settings() -> void:
    var config := ConfigFile.new()
    config.set_value("graphics", "profile", current_profile)
    config.set_value("graphics", "adaptive", adaptive_quality)
    config.save(CONFIG_PATH)
