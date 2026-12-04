extends CharacterBody3D
class_name Crawler

@export var agent: NavigationAgent3D
@export var target: Node3D
@export var animation : AnimationPlayer
@export var camera : Camera3D
@export var Speed: float = 0.5
@export var horror_scare_sound_emitter : FmodEventEmitter2D
@export var crawling_emitter : FmodEventEmitter3D
var hunting : bool

var targ: Vector3



func _physics_process(_delta: float) -> void:
	if(hunting == false || GameStats.is_game_over) : return
	targ = target.global_position
	agent.target_position = targ
	
	var next_loc = agent.get_next_path_position()

	if agent.is_navigation_finished():
		velocity.x = 0
		velocity.z = 0
		move_and_slide()
		return
		
	if(global_position.distance_to(target.global_position) < 1.25 && GameStats.is_game_over == false):
		animation.stop()
		print("Jumpscare")
		camera.make_current()
		%Glitch.show()
		horror_scare_sound_emitter.play()
		GameStats.is_game_over = true
		await get_tree().create_timer(3).timeout
		GameManager.game_over()


	var direction = global_position.direction_to(next_loc)

	direction.y = 0
	direction = direction.normalized()

	velocity.x = direction.x * Speed
	velocity.z = direction.z * Speed

	if direction.length() > 0.01:
		look_at(global_position + direction, Vector3.UP)

	move_and_slide()

func start_hunt() -> void:
	show()
	crawling_emitter.play()
	hunting = true
