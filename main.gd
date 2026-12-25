extends Node3D

const SAVE_PATH = "user://cocuklar_macerasi.save"

var selected = "Baturalp"
var player: Node3D
var ui: CanvasLayer
var panel_host: Control
var hud: Label
var notice: Label
var running = false
var jumping = false
var ducking = false
var jump_v = 0.0
var speed = 11.0
var difficulty = 1
var score = 0
var coins = 0
var lives = 3
var best = 0
var distance = 0.0
var spawn_clock = 0.0
var obstacles: Array[Node3D] = []
var pickups: Array[Node3D] = []
var limbs: Array[Node3D] = []
var previews: Array[Node3D] = []
var scenery: Array[Node3D] = []
var shield = 0.0
var magnet = 0.0
var level = 1
var paused = false
var unlocked = ["Varsayilan"]
var outfit = "Varsayilan"

func _ready():
    randomize()
    _load_data()
    _make_world()
    _make_ui()
    _character_menu()

func _make_world():
    var env = WorldEnvironment.new()
    var e = Environment.new()
    e.background_mode = Environment.BG_SKY
    e.sky = Sky.new()
    var sky_mat = ProceduralSkyMaterial.new()
    sky_mat.sky_top_color = Color(0.12, 0.48, 0.88)
    sky_mat.sky_horizon_color = Color(0.72, 0.86, 0.98)
    e.sky.sky_material = sky_mat
    e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    e.ambient_light_color = Color(0.8, 0.85, 1.0)
    env.environment = e
    add_child(env)

    var sun = DirectionalLight3D.new()
    sun.rotation_degrees = Vector3(-48, -28, 0)
    sun.light_energy = 1.2
    add_child(sun)

    var cam = Camera3D.new()
    cam.position = Vector3(0, 5.2, 9.5)
    add_child(cam)
    cam.look_at(Vector3(0, 1, -3))
    cam.current = true

    _box(Vector3(0, -0.4, -22), Vector3(42, 0.5, 65), Color(0.25, 0.58, 0.22))
    for lane in range(3):
        _box(Vector3((lane - 1) * 2.2, -0.08, -22), Vector3(2.12, 0.12, 65), Color(0.68, 0.53, 0.35))
    for side in [-1, 1]:
        for i in range(12):
            scenery.append(_box(Vector3(side * 6.2, 0.8, -i * 5.5), Vector3(0.45, 1.8, 0.45), Color(0.34, 0.19, 0.08)))
            scenery.append(_sphere(Vector3(side * 6.2, 2.0, -i * 5.5), 1.1, Color(0.12, 0.42, 0.16)))

func _box(pos: Vector3, size: Vector3, color: Color) -> MeshInstance3D:
    var n = MeshInstance3D.new()
    var m = BoxMesh.new()
    m.size = size
    n.mesh = m
    n.position = pos
    var mat = StandardMaterial3D.new()
    mat.albedo_color = color
    n.material_override = mat
    add_child(n)
    return n

func _sphere(pos: Vector3, radius: float, color: Color) -> MeshInstance3D:
    var n = MeshInstance3D.new()
    var m = SphereMesh.new()
    m.radius = radius
    m.height = radius * 2.0
    n.mesh = m
    n.position = pos
    var mat = StandardMaterial3D.new()
    mat.albedo_color = color
    n.material_override = mat
    add_child(n)
    return n

func _make_ui():
    ui = CanvasLayer.new()
    add_child(ui)
    var base = Control.new()
    base.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    ui.add_child(base)
    panel_host = base

    hud = Label.new()
    hud.position = Vector2(22, 16)
    hud.add_theme_font_size_override("font_size", 26)
    hud.add_theme_color_override("font_color", Color.WHITE)
    base.add_child(hud)

    notice = Label.new()
    notice.position = Vector2(340, 18)
    notice.size = Vector2(600, 55)
    notice.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    notice.add_theme_font_size_override("font_size", 25)
    notice.add_theme_color_override("font_color", Color.WHITE)
    base.add_child(notice)

    _button(base, "DUR", Vector2(1150, 15), Vector2(110, 60), _pause)
    _button(base, "SOL", Vector2(20, 575), Vector2(120, 90), func(): _lane(-1))
    _button(base, "SAG", Vector2(150, 575), Vector2(120, 90), func(): _lane(1))
    _button(base, "ZIPLA", Vector2(930, 560), Vector2(150, 110), _jump)
    _button(base, "EGIL", Vector2(1090, 560), Vector2(150, 110), _duck)

func _button(parent: Control, title: String, pos: Vector2, size: Vector2, action: Callable):
    var b = Button.new()
    b.text = title
    b.position = pos
    b.size = size
    b.add_theme_font_size_override("font_size", 22)
    b.pressed.connect(action)
    parent.add_child(b)
    return b

func _new_panel(title: String, size := Vector2(560, 410)) -> Panel:
    _clear_panels()
    var p = Panel.new()
    p.position = Vector2((1280 - size.x) / 2, (720 - size.y) / 2)
    p.size = size
    var style = StyleBoxFlat.new()
    style.bg_color = Color(0.035, 0.12, 0.23, 0.96)
    style.set_corner_radius_all(22)
    p.add_theme_stylebox_override("panel", style)
    panel_host.add_child(p)
    var l = Label.new()
    l.text = title
    l.position = Vector2(15, 16)
    l.size = Vector2(size.x - 30, 48)
    l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    l.add_theme_font_size_override("font_size", 28)
    l.add_theme_color_override("font_color", Color.WHITE)
    p.add_child(l)
    return p

func _clear_panels():
    for c in panel_host.get_children():
        if c is Panel:
            c.queue_free()

func _panel_button(p: Panel, title: String, y: float, action: Callable):
    var b = Button.new()
    b.text = title
    b.position = Vector2((p.size.x - 360) / 2, y)
    b.size = Vector2(360, 54)
    b.add_theme_font_size_override("font_size", 21)
    b.pressed.connect(action)
    p.add_child(b)

func _panel_text(p: Panel, title: String, y: float):
    var l = Label.new()
    l.text = title
    l.position = Vector2(10, y)
    l.size = Vector2(p.size.x - 20, 34)
    l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    l.add_theme_font_size_override("font_size", 19)
    l.add_theme_color_override("font_color", Color.WHITE)
    p.add_child(l)

func _clear_previews():
    for n in previews:
        n.queue_free()
    previews.clear()

func _character_menu():
    running = false
    paused = false
    _clear_objects()
    _clear_previews()
    if is_instance_valid(player):
        player.queue_free()
        player = null
    for i in range(2):
        var kid = _child(["Baturalp", "Elisa Lina"][i])
        kid.position = Vector3(-4.6 + i * 2.4, 0, 2.5)
        kid.scale = Vector3.ONE * 1.3
        previews.append(kid)
    notice.text = "Baturalp ve Elisa Lina'nin Macerasi"
    var p = _new_panel("Oyuncunu Sec", Vector2(560, 470))
    p.position.x = 690
    for who in ["Baturalp", "Elisa Lina"]:
        _panel_button(p, who + " ile Oyna", 90 if who == "Baturalp" else 155, func():
            selected = who
            _make_player()
            _start_game()
        )
    _panel_text(p, "Zorluk: " + ["Kolay", "Normal", "Zor"][difficulty], 225)
    _panel_button(p, "Zorlugu Degistir", 265, func():
        difficulty = (difficulty + 1) % 3
        _save_data()
        _character_menu()
    )
    _panel_button(p, "Kiyafet Magazasi", 330, _shop)
    _panel_button(p, "Ebeveyn Ayarlari", 395, _parent_settings)

func _ball(parent: Node3D, pos: Vector3, sc: Vector3, color: Color) -> MeshInstance3D:
    var n = _sphere(pos, 0.5, color)
    n.reparent(parent, false)
    n.scale = sc
    return n

func _limb(parent: Node3D, pos: Vector3, length: float, color: Color, tip: Color) -> Node3D:
    var joint = Node3D.new()
    joint.position = pos
    parent.add_child(joint)
    _ball(joint, Vector3(0, -length / 2, 0), Vector3(0.28, length + 0.1, 0.28), color)
    _ball(joint, Vector3(0, -length, 0.05), Vector3(0.27, 0.2, 0.34), tip)
    return joint

func _child(who: String) -> Node3D:
    var girl = who == "Elisa Lina"
    var root = Node3D.new()
    add_child(root)
    var skin = Color(0.98, 0.8, 0.68) if girl else Color(0.92, 0.72, 0.58)
    var hair = Color(0.5, 0.31, 0.17) if girl else Color(0.2, 0.11, 0.07)
    var eye = Color(0.33, 0.43, 0.38) if girl else Color(0.24, 0.12, 0.05)
    var top = Color(0.08, 0.1, 0.27) if girl else Color(0.16, 0.38, 0.66)
    if outfit == "Mavi Maceraci":
        top = Color(0.05, 0.65, 0.85)
    elif outfit == "Pembe Yildiz":
        top = Color(0.95, 0.35, 0.65)
    var pants = Color(0.55, 0.75, 0.95) if girl else Color(0.18, 0.2, 0.25)
    var set_limbs: Array[Node3D] = []
    for side in [-1, 1]:
        set_limbs.append(_limb(root, Vector3(side * 0.2, 0.85, 0), 0.72, pants, Color(0.95, 0.95, 0.95)))
    for side in [-1, 1]:
        set_limbs.append(_limb(root, Vector3(side * 0.47, 1.55, 0), 0.6, top, skin))
    root.set_meta("limbs", set_limbs)
    _ball(root, Vector3(0, 1.22, 0), Vector3(0.85, 1.0, 0.62), top)
    _ball(root, Vector3(0, 1.6, -0.25), Vector3(0.6, 0.35, 0.35), top)
    _ball(root, Vector3(0, 2.12, 0), Vector3(0.9, 0.92, 0.84), skin)
    _ball(root, Vector3(0, 2.28, -0.1), Vector3(0.99, 0.8, 0.88), hair)
    for side in [-1, 1]:
        _ball(root, Vector3(side * 0.17, 2.14, 0.39), Vector3(0.17, 0.14, 0.07), Color.WHITE)
        _ball(root, Vector3(side * 0.17, 2.14, 0.42), Vector3(0.1, 0.11, 0.05), eye)
        _ball(root, Vector3(side * 0.17, 2.14, 0.447), Vector3(0.045, 0.05, 0.02), Color.BLACK)
        _ball(root, Vector3(side * 0.45, 2.08, 0), Vector3(0.12, 0.2, 0.14), skin)
    _ball(root, Vector3(0, 2.02, 0.43), Vector3(0.09, 0.08, 0.08), skin.darkened(0.08))
    _ball(root, Vector3(0, 1.88, 0.39), Vector3(0.22, 0.05, 0.05), Color(0.75, 0.3, 0.32))
    if girl:
        for side in [-1, 1]:
            var tail = _ball(root, Vector3(side * 0.56, 1.93, -0.1), Vector3(0.27, 0.95, 0.27), hair)
            tail.rotation.z = side * 0.18
        for i in range(9):
            var a = lerp(-1.25, 1.25, i / 8.0)
            _ball(root, Vector3(sin(a) * 0.49, 2.2 + cos(a) * 0.5, 0.08), Vector3(0.14, 0.11, 0.11), Color(0.68, 0.66, 0.76))
        _ball(root, Vector3(0.1, 2.83, 0.08), Vector3(0.28, 0.28, 0.25), Color(0.85, 0.42, 0.62))
        _ball(root, Vector3(0.1, 2.81, 0.17), Vector3(0.2, 0.2, 0.13), Color(0.98, 0.92, 0.8))
        for i in range(7):
            var x = (i - 3) * 0.07
            _ball(root, Vector3(x, 1.5 + abs(x) * 0.7, 0.33), Vector3.ONE * 0.07, Color(0.65, 0.4, 0.85) if i % 2 == 0 else Color.WHITE)
        _ball(root, Vector3(0, 1.41, 0.34), Vector3(0.14, 0.14, 0.05), Color(1.0, 0.9, 0.9))
    else:
        for i in range(7):
            var x = (i - 3) * 0.11
            var lock = _ball(root, Vector3(x, 2.43 - abs(x) * 0.15, 0.33), Vector3(0.13, 0.27, 0.12), hair)
            lock.rotation.z = x * 0.5
            _ball(root, Vector3(x, 2.7 - abs(x) * 0.3, -0.05), Vector3(0.11, 0.28, 0.11), hair).rotation.z = -x
        _ball(root, Vector3(0, 1.3, 0.31), Vector3(0.36, 0.36, 0.05), Color(0.98, 0.82, 0.2))
    return root

func _make_player():
    if is_instance_valid(player):
        player.queue_free()
    player = _child(selected)
    limbs = player.get_meta("limbs")

func _clear_objects():
    for n in obstacles + pickups:
        n.queue_free()
    obstacles.clear()
    pickups.clear()

func _start_game():
    _clear_panels()
    _clear_previews()
    _clear_objects()
    player.position = Vector3(0, 0, 1)
    player.rotation.y = PI
    player.scale = Vector3.ONE
    score = 0
    lives = [5, 3, 3][difficulty]
    distance = 0.0
    speed = [7.0, 11.0, 14.0][difficulty]
    spawn_clock = 0.6
    shield = 0.0
    magnet = 0.0
    level = 1
    jump_v = 0.0
    jumping = false
    ducking = false
    paused = false
    running = true
    notice.text = "Kirmizi: zipla  Mor: egil  Kahve: kac"
    _refresh_hud()

func _process(delta):
    if not running or paused:
        return
    distance += speed * delta
    score = int(distance * 2.0)
    speed = min(speed + delta * [0.06, 0.12, 0.18][difficulty], [13.0, 22.0, 29.0][difficulty])
    shield = max(shield - delta, 0.0)
    magnet = max(magnet - delta, 0.0)
    if score / 400 + 1 > level:
        level = score / 400 + 1
        lives = min(lives + 1, 5)
        notice.text = "Seviye %d! +1 can" % level
    spawn_clock -= delta
    if spawn_clock <= 0:
        _spawn()
        spawn_clock = max(0.7, 1.7 - speed * 0.035)
    for n in scenery:
        n.position.z += speed * delta
        if n.position.z > 6:
            n.position.z -= 66.0
    for n in obstacles.duplicate():
        n.position.z += speed * delta
        var hit = abs(n.position.x - player.position.x) < 0.8 and n.position.z > 0.3 and n.position.z < 1.6
        if hit or n.position.z > 5:
            obstacles.erase(n)
            n.queue_free()
            if hit:
                _damage(n.get_meta("type"))
                if not running:
                    return
    for n in pickups.duplicate():
        n.position.z += speed * delta
        n.rotate_y(delta * 2.6)
        var kind = n.get_meta("kind")
        if magnet > 0 and kind == "coin" and n.position.z > -8:
            n.position.x = move_toward(n.position.x, player.position.x, 14.0 * delta)
        var got = abs(n.position.x - player.position.x) < 0.9 and n.position.z > 0 and n.position.z < 1.7
        if got or n.position.z > 5:
            pickups.erase(n)
            n.queue_free()
            if got:
                if kind == "coin":
                    coins += 1
                elif kind == "shield":
                    shield = 6.0
                    notice.text = "Kalkan!"
                else:
                    magnet = 8.0
                    notice.text = "Miknatis!"
    if jumping:
        jump_v -= 20.0 * delta
        player.position.y += jump_v * delta
        if player.position.y <= 0:
            player.position.y = 0
            jumping = false
    var swing = sin(distance * 2.2) * 0.8
    for i in range(4):
        limbs[i].rotation.x = swing * (1 if i == 0 or i == 3 else -1)
    player.scale.y = 0.5 if ducking else 1.0
    _refresh_hud()

func _spawn():
    var lane = randi_range(-1, 1)
    var type = ["low", "high", "block"][randi_range(0, 2)]
    var spec = {"low": [0.35, Vector3(1.6, 0.7, 0.6), Color(0.9, 0.22, 0.12)], "high": [1.9, Vector3(1.8, 1.0, 0.6), Color(0.55, 0.2, 0.8)], "block": [1.3, Vector3(1.5, 2.6, 0.8), Color(0.42, 0.25, 0.1)]}[type]
    var o = _box(Vector3(lane * 2.2, spec[0], -34), spec[1], spec[2])
    o.set_meta("type", type)
    obstacles.append(o)
    var other = (lane + 1 + randi_range(1, 2)) % 3 - 1
    var roll = randf()
    var kind = "shield" if roll < 0.07 else ("magnet" if roll < 0.14 else "coin")
    for i in range(4 if kind == "coin" else 1):
        var color = {"coin": Color(1.0, 0.78, 0.05), "shield": Color(0.1, 0.9, 1.0), "magnet": Color(1.0, 0.1, 0.5)}[kind]
        var c = _sphere(Vector3(other * 2.2, 1.0, -34 - i * 1.3), 0.3 if kind == "coin" else 0.55, color)
        c.set_meta("kind", kind)
        pickups.append(c)

func _damage(type: String):
    if shield > 0 or (type == "high" and ducking) or (type == "low" and player.position.y > 0.5):
        return
    lives -= 1
    notice.text = "Dikkat! Kalan can: " + str(lives)
    if lives <= 0:
        _game_over()

func _jump():
    if running and not paused and not jumping:
        jumping = true
        ducking = false
        player.scale.y = 1.0
        player.position.y = 0
        jump_v = 8.0

func _duck():
    if running and not paused and not ducking and not jumping:
        ducking = true
        await get_tree().create_timer(0.7).timeout
        ducking = false

func _lane(direction: int):
    if running and not paused:
        player.position.x = clamp(player.position.x + direction * 2.2, -2.2, 2.2)

func _refresh_hud():
    hud.text = "Puan: %d  Altin: %d  Can: %d  Seviye: %d  Rekor: %d" % [score, coins, lives, level, best]
    if shield > 0:
        hud.text += "\nKalkan: %d" % ceil(shield)
    if magnet > 0:
        hud.text += "\nMiknatis: %d" % ceil(magnet)

func _pause():
    if running:
        paused = not paused
        notice.text = "Duraklatildi" if paused else "Devam!"
        _save_data()

func _game_over():
    running = false
    best = max(best, score)
    _save_data()
    notice.text = "Oyun bitti!"
    var p = _new_panel("Macera Tamamlandi!")
    _panel_text(p, "Puan: %d   Toplam altin: %d" % [score, coins], 85)
    _panel_button(p, "Tekrar Oyna", 145, _start_game)
    _panel_button(p, "Karakter Secimine Don", 215, _character_menu)

func _shop():
    var p = _new_panel("Kiyafet Magazasi")
    _panel_text(p, "Altin: " + str(coins), 65)
    _panel_button(p, "Mavi Maceraci - 20 altin", 115, func(): _buy("Mavi Maceraci", 20))
    _panel_button(p, "Pembe Yildiz - 35 altin", 180, func(): _buy("Pembe Yildiz", 35))
    _panel_button(p, "Kendi kiyafeti", 245, func(): _buy("Varsayilan", 0))
    _panel_button(p, "Geri Don", 315, _character_menu)

func _parent_settings():
    var p = _new_panel("Ebeveyn Ayarlari", Vector2(560, 360))
    _panel_text(p, "Bu bolum aile kullanimi icindir.", 70)
    _panel_button(p, "Hesaba 100 altin ekle", 125, func():
        coins += 100
        _save_data()
        notice.text = "100 altin eklendi."
        _parent_settings()
    )
    _panel_button(p, "Tum kiyafetleri ac", 190, func():
        unlocked = ["Varsayilan", "Mavi Maceraci", "Pembe Yildiz"]
        _save_data()
        notice.text = "Kiyafetler acildi."
        _parent_settings()
    )
    _panel_button(p, "Geri Don", 255, _character_menu)

func _buy(name: String, price: int):
    if name in unlocked:
        outfit = name
        _save_data()
        notice.text = name + " secildi."
    elif coins >= price:
        coins -= price
        unlocked.append(name)
        outfit = name
        _save_data()
        notice.text = name + " satin alindi."
    else:
        notice.text = "Yeterli altin yok."

func _save_data():
    var f = FileAccess.open(SAVE_PATH, FileAccess.WRITE)
    if f:
        f.store_var({"coins": coins, "best": best, "unlocked": unlocked, "outfit": outfit, "difficulty": difficulty})

func _load_data():
    if not FileAccess.file_exists(SAVE_PATH):
        return
    var f = FileAccess.open(SAVE_PATH, FileAccess.READ)
    if f:
        var d: Dictionary = f.get_var()
        coins = int(d.get("coins", 0))
        best = int(d.get("best", 0))
        unlocked = d.get("unlocked", ["Varsayilan"])
        outfit = str(d.get("outfit", "Varsayilan"))
        difficulty = int(d.get("difficulty", 1))

func _unhandled_key_input(event):
    if event is InputEventKey and event.pressed and not event.echo:
        if event.keycode in [KEY_SPACE, KEY_UP]:
            _jump()
        elif event.keycode == KEY_DOWN:
            _duck()
        elif event.keycode == KEY_LEFT:
            _lane(-1)
        elif event.keycode == KEY_RIGHT:
            _lane(1)

func _notification(what):
    if what == NOTIFICATION_APPLICATION_PAUSED:
        _save_data()
