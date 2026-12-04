class_name ContentWarning
extends CanvasLayer

const MIN_DISPLAY_TIME := 1.5
const HINT_FADE_TIME := 0.5

static var _shown_this_launch := false

@onready var _screen: Control = $ContentWarningUI
@onready var _continue_hint: Label = %ContinueHint
var _accepts_input_at := 0

func _ready() -> void:
	_screen.visible = false

func show_warning() -> void:
	if not is_node_ready():
		await ready
	if _shown_this_launch:
		return
	_shown_this_launch = true
	_screen.visible = true
	_accepts_input_at = Time.get_ticks_msec() + int(MIN_DISPLAY_TIME * 1000)
	_continue_hint.modulate.a = 0.0
	create_tween().tween_property(_continue_hint, "modulate:a", 1.0, HINT_FADE_TIME).set_delay(MIN_DISPLAY_TIME)

func _input(event: InputEvent) -> void:
	if not _screen.visible:
		return
	var is_press: bool = (event is InputEventKey and event.pressed and not event.echo) \
		or (event is InputEventMouseButton and event.pressed) \
		or (event is InputEventJoypadButton and event.pressed)
	if not is_press:
		return
	get_viewport().set_input_as_handled()
	if Time.get_ticks_msec() >= _accepts_input_at:
		_screen.visible = false
