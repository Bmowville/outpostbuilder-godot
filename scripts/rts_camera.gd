extends Node3D

@export var pan_speed: float = 18.0
@export var rotate_speed: float = 50.0
@export var zoom_speed: float = 12.0
@export var min_zoom: float = 8.0
@export var max_zoom: float = 28.0
@export var edge_scroll_margin: float = 16.0
@export var edge_scroll_speed: float = 1.0

var edge_scroll_enabled: bool = false
var _target_position: Vector3
var _target_yaw: float = 0.0
var _target_zoom: float = 18.0

@onready var camera: Camera3D = $Camera3D

func _ready() -> void:
    _target_position = global_position
    _target_yaw = rad_to_deg(rotation.y)
    _target_zoom = clamp(camera.position.length(), min_zoom, max_zoom)
    _apply_camera()

func _process(delta: float) -> void:
    _handle_input(delta)
    _smooth_update(delta)

func _handle_input(delta: float) -> void:
    var move_dir := Vector3.ZERO
    if Input.is_action_pressed("rts_pan_up"):
        move_dir.z -= 1.0
    if Input.is_action_pressed("rts_pan_down"):
        move_dir.z += 1.0
    if Input.is_action_pressed("rts_pan_left"):
        move_dir.x -= 1.0
    if Input.is_action_pressed("rts_pan_right"):
        move_dir.x += 1.0

    if edge_scroll_enabled:
        var viewport := get_viewport()
        var mouse_pos = viewport.get_mouse_position()
        var size = viewport.get_visible_rect().size
        if mouse_pos.x <= edge_scroll_margin:
            move_dir.x -= edge_scroll_speed
        elif mouse_pos.x >= size.x - edge_scroll_margin:
            move_dir.x += edge_scroll_speed
        if mouse_pos.y <= edge_scroll_margin:
            move_dir.z -= edge_scroll_speed
        elif mouse_pos.y >= size.y - edge_scroll_margin:
            move_dir.z += edge_scroll_speed

    if move_dir.length() > 0.0:
        move_dir = move_dir.normalized()
        var forward = -global_transform.basis.z
        forward.y = 0.0
        forward = forward.normalized()
        var right = global_transform.basis.x
        right.y = 0.0
        right = right.normalized()
        _target_position += (-forward * move_dir.z + right * move_dir.x) * pan_speed * delta

    if Input.is_action_pressed("rts_rotate_left"):
        _target_yaw += rotate_speed * delta
    if Input.is_action_pressed("rts_rotate_right"):
        _target_yaw -= rotate_speed * delta

    if Input.is_action_just_pressed("toggle_edge_scroll"):
        edge_scroll_enabled = !edge_scroll_enabled

    if Input.is_action_just_pressed("rts_zoom_in"):
        _target_zoom = clamp(_target_zoom - zoom_speed * 0.5, min_zoom, max_zoom)
    if Input.is_action_just_pressed("rts_zoom_out"):
        _target_zoom = clamp(_target_zoom + zoom_speed * 0.5, min_zoom, max_zoom)

func _smooth_update(delta: float) -> void:
    global_position = global_position.lerp(_target_position, 6.0 * delta)
    rotation.y = lerp_angle(rotation.y, deg_to_rad(_target_yaw), 8.0 * delta)
    _apply_camera()

func _apply_camera() -> void:
    var distance = clamp(_target_zoom, min_zoom, max_zoom)
    camera.position = Vector3(0.0, distance * 0.65, distance)
    camera.look_at(global_position, Vector3.UP)
