extends CanvasLayer

var game
var status_label: Label
var message_label: Label
var joystick: Control
var fire_button: Button
var reload_button: Button
var weapon_button: Button
var root: Control
var joystick_touch := -1
var look_touch := -1
var fire_touches: Dictionary = {}
var fire_hold := false
var look_last := Vector2.ZERO
var stick := Vector2.ZERO
var crosshair: Label
var hitmarker: Label
var hitmarker_time := 0.0
var damage_overlay: ColorRect
var damage_flash_time := 0.0
var health_bar: ProgressBar
var pause_button: Button
var mode_button: Button
var view_button: Button
var aim_button: Button
var crouch_button: Button
var jump_button
var sprint_button: Button
var paused := false
var menu_overlay: ColorRect
var menu_panel: Panel
var selected_mode := "SURVIVAL"
var result_overlay: ColorRect
var selected_mission := 0
var mission_choice_label: Label
var lan_overlay: ColorRect
var lan_capacity: OptionButton
var lan_ip: LineEdit
var lan_roster: Label
var lan_status: Label
var lan_team_label: Label
var lan_start_button: Button
var lan_score_label: Label
var lan_roster_cache: Dictionary = {}
var lan_scores_cache: Dictionary = {}
var lan_state_cache: Dictionary = {}

func setup(owner) -> void:
    process_mode = Node.PROCESS_MODE_ALWAYS
    layer = 10
    game = owner
    root = Control.new()
    root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    root.mouse_filter = Control.MOUSE_FILTER_PASS
    root.z_index = 10
    add_child(root)
    root.resized.connect(_layout_hud)
    status_label = Label.new()
    status_label.position = Vector2(22, 18)
    status_label.size = Vector2(760, 30)
    status_label.add_theme_font_size_override("font_size", 17)
    status_label.autowrap_mode = TextServer.AUTOWRAP_OFF
    status_label.add_theme_color_override("font_color", Color(0.88, 0.92, 0.96))
    status_label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.9))
    status_label.add_theme_constant_override("shadow_offset_x", 2)
    status_label.add_theme_constant_override("shadow_offset_y", 2)
    root.add_child(status_label)
    message_label = Label.new()
    message_label.anchor_left = 0.5
    message_label.anchor_right = 0.5
    message_label.position = Vector2(-160, 76)
    message_label.size = Vector2(320, 52)
    message_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    message_label.add_theme_font_size_override("font_size", 28)
    message_label.add_theme_color_override("font_color", Color(0.95, 0.72, 0.34))
    root.add_child(message_label)
    crosshair = Label.new()
    crosshair.text = "+"
    crosshair.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
    crosshair.position = Vector2(-12, -20)
    crosshair.size = Vector2(24, 40)
    crosshair.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    crosshair.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    crosshair.add_theme_font_size_override("font_size", 28)
    crosshair.add_theme_color_override("font_color", Color(0.92, 0.96, 1.0, 0.82))
    crosshair.mouse_filter = Control.MOUSE_FILTER_IGNORE
    root.add_child(crosshair)
    hitmarker = Label.new()
    hitmarker.text = "×"
    hitmarker.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
    hitmarker.position = Vector2(-15, -25)
    hitmarker.size = Vector2(30, 50)
    hitmarker.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    hitmarker.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    hitmarker.add_theme_font_size_override("font_size", 34)
    hitmarker.add_theme_color_override("font_color", Color(1.0, 0.78, 0.32))
    hitmarker.visible = false
    hitmarker.mouse_filter = Control.MOUSE_FILTER_IGNORE
    root.add_child(hitmarker)
    damage_overlay = ColorRect.new()
    damage_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    damage_overlay.color = Color(0.72, 0.025, 0.015, 0.0)
    damage_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
    root.add_child(damage_overlay)
    damage_overlay.z_index = -1
    health_bar = ProgressBar.new()
    health_bar.position = Vector2(24, 54)
    health_bar.size = Vector2(210, 12)
    health_bar.max_value = 100
    health_bar.show_percentage = false
    var bar_bg := StyleBoxFlat.new()
    bar_bg.bg_color = Color(0.06, 0.07, 0.08, 0.82)
    bar_bg.set_corner_radius_all(6)
    health_bar.add_theme_stylebox_override("background", bar_bg)
    var bar_fill := StyleBoxFlat.new()
    bar_fill.bg_color = Color(0.18, 0.72, 0.48, 0.95)
    bar_fill.set_corner_radius_all(6)
    health_bar.add_theme_stylebox_override("fill", bar_fill)
    root.add_child(health_bar)
    _make_controls()
    lan_score_label = Label.new()
    lan_score_label.anchor_left = 1.0
    lan_score_label.anchor_right = 1.0
    lan_score_label.position = Vector2(-250, 76)
    lan_score_label.size = Vector2(232, 150)
    lan_score_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
    lan_score_label.vertical_alignment = VERTICAL_ALIGNMENT_TOP
    lan_score_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    lan_score_label.add_theme_font_size_override("font_size", 14)
    lan_score_label.add_theme_color_override("font_color", Color(0.88, 0.92, 0.96))
    lan_score_label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.95))
    lan_score_label.add_theme_constant_override("shadow_offset_x", 2)
    lan_score_label.add_theme_constant_override("shadow_offset_y", 2)
    lan_score_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
    lan_score_label.visible = false
    root.add_child(lan_score_label)
    pause_button = _make_button("Ⅱ", Vector2(-62, 18), Vector2(44, 44))
    pause_button.anchor_left = 1.0
    pause_button.anchor_right = 1.0
    pause_button.pressed.connect(_toggle_pause)
    view_button = _make_button("VIEW 1P", Vector2(-252, 18), Vector2(88, 44))
    view_button.anchor_left = 1.0
    view_button.anchor_right = 1.0
    view_button.pressed.connect(func(): game.player.toggle_view())
    mode_button = _make_button("MODE", Vector2(-156, 18), Vector2(92, 44))
    mode_button.anchor_left = 1.0
    mode_button.anchor_right = 1.0
    mode_button.pressed.connect(_toggle_mode)
    _layout_hud()
    update_status()

func _layout_hud() -> void:
    if not is_instance_valid(root) or not is_instance_valid(status_label) or not is_instance_valid(health_bar) or not is_instance_valid(message_label):
        return
    if not is_instance_valid(joystick) or not is_instance_valid(fire_button) or not is_instance_valid(reload_button) or not is_instance_valid(weapon_button) or not is_instance_valid(pause_button) or not is_instance_valid(mode_button) or not is_instance_valid(view_button) or not is_instance_valid(aim_button) or not is_instance_valid(crouch_button) or not is_instance_valid(jump_button) or not is_instance_valid(sprint_button):
        return

    var viewport_size: Vector2 = get_viewport().get_visible_rect().size
    var width: float = viewport_size.x
    var height: float = viewport_size.y
    var scale_factor: float = clampf(minf(width / 1280.0, height / 720.0), 0.82, 1.18)

    # Use explicit top-left coordinates for every touch control. This avoids
    # controls being pushed outside the safe area by mixed anchors/offsets.
    for control in [joystick, fire_button, reload_button, weapon_button, pause_button, mode_button, view_button, aim_button, crouch_button, jump_button, sprint_button]:
        control.anchor_left = 0.0
        control.anchor_top = 0.0
        control.anchor_right = 0.0
        control.anchor_bottom = 0.0

    status_label.position = Vector2(18.0, 10.0) * scale_factor
    status_label.size = Vector2(maxf(420.0, width - 320.0 * scale_factor), 30.0 * scale_factor)
    status_label.add_theme_font_size_override("font_size", int(16.0 * scale_factor))
    health_bar.position = Vector2(20.0, 45.0) * scale_factor
    health_bar.size = Vector2(190.0, 11.0) * scale_factor

    message_label.anchor_left = 0.0
    message_label.anchor_right = 0.0
    message_label.anchor_top = 0.0
    message_label.anchor_bottom = 0.0
    message_label.position = Vector2((width - 360.0 * scale_factor) * 0.5, 68.0 * scale_factor)
    message_label.size = Vector2(360.0, 48.0) * scale_factor
    message_label.add_theme_font_size_override("font_size", int(25.0 * scale_factor))

    joystick.position = Vector2(24.0, height - 204.0 * scale_factor)
    joystick.size = Vector2(190.0, 190.0) * scale_factor
    if joystick.get_child_count() > 0 and joystick.get_child(0) is Control:
        joystick.get_child(0).position = Vector2(18.0, 18.0) * scale_factor
        joystick.get_child(0).size = Vector2(154.0, 154.0) * scale_factor

    # Main combat controls: large fire button with reload and weapon nearby.
    fire_button.position = Vector2(width - 136.0 * scale_factor, height - 150.0 * scale_factor)
    fire_button.size = Vector2(112.0, 112.0) * scale_factor
    reload_button.position = Vector2(width - 136.0 * scale_factor, height - 48.0 * scale_factor)
    reload_button.size = Vector2(108.0, 40.0) * scale_factor
    weapon_button.position = Vector2(width - 250.0 * scale_factor, height - 48.0 * scale_factor)
    weapon_button.size = Vector2(108.0, 40.0) * scale_factor

    # Movement/action buttons are arranged in a visible column left of FIRE.
    aim_button.position = Vector2(width - 250.0 * scale_factor, height - 96.0 * scale_factor)
    aim_button.size = Vector2(108.0, 40.0) * scale_factor
    crouch_button.position = Vector2(width - 250.0 * scale_factor, height - 142.0 * scale_factor)
    crouch_button.size = Vector2(108.0, 40.0) * scale_factor
    jump_button.position = Vector2(width - 250.0 * scale_factor, height - 188.0 * scale_factor)
    jump_button.size = Vector2(108.0, 40.0) * scale_factor
    sprint_button.position = Vector2(width - 250.0 * scale_factor, height - 234.0 * scale_factor)
    sprint_button.size = Vector2(108.0, 40.0) * scale_factor

    pause_button.position = Vector2(width - 58.0 * scale_factor, 12.0 * scale_factor)
    pause_button.size = Vector2(42.0, 42.0) * scale_factor
    mode_button.position = Vector2(width - 156.0 * scale_factor, 12.0 * scale_factor)
    mode_button.size = Vector2(92.0, 42.0) * scale_factor
    view_button.position = Vector2(width - 252.0 * scale_factor, 12.0 * scale_factor)
    view_button.size = Vector2(88.0, 42.0) * scale_factor

    if is_instance_valid(lan_score_label):
        lan_score_label.position = Vector2(width - 250.0 * scale_factor, 68.0 * scale_factor)
        lan_score_label.size = Vector2(232.0, 160.0) * scale_factor
        lan_score_label.add_theme_font_size_override("font_size", int(14.0 * scale_factor))

func _make_controls() -> void:
    joystick = Control.new()
    joystick.anchor_left = 0.0
    joystick.anchor_top = 1.0
    joystick.anchor_right = 0.0
    joystick.anchor_bottom = 1.0
    joystick.offset_left = 24
    joystick.offset_top = -210
    joystick.offset_right = 214
    joystick.offset_bottom = -20
    joystick.mouse_filter = Control.MOUSE_FILTER_STOP
    joystick.gui_input.connect(_on_joystick_input)
    root.add_child(joystick)
    var ring := Panel.new()
    ring.position = Vector2(18, 18)
    ring.size = Vector2(154, 154)
    var ring_style := StyleBoxFlat.new()
    ring_style.bg_color = Color(0.48, 0.58, 0.68, 0.17)
    ring_style.border_color = Color(0.78, 0.84, 0.9, 0.45)
    ring_style.set_border_width_all(2)
    ring_style.set_corner_radius_all(77)
    ring.add_theme_stylebox_override("panel", ring_style)
    ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
    joystick.add_child(ring)
    fire_button = _make_button("FIRE", Vector2(-152, -190), Vector2(124, 124))
    fire_button.anchor_left = 1
    fire_button.anchor_right = 1
    fire_button.anchor_top = 1
    fire_button.anchor_bottom = 1
    fire_button.button_down.connect(func(): game.player.request_fire())
    reload_button = _make_button("RELOAD", Vector2(-148, -54), Vector2(116, 46))
    reload_button.anchor_left = 1
    reload_button.anchor_right = 1
    reload_button.anchor_top = 1
    reload_button.anchor_bottom = 1
    reload_button.pressed.connect(func(): game.player.request_reload())
    weapon_button = _make_button("WEAPON", Vector2(-148, -112), Vector2(116, 46))
    weapon_button.anchor_left = 1
    weapon_button.anchor_right = 1
    weapon_button.anchor_top = 1
    weapon_button.anchor_bottom = 1
    weapon_button.pressed.connect(func(): game.player.cycle_weapon())
    aim_button = _make_button("AIM", Vector2(-260, -70), Vector2(112, 42))
    aim_button.anchor_left = 1
    aim_button.anchor_right = 1
    aim_button.anchor_top = 1
    aim_button.anchor_bottom = 1
    aim_button.pressed.connect(func(): game.player.toggle_aim())
    crouch_button = _make_button("CROUCH", Vector2(-260, -120), Vector2(112, 42))
    crouch_button.anchor_left = 1
    crouch_button.anchor_right = 1
    crouch_button.anchor_top = 1
    crouch_button.anchor_bottom = 1
    crouch_button.pressed.connect(func():
        game.player.set_crouching(not game.player.crouching)
        crouch_button.text = "STAND" if game.player.crouching else "CROUCH"
    )
    jump_button = _make_button("JUMP", Vector2(-260, -170), Vector2(112, 42))
    jump_button.anchor_left = 1
    jump_button.anchor_right = 1
    jump_button.anchor_top = 1
    jump_button.anchor_bottom = 1
    jump_button.pressed.connect(func(): game.player.request_jump())
    sprint_button = _make_button("SPRINT", Vector2(-260, -220), Vector2(112, 42))
    sprint_button.anchor_left = 1
    sprint_button.anchor_right = 1
    sprint_button.anchor_top = 1
    sprint_button.anchor_bottom = 1
    sprint_button.toggle_mode = true
    sprint_button.toggled.connect(func(active: bool):
        game.player.set_sprinting(active)
        sprint_button.text = "RUN ON" if active else "SPRINT"
    )

func _make_button(caption: String, pos: Vector2, dimensions: Vector2) -> Button:
    var button := Button.new()
    button.text = caption
    button.position = pos
    button.size = dimensions
    button.add_theme_font_size_override("font_size", 19)
    button.add_theme_color_override("font_color", Color(0.96, 0.97, 0.98))
    button.add_theme_stylebox_override("normal", _button_style(Color(0.10, 0.14, 0.18, 0.82)))
    button.add_theme_stylebox_override("hover", _button_style(Color(0.17, 0.22, 0.27, 0.9)))
    button.add_theme_stylebox_override("pressed", _button_style(Color(0.52, 0.34, 0.13, 0.94)))
    root.add_child(button)
    return button

func _button_style(color: Color) -> StyleBoxFlat:
    var style := StyleBoxFlat.new()
    style.bg_color = color
    style.border_color = Color(0.7, 0.78, 0.84, 0.65)
    style.set_border_width_all(1)
    style.set_corner_radius_all(16)
    return style

func _on_joystick_input(event: InputEvent) -> void:
    if event is InputEventScreenTouch:
        if event.pressed:
            joystick_touch = event.index
            _update_stick(event.position)
        elif event.index == joystick_touch:
            joystick_touch = -1
            stick = Vector2.ZERO
            game.player.set_move(Vector2.ZERO)
    elif event is InputEventScreenDrag and event.index == joystick_touch:
        _update_stick(event.position)

func _update_stick(local_pos: Vector2) -> void:
    var offset := local_pos - Vector2(95, 95)
    stick = (offset / 62.0).limit_length(1.0)
    game.player.set_move(Vector2(stick.x, -stick.y))

func _touch_is_on_control(position: Vector2) -> bool:
    # Camera-look touches can start across the play area, without stealing
    # a finger that began on the movement stick or an action/menu button.
    var controls: Array = [joystick, fire_button, reload_button, weapon_button, pause_button, mode_button, view_button, aim_button, crouch_button, jump_button, sprint_button]
    for control in controls:
        if is_instance_valid(control) and control.visible and control.get_global_rect().has_point(position):
            return true
    return false

func _input(event: InputEvent) -> void:
    if event is InputEventScreenTouch:
        if event.pressed:
            # Each finger owns one job: joystick, fire, or camera look.
            if is_instance_valid(fire_button) and fire_button.get_global_rect().has_point(event.position):
                fire_touches[event.index] = true
                fire_hold = true
                get_viewport().set_input_as_handled()
                return
            if not _touch_is_on_control(event.position):
                look_touch = event.index
                look_last = event.position
        else:
            if fire_touches.has(event.index):
                fire_touches.erase(event.index)
                fire_hold = not fire_touches.is_empty()
                get_viewport().set_input_as_handled()
            if event.index == look_touch:
                look_touch = -1
    elif event is InputEventScreenDrag:
        if fire_touches.has(event.index):
            return
        if event.index == look_touch:
            var delta: Vector2 = event.position - look_last
            look_last = event.position
            game.player.look_drag(delta)

func _process(delta: float) -> void:
    if damage_flash_time > 0.0:
        damage_flash_time = maxf(0.0, damage_flash_time - delta)
        var alpha := 0.34 * (damage_flash_time / 0.42)
        damage_overlay.color = Color(0.72, 0.025, 0.015, alpha)
    if hitmarker_time > 0.0:
        hitmarker_time = maxf(0.0, hitmarker_time - delta)
        if hitmarker_time <= 0.0 and is_instance_valid(hitmarker):
            hitmarker.visible = false
    if is_instance_valid(game) and is_instance_valid(game.player):
        if fire_hold or (is_instance_valid(fire_button) and fire_button.is_pressed()):
            game.player.request_fire()

func _toggle_pause() -> void:
    paused = not paused
    get_tree().paused = paused
    pause_button.text = "▶" if paused else "Ⅱ"
    message_label.text = "PAUSED — TAP PLAY" if paused else ""


func set_sprint_label(active: bool) -> void:
    if is_instance_valid(sprint_button):
        sprint_button.text = "RUN ON" if active else "SPRINT"

func set_aim_label(active: bool) -> void:
    if is_instance_valid(aim_button):
        aim_button.text = "AIM ON" if active else "AIM"

func set_view_mode_label(third_person: bool) -> void:
    if is_instance_valid(view_button):
        view_button.text = "VIEW 3P" if third_person else "VIEW 1P"

func _toggle_mode() -> void:
    if paused:
        return
    var next_mode := "MISSION" if game.game_mode == "SURVIVAL" else "SURVIVAL"
    game.set_mode(next_mode)
    mode_button.text = next_mode
    set_message("MODE: " + next_mode)

func update_status() -> void:
    if not is_instance_valid(game) or not is_instance_valid(status_label):
        return
    var weapon_name: String = game.player.weapons[game.player.weapon_index]["name"]
    status_label.text = "SILVER STRIKE | %s | WAVE %02d | ENEMIES %02d | SCORE %05d | BEST %05d | HP %03d | %s %02d/%02d +%03d" % [game.game_mode, game.wave, game.enemies_left, game.score, game.best_score, game.health, weapon_name, game.player.ammo, game.player.max_ammo, game.player.reserve_ammo]
    if is_instance_valid(weapon_button):
        weapon_button.text = "WEAPON: " + weapon_name
    if is_instance_valid(health_bar):
        health_bar.value = game.health
        var fill := health_bar.get_theme_stylebox("fill") as StyleBoxFlat
        if fill:
            fill.bg_color = Color(0.86, 0.20, 0.16, 0.98) if game.health <= 30 else (Color(0.88, 0.62, 0.20, 0.98) if game.health <= 60 else Color(0.18, 0.72, 0.48, 0.95))
    status_label.add_theme_color_override("font_color", Color(1.0, 0.48, 0.40) if game.health <= 30 else Color(0.88, 0.92, 0.96))

func show_lan_scoreboard() -> void:
    if is_instance_valid(lan_score_label):
        lan_score_label.visible = true
        _refresh_lan_scoreboard()

func update_lan_roster(roster: Dictionary) -> void:
    lan_roster_cache = roster.duplicate(true)
    _refresh_lan_scoreboard()

func update_lan_scores(scores: Dictionary) -> void:
    lan_scores_cache = scores.duplicate(true)
    _refresh_lan_scoreboard()

func update_lan_match_state(state: Dictionary) -> void:
    lan_state_cache = state.duplicate(true)
    _refresh_lan_scoreboard()

func _refresh_lan_scoreboard() -> void:
    if not is_instance_valid(lan_score_label):
        return
    var team_scores: Dictionary = lan_scores_cache.get("teams", lan_state_cache.get("team_scores", {0: 0, 1: 0}))
    var blue := int(team_scores.get(0, 0))
    var red := int(team_scores.get(1, 0))
    var seconds := maxi(0, int(ceil(float(lan_state_cache.get("time_left", 300.0)))))
    var lines: Array[String] = ["TEAM MATCH", "BLUE  %02d   —   RED  %02d" % [blue, red], "TIME  %02d:%02d" % [int(seconds / 60), seconds % 60]]
    var players: Dictionary = lan_scores_cache.get("players", {})
    var health: Dictionary = lan_scores_cache.get("health", {})
    for peer_id in lan_roster_cache.keys():
        var entry: Dictionary = lan_roster_cache[peer_id]
        var team := int(entry.get("team", 0))
        var label := "B" if team == 0 else "R"
        lines.append("%s  %s  %02d PTS  %03d HP" % [label, str(entry.get("name", "PLAYER")), int(players.get(peer_id, 0)), int(health.get(peer_id, 100))])
    lan_score_label.text = "\n".join(lines)

func show_lan_match_result(winner_team: int, reason: String) -> void:
    if is_instance_valid(result_overlay):
        result_overlay.queue_free()
    result_overlay = ColorRect.new()
    result_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    result_overlay.color = Color(0.012, 0.02, 0.03, 0.94)
    result_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
    result_overlay.z_index = 50
    root.add_child(result_overlay)
    var panel := Panel.new()
    panel.anchor_left = 0.5
    panel.anchor_right = 0.5
    panel.anchor_top = 0.5
    panel.anchor_bottom = 0.5
    panel.offset_left = -210
    panel.offset_right = 210
    panel.offset_top = -130
    panel.offset_bottom = 130
    result_overlay.add_child(panel)
    var heading := Label.new()
    heading.text = "DRAW" if winner_team < 0 else ("BLUE TEAM WINS" if winner_team == 0 else "RED TEAM WINS")
    heading.position = Vector2(20, 30)
    heading.size = Vector2(380, 46)
    heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    heading.add_theme_font_size_override("font_size", 27)
    heading.add_theme_color_override("font_color", Color(0.94, 0.75, 0.39))
    panel.add_child(heading)
    var detail := Label.new()
    detail.text = "%s\nBLUE %02d  —  RED %02d" % [reason, int(game.lan_session.team_scores.get(0, 0)), int(game.lan_session.team_scores.get(1, 0))]
    detail.position = Vector2(20, 88)
    detail.size = Vector2(380, 54)
    detail.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    detail.add_theme_font_size_override("font_size", 17)
    panel.add_child(detail)
    var exit_button := Button.new()
    exit_button.text = "RETURN TO MENU"
    exit_button.position = Vector2(70, 170)
    exit_button.size = Vector2(270, 42)
    exit_button.pressed.connect(func():
        game.lan_session.leave_match()
        if is_instance_valid(lan_score_label):
            lan_score_label.visible = false
        if is_instance_valid(result_overlay):
            result_overlay.queue_free()
        show_main_menu()
    )
    panel.add_child(exit_button)

func show_damage() -> void:
    damage_flash_time = 0.42
    damage_overlay.color = Color(0.72, 0.025, 0.015, 0.34)

func set_message(value: String) -> void:
    message_label.text = value
    await get_tree().create_timer(1.0).timeout
    if is_instance_valid(message_label):
        message_label.text = ""

func show_game_over() -> void:
    message_label.text = "MISSION FAILED"
    var restart := _make_button("RESTART", Vector2(-90, -20), Vector2(180, 60))
    restart.anchor_left = 0.5
    restart.anchor_right = 0.5
    restart.anchor_top = 0.5
    restart.anchor_bottom = 0.5
    restart.pressed.connect(func(): game.restart_game())

func show_mission_complete(mission_title: String, objective: String) -> void:
    if is_instance_valid(result_overlay):
        result_overlay.queue_free()
    result_overlay = ColorRect.new()
    result_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    result_overlay.color = Color(0.015, 0.025, 0.04, 0.92)
    result_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
    result_overlay.z_index = 30
    root.add_child(result_overlay)
    var panel := Panel.new()
    panel.anchor_left = 0.5
    panel.anchor_top = 0.5
    panel.anchor_right = 0.5
    panel.anchor_bottom = 0.5
    panel.offset_left = -205
    panel.offset_top = -125
    panel.offset_right = 205
    panel.offset_bottom = 125
    result_overlay.add_child(panel)
    var heading := Label.new()
    heading.text = "MISSION CLEARED"
    heading.position = Vector2(18, 20)
    heading.size = Vector2(374, 36)
    heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    heading.add_theme_font_size_override("font_size", 25)
    heading.add_theme_color_override("font_color", Color(0.95, 0.75, 0.38))
    panel.add_child(heading)
    var details := Label.new()
    details.text = mission_title + "\n" + objective + "\nSCORE  %06d" % game.score
    details.position = Vector2(22, 68)
    details.size = Vector2(366, 78)
    details.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    details.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    details.autowrap_mode = TextServer.AUTOWRAP_WORD
    details.add_theme_font_size_override("font_size", 16)
    details.add_theme_color_override("font_color", Color(0.84, 0.89, 0.93))
    panel.add_child(details)
    var next_button := Button.new()
    next_button.text = "NEXT MISSION"
    next_button.position = Vector2(72, 172)
    next_button.size = Vector2(266, 46)
    next_button.pressed.connect(_continue_campaign)
    panel.add_child(next_button)

func _continue_campaign() -> void:
    if is_instance_valid(result_overlay):
        result_overlay.queue_free()
    game.start_next_mission()

func show_campaign_complete() -> void:
    message_label.text = "CAMPAIGN COMPLETE — SCORE %d" % game.score
    var restart := _make_button("PLAY AGAIN", Vector2(-100, 30), Vector2(200, 58))
    restart.anchor_left = 0.5
    restart.anchor_right = 0.5
    restart.anchor_top = 0.5
    restart.anchor_bottom = 0.5
    restart.pressed.connect(func(): get_tree().paused = false; game.restart_game())

func show_hitmarker() -> void:
    if is_instance_valid(hitmarker):
        hitmarker.visible = true
        hitmarker_time = 0.16

func show_main_menu() -> void:
    if is_instance_valid(menu_overlay):
        menu_overlay.queue_free()
    menu_overlay = ColorRect.new()
    menu_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    menu_overlay.color = Color(0.015, 0.025, 0.04, 0.88)
    menu_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
    menu_overlay.z_index = 20
    root.add_child(menu_overlay)

    menu_panel = Panel.new()
    menu_panel.anchor_left = 0.5
    menu_panel.anchor_top = 0.5
    menu_panel.anchor_right = 0.5
    menu_panel.anchor_bottom = 0.5
    menu_panel.offset_left = -210
    menu_panel.offset_top = -280
    menu_panel.offset_right = 210
    menu_panel.offset_bottom = 280
    var panel_style := StyleBoxFlat.new()
    panel_style.bg_color = Color(0.055, 0.075, 0.095, 0.98)
    panel_style.border_color = Color(0.72, 0.55, 0.28, 0.9)
    panel_style.set_border_width_all(2)
    panel_style.set_corner_radius_all(18)
    menu_panel.add_theme_stylebox_override("panel", panel_style)
    menu_overlay.add_child(menu_panel)

    var title := Label.new()
    title.text = "SILVER STRIKE"
    title.position = Vector2(20, 28)
    title.size = Vector2(380, 48)
    title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    title.add_theme_font_size_override("font_size", 30)
    title.add_theme_color_override("font_color", Color(0.88, 0.91, 0.94))
    menu_panel.add_child(title)

    var subtitle := Label.new()
    subtitle.text = "TACTICAL COMBAT // OFFLINE"
    subtitle.position = Vector2(20, 78)
    subtitle.size = Vector2(380, 28)
    subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    subtitle.add_theme_font_size_override("font_size", 13)
    subtitle.add_theme_color_override("font_color", Color(0.83, 0.62, 0.31))
    menu_panel.add_child(subtitle)

    var survival := _make_button("SURVIVAL MODE", Vector2(55, 112), Vector2(310, 46))
    root.remove_child(survival)
    survival.pressed.connect(func(): _select_menu_mode("SURVIVAL"))
    menu_panel.add_child(survival)

    var mission := _make_button("CAMPAIGN MISSION", Vector2(55, 166), Vector2(310, 46))
    root.remove_child(mission)
    mission.pressed.connect(func(): _select_menu_mode("MISSION"))
    menu_panel.add_child(mission)

    mission_choice_label = Label.new()
    mission_choice_label.position = Vector2(38, 224)
    mission_choice_label.size = Vector2(344, 28)
    mission_choice_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    mission_choice_label.add_theme_font_size_override("font_size", 14)
    mission_choice_label.add_theme_color_override("font_color", Color(0.88, 0.91, 0.94))
    menu_panel.add_child(mission_choice_label)

    var previous := _make_button("‹", Vector2(92, 260), Vector2(64, 42))
    root.remove_child(previous)
    previous.pressed.connect(func(): _change_selected_mission(-1))
    menu_panel.add_child(previous)

    var next := _make_button("›", Vector2(264, 260), Vector2(64, 42))
    root.remove_child(next)
    next.pressed.connect(func(): _change_selected_mission(1))
    menu_panel.add_child(next)

    var deploy := _make_button("DEPLOY", Vector2(55, 318), Vector2(310, 54))
    root.remove_child(deploy)
    deploy.add_theme_color_override("font_color", Color(1.0, 0.82, 0.48))
    deploy.add_theme_font_size_override("font_size", 22)
    deploy.pressed.connect(_deploy_from_menu)
    menu_panel.add_child(deploy)

    var best := Label.new()
    best.text = "BEST SCORE  %06d   |   CAMPAIGN %02d/06" % [game.best_score, maxi(1, game.unlocked_mission + 1)]
    best.position = Vector2(20, 384)
    best.size = Vector2(380, 24)
    best.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    best.add_theme_font_size_override("font_size", 12)
    best.add_theme_color_override("font_color", Color(0.65, 0.72, 0.78))
    menu_panel.add_child(best)
    var lan_button := _make_button("LOCAL TEAM MATCH", Vector2(55, 414), Vector2(310, 42))
    root.remove_child(lan_button)
    lan_button.pressed.connect(show_lan_lobby)
    menu_panel.add_child(lan_button)

    var quality_label := Label.new()
    quality_label.text = "GRAPHICS QUALITY"
    quality_label.position = Vector2(30, 462)
    quality_label.size = Vector2(360, 20)
    quality_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    quality_label.add_theme_font_size_override("font_size", 12)
    quality_label.add_theme_color_override("font_color", Color(0.83, 0.62, 0.31))
    menu_panel.add_child(quality_label)

    var quality_names := ["LOW", "MED", "HIGH", "ULTRA"]
    var quality_profiles := ["LOW", "MEDIUM", "HIGH", "ULTRA"]
    for i in range(quality_names.size()):
        var quality_button := _make_button(quality_names[i], Vector2(32 + i * 91, 484), Vector2(84, 34))
        root.remove_child(quality_button)
        quality_button.add_theme_font_size_override("font_size", 12)
        quality_button.pressed.connect(func(): _set_graphics_profile(quality_profiles[i]))
        menu_panel.add_child(quality_button)

    var adaptive_button := _make_button("ADAPTIVE: ON", Vector2(55, 524), Vector2(310, 30))
    root.remove_child(adaptive_button)
    adaptive_button.add_theme_font_size_override("font_size", 12)
    adaptive_button.pressed.connect(func(): _toggle_adaptive_quality(adaptive_button))
    menu_panel.add_child(adaptive_button)
    if is_instance_valid(game.graphics_quality):
        adaptive_button.text = "ADAPTIVE: ON" if game.graphics_quality.adaptive_quality else "ADAPTIVE: OFF"

    selected_mission = clampi(game.campaign_mission, 0, game.unlocked_mission)
    _refresh_mission_choice()

func _refresh_mission_choice() -> void:
    if not is_instance_valid(mission_choice_label):
        return
    var mission_data: Dictionary = game.CAMPAIGN_DATA[selected_mission]
    mission_choice_label.text = "STAGE %02d/06  •  %s" % [selected_mission + 1, mission_data["title"]]
    mission_choice_label.visible = selected_mode == "MISSION"

func _change_selected_mission(direction: int) -> void:
    if selected_mode != "MISSION":
        _select_menu_mode("MISSION")
    selected_mission = clampi(selected_mission + direction, 0, game.unlocked_mission)
    _refresh_mission_choice()

func _select_menu_mode(mode_name: String) -> void:
    selected_mode = mode_name
    _refresh_mission_choice()
    set_message("SELECTED: " + mode_name)

func _deploy_from_menu() -> void:
    if is_instance_valid(menu_overlay):
        menu_overlay.queue_free()
    game.game_over = false
    game.set_mode(selected_mode, selected_mission)
    mode_button.text = selected_mode
    update_status()


func show_lan_lobby() -> void:
    if is_instance_valid(lan_overlay):
        lan_overlay.queue_free()
    lan_overlay = ColorRect.new()
    lan_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    lan_overlay.color = Color(0.008, 0.015, 0.025, 0.96)
    lan_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
    lan_overlay.z_index = 40
    root.add_child(lan_overlay)
    var panel := Panel.new()
    panel.anchor_left = 0.5
    panel.anchor_top = 0.5
    panel.anchor_right = 0.5
    panel.anchor_bottom = 0.5
    panel.offset_left = -250
    panel.offset_top = -225
    panel.offset_right = 250
    panel.offset_bottom = 225
    lan_overlay.add_child(panel)
    var title := Label.new()
    title.text = "LAN TEAM DEATHMATCH"
    title.position = Vector2(20, 14)
    title.size = Vector2(460, 34)
    title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    title.add_theme_font_size_override("font_size", 22)
    title.add_theme_color_override("font_color", Color(0.92, 0.76, 0.45))
    panel.add_child(title)
    var capacity_label := Label.new()
    capacity_label.text = "MATCH SIZE"
    capacity_label.position = Vector2(28, 60)
    capacity_label.size = Vector2(150, 28)
    panel.add_child(capacity_label)
    lan_capacity = OptionButton.new()
    lan_capacity.position = Vector2(180, 56)
    lan_capacity.size = Vector2(285, 38)
    for option in ["2 PLAYERS — 1v1", "4 PLAYERS — 2v2", "6 PLAYERS — 3v3", "8 PLAYERS — 4v4"]:
        lan_capacity.add_item(option)
    lan_capacity.select(1)
    panel.add_child(lan_capacity)
    var ip_label := Label.new()
    ip_label.text = "HOST IP"
    ip_label.position = Vector2(28, 106)
    ip_label.size = Vector2(140, 30)
    panel.add_child(ip_label)
    lan_ip = LineEdit.new()
    lan_ip.position = Vector2(180, 102)
    lan_ip.size = Vector2(285, 38)
    lan_ip.placeholder_text = "e.g. 192.168.1.10"
    panel.add_child(lan_ip)
    var host_button := Button.new()
    host_button.text = "CREATE ROOM"
    host_button.position = Vector2(28, 152)
    host_button.size = Vector2(210, 42)
    host_button.pressed.connect(_lan_host)
    panel.add_child(host_button)
    var join_button := Button.new()
    join_button.text = "JOIN ROOM"
    join_button.position = Vector2(258, 152)
    join_button.size = Vector2(210, 42)
    join_button.pressed.connect(_lan_join)
    panel.add_child(join_button)
    var team_title := Label.new()
    team_title.text = "CHOOSE YOUR TEAM"
    team_title.position = Vector2(28, 208)
    team_title.size = Vector2(200, 28)
    panel.add_child(team_title)
    var blue_button := Button.new()
    blue_button.text = "BLUE TEAM"
    blue_button.position = Vector2(28, 240)
    blue_button.size = Vector2(210, 40)
    blue_button.add_theme_color_override("font_color", Color(0.45, 0.72, 1.0))
    blue_button.pressed.connect(func(): game.lan_session.choose_team(0))
    panel.add_child(blue_button)
    var red_button := Button.new()
    red_button.text = "RED TEAM"
    red_button.position = Vector2(258, 240)
    red_button.size = Vector2(210, 40)
    red_button.add_theme_color_override("font_color", Color(1.0, 0.42, 0.38))
    red_button.pressed.connect(func(): game.lan_session.choose_team(1))
    panel.add_child(red_button)
    lan_team_label = Label.new()
    lan_team_label.position = Vector2(28, 286)
    lan_team_label.size = Vector2(440, 24)
    lan_team_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    panel.add_child(lan_team_label)
    lan_roster = Label.new()
    lan_roster.position = Vector2(28, 314)
    lan_roster.size = Vector2(440, 54)
    lan_roster.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    lan_roster.add_theme_color_override("font_color", Color(0.82, 0.87, 0.92))
    panel.add_child(lan_roster)
    lan_status = Label.new()
    lan_status.position = Vector2(28, 372)
    lan_status.size = Vector2(440, 28)
    lan_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    lan_status.add_theme_color_override("font_color", Color(0.92, 0.72, 0.36))
    panel.add_child(lan_status)
    var close_button := Button.new()
    close_button.text = "BACK"
    close_button.position = Vector2(28, 410)
    close_button.size = Vector2(130, 38)
    close_button.pressed.connect(func(): lan_overlay.queue_free())
    panel.add_child(close_button)
    lan_start_button = Button.new()
    lan_start_button.text = "START TEAM MATCH"
    lan_start_button.position = Vector2(180, 410)
    lan_start_button.size = Vector2(288, 38)
    lan_start_button.disabled = true
    lan_start_button.pressed.connect(_lan_start_match)
    panel.add_child(lan_start_button)
    if not game.lan_session.roster_changed.is_connected(_refresh_lan_roster):
        game.lan_session.roster_changed.connect(_refresh_lan_roster)
    if not game.lan_session.connection_status.is_connected(_set_lan_status):
        game.lan_session.connection_status.connect(_set_lan_status)
    _refresh_lan_roster(game.lan_session.player_roster)
    lan_status.text = "Same Wi-Fi / hotspot required • UDP 24560"

func close_lan_lobby() -> void:
    if is_instance_valid(lan_overlay):
        lan_overlay.queue_free()

func _lan_start_match() -> void:
    if not game.lan_session.start_team_match():
        _set_lan_status("MATCH NOT READY — CHECK TEAMS")

func _lan_host() -> void:
    var capacities := [2, 4, 6, 8]
    var capacity: int = int(capacities[lan_capacity.selected])
    var result: Error = game.lan_session.host_match(capacity)
    if result == OK:
        _set_lan_status("ROOM CREATED — SHARE YOUR LOCAL IP")
    else:
        _set_lan_status("HOST ERROR: " + error_string(result))

func _lan_join() -> void:
    var address := lan_ip.text.strip_edges()
    var result: Error = game.lan_session.join_match(address)
    if result != OK:
        _set_lan_status("JOIN ERROR: " + error_string(result))

func _set_lan_status(value: String) -> void:
    if is_instance_valid(lan_status):
        lan_status.text = value

func _refresh_lan_roster(roster: Dictionary) -> void:
    if not is_instance_valid(lan_roster):
        return
    var blue := 0
    var red := 0
    var rows: Array[String] = []
    for peer_id in roster:
        var entry: Dictionary = roster[peer_id]
        var team := int(entry.get("team", 0))
        if team == 0:
            blue += 1
        else:
            red += 1
        rows.append("%s — %s" % [str(entry.get("name", "PLAYER")), "BLUE" if team == 0 else "RED"])
    lan_roster.text = "BLUE %d  |  RED %d\n%s" % [blue, red, "   •   ".join(rows)]
    if is_instance_valid(lan_team_label):
        var my_team: int = int(game.lan_session.call("get_team_for_peer", int(game.lan_session.get("local_player_id"))))
        lan_team_label.text = "YOUR TEAM: " + ("BLUE" if my_team == 0 else "RED") if not roster.is_empty() else "NOT CONNECTED"
    if is_instance_valid(lan_start_button):
        var ready_to_start := false
        if multiplayer.multiplayer_peer != null and multiplayer.is_server() and roster.size() >= 2:
            ready_to_start = blue > 0 and red > 0
        lan_start_button.disabled = not ready_to_start
        lan_start_button.text = "START TEAM MATCH" if ready_to_start else "WAITING FOR BOTH TEAMS"


func _set_graphics_profile(profile_name: String) -> void:
    if is_instance_valid(game):
        game.set_graphics_quality(profile_name, game.graphics_quality.adaptive_quality)
        set_message("GRAPHICS: " + profile_name)

func _toggle_adaptive_quality(button: Button) -> void:
    if not is_instance_valid(game) or not is_instance_valid(game.graphics_quality):
        return
    var enabled: bool = not game.graphics_quality.adaptive_quality
    game.set_graphics_quality(game.graphics_quality.current_profile, enabled)
    button.text = "ADAPTIVE: ON" if enabled else "ADAPTIVE: OFF"
