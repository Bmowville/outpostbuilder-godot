extends CanvasLayer

@export var game_manager_path: NodePath
@export var build_system_path: NodePath

@onready var materials_value: Label = $Root/ResourcePanel/MaterialsValue
@onready var power_value: Label = $Root/ResourcePanel/PowerValue
@onready var day_value: Label = $Root/TimePanel/DayValue
@onready var time_value: Label = $Root/TimePanel/TimeValue
@onready var tier_value: Label = $Root/TierPanel/TierValue
@onready var objective_label: Label = $Root/ObjectivePanel/ObjectiveLabel
@onready var build_mode_value: Label = $Root/BuildPanel/BuildModeValue
@onready var floor_button: Button = $Root/Hotbar/FloorButton
@onready var wall_button: Button = $Root/Hotbar/WallButton
@onready var generator_button: Button = $Root/Hotbar/GeneratorButton
@onready var extractor_button: Button = $Root/Hotbar/ExtractorButton
@onready var battery_button: Button = $Root/Hotbar/BatteryButton
@onready var error_label: Label = $Root/ErrorLabel
@onready var storm_vignette: ColorRect = $Root/StormVignette

var _beep_player: AudioStreamPlayer
var _beep_playback: AudioStreamGeneratorPlayback
var _error_connected: bool = false

func _ready() -> void:
    _init_beep()
    floor_button.pressed.connect(func(): _select_build("floor"))
    wall_button.pressed.connect(func(): _select_build("wall"))
    generator_button.pressed.connect(func(): _select_build("generator"))
    extractor_button.pressed.connect(func(): _select_build("extractor"))
    battery_button.pressed.connect(func(): _select_build("battery"))
    _try_connect_error_signal()

func _process(delta: float) -> void:
    _try_connect_error_signal()
    var gm = _get_game_manager()
    if gm:
        materials_value.text = str(gm.materials)
        power_value.text = "%d / %d" % [int(gm.power), int(gm.power_capacity)]
        day_value.text = "Day %d" % gm.day_index
        time_value.text = gm.get_time_string()
        tier_value.text = "Tier %d" % gm.tier
        objective_label.text = gm.get_objective_text()
        storm_vignette.color.a = gm.storm_intensity

    var bs = _get_build_system()
    if bs:
        if bs.build_mode:
            build_mode_value.text = "BUILD"
        else:
            build_mode_value.text = "EXPLORE"
        error_label.text = bs.error_text

func _try_connect_error_signal() -> void:
    if _error_connected:
        return
    var bs = _get_build_system()
    if bs and bs.has_signal("error_emitted"):
        bs.error_emitted.connect(func(_msg): _play_beep(440.0, 0.08, 0.25))
        _error_connected = true

func _select_build(build_id: String) -> void:
    var bs = _get_build_system()
    if bs and bs.select_build(build_id):
        if not bs.build_mode:
            bs.toggle_build_mode()
        _play_beep(880.0, 0.05, 0.2)

func _get_game_manager() -> Node:
    if game_manager_path == NodePath(""):
        return null
    return get_node_or_null(game_manager_path)

func _get_build_system() -> Node:
    if build_system_path == NodePath(""):
        return null
    return get_node_or_null(build_system_path)

func _exit_tree() -> void:
    _beep_playback = null
    if is_instance_valid(_beep_player):
        _beep_player.stop()
        _beep_player.stream = null

func _init_beep() -> void:
    if DisplayServer.get_name() == "headless":
        return
    var gen := AudioStreamGenerator.new()
    gen.mix_rate = 44100
    gen.buffer_length = 0.2
    _beep_player = AudioStreamPlayer.new()
    _beep_player.playback_type = AudioServer.PLAYBACK_TYPE_STREAM
    _beep_player.stream = gen
    _beep_player.bus = "Master"
    add_child(_beep_player)
    _beep_player.play()
    _beep_playback = _beep_player.get_stream_playback()

func _play_beep(freq: float, duration: float, volume: float) -> void:
    if _beep_playback == null:
        return
    var sample_rate = 44100.0
    var frames = int(duration * sample_rate)
    for i in range(frames):
        var t = float(i) / sample_rate
        var s = sin(TAU * freq * t) * volume
        _beep_playback.push_frame(Vector2(s, s))
