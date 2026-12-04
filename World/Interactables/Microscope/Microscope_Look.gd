extends Interactable
class_name Microscope

@export var exit_sound: FmodEventEmitter3D
@export var ambient_sound: FmodEventEmitter3D

signal  microscope_zoomed
signal  microscope_exit
var times_interacted : int

func focus() -> void:
	_set_outline(true)
	_update_prompt()
	
func vial_in() -> bool:
	if GameStats.vial_location == GameStats.VialLocation.MICROSCOPE:
		return true
	else:
		return false

func _update_prompt() -> void:
	if %Micrograph.visible:
		InteractionPrompt.instance.hide_prompt()
		return
	elif vial_in():
		if VialStats.empty:
			prompt_text = "Test tube is empty"
		else:
			prompt_text = "Analyze test tube"
	else:
		prompt_text = "No test tube placed"
	InteractionPrompt.instance.show_prompt(prompt_text)

func interact(_interactor: Node) -> void:
	if %Micrograph.visible:
		_exit_mircoscope()
	elif vial_in():
		if VialStats.empty:
			_uninteractable()
		else:
			_enter_microscope()
	else:
		_uninteractable()
	_update_prompt()

func _enter_microscope() -> void:
	microscope_zoomed.emit()
	times_interacted += 1
	%Micrograph.visible = true
	%ExitFullscreenImage.visible = true
	PlayerStats.is_analyzing = true
	PlayerStats.current_microscope = self
	AudioManager.one_shot(sound_emitter)
	ambient_sound.play()
	print("Analyzing")

func _exit_mircoscope() -> void:
	microscope_exit.emit()
	%Micrograph.visible = false
	%ExitFullscreenImage.visible = false
	PlayerStats.is_analyzing = false
	PlayerStats.current_microscope = null
	AudioManager.one_shot(exit_sound)
	ambient_sound.stop()
	print("Returning from analyzing")

func _uninteractable() -> void:
	print("No vial placed")
