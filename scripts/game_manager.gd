extends Node3D

@export var starting_materials: int = 50
@export var starting_power: float = 20.0
@export var base_power_capacity: float = 100.0
@export var seconds_per_day: float = 120.0
@export var sun_path: NodePath
@export var environment_path: NodePath

var materials: int
var power: float
var power_capacity: float
var day_index: int = 1
var time_of_day: float = 0.5
var tier: int = 1
var storm_active: bool = false
var storm_intensity: float = 0.0

var _buildings: Array = []
var _partial_materials := 0.0

func _ready() -> void:
    add_to_group("game_manager")
    materials = starting_materials
    power = starting_power
    power_capacity = base_power_capacity

func _process(delta: float) -> void:
    _update_time(delta)
    _update_generation(delta)
    _update_lighting()
    _update_tier()

func _update_time(delta: float) -> void:
    time_of_day += delta / max(seconds_per_day, 1.0)
    if time_of_day >= 1.0:
        time_of_day -= 1.0
        day_index += 1

func _update_generation(delta: float) -> void:
    var power_rate := 0.0
    var material_rate := 0.0
    var capacity_bonus := 0.0
    for building in _buildings:
        if is_instance_valid(building):
            power_rate += building.power_per_sec
            if not building.requires_patch or building.on_patch:
                material_rate += building.materials_per_sec
            capacity_bonus += building.power_capacity_bonus
    power_capacity = base_power_capacity + capacity_bonus
    power = clamp(power + power_rate * delta, 0.0, power_capacity)
    # Keep the part of a unit earned between frames.
    _partial_materials += material_rate * delta
    var earned := floori(_partial_materials)
    materials += earned
    _partial_materials -= earned

func _update_lighting() -> void:
    if sun_path == NodePath(""):
        return
    var sun := get_node_or_null(sun_path) as DirectionalLight3D
    if sun:
        var sun_angle = -42.0 + 30.0 * cos(time_of_day * TAU)
        sun.rotation_degrees = Vector3(sun_angle, 35.0, 0.0)
        var daylight = clamp(-cos(time_of_day * TAU), 0.0, 1.0)
        sun.light_energy = lerp(0.3, 1.2, daylight)
        sun.light_color = Color(1.0, 0.95, 0.9).lerp(Color(0.5, 0.6, 0.9), 1.0 - daylight)

    if environment_path != NodePath(""):
        var world_env := get_node_or_null(environment_path) as WorldEnvironment
        if world_env and world_env.environment:
            var env := world_env.environment
            var fog_color = Color(0.62, 0.7, 0.8).lerp(Color(0.1, 0.12, 0.2), 1.0 - clamp(-cos(time_of_day * TAU), 0.0, 1.0))
            env.fog_light_color = fog_color
            env.ambient_light_energy = lerp(0.6, 1.3, clamp(-cos(time_of_day * TAU), 0.0, 1.0))

    storm_active = time_of_day >= 0.75 or time_of_day <= 0.1
    if storm_active:
        storm_intensity = 0.6
    else:
        storm_intensity = 0.0

func _update_tier() -> void:
    if tier >= 2:
        return
    var generators := 0
    for building in _buildings:
        if is_instance_valid(building) and building.get("building_id") == "generator":
            generators += 1
    if generators >= 2 and materials >= 20:
        tier = 2

func register_building(building: Node) -> void:
    if building not in _buildings:
        _buildings.append(building)

func unregister_building(building: Node) -> void:
    _buildings.erase(building)

func can_afford(cost: int) -> bool:
    return materials >= cost

func spend_materials(cost: int) -> bool:
    if materials < cost:
        return false
    materials -= cost
    return true

func add_materials(amount: int) -> void:
    materials = max(0, materials + amount)

func add_power(amount: float) -> void:
    power = clamp(power + amount, 0.0, power_capacity)

func get_time_string() -> String:
    var total_hours = time_of_day * 24.0
    var hours = int(total_hours)
    var minutes = int((total_hours - hours) * 60.0)
    return "%02d:%02d" % [hours, minutes]

func get_objective_text() -> String:
    if tier < 2:
        return "Press B then 3. Build two generators. Keep 20 materials."
    for item in _buildings:
        if is_instance_valid(item) and item.get("building_id") == "extractor":
            return "Mining in progress. Add batteries to store more power."
    return "Tier 2 unlocked. Place an extractor on a green patch."
