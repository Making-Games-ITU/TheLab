extends Interactable

@export var vial_place_sound: FmodEventEmitter3D

func _ready() -> void:
	super()

func focus() -> void:
	_set_outline(true)
	_update_prompt()

func _update_prompt() -> void:
	if GameStats.vial_location == GameStats.VialLocation.NONE:
		if PlayerStats.is_holding == PlayerStats.HoldState.NONE:
			prompt_text = "Take test tube"
		else:
			prompt_text = "Hands full"
	else:
		if PlayerStats.is_holding == PlayerStats.HoldState.VIAL and VialStats.empty:
			prompt_text = "Place test tube back"
		else:
			if GameStats.vial_location == GameStats.VialLocation.PLAYER:
				prompt_text = "Test tube not empty"
			else:
				prompt_text = "Test tube already in use"
	InteractionPrompt.instance.show_prompt(prompt_text)

func interact(_interactor: Node) -> void:
	if GameStats.vial_location == GameStats.VialLocation.NONE:
		if PlayerStats.is_holding == PlayerStats.HoldState.NONE:
			_get_new_vial()
		else:
			_uninteractable()
	else:
		if PlayerStats.is_holding == PlayerStats.HoldState.VIAL and VialStats.empty:
			_place_vial_back()
		else:
			_uninteractable()

func _get_new_vial() -> void:
	VialStats.empty_vial()
	VialStats._update_liquid()
	PlayerStats.is_holding = PlayerStats.HoldState.VIAL
	GameStats.vial_location = GameStats.VialLocation.PLAYER
	_update_prompt()
	AudioManager.one_shot(sound_emitter)
	print("Vial taken")

func _place_vial_back() -> void:
	PlayerStats.is_holding = PlayerStats.HoldState.NONE
	GameStats.vial_location = GameStats.VialLocation.NONE
	_update_prompt()
	AudioManager.one_shot(vial_place_sound)
	print("Vial placed back")

func _uninteractable() -> void:
	print("Vial already obtained or holding wrong item")
