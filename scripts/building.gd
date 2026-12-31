extends StaticBody3D

@export var building_id: String = ""
@export var cost_materials: int = 1
@export var power_per_sec: float = 0.0
@export var materials_per_sec: float = 0.0
@export var power_capacity_bonus: float = 0.0
@export var requires_patch: bool = false
var on_patch: bool = false

func _ready() -> void:
    add_to_group("placeable")
    var gm := get_tree().get_first_node_in_group("game_manager")
    if gm:
        gm.register_building(self)

func _exit_tree() -> void:
    var gm := get_tree().get_first_node_in_group("game_manager")
    if gm:
        gm.unregister_building(self)

func set_on_patch(value: bool) -> void:
    on_patch = value
