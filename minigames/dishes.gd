extends Control
## Dishes mini game. Tap the grime spots to scrub each plate clean before time runs out.
## Every plate counts toward tips. When time is up, the shift ends.
## Emits finished(plates) and frees itself.

signal finished(plates: int)

const ROUND_SECONDS := 40.0

var shift_name := "Shift"
var plates := 0
var time_left := ROUND_SECONDS
var playing := false
var _plate: Panel
var _info: Label
var _timer_label: Label
var _spots_left := 0
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_rng.randomize()
	var bg := ColorRect.new()
	bg.color = Color(0.1, 0.12, 0.18, 0.92)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	var title := Label.new()
	title.text = "%s: scrub the plates!" % shift_name
	title.add_theme_font_size_override("font_size", 34)
	title.set_anchors_preset(Control.PRESET_CENTER_TOP)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.position = Vector2(-300, 30)
	title.size = Vector2(600, 50)
	add_child(title)

	_timer_label = Label.new()
	_timer_label.add_theme_font_size_override("font_size", 28)
	_timer_label.position = Vector2(30, 30)
	add_child(_timer_label)

	_info = Label.new()
	_info.add_theme_font_size_override("font_size", 28)
	_info.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_info.position = Vector2(-260, 30)
	_info.size = Vector2(230, 40)
	_info.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	add_child(_info)

	_new_plate()
	playing = true
	_refresh_labels()


func _process(delta: float) -> void:
	if not playing:
		return
	time_left -= delta
	if time_left <= 0.0:
		time_left = 0.0
		_finish()
	_refresh_labels()


func _refresh_labels() -> void:
	_timer_label.text = "Time: %d" % int(ceil(time_left))
	_info.text = "Plates: %d" % plates


func _new_plate() -> void:
	if _plate:
		_plate.queue_free()
	var view := get_viewport_rect().size
	var d: float = min(view.x, view.y) * 0.55
	_plate = Panel.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color("f8f9fa")
	style.border_color = Color("adb5bd")
	style.set_border_width_all(10)
	style.set_corner_radius_all(int(d / 2))
	_plate.add_theme_stylebox_override("panel", style)
	_plate.size = Vector2(d, d)
	_plate.position = (view - _plate.size) / 2.0 + Vector2(0, 30)
	add_child(_plate)
	_spots_left = _rng.randi_range(3, 6)
	for i in _spots_left:
		var spot := Button.new()
		var s := StyleBoxFlat.new()
		s.bg_color = Color("8d6e63")
		s.set_corner_radius_all(40)
		spot.add_theme_stylebox_override("normal", s)
		spot.add_theme_stylebox_override("hover", s)
		spot.add_theme_stylebox_override("pressed", s)
		spot.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
		var size_px := _rng.randf_range(56, 84)
		spot.size = Vector2(size_px, size_px)
		var angle := _rng.randf() * TAU
		var dist := _rng.randf_range(0.0, d * 0.32)
		spot.position = Vector2(d, d) / 2.0 + Vector2(cos(angle), sin(angle)) * dist - spot.size / 2.0
		spot.pressed.connect(_on_spot.bind(spot))
		_plate.add_child(spot)


func _on_spot(spot: Button) -> void:
	if not playing:
		return
	spot.queue_free()
	_spots_left -= 1
	if _spots_left <= 0:
		plates += 1
		_new_plate()


func _finish() -> void:
	playing = false
	if _plate:
		_plate.queue_free()
	var done := Label.new()
	done.text = "Shift done! %d plates sparkling." % plates
	done.add_theme_font_size_override("font_size", 36)
	done.set_anchors_preset(Control.PRESET_CENTER)
	done.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	done.position = Vector2(-300, -40)
	done.size = Vector2(600, 60)
	add_child(done)
	await get_tree().create_timer(1.6).timeout
	finished.emit(plates)
	queue_free()
