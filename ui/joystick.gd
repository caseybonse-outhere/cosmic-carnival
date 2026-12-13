extends Control
## Floating touch joystick. Touch anywhere inside this control and drag.
## `output` is a Vector2 from -1 to 1 (up on screen = negative y).
## Pushing past the outer ring makes the player run.

signal changed(output: Vector2, running: bool)

@export var radius := 90.0
@export var run_threshold := 0.95

var output := Vector2.ZERO
var running := false
var _touch_index := -1
var _center := Vector2.ZERO
var _knob := Vector2.ZERO


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP


func _gui_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed and _touch_index == -1:
			_touch_index = event.index
			_center = event.position
			_knob = _center
			_update(event.position)
			accept_event()
		elif not event.pressed and event.index == _touch_index:
			reset()
			accept_event()
	elif event is InputEventScreenDrag and event.index == _touch_index:
		_update(event.position)
		accept_event()
	elif event is InputEventMouseButton and event.device != InputEvent.DEVICE_ID_EMULATION:
		# Lets you test the joystick with a mouse on PC.
		if event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed:
				_touch_index = 99
				_center = event.position
				_update(event.position)
			else:
				reset()
			accept_event()
	elif event is InputEventMouseMotion and event.device != InputEvent.DEVICE_ID_EMULATION and _touch_index == 99:
		_update(event.position)
		accept_event()


func _update(pos: Vector2) -> void:
	var offset := pos - _center
	var raw := offset / radius
	running = raw.length() >= run_threshold * 1.25
	output = raw.limit_length(1.0)
	_knob = _center + output * radius
	changed.emit(output, running)
	queue_redraw()


func reset() -> void:
	_touch_index = -1
	output = Vector2.ZERO
	running = false
	changed.emit(output, running)
	queue_redraw()


func _draw() -> void:
	if _touch_index == -1:
		# A faint hint where the stick lives.
		var hint := Vector2(size.x * 0.35, size.y * 0.6)
		draw_circle(hint, radius, Color(1, 1, 1, 0.08))
		draw_arc(hint, radius, 0, TAU, 48, Color(1, 1, 1, 0.35), 3.0)
		draw_circle(hint, radius * 0.4, Color(1, 1, 1, 0.3))
		return
	draw_circle(_center, radius, Color(1, 1, 1, 0.12))
	draw_arc(_center, radius, 0, TAU, 48, Color(1, 1, 1, 0.5), 3.0)
	draw_circle(_knob, radius * 0.4, Color(0.24, 0.94, 1.0, 0.7) if running else Color(1, 1, 1, 0.6))
