extends Control

const MAIN_SCENE = preload("res://Scenes/Game.tscn")
@onready var _options_menu := %OptionsMenu
@onready var _credits_menu := %CreditsContainer
@onready var _hover_sound := $HoverSound
@onready var _click_sound := $ClickSound

func _on_start_game_pressed() -> void:
	get_tree().change_scene_to_packed(MAIN_SCENE)

func _on_exit_pressed() -> void:
	get_tree().quit()

func _on_options_pressed() -> void:
	AudioManager.one_shot(_click_sound)
	_toggle_panel(_options_menu)

func _on_credits_pressed() -> void:
	AudioManager.one_shot(_click_sound)
	_toggle_panel(_credits_menu)

# Options and Credits share the row next to the buttons, so opening one closes the other
func _toggle_panel(panel: Control) -> void:
	var should_open := not panel.visible
	_options_menu.visible = false
	_credits_menu.visible = false
	panel.visible = should_open

func _on_button_hover() -> void:
	AudioManager.one_shot(_hover_sound)
	
