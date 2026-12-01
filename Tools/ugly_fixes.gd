extends Node

func _ready() -> void:
	# wait(15)
	# GameStats.body_exists = false
	return

func wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout
