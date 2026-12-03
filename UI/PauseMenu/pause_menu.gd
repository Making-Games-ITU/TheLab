class_name PauseMenu
extends CanvasLayer

const MAIN_MENU_SCENE := "res://Scenes/MainMenu.tscn"

@onready var _menu: Control = $PauseMenuUI
@onready var _options_menu: Control = %OptionsMenu
@onready var _hover_sound: FmodEventEmitter3D = $HoverSound
@onready var _click_sound: FmodEventEmitter3D = $ClickSound

func open() -> void:
	_menu.show()
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func resume() -> void:
	_options_menu.hide()
	_menu.hide()
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _unhandled_input(event: InputEvent) -> void:
	if not _menu.visible or not event.is_action_pressed("escape"):
		return
	get_viewport().set_input_as_handled()
	if _options_menu.visible:
		_on_options_pressed()
	else:
		resume()

func _on_resume_pressed() -> void:
	AudioManager.one_shot(_click_sound)
	resume()

func _on_options_pressed() -> void:
	AudioManager.one_shot(_click_sound)
	_options_menu.visible = not _options_menu.visible

func _on_quit_pressed() -> void:
	AudioManager.one_shot(_click_sound)
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	get_tree().change_scene_to_file(MAIN_MENU_SCENE)

func _on_button_hover() -> void:
	AudioManager.one_shot(_hover_sound)
