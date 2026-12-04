extends Machine

@export var needle_tube_liquid : Needle_Tube_Liquid
@export var press_anim : ButtonPressAnimation 
@export var needle_anim : AnimationPlayer

signal sampler_inject_pressed # For micrograph interactions script

func focus() -> void:
	_set_outline(true)
	_update_prompt()

func vial_in() -> bool:
	if GameStats.vial_location == GameStats.VialLocation.SAMPLER:
		return true
	else:
		return false

func _update_prompt() -> void:
	if vial_in():
		if VialStats.empty:
			prompt_text = "Test tube is empty"
		else:
			if GameStats.body_exists:
				prompt_text = "Inject serum"
			else:
				prompt_text = "No body to inject into"
	else:
		prompt_text = "No test tube in slot"
	InteractionPrompt.instance.show_prompt(prompt_text)

func _on_interact(_interactor: Node) -> void:
	press_anim.press()
	if vial_in() and GameStats.body_exists and not GameStats.body_unusable:
		if VialStats.empty:
			_uninteractable()
		else:
			_inject()

func _inject() -> void:
	#TODO:
	if anim:
		_Inject_Needle()
		GameStats.vial_in_animation = true
		anim.play("close")
		AudioManager.one_shot(sound_emitter)
		await anim.animation_finished
		GameManager.check_if_successful()
		VialStats.empty_vial()
		VialStats._update_liquid()
		sampler_inject_pressed.emit()
		print("Serum injected")
		anim.play("open")
		GameStats.vial_in_animation = false
	GameStats.has_scanned = false

func _uninteractable() -> void:
	print("Vial is empty or No body to inject into or no vial ins collector")

func _Inject_Needle() -> void:
	var liquid_color = VialStats.liquid_material.get_shader_parameter("liquid_surface_color")
	var liquid_gradient = VialStats.liquid_material.get_shader_parameter("liquid_rim_gradient")

	needle_tube_liquid.change_liquid(liquid_color,liquid_gradient)
	needle_anim.play("Tube_Needle/Inject_Serum")
	await anim.animation_finished
	await get_tree().create_timer(1).timeout
	needle_anim.play_backwards("Tube_Needle/Inject_Serum")
	
