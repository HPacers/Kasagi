extends CharacterBody3D

@export var walk_speed := 5.2
@export var sprint_speed := 8.0
@export var acceleration := 18.0
@export var gravity := 22.0
@export var mouse_sensitivity := 0.004
var move_input := Vector2.ZERO
var sprinting := false
var camera_yaw := 0.0
var camera_pitch := -0.18
var look_delta := Vector2.ZERO
var touch_points := {}
var joystick_origin := Vector2.ZERO
var joystick_vector := Vector2.ZERO
var look_touch := -1
var move_touch := -1
var hud: CanvasLayer
var camera_pivot: Node3D

func _ready() -> void:
    name = "Player"
    var character_scene: PackedScene = null\n    if ResourceLoader.exists("res://assets/characters/CesiumMan.glb"):\n        character_scene = load("res://assets/characters/CesiumMan.glb") as PackedScene
    if character_scene != null:
        var character_model := character_scene.instantiate() as Node3D
        character_model.name = "DetailedCharacter"
        character_model.scale = Vector3.ONE * 0.92
        add_child(character_model)
        var animation_players := character_model.find_children("*", "AnimationPlayer", true, false)
        if animation_players.size() > 0:
            var animation_player := animation_players[0] as AnimationPlayer
            var animation_names := animation_player.get_animation_list()
            if animation_names.size() > 0:
                animation_player.play(animation_names[0])
    else:
        var capsule := CapsuleMesh.new()
        capsule.radius = 0.38
        capsule.height = 1.8
        var body_mesh := MeshInstance3D.new()
        body_mesh.mesh = capsule
        body_mesh.position.y = 0.9
        var body_mat := StandardMaterial3D.new()
        body_mat.albedo_color = Color(0.12, 0.42, 0.48)
        body_mat.metallic = 0.12
        body_mat.roughness = 0.62
        body_mesh.material_override = body_mat
        add_child(body_mesh)
        var head := MeshInstance3D.new()
        var head_mesh := SphereMesh.new()
        head_mesh.radius = 0.22
        head_mesh.height = 0.44
        head.mesh = head_mesh
        head.position = Vector3(0, 1.83, 0)
        var head_mat := StandardMaterial3D.new()
        head_mat.albedo_color = Color(0.72, 0.52, 0.38)
        head.material_override = head_mat
        add_child(head)
    var collision := CollisionShape3D.new()
    var shape := CapsuleShape3D.new()
    shape.radius = 0.38
    shape.height = 1.8
    collision.shape = shape
    collision.position.y = 0.9
    add_child(collision)
    camera_pivot = Node3D.new()
    camera_pivot.position.y = 1.55
    add_child(camera_pivot)
    var spring := SpringArm3D.new()
    spring.spring_length = 5.0
    spring.margin = 0.18
    camera_pivot.add_child(spring)
    var camera := Camera3D.new()
    camera.current = true
    camera.fov = 72.0
    spring.add_child(camera)
    Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func _unhandled_input(event: InputEvent) -> void:
    if event is InputEventScreenTouch:
        if event.pressed:
            touch_points[event.index] = event.position
            if event.position.x < get_viewport().get_visible_rect().size.x * 0.42 and move_touch == -1:
                move_touch = event.index
                joystick_origin = event.position
                joystick_vector = Vector2.ZERO
            elif look_touch == -1:
                look_touch = event.index
        else:
            touch_points.erase(event.index)
            if event.index == move_touch:
                move_touch = -1
                joystick_vector = Vector2.ZERO
            if event.index == look_touch:
                look_touch = -1
    elif event is InputEventScreenDrag:
        if event.index == move_touch:
            joystick_vector = ((event.position - joystick_origin) / 72.0).limit_length(1.0)
        elif event.index == look_touch:
            camera_yaw -= event.relative.x * mouse_sensitivity * 1.8
            camera_pitch = clamp(camera_pitch - event.relative.y * mouse_sensitivity * 1.5, -0.72, 0.32)
    elif event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
        camera_yaw -= event.relative.x * mouse_sensitivity
        camera_pitch = clamp(camera_pitch - event.relative.y * mouse_sensitivity, -0.72, 0.32)

func _physics_process(delta: float) -> void:
    var keyboard := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
    move_input = keyboard if keyboard.length() > 0.05 else joystick_vector
    sprinting = Input.is_action_pressed("sprint")
    camera_pivot.rotation = Vector3(camera_pitch, camera_yaw, 0)
    var basis := Basis(Vector3.UP, camera_yaw)
    var direction := basis * Vector3(move_input.x, 0, move_input.y)
    direction.y = 0
    direction = direction.normalized()
    var speed := sprint_speed if sprinting else walk_speed
    var target := direction * speed
    velocity.x = move_toward(velocity.x, target.x, acceleration * delta)
    velocity.z = move_toward(velocity.z, target.z, acceleration * delta)
    if not is_on_floor():
        velocity.y -= gravity * delta
    else:
        velocity.y = -0.2
    move_and_slide()
    if direction.length() > 0.12:
        var target_yaw := atan2(-direction.x, -direction.z)
        rotation.y = lerp_angle(rotation.y, target_yaw, delta * 9.0)

func get_camera_forward() -> Vector3:
    return -camera_pivot.global_transform.basis.z
