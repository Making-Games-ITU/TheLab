extends Machine

@onready var _centrifuge_state_label: Label = %Centrifuge_State_Label
@export var press_anim : ButtonPressAnimation 

signal centrifuge_start_pressed

func _ready() -> void:
	super()
	
func focus() -> void:
	_set_outline(true)
	_update_prompt()

func vial_in() -> bool:
	if GameStats.vial_location == GameStats.VialLocation.CENTRIFUGE:
		return true
	else:
		return false
	
func _update_prompt() -> void:
	if vial_in():
		if VialStats.empty:
			prompt_text = "Test tube is empty"
		else:
			prompt_text = "Start centrifuge"
	else:
		prompt_text = "No test tube in centrifuge"
	InteractionPrompt.instance.show_prompt(prompt_text)

func _on_interact(_interactor: Node) -> void:
	press_anim.press()
	if vial_in():
		if VialStats.empty:
			_uninteractable()
		else:
			_start_centrifuge()
	else:
		_uninteractable()

func _start_centrifuge():
	press_anim.press()
	if anim and anim.animation_finished:
		anim.play("Start Mixer")
		GameStats.vial_in_animation = true
		await anim.animation_finished
		_centrifuge_state_label.text = "Mixing"
		AudioManager.one_shot(sound_emitter)
		anim.play("Mixing")
		await get_tree().create_timer(5).timeout
		anim.play("Stop Mixer")
		VialStats.centrifuge(GameStats.centrifuge_current_speed)
		centrifuge_start_pressed.emit() # For the micrograph, should rename
		_centrifuge_state_label.text = "Done"
		_update_prompt()
		GameStats.vial_in_animation = false
		print("Centrifuged")


func _uninteractable() -> void:
	print("No vial in centrifuge or vial is empty")
