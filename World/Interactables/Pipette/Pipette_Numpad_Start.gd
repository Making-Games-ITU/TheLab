extends Machine

@onready var _pipette_chemical_amount_label: Label = %Pipette_Chemical_Amount_Label
@export var press_anim : ButtonPressAnimation 
@export var chemical_amount : float = 0.5

signal pipette_start_pressed

func _ready() -> void:
	super()

func focus() -> void:
	_set_outline(true)
	_update_prompt()
	
func vial_in() -> bool:
	if GameStats.vial_location == GameStats.VialLocation.PIPETTE:
		return true
	else:
		return false

func _update_prompt() -> void:
	if vial_in():
		if GameStats.flask_in_pipette:
			prompt_text = "Inject chemical"
		else:
			prompt_text = "No chemical in chemical vial slot"
	else:
		prompt_text = "No blood sample in vial slot"
	InteractionPrompt.instance.show_prompt(prompt_text)

func _on_interact(_interactor: Node) -> void:
	press_anim.press()
	if vial_in() and GameStats.flask_in_pipette:
		_start_pipette()
	else:
		_uninteractable()

func _start_pipette() -> void:
	var _chemical = GameStats.pipette_current_chemical
	VialStats.add_chemical(_chemical, chemical_amount)
	GameStats.pipette_chemical_amount = ""
	GameStats.pipette_point_added = false
	_pipette_chemical_amount_label.text = "Injecting"
	AudioManager.one_shot(sound_emitter)
	_update_prompt()
	print("Adding chemical")
	pipette_start_pressed.emit(_chemical)
	await get_tree().create_timer(3).timeout
	_pipette_chemical_amount_label.text = "Injected"

func _uninteractable() -> void:
	print("Not all components in pipette or insufficient amount")
