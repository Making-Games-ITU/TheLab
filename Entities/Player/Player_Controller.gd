class_name Player
extends CharacterBody3D

@export var ray: RayCast3D
@export var look_sensitivity: float = 0.0005
@export var player_speed: float = 5.0
@export var headBop_speed: float = 1.0
@export var flashlight: Light3D

@onready var head = $Head
@onready var camera = $Head/Camera3D
@onready var headBop = $Head/HeadBop
@onready var blood_vial = %PlayerBloodVial

@export var steps:FmodEventEmitter3D
@export var on_off_sound: FmodEventEmitter3D

@export_group("UI")
@export var flashlight_on_icon: TextureRect
@export var flashlight_off_icon: TextureRect
@export var pause_menu: PauseMenu

var current_interactable: Interactable
var is_steps_playing: bool = false

func _ready() -> void:
	headBop.play("headbop")
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	ray.add_exception(self)
	steps.started.connect(func(): is_steps_playing = true)
	steps.stopped.connect(func(): is_steps_playing = false)
	blood_vial.visible = false

func _find_interactable(node: Node) -> Interactable:
	# Walks up from the hit collider until it finds the Interactable that owns it
	while node:
		if node is Interactable:
			return node
		node = node.get_parent()
	return null

func _check_for_interactable() -> void:
	# Shoots a raycast, expected at every physics step, checking for collision
	# On collision, if it hits a valid Interactable object, it sets target to focused
	# and it saves what is being interacted with in the PlayerStats script
	var _ray_target: Interactable = null
	if ray.is_colliding():
		_ray_target = _find_interactable(ray.get_collider() as Node)
		
	if _ray_target != PlayerStats.current_interactable:
		if is_instance_valid(PlayerStats.current_interactable):
			PlayerStats.current_interactable.unfocus()
		PlayerStats.current_interactable = _ray_target
		if _ray_target:
			_ray_target.focus()

func teleport_to(pos: Vector3, yaw: float = NAN) -> void:
	global_position = pos
	velocity = Vector3.ZERO
	if not is_nan(yaw): # Necessary fix otherwise standing up will fuck us up
		head.global_rotation.y = yaw
		camera.rotation.x = 0.0
		
func _movement_input() -> void:
	var input_dir = Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var direction = (head.transform.basis * Vector3(input_dir.x, 0, input_dir.y)).normalized()
	if direction:
		if headBop.speed_scale !=  headBop_speed:
			headBop.speed_scale = headBop_speed
		velocity.x = direction.x * player_speed
		velocity.z = direction.z * player_speed
	else:
		if headBop.speed_scale !=  0.0:
			headBop.speed_scale = 0.0
		velocity.x = move_toward(velocity.x, 0, player_speed)
		velocity.z = move_toward(velocity.z, 0, player_speed)

func _update_vial_visibility() -> void:
	match PlayerStats.is_holding:
		PlayerStats.HoldState.NONE:
			%PlayerBloodVial.visible = false
			%PlayerChemical.visible = false
			%PlayerFlashDrive.visible = false
		PlayerStats.HoldState.VIAL:
			%PlayerBloodVial.visible = true
			%PlayerChemical.visible = false
			%PlayerFlashDrive.visible = false
		PlayerStats.HoldState.CHEMICAL:
			%PlayerBloodVial.visible = false
			%PlayerChemical.visible = true
			%PlayerFlashDrive.visible = false
		PlayerStats.HoldState.FLASH_DRIVE:
			%PlayerFlashDrive.visible = true
			%PlayerBloodVial.visible = false
			%PlayerChemical.visible = false

func _physics_process(_delta: float) -> void:
	_check_for_interactable()
	if not PlayerStats.is_sitting and not PlayerStats.is_analyzing and not PlayerStats.is_reading and not PlayerStats.in_cutscene and not PlayerStats.is_typing and not GameStats.is_game_over:
		_movement_input()
		_handleStepsSFX()
		move_and_slide()
		_update_vial_visibility()
	elif is_steps_playing:
		steps.stop()

func _can_look() -> bool:
	return not PlayerStats.is_analyzing and not PlayerStats.is_reading and not PlayerStats.in_cutscene and not PlayerStats.is_typing and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED

func _unhandled_input(event: InputEvent) -> void:
	if PlayerStats.is_typing:
		return

	if event is InputEventMouseMotion and _can_look():
		var look_speed := look_sensitivity * GameStats.mouse_sensitivity / GameStats.DEFAULT_MOUSE_SENSITIVITY
		head.rotate_y(-event.relative.x * look_speed)
		camera.rotate_x(-event.relative.y * look_speed)
		camera.rotation.x = clamp(camera.rotation.x, deg_to_rad(-80), deg_to_rad(80))
	
	if event.is_action_pressed("escape"):
		if PlayerStats.is_analyzing:
			# The microscope's own exit, same as pressing E: it also stops its ambient sound and emits
			# microscope_exit, which ends the eyeball scare
			var microscope := PlayerStats.current_microscope
			microscope._exit_mircoscope()
			microscope._update_prompt()
		elif PlayerStats.is_sitting:
			PlayerStats.current_chair.stand(self)
			get_viewport().set_input_as_handled() # What is this for again?
		elif PlayerStats.is_reading:
			PlayerStats.current_note._stop_reading()
		elif pause_menu:
			pause_menu.open()
			get_viewport().set_input_as_handled()
		else:
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	
	if event is InputEventMouseButton and event.pressed:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		
	if event.is_action_pressed("interact"):
		var _ray_cast_target : Interactable = PlayerStats.current_interactable
		if is_instance_valid(_ray_cast_target):
			_ray_cast_target.interact(self)
	
	if event.is_action_pressed("flashlight") && PlayerStats.flashlight_is_dead == false:
		flashlight.visible = !flashlight.visible
		flashlight_on_icon.visible = !flashlight_on_icon.visible
		flashlight_off_icon.visible = !flashlight_off_icon.visible
		on_off_sound.play()

func force_turn_off_flashlight():
	flashlight.visible = false
	flashlight_on_icon.visible = false
	flashlight_off_icon.visible = true
	on_off_sound.play()
	
func force_turn_on_flashlight():
	flashlight.visible = true
	flashlight_on_icon.visible = true
	flashlight_off_icon.visible = false
	on_off_sound.play()

func _handleStepsSFX() -> void:
	var input_dir = Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var is_moving: bool = input_dir.abs().x > 0 or input_dir.abs().y > 0
	if is_moving:
		if not is_steps_playing:
			steps.play(false) 
	else:
		if is_steps_playing:
			steps.stop()
