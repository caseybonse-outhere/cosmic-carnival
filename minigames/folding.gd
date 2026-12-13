extends Control
## Folding mini game at Suds. Each shirt shows the next fold as an arrow.
## Swipe that way (or press the arrow key) to fold. Three folds and it goes on the pile.
## A wrong swipe rumples the shirt and costs a moment. Emits finished(shirts, 0).

signal finished(items: int, unused: int)

const ROUND_SECONDS := 35.0
const SWIPE_MIN := 60.0
const DIRS := {"left": Vector2.LEFT, "right": Vector2.RIGHT, "up": Vector2.UP, "down": Vector2.DOWN}
const COLORS := [Color("ff8fab"), Color("7ee8fa"), Color("b6ff4f"), Color("ffd166"), Color("c9b6ff"), Color("f4a261")]
const INK := Color("1c1626")

var shift_name := "Folding at Suds"
var shirts := 0
var time_left := ROUND_SECONDS
var playing := false
var folds: Array = []            # remaining folds for this shirt
var done_folds := 0
var color := Color.WHITE
var _stun := 0.0
var _press := Vector2.ZERO
var _pressing := false
var _rng := RandomNumberGenerator.new()
var _info: Label
var _hint: Label


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_rng.randomize()
	_info = _label(28)
	_hint = _label(24)
	_hint.add_theme_color_override("font_color", Color("ffe08a"))
	_new_shirt()
	playing = true


func _label(size: int) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_constant_override("outline_size", 6)
	l.add_theme_color_override("font_outline_color", INK)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(l)
	return l


func _new_shirt() -> void:
	folds.clear()
	var keys := DIRS.keys()
	# Sleeves first (left/right in random order), then fold up or down.
	var sleeves := ["left", "right"]
	if _rng.randf() < 0.5:
		sleeves.reverse()
	folds = sleeves + [["up", "down"][_rng.randi() % 2]]
	done_folds = 0
	color = COLORS[_rng.randi() % COLORS.size()]


## Fold in a direction ("left", "right", "up", "down"). Returns true if it was right.
func fold(dir: String) -> bool:
	if not playing or _stun > 0.0 or folds.is_empty():
		return false
	if dir == folds[0]:
		folds.pop_front()
		done_folds += 1
		if folds.is_empty():
			shirts += 1
			_new_shirt()
		return true
	_stun = 0.6
	return false


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_press = event.position
			_pressing = true
		elif _pressing:
			_pressing = false
			var v: Vector2 = event.position - _press
			if v.length() >= SWIPE_MIN:
				if abs(v.x) > abs(v.y):
					fold("right" if v.x > 0 else "left")
				else:
					fold("down" if v.y > 0 else "up")
		accept_event()


func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		match event.physical_keycode:
			KEY_LEFT, KEY_A: fold("left")
			KEY_RIGHT, KEY_D: fold("right")
			KEY_UP, KEY_W: fold("up")
			KEY_DOWN, KEY_S: fold("down")


func _process(delta: float) -> void:
	if not playing:
		return
	time_left -= delta
	_stun = max(_stun - delta, 0.0)
	if time_left <= 0.0:
		time_left = 0.0
		_finish()
	_info.text = "%s    Time: %d    Folded: %d" % [shift_name, int(ceil(time_left)), shirts]
	_info.position = Vector2(0, 20)
	_info.size = Vector2(size.x, 40)
	_hint.text = "Rumpled! Smooth it out..." if _stun > 0.0 else "Swipe the way the arrow points (or use the arrow keys)."
	_hint.position = Vector2(0, 64)
	_hint.size = Vector2(size.x, 36)
	queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.09, 0.1, 0.16, 0.94))
	var c := size / 2.0 + Vector2(0, 30)
	var s: float = min(size.x, size.y) * 0.22
	# Folding table
	draw_rect(Rect2(c - Vector2(s * 2.2, s * 1.6), Vector2(s * 4.4, s * 3.2)), Color("d8c3a5"))
	# The pile of finished shirts
	for i in min(shirts, 8):
		draw_rect(Rect2(Vector2(size.x - 200, size.y - 80 - i * 14), Vector2(140, 12)), COLORS[i % COLORS.size()])
	var shake := Vector2(_rng.randf_range(-6, 6), 0) if _stun > 0.0 else Vector2.ZERO
	var col := color.darkened(0.15) if _stun > 0.0 else color
	var p := c + shake
	# Body: halves when folded up/down at the end
	var body := Rect2(p - Vector2(s * 0.7, s * 0.9), Vector2(s * 1.4, s * 1.8))
	draw_rect(body, col)
	draw_rect(body, INK, false, 4.0)
	# Sleeves: drawn out unless already folded in
	var left_done := not folds.has("left")
	var right_done := not folds.has("right")
	if not left_done:
		draw_colored_polygon(PackedVector2Array([body.position, body.position + Vector2(-s * 0.7, s * 0.5), body.position + Vector2(-s * 0.45, s * 0.85), body.position + Vector2(0, s * 0.5)]), col)
	else:
		draw_rect(Rect2(body.position, Vector2(s * 0.35, s * 1.8)), col.darkened(0.2))
	if not right_done:
		var tr := body.position + Vector2(body.size.x, 0)
		draw_colored_polygon(PackedVector2Array([tr, tr + Vector2(s * 0.7, s * 0.5), tr + Vector2(s * 0.45, s * 0.85), tr + Vector2(0, s * 0.5)]), col)
	else:
		draw_rect(Rect2(body.position + Vector2(body.size.x - s * 0.35, 0), Vector2(s * 0.35, s * 1.8)), col.darkened(0.2))
	# Collar
	draw_arc(p + Vector2(0, -s * 0.9), s * 0.25, 0, PI, 12, INK, 4.0)
	# Arrow for the next fold
	if not folds.is_empty() and _stun <= 0.0:
		var d: Vector2 = DIRS[folds[0]]
		var a := p + d * s * 1.3
		var tip := a + d * s * 0.5
		draw_line(a, tip, Color.WHITE, 12.0)
		var side := Vector2(-d.y, d.x) * s * 0.22
		draw_colored_polygon(PackedVector2Array([tip + d * s * 0.25, tip + side, tip - side]), Color.WHITE)


func _finish() -> void:
	playing = false
	_hint.text = ""
	_info.text = "Basket done! %d shirts folded." % shirts
	await get_tree().create_timer(1.4).timeout
	finished.emit(shirts, 0)
	queue_free()
