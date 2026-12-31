extends Node3D

@export var game_manager_path: NodePath
@export var camera_path: NodePath
@export var grid_size: float = 1.0
@export var error_duration: float = 2.0

var build_mode: bool = false
var _current_build_id: String = "floor"
var _ghost_instance: Node3D
var _ghost_rotation: float = 0.0

var _ghost_valid_material: StandardMaterial3D
var _ghost_invalid_material: StandardMaterial3D
var error_text: String = ""
var _error_timer: float = 0.0

signal error_emitted(message: String)

var _buildings := {
    "floor": {
        "scene": preload("res://scenes/buildings/floor_build.tscn"),
        "cost": 1,
        "size": Vector3(1.0, 0.1, 1.0),
        "y_offset": 0.05
    },
    "wall": {
        "scene": preload("res://scenes/buildings/wall_build.tscn"),
        "cost": 2,
        "size": Vector3(1.0, 1.0, 0.2),
        "y_offset": 0.5
    },
    "generator": {
        "scene": preload("res://scenes/buildings/generator_build.tscn"),
        "cost": 10,
        "size": Vector3(1.0, 1.0, 1.0),
        "y_offset": 0.5
    },
    "extractor": {
        "scene": preload("res://scenes/buildings/extractor_build.tscn"),
        "cost": 8,
        "size": Vector3(1.2, 0.8, 1.2),
        "y_offset": 0.4,
        "requires_patch": true,
        "tier": 2
    },
    "battery": {
        "scene": preload("res://scenes/buildings/battery_build.tscn"),
        "cost": 6,
        "size": Vector3(1.0, 0.6, 1.0),
        "y_offset": 0.3,
        "tier": 2
    }
}

func _ready() -> void:
    _init_ghost_materials()

func _process(delta: float) -> void:
    _handle_input()
    if build_mode:
        _update_ghost()
    if _error_timer > 0.0:
        _error_timer -= delta
        if _error_timer <= 0.0:
            error_text = ""

func _handle_input() -> void:
    if Input.is_action_just_pressed("build_mode_toggle"):
        toggle_build_mode()

    if Input.is_action_just_pressed("select_floor"):
        select_build("floor")
    if Input.is_action_just_pressed("select_wall"):
        select_build("wall")
    if Input.is_action_just_pressed("select_generator"):
        select_build("generator")
    if Input.is_action_just_pressed("select_extractor"):
        select_build("extractor")
    if Input.is_action_just_pressed("select_battery"):
        select_build("battery")

    if Input.is_action_just_pressed("cancel_build"):
        build_mode = false
        _clear_ghost()

    if Input.is_action_just_pressed("rotate_build"):
        _ghost_rotation += 90.0

    # Clicking a toolbar button must not also place a building behind it.
    if get_viewport().gui_get_hovered_control() != null:
        return
    if Input.is_action_just_pressed("place_build") and build_mode:
        _try_place_building()

    if Input.is_action_just_pressed("delete_build"):
        _try_delete_building()

func toggle_build_mode() -> void:
    build_mode = !build_mode
    if build_mode:
        _create_ghost()
    else:
        _clear_ghost()

func select_build(build_id: String) -> bool:
    if not _buildings.has(build_id):
        return false
    var build_data = _buildings[build_id]
    if build_data.has("tier"):
        var gm = _get_game_manager()
        if gm and gm.tier < build_data["tier"]:
            _emit_error("Requires Tier %d" % build_data["tier"])
            return false
    _current_build_id = build_id
    if build_mode:
        _create_ghost()
    return true

func _create_ghost() -> void:
    _clear_ghost()
    if not _buildings.has(_current_build_id):
        return
    var scene: PackedScene = _buildings[_current_build_id]["scene"]
    _ghost_instance = scene.instantiate() as Node3D
    # A preview must never produce power or count as a building.
    _ghost_instance.set_script(null)
    _disable_collision(_ghost_instance)
    _set_ghost_material(_ghost_instance, _ghost_valid_material)
    add_child(_ghost_instance)

func _clear_ghost() -> void:
    if _ghost_instance and is_instance_valid(_ghost_instance):
        _ghost_instance.queue_free()
    _ghost_instance = null

func _update_ghost() -> void:
    if _ghost_instance == null:
        _create_ghost()
        if _ghost_instance == null:
            return

    var hit = _get_ground_hit()
    if hit.is_empty() or get_viewport().gui_get_hovered_control() != null:
        _ghost_instance.visible = false
        return

    _ghost_instance.visible = true
    var build_data = _buildings[_current_build_id]
    if build_data.has("tier"):
        var gm = _get_game_manager()
        if gm and gm.tier < build_data["tier"]:
            _emit_error("Requires Tier %d" % build_data["tier"])
            return
    var snapped = _snap_to_grid(hit.position)
    snapped.y = build_data["y_offset"]
    _ghost_instance.global_position = snapped
    _ghost_instance.rotation_degrees = Vector3(0.0, _ghost_rotation, 0.0)

    var valid = _is_placement_valid(snapped, build_data["size"], _ghost_rotation)
    if build_data.has("requires_patch") and build_data["requires_patch"]:
        valid = valid and _is_on_resource_patch(snapped, build_data["size"])
    if valid:
        _set_ghost_material(_ghost_instance, _ghost_valid_material)
    else:
        _set_ghost_material(_ghost_instance, _ghost_invalid_material)

func _try_place_building() -> void:
    if _ghost_instance == null:
        return
    var hit = _get_ground_hit()
    if hit.is_empty():
        return
    _place_at(hit.position)

func _place_at(point: Vector3) -> void:
    var build_data = _buildings[_current_build_id]
    var snapped = _snap_to_grid(point)
    snapped.y = build_data["y_offset"]
    if not _is_placement_valid(snapped, build_data["size"], _ghost_rotation):
        _emit_error("Invalid placement")
        return

    if build_data.has("requires_patch") and build_data["requires_patch"]:
        if not _is_on_resource_patch(snapped, build_data["size"]):
            _emit_error("Extractor must be on a resource patch")
            return

    var gm = _get_game_manager()
    if gm and not gm.spend_materials(build_data["cost"]):
        _emit_error("Not enough Materials")
        return

    var scene: PackedScene = build_data["scene"]
    var instance = scene.instantiate() as Node3D
    var parent = get_tree().current_scene
    if parent == null:
        parent = get_tree().root
    parent.add_child(instance)
    instance.global_position = snapped
    instance.rotation_degrees = Vector3(0.0, _ghost_rotation, 0.0)
    if instance.has_method("set_on_patch"):
        instance.set_on_patch(_is_on_resource_patch(snapped, build_data["size"]))

func _try_delete_building() -> void:
    var camera = _get_camera()
    if not camera:
        return
    var mouse_pos = get_viewport().get_mouse_position()
    var from = camera.project_ray_origin(mouse_pos)
    var to = from + camera.project_ray_normal(mouse_pos) * 5000.0
    var query = PhysicsRayQueryParameters3D.create(from, to)
    query.collision_mask = 1
    var result = get_world_3d().direct_space_state.intersect_ray(query)
    if result.is_empty():
        return

    var hit = result["collider"]
    if hit and hit.is_in_group("placeable"):
        var refund = 0
        if hit.has_method("get"):
            refund = int(hit.get("cost_materials") * 0.5)
        var gm = _get_game_manager()
        if gm:
            gm.add_materials(refund)
        hit.queue_free()

func _get_ground_hit() -> Dictionary:
    var camera = _get_camera()
    if not camera:
        return {}
    var mouse_pos = get_viewport().get_mouse_position()
    var from = camera.project_ray_origin(mouse_pos)
    var to = from + camera.project_ray_normal(mouse_pos) * 5000.0
    var query = PhysicsRayQueryParameters3D.create(from, to)
    query.collision_mask = 2
    return get_world_3d().direct_space_state.intersect_ray(query)

func _is_placement_valid(position: Vector3, size: Vector3, yaw_deg: float) -> bool:
    var shape := BoxShape3D.new()
    shape.size = size
    var params := PhysicsShapeQueryParameters3D.new()
    params.shape = shape
    params.transform = Transform3D(Basis(Vector3.UP, deg_to_rad(yaw_deg)), position)
    params.collision_mask = 1
    params.exclude = []
    var hits = get_world_3d().direct_space_state.intersect_shape(params, 1)
    return hits.is_empty()

func _is_on_resource_patch(position: Vector3, size: Vector3) -> bool:
    var shape := BoxShape3D.new()
    shape.size = size
    var params := PhysicsShapeQueryParameters3D.new()
    params.shape = shape
    params.transform = Transform3D(Basis(), position)
    params.collision_mask = 4
    params.collide_with_areas = true
    params.collide_with_bodies = false
    var hits = get_world_3d().direct_space_state.intersect_shape(params, 4)
    return not hits.is_empty()

func _snap_to_grid(pos: Vector3) -> Vector3:
    return Vector3(
        snappedf(pos.x, grid_size),
        pos.y,
        snappedf(pos.z, grid_size)
    )

func _disable_collision(node: Node) -> void:
    if node is CollisionObject3D:
        node.collision_layer = 0
        node.collision_mask = 0
    if node is CollisionShape3D:
        node.disabled = true
    for child in node.get_children():
        _disable_collision(child)

func _set_ghost_material(node: Node, material: Material) -> void:
    if node is MeshInstance3D:
        node.material_override = material
    for child in node.get_children():
        _set_ghost_material(child, material)

func _init_ghost_materials() -> void:
    _ghost_valid_material = StandardMaterial3D.new()
    _ghost_valid_material.albedo_color = Color(0.2, 0.9, 0.6, 0.5)
    _ghost_valid_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
    _ghost_valid_material.cull_mode = BaseMaterial3D.CULL_DISABLED

    _ghost_invalid_material = StandardMaterial3D.new()
    _ghost_invalid_material.albedo_color = Color(0.9, 0.2, 0.2, 0.5)
    _ghost_invalid_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
    _ghost_invalid_material.cull_mode = BaseMaterial3D.CULL_DISABLED

func _get_game_manager() -> Node:
    if game_manager_path == NodePath(""):
        return null
    return get_node_or_null(game_manager_path)

func _emit_error(message: String) -> void:
    error_text = message
    _error_timer = error_duration
    emit_signal("error_emitted", message)

func _get_camera() -> Camera3D:
    if camera_path == NodePath(""):
        return null
    return get_node_or_null(camera_path)
