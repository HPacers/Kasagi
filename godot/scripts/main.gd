extends Node3D

const PlayerScript = preload("res://scripts/player.gd")
var player: CharacterBody3D
var hud: CanvasLayer
var objective_label: Label
var message_label: Label
var dialog_panel: PanelContainer
var dialog_text: Label
var interact_button: Button
var current_stage := 0
var nearby_npc := ""
var time_of_day := 0.0
var world_root: Node3D
var saved_position := Vector3(0, 0, 21)
var autosave_elapsed := 0.0

const OBJECTIVES := [
    "Поговори с водителем у старой автобусной остановки",
    "Найди архивную площадь в старом городе",
    "Поговори с Айной возле фонтана",
    "Поднимись на смотровую площадку нового района"
]
const DIALOGS := {
    "ВОДИТЕЛЬ": "Ты впервые в Касарги? Странное место. На картах его нет, но автобусы сюда ходят уже сорок лет. Спроси в архиве — там знают больше.",
    "АРХИВАРИУС": "Город не исчезал. Его просто перестали отмечать. Старые документы хранятся в здании за площадью. Айна поможет тебе найти вход.",
    "АЙНА": "Посмотри на башни за рекой. Их построили поверх старого района. Если хочешь понять, что случилось, начни со смотровой площадки.",
    "СМОТРОВАЯ": "Отсюда виден весь Касарги. Это только начало твоей истории."
}

func _ready() -> void:
    _load_game()
    _setup_input()
    _build_environment()
    _build_city()
    _spawn_player()
    _build_hud()
    _set_objective()
    _show_message("КАСАРГИ · СТАРЫЙ АВТОВОКЗАЛ")

func _setup_input() -> void:
    _add_key("move_forward", KEY_W)
    _add_key("move_back", KEY_S)
    _add_key("move_left", KEY_A)
    _add_key("move_right", KEY_D)
    _add_key("sprint", KEY_SHIFT)
    _add_key("interact", KEY_E)

func _add_key(action: String, key: Key) -> void:
    if not InputMap.has_action(action):
        InputMap.add_action(action)
    var ev := InputEventKey.new()
    ev.physical_keycode = key
    InputMap.action_add_event(action, ev)

func _mat(color: Color, roughness := 0.82, metallic := 0.0) -> StandardMaterial3D:
    var m := StandardMaterial3D.new()
    m.albedo_color = color
    m.roughness = roughness
    m.metallic = metallic
    return m

func _box(parent: Node3D, size: Vector3, pos: Vector3, material: Material, collision := false) -> MeshInstance3D:
    var mesh := BoxMesh.new()
    mesh.size = size
    var node := MeshInstance3D.new()
    node.mesh = mesh
    node.position = pos
    node.material_override = material
    parent.add_child(node)
    if collision:
        var body := StaticBody3D.new()
        var shape_node := CollisionShape3D.new()
        var shape := BoxShape3D.new()
        shape.size = size
        shape_node.shape = shape
        body.position = pos
        body.add_child(shape_node)
        parent.add_child(body)
    return node

func _build_environment() -> void:
    var world := WorldEnvironment.new()
    var env := Environment.new()
    env.background_mode = Environment.BG_SKY
    var sky := Sky.new()
    var sky_mat := ProceduralSkyMaterial.new()
    sky_mat.sky_top_color = Color(0.08, 0.18, 0.29)
    sky_mat.sky_horizon_color = Color(0.72, 0.56, 0.39)
    sky_mat.ground_bottom_color = Color(0.08, 0.10, 0.12)
    sky_mat.ground_horizon_color = Color(0.35, 0.29, 0.24)
    sky.sky_material = sky_mat
    env.sky = sky
    env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    env.ambient_light_color = Color(0.54, 0.61, 0.68)
    env.ambient_light_energy = 0.72
    env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
    env.fog_enabled = true
    env.fog_light_color = Color(0.55, 0.62, 0.66)
    env.fog_density = 0.0018
    world.environment = env
    add_child(world)
    var sun := DirectionalLight3D.new()
    sun.rotation_degrees = Vector3(-42, -28, 0)
    sun.light_energy = 1.25
    sun.shadow_enabled = true
    sun.directional_shadow_max_distance = 90
    add_child(sun)

func _build_city() -> void:
    world_root = Node3D.new()
    world_root.name = "KasargiWorld"
    add_child(world_root)
    var asphalt := _mat(Color(0.105, 0.12, 0.13), 0.96)
    var concrete := _mat(Color(0.57, 0.55, 0.49))
    var sand := _mat(Color(0.57, 0.43, 0.29))
    var cream := _mat(Color(0.77, 0.69, 0.55))
    var brick := _mat(Color(0.43, 0.24, 0.17))
    var glass := _mat(Color(0.09, 0.25, 0.32), 0.22, 0.48)
    var roof := _mat(Color(0.25, 0.22, 0.19))
    var grass := _mat(Color(0.19, 0.27, 0.18))
    var road := _box(world_root, Vector3(360, 0.25, 360), Vector3(0, -0.18, 0), grass, true)
    _box(world_root, Vector3(16, 0.12, 180), Vector3(0, -0.03, 0), asphalt)
    _box(world_root, Vector3(180, 0.10, 12), Vector3(0, 0.00, -24), asphalt)
    _box(world_root, Vector3(4.5, 0.14, 180), Vector3(-10.2, 0.02, 0), concrete)
    _box(world_root, Vector3(4.5, 0.14, 180), Vector3(10.2, 0.02, 0), concrete)
    for i in range(14):
        var z := -78.0 + i * 12.0
        _box(world_root, Vector3(0.22, 0.012, 5.0), Vector3(0, 0.08, z), _mat(Color(0.88, 0.78, 0.57)))
    # Old town: irregular low-rise blocks with inset-looking window bands and parapets.
    var old_positions := [Vector2(-24,-38),Vector2(-29,-8),Vector2(-25,24),Vector2(25,-42),Vector2(29,-7),Vector2(25,27),Vector2(-43,12),Vector2(43,15)]
    if not _spawn_detailed_old_town(old_positions):
        for i in old_positions.size():
            var p: Vector2 = old_positions[i]
            var w := 9.0 + float(i % 3) * 2.0
            var h := 7.5 + float(i % 4) * 1.6
            var d := 10.0 + float(i % 2) * 3.0
            var base_mat: Material = [sand, cream, brick, concrete][i % 4]
            _box(world_root, Vector3(w,h,d), Vector3(p.x,h/2,p.y), base_mat, true)
            _box(world_root, Vector3(w+0.35,0.65,d+0.35), Vector3(p.x,h+0.22,p.y), roof)
            for floor_index in range(1, int(h/2.5)+1):
                for side in [-1,1]:
                    for col in range(2):
                        var wx: float = p.x + (float(col)-0.5)*w*0.52
                        _box(world_root, Vector3(1.05,1.15,0.10), Vector3(wx, floor_index*2.35, p.y+side*(d/2+0.06)), glass)
                        _box(world_root, Vector3(1.22,0.12,0.18), Vector3(wx, floor_index*2.35-0.64, p.y+side*(d/2+0.08)), roof)
    # New skyline beyond the canal: slender towers and a lit bridge.
    var tower_colors := [_mat(Color(0.19,0.31,0.37),0.28,0.35),_mat(Color(0.31,0.39,0.42),0.3,0.28),_mat(Color(0.23,0.27,0.32),0.25,0.4)]
    if not _spawn_detailed_skyline():
        for i in range(12):
            var x := -68.0 + float(i)*12.2
            var h := 30.0 + float((i*17)%29)
            var width := 6.0 + float(i%3)*1.5
            _box(world_root, Vector3(width,h,7.0), Vector3(x,h/2,-91), tower_colors[i%3], true)
            for y in range(3, int(h)-2, 4):
                _box(world_root, Vector3(width*0.78,0.055,0.08), Vector3(x,y,-87.42), _mat(Color(0.16,0.57,0.65),0.25,0.4))
    _build_outer_districts(asphalt, concrete, grass, roof, brick)
    # Canal and old bus station.
    _box(world_root, Vector3(180,0.12,13), Vector3(0,-0.01,-63), _mat(Color(0.08,0.23,0.29),0.12,0.25))
    _box(world_root, Vector3(15,0.35,6), Vector3(-4,0.35,13), cream, true)
    _box(world_root, Vector3(15.6,0.4,6.6), Vector3(-4,3.35,13), roof)
    for x in [-10.5,2.5]:
        _box(world_root, Vector3(0.35,3.1,0.35), Vector3(x,1.7,13), brick, true)
    _box(world_root, Vector3(5.2,1.5,0.15), Vector3(-4,1.8,9.85), glass)
    # Bus body, wheels and windows.
    var bus := Node3D.new()
    bus.position = Vector3(4,0.15,17)
    world_root.add_child(bus)
    _box(bus,Vector3(7.5,2.5,2.8),Vector3(0,1.45,0),_mat(Color(0.76,0.63,0.31)),true)
    _box(bus,Vector3(6.7,0.9,2.84),Vector3(0,2.15,0),glass)
    for x in [-2.4,-0.8,0.8,2.4]:
        _box(bus,Vector3(0.11,0.85,0.07),Vector3(x,2.12,-1.45),cream)
    for x in [-2.3,2.3]:
        var wheel := MeshInstance3D.new()
        var wm := CylinderMesh.new()
        wm.top_radius=0.48
        wm.bottom_radius=0.48
        wm.height=0.28
        wheel.mesh=wm
        wheel.rotation_degrees.z=90
        wheel.position=Vector3(x,0.55,1.48)
        wheel.material_override=_mat(Color(0.035,0.04,0.045))
        bus.add_child(wheel)
    # Street furniture, lamps and trees.
    for i in range(12):
        var z := -50.0 + i*10.0
        for side in [-1,1]:
            var lamp := Node3D.new()
            lamp.position=Vector3(side*12.2,0,z)
            world_root.add_child(lamp)
            _box(lamp,Vector3(0.16,5.3,0.16),Vector3(0,2.65,0),roof)
            _box(lamp,Vector3(1.25,0.12,0.18),Vector3(side*-0.48,5.2,0),_mat(Color(0.22,0.28,0.29),0.35,0.4))
            var glow := OmniLight3D.new()
            glow.position=Vector3(side*-0.95,5.05,0)
            glow.light_color=Color(1.0,0.72,0.42)
            glow.light_energy=0.0
            glow.omni_range=7
            lamp.add_child(glow)
    for i in range(18):
        var tree := Node3D.new()
        tree.position=Vector3(-54.0 + float((i*23)%108),0,-54.0 + float((i*31)%108))
        if abs(tree.position.x)>14 and abs(tree.position.z)>18:
            world_root.add_child(tree)
            _box(tree,Vector3(0.42,2.4,0.42),Vector3(0,1.2,0),brick)
            var crown := MeshInstance3D.new()
            var sphere := SphereMesh.new()
            sphere.radius=2.0
            sphere.height=4.0
            crown.mesh=sphere
            crown.position.y=3.0
            crown.material_override=grass
            tree.add_child(crown)
    # Landmark sign.
    _box(world_root,Vector3(10,2.8,0.35),Vector3(0,5.8,29),_mat(Color(0.035,0.11,0.14),0.3,0.2),true)
    _box(world_root,Vector3(9.4,0.08,0.08),Vector3(0,7.15,28.78),_mat(Color(0.12,0.78,0.83),0.25,0.35))
    # NPC markers are intentionally visible until the character art pack is integrated.
    _make_npc("driver",Vector3(0,0,9),Color(0.7,0.45,0.22))
    _make_npc("archivist",Vector3(-31,0,-8),Color(0.3,0.45,0.7))
    _make_npc("aina",Vector3(26,0,25),Color(0.72,0.36,0.52))
    _make_npc("tower",Vector3(0,0,-82),Color(0.3,0.7,0.65))

func _spawn_detailed_old_town(positions: Array) -> bool:
    var paths := [
        "res://assets/quaternius_downtown/Building_Small_1.gltf",
        "res://assets/quaternius_downtown/Building_Medium_2_001.gltf",
        "res://assets/quaternius_downtown/Building_Large_2.gltf"
    ]
    var scenes: Array[PackedScene] = []
    for path in paths:
        if not ResourceLoader.exists(path):
            return false
        var packed := load(path) as PackedScene
        if packed == null:
            return false
        scenes.append(packed)
    for i in positions.size():
        var instance := scenes[i % scenes.size()].instantiate() as Node3D
        instance.position = Vector3(positions[i].x, 0.0, positions[i].y)
        instance.scale = Vector3.ONE * [0.62, 0.48, 0.34][i % 3]
        world_root.add_child(instance)
        _add_building_collision(instance, Vector3(12, 16, 12), 7.5)
    return true

func _spawn_detailed_skyline() -> bool:
    var path := "res://assets/quaternius_downtown/Building_Large_2.gltf"
    if not ResourceLoader.exists(path):
        return false
    var packed := load(path) as PackedScene
    if packed == null:
        return false
    for i in range(10):
        var instance := packed.instantiate() as Node3D
        var x := -64.0 + float(i) * 14.2
        instance.position = Vector3(x, 0.0, -94.0 - float(i % 3) * 4.0)
        instance.scale = Vector3.ONE * (0.72 + float(i % 4) * 0.08)
        world_root.add_child(instance)
        _add_building_collision(instance, Vector3(14, 34, 14), 16.0)
    return true

func _add_building_collision(building: Node3D, size: Vector3, center_y: float) -> void:
    var body := StaticBody3D.new()
    var collision := CollisionShape3D.new()
    var shape := BoxShape3D.new()
    shape.size = size
    collision.shape = shape
    collision.position.y = center_y
    body.add_child(collision)
    building.add_child(body)

func _build_outer_districts(asphalt: Material, concrete: Material, grass: Material, roof: Material, brick: Material) -> void:
    # The playable city extends beyond the central story route into residential,
    # market and industrial districts. The main roads form a connected loop.
    _box(world_root, Vector3(360, 0.12, 10), Vector3(0, -0.01, 92), asphalt)
    _box(world_root, Vector3(10, 0.12, 360), Vector3(92, -0.01, 0), asphalt)
    _box(world_root, Vector3(360, 0.12, 10), Vector3(0, -0.01, -132), asphalt)
    _box(world_root, Vector3(10, 0.12, 360), Vector3(-132, -0.01, 0), asphalt)
    _box(world_root, Vector3(28, 0.16, 22), Vector3(-102, 0.02, 112), concrete)
    _box(world_root, Vector3(24, 0.16, 18), Vector3(116, 0.02, 110), concrete)
    _box(world_root, Vector3(42, 0.12, 32), Vector3(112, -0.01, -112), grass)
    _box(world_root, Vector3(360, 0.12, 14), Vector3(0, -0.03, 172), _mat(Color(0.39, 0.32, 0.23)))
    # Residential blocks and market sheds use the imported, textured city kit.
    var model_paths := [
        "res://assets/quaternius_downtown/Building_Small_1.gltf",
        "res://assets/quaternius_downtown/Building_Medium_2_001.gltf",
        "res://assets/quaternius_downtown/Building_Large_2.gltf"
    ]
    var models: Array[PackedScene] = []
    for path in model_paths:
        if not ResourceLoader.exists(path):
            return
        var packed := load(path) as PackedScene
        if packed == null:
            return
        models.append(packed)
    var lots := [
        Vector2(-112, -92), Vector2(-112, -62), Vector2(-112, -28),
        Vector2(-112, 28), Vector2(-112, 62), Vector2(-112, 122),
        Vector2(118, -84), Vector2(118, -48), Vector2(118, 22),
        Vector2(118, 58), Vector2(118, 124), Vector2(70, 132)
    ]
    for i in lots.size():
        var building := models[i % models.size()].instantiate() as Node3D
        building.position = Vector3(lots[i].x, 0.0, lots[i].y)
        building.scale = Vector3.ONE * [0.42, 0.36, 0.30][i % 3]
        world_root.add_child(building)
        _add_building_collision(building, Vector3(12, 16, 12), 7.5)
    # A quiet park and a small transport depot give the outskirts a second destination.
    for i in range(7):
        var tree := Node3D.new()
        tree.position = Vector3(94.0 + float(i % 3) * 7.0, 0.0, -126.0 + float(i / 3) * 8.0)
        world_root.add_child(tree)
        _box(tree, Vector3(0.35, 2.2, 0.35), Vector3(0, 1.1, 0), brick)
        var crown := MeshInstance3D.new()
        var crown_mesh := SphereMesh.new()
        crown_mesh.radius = 1.7
        crown_mesh.height = 3.4
        crown.mesh = crown_mesh
        crown.position.y = 2.8
        crown.material_override = grass
        tree.add_child(crown)

func _make_npc(id: String, pos: Vector3, color: Color) -> void:
    var npc := Node3D.new()
    npc.name = id
    npc.position = pos
    world_root.add_child(npc)
    var character_path := "res://assets/characters/CesiumMan.glb"
    if ResourceLoader.exists(character_path):
        var packed := load(character_path) as PackedScene
        if packed != null:
            var model := packed.instantiate() as Node3D
            model.scale = Vector3.ONE * 0.88
            npc.add_child(model)
            var animation_players := model.find_children("*", "AnimationPlayer", true, false)
            if animation_players.size() > 0:
                var animation_player := animation_players[0] as AnimationPlayer
                var animation_names := animation_player.get_animation_list()
                if animation_names.size() > 0:
                    animation_player.play(animation_names[0])
    else:
        var mesh := MeshInstance3D.new()
        var capsule := CapsuleMesh.new()
        capsule.radius=0.34
        capsule.height=1.75
        mesh.mesh=capsule
        mesh.position.y=0.88
        mesh.material_override=_mat(color)
        npc.add_child(mesh)
        var head := MeshInstance3D.new()
        var sphere := SphereMesh.new()
        sphere.radius=0.21
        head.mesh=sphere
        head.position.y=1.83
        head.material_override=_mat(Color(0.68,0.48,0.34))
        npc.add_child(head)
    npc.set_meta("npc_id",id)

func _spawn_player() -> void:
    player = CharacterBody3D.new()
    player.set_script(PlayerScript)
    player.position=saved_position
    add_child(player)

func _build_hud() -> void:
    hud=CanvasLayer.new()
    add_child(hud)
    var top := PanelContainer.new()
    top.position=Vector2(22,18)
    top.custom_minimum_size=Vector2(390,86)
    var v := VBoxContainer.new()
    top.add_child(v)
    var title := Label.new()
    title.text="KASARGI  /  ИСТОРИЯ ОТКРЫТОГО МИРА"
    title.add_theme_font_size_override("font_size",17)
    title.add_theme_color_override("font_color",Color(0.42,0.88,0.91))
    v.add_child(title)
    objective_label=Label.new()
    objective_label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
    objective_label.add_theme_font_size_override("font_size",15)
    v.add_child(objective_label)
    hud.add_child(top)
    message_label=Label.new()
    message_label.position=Vector2(24,118)
    message_label.add_theme_color_override("font_color",Color(0.8,0.88,0.9))
    hud.add_child(message_label)
    dialog_panel=PanelContainer.new()
    dialog_panel.anchor_left=0.5
    dialog_panel.anchor_right=0.5
    dialog_panel.anchor_top=1.0
    dialog_panel.anchor_bottom=1.0
    dialog_panel.offset_left=-290
    dialog_panel.offset_right=290
    dialog_panel.offset_top=-176
    dialog_panel.offset_bottom=-26
    dialog_panel.visible=false
    var dialog_box := VBoxContainer.new()
    dialog_panel.add_child(dialog_box)
    dialog_text=Label.new()
    dialog_text.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
    dialog_text.add_theme_font_size_override("font_size",17)
    dialog_box.add_child(dialog_text)
    var close := Button.new()
    close.text="ПРОДОЛЖИТЬ"
    close.pressed.connect(_close_dialog)
    dialog_box.add_child(close)
    hud.add_child(dialog_panel)
    interact_button=Button.new()
    interact_button.text="E  ·  ДЕЙСТВИЕ"
    interact_button.position=Vector2(-210,-94)
    interact_button.anchor_left=1
    interact_button.anchor_right=1
    interact_button.anchor_top=1
    interact_button.anchor_bottom=1
    interact_button.custom_minimum_size=Vector2(190,64)
    interact_button.pressed.connect(_interact)
    hud.add_child(interact_button)
    var sprint := Button.new()
    sprint.text="БЕГ"
    sprint.position=Vector2(-210,-172)
    sprint.anchor_left=1
    sprint.anchor_right=1
    sprint.anchor_top=1
    sprint.anchor_bottom=1
    sprint.custom_minimum_size=Vector2(110,54)
    sprint.button_down.connect(func(): Input.action_press("sprint"))
    sprint.button_up.connect(func(): Input.action_release("sprint"))
    hud.add_child(sprint)

func _set_objective() -> void:
    objective_label.text="ЗАДАНИЕ\n"+OBJECTIVES[current_stage]

func _show_message(text: String) -> void:
    message_label.text=text

func _process(_delta: float) -> void:
    nearby_npc=""
    var nearest := 999.0
    for node in world_root.get_children():
        if node.has_meta("npc_id"):
            var d := player.global_position.distance_to(node.global_position)
            if d < nearest:
                nearest=d
                nearby_npc=node.get_meta("npc_id")
    interact_button.visible=nearest<4.2 and not dialog_panel.visible
    if Input.is_action_just_pressed("interact"):
        _interact()
    time_of_day=fmod(time_of_day+_delta*0.002,1.0)
    autosave_elapsed += _delta
    if autosave_elapsed >= 12.0:
        autosave_elapsed = 0.0
        _save_game()

func _interact() -> void:
    if nearby_npc=="" or dialog_panel.visible:
        return
    var stage_npc: String = ["driver","archivist","aina","tower"][current_stage]
    if nearby_npc!=stage_npc:
        _show_message("Здесь пока нечего искать. Следуй текущему заданию.")
        return
    var key: String = str({"driver":"ВОДИТЕЛЬ","archivist":"АРХИВАРИУС","aina":"АЙНА","tower":"СМОТРОВАЯ"}[nearby_npc])
    dialog_text.text=key+"\n\n"+DIALOGS[key]
    dialog_panel.visible=true

func _close_dialog() -> void:
    dialog_panel.visible=false
    if current_stage<OBJECTIVES.size()-1:
        current_stage+=1
        _set_objective()
        _show_message("ЗАДАНИЕ ОБНОВЛЕНО")
    else:
        objective_label.text="ГЛАВА 1 ЗАВЕРШЕНА\nИсследуй Касарги."
        _show_message("Ты открыл первую главу истории Касарги.")
    _save_game()

func _load_game() -> void:
    if not FileAccess.file_exists("user://kasargi_save.json"):
        return
    var file := FileAccess.open("user://kasargi_save.json", FileAccess.READ)
    if file == null:
        return
    var parsed = JSON.parse_string(file.get_as_text())
    if parsed is Dictionary:
        current_stage = clampi(int(parsed.get("stage", 0)), 0, OBJECTIVES.size() - 1)
        saved_position = Vector3(float(parsed.get("x", 0.0)), 0.0, float(parsed.get("z", 21.0)))

func _save_game() -> void:
    if player == null:
        return
    var data={"stage":current_stage,"x":player.position.x,"z":player.position.z}
    var file:=FileAccess.open("user://kasargi_save.json",FileAccess.WRITE)
    if file:
        file.store_string(JSON.stringify(data))
