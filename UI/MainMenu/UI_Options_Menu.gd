extends Control

signal close_requested
signal button_hovered

@onready var _master_slider: HSlider = %MasterSlider
# @onready var _music_slider: HSlider = %MusicSlider
# @onready var _sfx_slider: HSlider = %SFXSlider
@onready var _resolution_option: OptionButton = %ResolutionOption
@onready var _fullscreen_check: CheckButton = %FullscreenCheck
@onready var _vsync_check: CheckButton = %VSyncCheck
@onready var _brightness_slider: HSlider = $Panel/VBoxContainer/Brightness/HSlider
@onready var _fps_slider: HSlider = $Panel/VBoxContainer/FPSLimiter/HSlider
@onready var _sensitivity_slider: HSlider = $Panel/VBoxContainer/Sensitivity/HSlider

const SETTINGS_PATH := "user://settings.cfg"
const RESOLUTIONS: Array[Vector2i] = [
	Vector2i(1280, 720),
	Vector2i(1600, 900),
	Vector2i(1920, 1080),
	Vector2i(2560, 1440),
]

const MASTER_BUS := "bus:/"
# const MUSIC_BUS := "bus:/Music"
# const SFX_BUS := "bus:/SFX"

var _config := ConfigFile.new()

func _set_bus_volume(value: float) -> void:
	var bus = FmodServer.get_bus(MASTER_BUS)
	bus.volume = value
	%VolumeValue.text = str(value)

func _set_brightness(value: float) -> void:
	GameStats.game_brightness = value
	var world_environment := _find_world_environment()
	if world_environment:
		world_environment.environment.adjustment_brightness = value
	%BrightnessValue.text = str(value)

# This panel is used inside other scenes (main menu, pause menu in the game), so it looks up the
# %WorldEnvironment of the top-level scene it ended up in
func _find_world_environment() -> WorldEnvironment:
	var scene_root: Node = self
	while scene_root.owner:
		scene_root = scene_root.owner
	return scene_root.get_node_or_null("%WorldEnvironment") as WorldEnvironment

func _apply_resolution(index: int) -> void:
	var window := get_window()
	if window.mode != Window.MODE_WINDOWED or window.size == RESOLUTIONS[index]:
		return
	window.size = RESOLUTIONS[index]
	window.move_to_center()

func _apply_fullscreen(enabled: bool) -> void:
	var window := get_window()
	window.mode = Window.MODE_FULLSCREEN if enabled else Window.MODE_WINDOWED
	_resolution_option.disabled = enabled
	if not enabled:
		# Deferred so the window finishes leaving fullscreen first
		_apply_resolution.call_deferred(_resolution_option.selected)
		
func _set_vsync(enabled: bool) -> void:
	if enabled:
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED)
	else:
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
		
func _set_fps_limit(value: float) -> void:
	Engine.max_fps = int(value)
	%FPSLimitValue.text = str(int(value))

func _set_sensitivity(value: float) -> void:
	GameStats.mouse_sensitivity = value
	%SensitivityValue.text = "%.2f" % value

func _on_close_button_pressed() -> void:
	close_requested.emit()

func _on_close_button_hovered() -> void:
	button_hovered.emit()

func _save_settings() -> void:
	_config.set_value("audio", "master", _master_slider.value)
	# _config.set_value("audio", "music", _music_slider.value)
	# _config.set_value("audio", "sfx", _sfx_slider.value)
	_config.set_value("display", "resolution", _resolution_option.selected)
	_config.set_value("display", "fullscreen", _fullscreen_check.button_pressed)
	_config.set_value("display", "brightness", _brightness_slider.value)
	_config.set_value("display", "vsync", _vsync_check.button_pressed)
	_config.set_value("display", "fps_limit", _fps_slider.value)
	_config.set_value("controls", "mouse_sensitivity", _sensitivity_slider.value)
	_config.save(SETTINGS_PATH)

func _load_settings() -> void:
	# If the file is missing, the defaults below are used
	_config.load(SETTINGS_PATH)

	_master_slider.value = _config.get_value("audio", "master", 1.0)
	# _music_slider.value = _config.get_value("audio", "music", 1.0)
	# _sfx_slider.value = _config.get_value("audio", "sfx", 1.0)
	_resolution_option.select(_config.get_value("display", "resolution", 0))
	_fullscreen_check.set_pressed_no_signal(_config.get_value("display", "fullscreen", false))
	_brightness_slider.set_value_no_signal(_config.get_value("display", "brightness", GameStats.game_brightness))
	_vsync_check.set_pressed_no_signal(_config.get_value("display", "vsync", DisplayServer.window_get_vsync_mode() != DisplayServer.VSYNC_DISABLED))
	_fps_slider.set_value_no_signal(_config.get_value("display", "fps_limit", Engine.max_fps))
	_sensitivity_slider.set_value_no_signal(_config.get_value("controls", "mouse_sensitivity", GameStats.mouse_sensitivity))

	_set_bus_volume(_master_slider.value)
	# _set_bus_volume(_music_slider.value, MUSIC_BUS)
	# _set_bus_volume(_sfx_slider.value, SFX_BUS)
	_apply_fullscreen(_fullscreen_check.button_pressed)
	_set_brightness(_brightness_slider.value)
	_set_vsync(_vsync_check.button_pressed)
	_set_fps_limit(_fps_slider.value)
	_set_sensitivity(_sensitivity_slider.value)

func _ready() -> void:
	for res in RESOLUTIONS:
		_resolution_option.add_item("%d x %d" % [res.x, res.y])
	visibility_changed.connect(func(): if not is_visible_in_tree(): _save_settings())
	_load_settings()
