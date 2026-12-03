extends Horror_Event

@export var vent : Node3D
@export var crawler : Crawler
@export var vent_break_sound : FmodEventEmitter3D

func _ready() -> void:
	start_event()

func start_event() -> void:
	crawler.start_hunt()
	vent_break_sound.play()
	vent.hide()
