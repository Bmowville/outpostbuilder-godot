extends SceneTree

func _initialize() -> void:
    run.call_deferred()

func run() -> void:
    var game = load("res://scenes/main.tscn").instantiate()
    root.add_child(game)
    current_scene = game
    var gm = game.get_node("GameManager")
    var builds = game.get_node("BuildSystem")
    gm.set_process(false)
    builds.set_process(false)
    await physics_frame
    await physics_frame
    builds.toggle_build_mode()
    builds.select_build("generator")
    assert(gm._buildings.is_empty())
    builds.toggle_build_mode()
    assert(builds._is_on_resource_patch(Vector3(-18, 0.4, -12), Vector3.ONE))
    assert(not builds._is_on_resource_patch(Vector3(0, 0.4, 0), Vector3.ONE))
    for kind in builds._buildings:
        var item = builds._buildings[kind].scene.instantiate()
        assert(item.get_node("CollisionShape3D").shape != null)
        item.free()
    builds.toggle_build_mode()
    assert(not builds.select_build("extractor"))
    assert(builds.select_build("generator"))
    builds._place_at(Vector3.ZERO)
    builds._place_at(Vector3(4, 0, 0))
    assert(gm.materials == gm.starting_materials - 20)
    gm._update_tier()
    assert(gm.tier == 2)
    await physics_frame
    await physics_frame
    builds._place_at(Vector3.ZERO)
    assert(gm._buildings.size() == 2)
    assert(builds.select_build("extractor"))
    builds._place_at(Vector3(8, 0, 0))
    assert(gm._buildings.size() == 2)
    builds._place_at(Vector3(-18, 0, -12))
    assert(gm._buildings.size() == 3)
    assert(gm.materials == gm.starting_materials - 28)
    var extractor = gm._buildings.back()
    assert(extractor.on_patch)
    var start = gm.materials
    for i in range(120):
        gm._update_generation(1.0 / 60.0)
    assert(gm.materials == start + 1)
    assert(gm.power > gm.starting_power)
    assert(builds.select_build("battery"))
    builds._place_at(Vector3(8, 0, 0))
    gm._update_generation(0.0)
    assert(gm.power_capacity > gm.base_power_capacity)
    print("PASS: placement, collision, tier unlock, power, extraction and storage")
    quit()
