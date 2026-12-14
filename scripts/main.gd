extends Node2D

# Ashes of the Abyss - V0.1
# 单文件原型：无需外部图片、字体或插件。
# 操作：左下虚拟摇杆移动；右下攻击；右侧闪避。
# 键盘测试：WASD/方向键移动，空格攻击，Shift闪避。

const PLAYER_SPEED := 190.0
const ENEMY_SPEED := 62.0
const PLAYER_RADIUS := 11.0
const ENEMY_RADIUS := 10.0
const ATTACK_RANGE := 62.0
const ATTACK_COOLDOWN := 0.34
const DASH_COOLDOWN := 1.0
const MAX_HP := 100.0

var player_pos := Vector2.ZERO
var player_hp := MAX_HP
var enemies: Array[Dictionary] = []
var wave := 1
var kills := 0

var move_vector := Vector2.ZERO
var joystick_finger := -1
var joystick_origin := Vector2(94, 432)
var joystick_current := Vector2.ZERO
var attack_finger := -1
var dash_finger := -1
var attack_timer := 0.0
var dash_timer := 0.0
var attack_flash := 0.0
var dash_time := 0.0
var hurt_flash := 0.0
var game_over := false
var mouse_joystick := false
var mouse_attack := false

func _ready() -> void:
    get_viewport().size_changed.connect(_on_viewport_resized)
    _reset_run()

func _on_viewport_resized() -> void:
    queue_redraw()

func _reset_run() -> void:
    var s: Vector2 = get_viewport_rect().size
    player_pos = s * 0.5
    player_hp = MAX_HP
    wave = 1
    kills = 0
    game_over = false
    enemies.clear()
    _spawn_wave()
    queue_redraw()

func _spawn_wave() -> void:
    var s := get_viewport_rect().size
    var count := 4 + wave * 2
    for i in range(count):
        var angle := TAU * float(i) / float(count)
        var distance: float = minf(s.x, s.y) * 0.39
        var p: Vector2 = s * 0.5 + Vector2(cos(angle), sin(angle)) * distance
        enemies.append({
            "pos": p,
            "hp": 2 + int(wave / 3),
            "flash": 0.0,
            "hit_cooldown": 0.0
        })

func _process(delta: float) -> void:
    if game_over:
        queue_redraw()
        return

    attack_timer = maxf(0.0, attack_timer - delta)
    dash_timer = maxf(0.0, dash_timer - delta)
    attack_flash = maxf(0.0, attack_flash - delta)
    dash_time = maxf(0.0, dash_time - delta)
    hurt_flash = maxf(0.0, hurt_flash - delta)

    var keyboard := Vector2.ZERO
    keyboard.x = Input.get_action_strength("ui_right") - Input.get_action_strength("ui_left")
    keyboard.y = Input.get_action_strength("ui_down") - Input.get_action_strength("ui_up")
    if Input.is_key_pressed(KEY_A):
        keyboard.x -= 1.0
    if Input.is_key_pressed(KEY_D):
        keyboard.x += 1.0
    if Input.is_key_pressed(KEY_W):
        keyboard.y -= 1.0
    if Input.is_key_pressed(KEY_S):
        keyboard.y += 1.0

    var direction := move_vector
    if keyboard.length() > 0.1:
        direction = keyboard.normalized()

    if direction.length() > 0.08:
        player_pos += direction.normalized() * PLAYER_SPEED * delta
    _keep_player_in_bounds()

    if Input.is_key_pressed(KEY_SPACE) and attack_timer <= 0.0:
        _attack()
    if Input.is_key_pressed(KEY_SHIFT) and dash_timer <= 0.0:
        _dash(direction)

    _update_enemies(delta)

    if enemies.is_empty():
        wave += 1
        _spawn_wave()

    queue_redraw()

func _keep_player_in_bounds() -> void:
    var s := get_viewport_rect().size
    player_pos.x = clampf(player_pos.x, 28.0, s.x - 28.0)
    player_pos.y = clampf(player_pos.y, 65.0, s.y - 28.0)

func _update_enemies(delta: float) -> void:
    for i in range(enemies.size()):
        var e: Dictionary = enemies[i]
        e["flash"] = maxf(0.0, float(e["flash"]) - delta)
        e["hit_cooldown"] = maxf(0.0, float(e["hit_cooldown"]) - delta)
        var p: Vector2 = e["pos"]
        var to_player := player_pos - p
        if to_player.length() > 1.0:
            p += to_player.normalized() * ENEMY_SPEED * (1.0 + float(wave - 1) * 0.035) * delta
        e["pos"] = p

        if p.distance_to(player_pos) < PLAYER_RADIUS + ENEMY_RADIUS + 2.0:
            if float(e["hit_cooldown"]) <= 0.0 and dash_time <= 0.0:
                player_hp -= 10.0
                hurt_flash = 0.18
                e["hit_cooldown"] = 0.8
                if player_hp <= 0.0:
                    player_hp = 0.0
                    game_over = true
        enemies[i] = e

func _attack() -> void:
    attack_timer = ATTACK_COOLDOWN
    attack_flash = 0.13
    for i in range(enemies.size() - 1, -1, -1):
        var e: Dictionary = enemies[i]
        var p: Vector2 = e["pos"]
        if p.distance_to(player_pos) <= ATTACK_RANGE:
            e["hp"] = int(e["hp"]) - 1
            e["flash"] = 0.16
            if int(e["hp"]) <= 0:
                enemies.remove_at(i)
                kills += 1
            else:
                enemies[i] = e

func _dash(direction: Vector2) -> void:
    if direction.length() < 0.1:
        direction = Vector2.RIGHT
    player_pos += direction.normalized() * 78.0
    dash_timer = DASH_COOLDOWN
    dash_time = 0.22
    _keep_player_in_bounds()

func _input(event: InputEvent) -> void:
    var s := get_viewport_rect().size

    if event is InputEventScreenTouch:
        var e := event as InputEventScreenTouch
        if e.pressed:
            if e.position.x < s.x * 0.48 and e.position.y > s.y * 0.48:
                joystick_finger = e.index
                joystick_origin = Vector2(94, s.y - 88)
                _set_joystick(e.position)
            elif e.position.x > s.x * 0.72 and e.position.y > s.y * 0.65:
                if e.position.x > s.x * 0.84:
                    dash_finger = e.index
                    _dash(move_vector)
                else:
                    attack_finger = e.index
                    if attack_timer <= 0.0 and not game_over:
                        _attack()
            elif game_over:
                _reset_run()
        else:
            if e.index == joystick_finger:
                joystick_finger = -1
                move_vector = Vector2.ZERO
                joystick_current = Vector2.ZERO
            if e.index == attack_finger:
                attack_finger = -1
            if e.index == dash_finger:
                dash_finger = -1

    elif event is InputEventScreenDrag:
        var e := event as InputEventScreenDrag
        if e.index == joystick_finger:
            _set_joystick(e.position)

    elif event is InputEventMouseButton:
        var e := event as InputEventMouseButton
        if e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
            if e.position.x < s.x * 0.48 and e.position.y > s.y * 0.48:
                mouse_joystick = true
                joystick_origin = Vector2(94, s.y - 88)
                _set_joystick(e.position)
            elif e.position.x > s.x * 0.72:
                if e.position.x > s.x * 0.84:
                    _dash(move_vector)
                elif attack_timer <= 0.0:
                    _attack()
            elif game_over:
                _reset_run()
        elif not e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
            mouse_joystick = false
            move_vector = Vector2.ZERO
            joystick_current = Vector2.ZERO

    elif event is InputEventMouseMotion and mouse_joystick:
        var e := event as InputEventMouseMotion
        _set_joystick(e.position)

func _set_joystick(pos: Vector2) -> void:
    var offset := pos - joystick_origin
    if offset.length() > 48.0:
        offset = offset.normalized() * 48.0
    joystick_current = offset
    move_vector = offset / 48.0

func _draw() -> void:
    var s := get_viewport_rect().size
    draw_rect(Rect2(Vector2.ZERO, s), Color("#100d16"))

    # 石砖地面
    var tile := 32
    for x in range(0, int(s.x) + tile, tile):
        for y in range(48, int(s.y) + tile, tile):
            var shade := 0.025 * float(((x / tile) + (y / tile)) % 2)
            draw_rect(Rect2(x, y, tile - 1, tile - 1), Color(0.105 + shade, 0.085 + shade, 0.12 + shade))
            draw_line(Vector2(x, y + tile - 1), Vector2(x + tile, y + tile - 1), Color("#211b29"), 1.0)

    # 房间边界与烛火
    draw_rect(Rect2(10, 52, s.x - 20, s.y - 62), Color("#54445c"), false, 3.0)
    for candle_x in [34.0, s.x - 34.0]:
        draw_circle(Vector2(candle_x, 76), 8, Color("#6c3e28"))
        draw_circle(Vector2(candle_x, 70), 4, Color("#ffb45c"))

    # 敌人
    for e in enemies:
        var p: Vector2 = e["pos"]
        var body_color := Color("#d34c55") if float(e["flash"]) <= 0.0 else Color("#fff0cf")
        draw_rect(Rect2(p.x - 9, p.y - 8, 18, 17), Color("#321b2b"))
        draw_rect(Rect2(p.x - 7, p.y - 7, 14, 14), body_color)
        draw_rect(Rect2(p.x - 5, p.y - 2, 3, 3), Color("#ffe28a"))
        draw_rect(Rect2(p.x + 2, p.y - 2, 3, 3), Color("#ffe28a"))
        draw_rect(Rect2(p.x - 8, p.y - 15, 16, 3), Color("#241522"))
        draw_rect(Rect2(p.x - 8, p.y - 15, 16.0 * float(e["hp"]) / float(2 + int(wave / 3)), 3), Color("#d94c58"))

    # 玩家攻击范围视觉效果
    if attack_flash > 0.0:
        draw_arc(player_pos, ATTACK_RANGE, -0.8, 0.8, 24, Color("#f6d58a"), 4.0)
        draw_arc(player_pos, ATTACK_RANGE, 2.34, 3.94, 24, Color("#f6d58a"), 4.0)

    # 玩家像素骑士
    var pc := Color("#d6e0df") if hurt_flash <= 0.0 else Color("#ff7777")
    if dash_time > 0.0:
        pc = Color("#8bd9e8")
    draw_rect(Rect2(player_pos.x - 10, player_pos.y - 9, 20, 20), Color("#211c2b"))
    draw_rect(Rect2(player_pos.x - 7, player_pos.y - 8, 14, 15), pc)
    draw_rect(Rect2(player_pos.x - 5, player_pos.y - 5, 10, 5), Color("#536477"))
    draw_rect(Rect2(player_pos.x - 4, player_pos.y - 2, 3, 3), Color("#e8c77c"))
    draw_rect(Rect2(player_pos.x + 2, player_pos.y - 2, 3, 3), Color("#e8c77c"))
    draw_rect(Rect2(player_pos.x + 6, player_pos.y + 2, 5, 3), Color("#a8b7c8"))

    _draw_hud(s)
    _draw_controls(s)

    if game_over:
        draw_rect(Rect2(Vector2.ZERO, s), Color(0, 0, 0, 0.72))
        _draw_centered_text("YOU DIED", Vector2(s.x * 0.5, s.y * 0.43), 30, Color("#e7b6aa"))
        _draw_centered_text("TAP TO RESTART", Vector2(s.x * 0.5, s.y * 0.55), 14, Color("#f3d9a2"))

func _draw_hud(s: Vector2) -> void:
    draw_rect(Rect2(0, 0, s.x, 48), Color("#17111f"))
    draw_string(ThemeDB.fallback_font, Vector2(16, 20), "ASHES OF THE ABYSS", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color("#e5cda3"))
    draw_string(ThemeDB.fallback_font, Vector2(16, 39), "WAVE %d   KILLS %d" % [wave, kills], HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color("#b8a8bb"))
    draw_rect(Rect2(s.x - 174, 15, 150, 13), Color("#39202d"))
    draw_rect(Rect2(s.x - 172, 17, 146.0 * player_hp / MAX_HP, 9), Color("#c64c5b"))
    draw_string(ThemeDB.fallback_font, Vector2(s.x - 174, 42), "HP %d / %d" % [int(player_hp), int(MAX_HP)], HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color("#e9d8d0"))

func _draw_controls(s: Vector2) -> void:
    # 左侧虚拟摇杆
    var base := Vector2(94, s.y - 88)
    draw_circle(base, 49, Color(0.22, 0.19, 0.27, 0.72))
    draw_circle(base, 47, Color(0.43, 0.36, 0.48, 0.35))
    draw_circle(base + joystick_current, 21, Color(0.78, 0.72, 0.79, 0.72))
    draw_arc(base, 48, 0, TAU, 48, Color("#76677e"), 2.0)

    # 攻击按钮
    var attack_pos := Vector2(s.x - 100, s.y - 86)
    draw_circle(attack_pos, 42, Color("#612c3c"))
    draw_circle(attack_pos, 37, Color("#a94c55"))
    draw_string(ThemeDB.fallback_font, attack_pos + Vector2(-14, 5), "ATK", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color("#fff0d6"))

    # 闪避按钮
    var dash_pos := Vector2(s.x - 202, s.y - 55)
    draw_circle(dash_pos, 27, Color("#244c60"))
    draw_circle(dash_pos, 23, Color("#3d8292"))
    draw_string(ThemeDB.fallback_font, dash_pos + Vector2(-12, 5), "DASH", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color("#e3f7f5"))

func _draw_centered_text(value: String, pos: Vector2, size: int, color: Color) -> void:
    var width := ThemeDB.fallback_font.get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
    draw_string(ThemeDB.fallback_font, Vector2(pos.x - width * 0.5, pos.y), value, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)
