extends Horror_Event

@export var vent : Node3D
@export var crawler : Crawler
@export var vent_break_sound : FmodEventEmitter3D


func start_event() -> void:
	
	vent_break_sound.play()
	await get_tree().create_timer(2.0).timeout

	crawler.start_hunt()
	vent.hide()
