extends Horror_Event

@export var body_order : Request_Body
@export var corpse_on_table : Node3D

func _ready() -> void:
	
		body_order.on_body_order.connect(func():
			if(GameStats.body_number > 3 && event_started != true):
				print("Bodies ordered", GameStats.body_number)
				start_event()
			else: if(GameStats.body_number > 5 && event_ended != true):
				stop_event()
		)
	
	

func start_event():
	event_started = true
	corpse_on_table.show()

func stop_event():
	event_ended = true
	corpse_on_table.hide()
	
