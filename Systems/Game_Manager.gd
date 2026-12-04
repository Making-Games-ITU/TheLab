extends Node
@export var next_timer: float =  1.0

# var _clear_timer : Timer
var _progression_level = GameStats.progression_level
var _cured = GameStats.cured

# GameManager is an autoload, so it already exists in the main menu, before Game.tscn is loaded.
# Game scene nodes are therefore looked up when used (relative to the current scene root),
# not in @onready, which would fail and leave them null for the rest of the session.
const AMBIENT_PATH := ^"Ambient"
const CORPSE_PATH := ^"Room/NavigationRegion3D/Props/Prop_Corpse_Tube/Cylinder_004/Cylinder_010/Corpse"
const CORPSE_SHAKE_PATH := ^"Room/NavigationRegion3D/Props/Prop_Corpse_Tube/Cylinder_004/Cylinder_010/Corpse/CorpseShake"
const GAME_OVER_SCREEN_PATH := ^"Player/HUD/GameOverScreen"
const LIGHT_CONTROLLER_PATH := ^"LightController"
const PROP_VENT_5 := ^"Room/NavigationRegion3D/Props/Prop_Vent5"
const PROP_VENT_6 := ^"Room/NavigationRegion3D/Props/Prop_Vent6"
const PROP_VENT_8 := ^"Room/NavigationRegion3D/Props/Prop_Vent8"

var ambient_emitter: FmodEventEmitter3D:
	get: return _get_scene_node(AMBIENT_PATH) as FmodEventEmitter3D
var corpse: Corpse_Selection:
	get: return _get_scene_node(CORPSE_PATH) as Corpse_Selection
var corpse_shake: AnimationPlayer:
	get: return _get_scene_node(CORPSE_SHAKE_PATH) as AnimationPlayer
var game_over_screen: Control:
	get: return _get_scene_node(GAME_OVER_SCREEN_PATH) as Control
var light_controller: LightController:
	get: return _get_scene_node(LIGHT_CONTROLLER_PATH) as LightController
var vent_5: Horror_Event:
	get: return _get_scene_node(PROP_VENT_5) as Horror_Event
var vent_6: Horror_Event:
	get: return _get_scene_node(PROP_VENT_6) as Horror_Event
var vent_8: Horror_Event:
	get: return _get_scene_node(PROP_VENT_8) as Horror_Event


signal progression_update()

signal final_scene()

## Returns the node at path under the current scene, or null (with an error) if the game scene isn't loaded
func _get_scene_node(path: NodePath) -> Node:
	var scene := get_tree().current_scene
	var node: Node = null
	if scene:
		node = scene.get_node_or_null(path)
	if node == null:
		push_error("GameManager: %s not found in the current scene" % path)
	return node

func _ready() -> void:
	progress()

#short-hand for updating progression level
func progress() -> void:
	_progression_level = GameStats.progression_level
	_cured = GameStats.cured

func _set_danger_level() -> void:
	progress()
	
	var danger = GameStats.danger_level
	
	match _progression_level:
		0: #Control (Healthy)
			danger = 0
		1: #Parasites 
			danger = 0
			danger += GameStats.body_state - 3
		2: #Mutation 
			danger = 1
			danger += GameStats.body_state - 3
		3: #Both 
			danger = 2
			danger += GameStats.body_state - 3
			
		_: #Add new stages here
			danger = 0
	
	GameStats.danger_level = danger
	ambient_emitter.set_parameter("ProgressionLevel", GameStats.danger_level)
	#TODO: Set audio param to danger level here. 

#Add a infection type for a given progression level here
func get_infection_type() -> void:
	progress()
	match _progression_level:
		0:
			VialStats.infection = VialStats.InfectionType.NONE
		1:
			VialStats.infection = VialStats.InfectionType.PARASITES
		2:
			VialStats.infection = VialStats.InfectionType.CELL_MUTATION
		3:
			VialStats.infection = VialStats.InfectionType.BOTH
		_:  #Add new stages here
			VialStats.infection = VialStats.InfectionType.BOTH

#Add a body state for a given progression level here
func get_body_state() -> void:
	corpse_shake.play("RESET")
	progress()
	match _progression_level:
		0: #Control (Healthy)
			GameStats.body_state = 1 # cured
			GameStats.cured += 1
			
			corpse.change_character(Corpse_Selection.gender_enum.Female, SurfaceData.sickness_enum.M)
			corpse.change_character_sickness_level(1)
		1: #Parasites 
			GameStats.body_state = 3 # neutral
			corpse.change_character(Corpse_Selection.gender_enum.Male, SurfaceData.sickness_enum.P)
			corpse.change_character_sickness_level(0.7)
		2: #Mutation 
			GameStats.body_state = 3 # neutral
			corpse.change_character(Corpse_Selection.gender_enum.Female, SurfaceData.sickness_enum.M)
			corpse.change_character_sickness_level(0.7)
		3: #Both 
			GameStats.body_state = 3 # neutral
			corpse.change_character(Corpse_Selection.gender_enum.Male, SurfaceData.sickness_enum.PM)
			corpse.change_character_sickness_level(0.7)
		_: #Add new stages here
			GameStats.body_state = 3 # neutral
		
	_set_danger_level()
	
var enemies_spawned = false
func update_progression_level() -> void:
	progress()
	
	if GameStats.body_disposed == 7 && enemies_spawned == false:
	
			await get_tree().create_timer(4.0).timeout
			light_controller.turn_off_all_lights()
			light_controller.turn_off_all_machines()
			await get_tree().create_timer(4.0).timeout
			vent_5.start_event()
			await get_tree().create_timer(6.0).timeout
			vent_6.start_event()
			await get_tree().create_timer(3.0).timeout
			vent_8.start_event()
			enemies_spawned = true
	
	#progression currently matches the amount of cured bodies. Will only progress if the player succesfully cures a body (or later maybe X bodies)
	match _cured:
		1:
			GameStats.progression_level = 1
			print("Level: 1 (Parasites)")
		2:
			GameStats.progression_level = 2
			print("Level: 2 (Mutation)")
		3:
			GameStats.progression_level = 3
			if not GameStats.vents_horror_event:
				progression_update.emit()
				GameStats.vents_horror_event = true
			print("Level: 3 (Parasites & Mutation)")
		4:
			final_scene.emit() 
			print("Level: 4 final scene")
	


func check_if_successful() -> void:
	if GameStats.body_unusable:
		print("Unusable body")
		return
	
	if GameStats.body_state == 1:
		print("Already cured")
		return
	
	# Vial is damaged = bad
	if VialStats.damaged:
		GameStats.body_state += 1
		_check_body_state()
		return
		
	var no_chemicals = true
		
	# Check for chemicals and if integrated
	for key in VialStats.chemicals:
		if VialStats.chemicals[key].quantity > 0.0:
			no_chemicals = false
			if not VialStats.chemicals[key].integrated:
				GameStats.body_state += 1
				_check_body_state()
				return
	
	if no_chemicals:
		return
	
	match VialStats.infection:
		1: #Mutation
			_check_wrong_chemical(VialStats.Composite.Artemisinin)
			print("check Artemisinin")
		2: #Parasites
			_check_wrong_chemical(VialStats.Composite.Hydroxyurea)
			print("check nitroggen")
		3: #both
			if VialStats.chemicals[VialStats.Composite.Hydroxyurea].quantity <= 0.0:
				VialStats.infection =  VialStats.InfectionType.CELL_MUTATION
			elif VialStats.chemicals[VialStats.Composite.Artemisinin].quantity <= 0.0:
				VialStats.infection =  VialStats.InfectionType.PARASITES
			else:
				GameStats.body_state = 1
		0:
			#TODO: What should happen if no blood in vial? 
			print("Missing blood in vial")
		_: 
			print("Something went wrong")
			
	print(GameStats.body_state)
	_check_if_cured()

func _check_if_cured() -> void:
	_set_danger_level()
	if GameStats.body_state == 1:
		# Only a cure makes the body look healthy. A worse result already set its look in
		# _check_body_state(), and a partial treatment keeps the look it has.
		corpse.change_character_sickness_level(1)
		GameStats.cured += 1

func _check_wrong_chemical(chemical : VialStats.Composite) -> void:
	if VialStats.chemicals[chemical].quantity > 0.0:
		GameStats.body_state += 1
		_check_body_state()
	else:
		GameStats.body_state = 1

func _check_body_state() -> void:
	print(GameStats.body_state)
	var sickness : float = 1.0 -(GameStats.body_state/6.0)
	print(sickness)
	corpse.change_character_sickness_level(sickness)
	_set_danger_level()
	if GameStats.body_state == 5:
		corpse_shake.play("shaking")
	if GameStats.body_state == 6:
		GameStats.body_unusable = true
		corpse.explode_current_body()
		await get_tree().create_timer(4.0).timeout
		corpse_shake.play("RESET")

func _reset_game() -> void:
	get_tree().quit()

func game_over() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	game_over_screen.visible = true

func _on_button_pressed() -> void:
	_reset_game()
