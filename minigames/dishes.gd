extends Control
## Dishes mini game.
##   1. RINSE wets the plate (a dry plate scrubs slowly).
##   2. SOAP pumps suds onto it (no soap, barely any grime comes off).
##   3. Drag back and forth across the grime to scrub it off. Scrubbing uses up the suds.
##   4. When it's clean, RINSE again to send it to the rack.
## The sink water gets murkier with every rinse. Rinse in murky water and the plate
## comes out spotty (half the tip). CHANGE WATER fixes it but costs a few seconds.
## The soap bottle runs out too, and refilling it takes a moment.
## Emits finished(sparkling, spotty) and frees itself.

signal finished(sparkling: int, spotty: int)

const ROUND_SECONDS := 75.0
const GRID := 48                     # grime resolution across the plate
const BRUSH := 0.17                  # sponge radius, as a fraction of the plate radius
const PUMPS_PER_BOTTLE := 8
const REFILL_SECONDS := 2.5
const CHANGE_WATER_SECONDS := 3.0
const MURKY := 0.35                  # below this clarity, rinsed plates come out spotty
const DRY_PER_SECOND := 0.07
const CLEAN_ENOUGH := 0.04           # grime fraction left that counts as clean

const PLATE_RIM := Color("dfe3e8")
const PLATE := Color("fbfcfd")
const GRIME := Color("8a5a2b")
const CLEAR_WATER := Color("6cc4f0")
const MURKY_WATER := Color("8a7a4a")
const INK := Color("1c1626")

var shift_name := "Shift"
var sparkling := 0
var spotty := 0
var time_left := ROUND_SECONDS
var playing := false

var soap := 0.0                      # suds on the plate, 0..1
var wet := 0.0                       # 0..1, dries over time
var pumps_left := PUMPS_PER_BOTTLE
var clarity := 1.0                   # sink water, 1 = clean
var stage := "scrub"                 # "scrub", "rinse" (clean, needs a rinse), "away" (sliding out)

var _grime := PackedFloat32Array()
var _grime_start := 1.0
var _grime_now := 0.0
var _tex_dirty := false
var _img: Image
var _tex: ImageTexture
var _bubbles: Array = []             # [Vector2 (plate units), radius, life]
var _busy := 0.0
var _busy_text := ""
var _slide := 0.0
var _dragging := false
var _last := Vector2.ZERO
var _sponge := Vector2(-1000, -1000)
var _rng := RandomNumberGenerator.new()

var _center := Vector2.ZERO
var _radius := 100.0
var _title: Label
var _timer_label: Label
var _score_label: Label
var _hint: Label
var _soap_btn: Button
var _rinse_btn: Button
var _water_btn: Button


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_rng.randomize()
	_img = Image.create(GRID, GRID, false, Image.FORMAT_RGBA8)
	_tex = ImageTexture.create_from_image(_img)

	_title = _label(34, HORIZONTAL_ALIGNMENT_CENTER)
	_title.text = "%s: wash up!" % shift_name
	_timer_label = _label(28, HORIZONTAL_ALIGNMENT_LEFT)
	_score_label = _label(28, HORIZONTAL_ALIGNMENT_RIGHT)
	_hint = _label(24, HORIZONTAL_ALIGNMENT_CENTER)
	_hint.add_theme_color_override("font_color", Color("ffe08a"))

	_soap_btn = _big_button(Color("ff8fd0"))
	_soap_btn.pressed.connect(pump_soap)
	_rinse_btn = _big_button(Color("7ee8fa"))
	_rinse_btn.pressed.connect(rinse)
	_water_btn = _big_button(Color("c9b6ff"))
	_water_btn.pressed.connect(change_water)

	resized.connect(_layout)
	_layout()
	_new_plate()
	playing = true
	_refresh()


func _label(size: int, align: HorizontalAlignment) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_constant_override("outline_size", 6)
	l.add_theme_color_override("font_outline_color", INK)
	l.horizontal_alignment = align
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(l)
	return l


func _big_button(color: Color) -> Button:
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", 26)
	for state in ["normal", "hover", "pressed", "disabled"]:
		var sb := StyleBoxFlat.new()
		sb.bg_color = color if state != "disabled" else color.darkened(0.55)
		if state == "pressed":
			sb.bg_color = color.darkened(0.2)
		sb.set_corner_radius_all(24)
		sb.set_border_width_all(4)
		sb.border_color = INK
		b.add_theme_stylebox_override(state, sb)
	b.add_theme_color_override("font_color", INK)
	b.add_theme_color_override("font_hover_color", INK)
	b.add_theme_color_override("font_pressed_color", INK)
	b.add_theme_color_override("font_disabled_color", Color(0.1, 0.1, 0.1, 0.7))
	add_child(b)
	return b


func _layout() -> void:
	var view := size if size.x > 0 else get_viewport_rect().size
	_radius = min(view.x * 0.2, view.y * 0.29)
	_center = Vector2(view.x / 2.0, view.y * 0.5)
	_title.position = Vector2(view.x * 0.2, 16)
	_title.size = Vector2(view.x * 0.6, 44)
	_timer_label.position = Vector2(24, 20)
	_timer_label.size = Vector2(260, 40)
	_score_label.position = Vector2(view.x - 384, 20)
	_score_label.size = Vector2(360, 40)
	_hint.position = Vector2(view.x * 0.15, 62)
	_hint.size = Vector2(view.x * 0.7, 40)
	var bw: float = clamp(view.x * 0.17, 150.0, 260.0)
	var bh := 96.0
	_soap_btn.position = Vector2(_center.x - _radius - bw - view.x * 0.04, _center.y - bh / 2.0)
	_soap_btn.size = Vector2(bw, bh)
	_rinse_btn.position = Vector2(_center.x + _radius + view.x * 0.04, _center.y - bh / 2.0)
	_rinse_btn.size = Vector2(bw, bh)
	_water_btn.position = Vector2(_center.x + _radius + view.x * 0.04, _center.y + bh / 2.0 + 24)
	_water_btn.size = Vector2(bw, 70)
	_water_btn.add_theme_font_size_override("font_size", 20)


# ------------------------------------------------------------------ plates
func _new_plate() -> void:
	_grime.resize(GRID * GRID)
	_grime.fill(0.0)
	# Later plates are dirtier: more and bigger blobs of food.
	var dirt := 1.0 + float(sparkling + spotty) * 0.12
	var blobs := _rng.randi_range(3, 5) + int(dirt)
	for b in blobs:
		var c := Vector2.from_angle(_rng.randf() * TAU) * _rng.randf_range(0.0, 0.62)
		var r := _rng.randf_range(0.14, 0.3) * minf(dirt, 1.6)
		for y in GRID:
			for x in GRID:
				var p := _cell_pos(x, y)
				if p.length() > 0.92:
					continue
				var d := p.distance_to(c) / r
				if d < 1.0:
					var i := y * GRID + x
					var v := clampf((1.0 - d) * 2.2, 0.0, 1.0) * _rng.randf_range(0.75, 1.0)
					_grime[i] = clampf(_grime[i] + v, 0.0, 1.0)
	_grime_now = _grime_sum()
	_grime_start = max(_grime_now, 0.001)
	soap = 0.0
	wet = 0.0
	_bubbles.clear()
	stage = "scrub"
	_slide = 0.0
	_update_texture()


func _cell_pos(x: int, y: int) -> Vector2:
	return Vector2((x + 0.5) / GRID * 2.0 - 1.0, (y + 0.5) / GRID * 2.0 - 1.0)


func _grime_sum() -> float:
	var s := 0.0
	for v in _grime:
		s += v
	return s


## Fraction of this plate's grime still on it (1 = untouched, 0 = spotless).
func grime_left() -> float:
	return _grime_now / _grime_start


func _update_texture() -> void:
	for y in GRID:
		for x in GRID:
			var g := _grime[y * GRID + x]
			_img.set_pixel(x, y, Color(GRIME.r, GRIME.g, GRIME.b, g * 0.92))
	_tex.update(_img)


# ------------------------------------------------------------------ actions
func pump_soap() -> void:
	if not playing or _busy > 0.0 or stage != "scrub":
		return
	if pumps_left <= 0:
		_start_busy(REFILL_SECONDS, "Refilling the soap...")
		pumps_left = PUMPS_PER_BOTTLE
		return
	pumps_left -= 1
	soap = min(soap + 0.6, 1.0)
	for i in 8:
		_bubbles.append([Vector2.from_angle(_rng.randf() * TAU) * _rng.randf_range(0.0, 0.4),
			_rng.randf_range(0.04, 0.09), 1.0])
	_refresh()


func rinse() -> void:
	if not playing or _busy > 0.0 or stage == "away":
		return
	if stage == "rinse":
		if clarity >= MURKY:
			sparkling += 1
			_hint_flash("Sparkling! +$1 tip")
		else:
			spotty += 1
			_hint_flash("Spotty... the water's murky. +50¢")
		clarity = max(clarity - 0.13, 0.0)
		stage = "away"
		soap = 0.0
		_bubbles.clear()
	else:
		# Wetting the plate. Washes off any suds too.
		wet = 1.0
		soap = 0.0
		_bubbles.clear()
		clarity = max(clarity - 0.03, 0.0)
	_refresh()


func change_water() -> void:
	if not playing or _busy > 0.0 or clarity > 0.95:
		return
	_start_busy(CHANGE_WATER_SECONDS, "Draining and refilling the sink...")
	clarity = 1.0


func _start_busy(seconds: float, text: String) -> void:
	_busy = seconds
	_busy_text = text
	_refresh()


## Scrub along a stroke (local coordinates). Used by mouse and touch drags, and by tests.
func scrub_stroke(from: Vector2, to: Vector2) -> void:
	if not playing or _busy > 0.0 or stage != "scrub":
		return
	var dist := from.distance_to(to) / _radius          # in plate units
	if dist <= 0.0:
		return
	var steps := int(ceil(dist / (BRUSH * 0.5)))
	var soap_on := soap > 0.02
	var power := (1.0 if soap_on else 0.12) * (0.45 + 0.55 * wet)
	var per_step := dist / steps * 2.4 * power
	for s in steps:
		var p := (from.lerp(to, float(s + 1) / steps) - _center) / _radius
		_scrub_at(p, per_step)
		if soap_on and _rng.randf() < 0.35:
			_bubbles.append([p + Vector2(_rng.randf_range(-BRUSH, BRUSH), _rng.randf_range(-BRUSH, BRUSH)),
				_rng.randf_range(0.03, 0.07), 1.0])
	soap = max(soap - dist * 0.025, 0.0)
	if _bubbles.size() > 90:
		_bubbles = _bubbles.slice(_bubbles.size() - 90)
	_tex_dirty = true
	if grime_left() <= CLEAN_ENOUGH:
		stage = "rinse"
		_grime.fill(0.0)
		_grime_now = 0.0
	_refresh()


func _scrub_at(p: Vector2, amount: float) -> void:
	var cx := int((p.x + 1.0) * 0.5 * GRID)
	var cy := int((p.y + 1.0) * 0.5 * GRID)
	var cr := int(ceil(BRUSH * 0.5 * GRID)) + 1
	for y in range(max(cy - cr, 0), min(cy + cr + 1, GRID)):
		for x in range(max(cx - cr, 0), min(cx + cr + 1, GRID)):
			var d := _cell_pos(x, y).distance_to(p) / BRUSH
			if d < 1.0:
				var i := y * GRID + x
				var nv: float = max(_grime[i] - amount * (1.0 - d * 0.6), 0.0)
				_grime_now -= _grime[i] - nv
				_grime[i] = nv


# ------------------------------------------------------------------ input
func _gui_input(event: InputEvent) -> void:
	# Touch arrives as emulated mouse events (project setting), so mouse covers both.
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		_dragging = event.pressed and event.position.distance_to(_center) < _radius * 1.15
		_last = event.position
		_sponge = event.position if _dragging else Vector2(-1000, -1000)
		accept_event()
	elif event is InputEventMouseMotion and _dragging:
		scrub_stroke(_last, event.position)
		_last = event.position
		_sponge = event.position
		accept_event()


func _unhandled_key_input(event: InputEvent) -> void:
	if not (event is InputEventKey and event.pressed and not event.echo):
		return
	match event.physical_keycode:
		KEY_1, KEY_Q:
			pump_soap()
		KEY_2, KEY_SPACE:
			rinse()
		KEY_3:
			change_water()


# ------------------------------------------------------------------ loop
func _process(delta: float) -> void:
	if not playing:
		return
	time_left -= delta
	if _busy > 0.0:
		_busy -= delta
		if _busy <= 0.0:
			_busy_text = ""
	wet = max(wet - DRY_PER_SECOND * delta, 0.0)
	for b in _bubbles:
		b[2] -= delta * 0.35
	_bubbles = _bubbles.filter(func(b): return b[2] > 0.0)
	if stage == "away":
		_slide += delta * 3.0
		if _slide >= 1.0:
			_new_plate()
	if time_left <= 0.0:
		time_left = 0.0
		_finish()
	if _tex_dirty:
		_tex_dirty = false
		_update_texture()
	_refresh()
	queue_redraw()


func _refresh() -> void:
	_timer_label.text = "Time: %d" % int(ceil(time_left))
	_score_label.text = "Sparkling %d   Spotty %d" % [sparkling, spotty]
	_soap_btn.text = "SOAP\n%d pumps" % pumps_left if pumps_left > 0 else "SOAP\nrefill"
	_rinse_btn.text = "RINSE" if stage != "rinse" else "RINSE!\nto rack"
	_water_btn.text = "CHANGE WATER"
	_soap_btn.disabled = _busy > 0.0 or stage != "scrub"
	_rinse_btn.disabled = _busy > 0.0 or stage == "away"
	_water_btn.disabled = _busy > 0.0 or clarity > 0.95
	if _hint_timer > 0.0:
		return
	_hint.text = _hint_text()


var _hint_timer := 0.0


func _hint_flash(text: String) -> void:
	_hint.text = text
	_hint_timer = 1.0
	get_tree().create_timer(1.0).timeout.connect(func(): _hint_timer = 0.0)


func _hint_text() -> String:
	if _busy > 0.0:
		return _busy_text
	if stage == "rinse":
		if clarity < MURKY:
			return "Clean! But the water's murky. Change it, or rinse anyway for a spotty plate."
		return "Clean! RINSE it and send it to the rack."
	if wet < 0.2:
		return "RINSE to wet the plate first."
	if soap <= 0.02:
		return "Pump some SOAP on it." if pumps_left > 0 else "Out of soap. Tap SOAP to refill."
	return "Scrub! Drag back and forth over the grime."


# ------------------------------------------------------------------ drawing
func _draw() -> void:
	var view := size
	draw_rect(Rect2(Vector2.ZERO, view), Color(0.09, 0.1, 0.16, 0.94))
	# The sink: a basin of water whose color shows how murky it is
	var water := MURKY_WATER.lerp(CLEAR_WATER, clarity)
	var basin := Rect2(_center - Vector2(_radius * 1.35, _radius * 1.08), Vector2(_radius * 2.7, _radius * 2.16))
	draw_rect(basin.grow(14), Color("aab4c0"))
	draw_rect(basin, water.darkened(0.15))
	for i in 5:   # ripples
		var y := basin.position.y + basin.size.y * (0.15 + i * 0.18)
		draw_line(Vector2(basin.position.x + 20, y), Vector2(basin.end.x - 20, y), water.lightened(0.18), 3.0)
	# Clarity gauge under the sink
	var gauge := Rect2(basin.position + Vector2(0, basin.size.y + 26), Vector2(basin.size.x, 18))
	draw_rect(gauge, Color(1, 1, 1, 0.15))
	draw_rect(Rect2(gauge.position, Vector2(gauge.size.x * clarity, gauge.size.y)), water)
	draw_line(gauge.position + Vector2(gauge.size.x * MURKY, -4), gauge.position + Vector2(gauge.size.x * MURKY, 22), Color.WHITE, 2.0)
	draw_string(get_theme_default_font(), gauge.position + Vector2(0, 44), "Sink water (murky below the line)", HORIZONTAL_ALIGNMENT_LEFT, -1, 20)

	# The plate (slides off to the right when it's done)
	var c := _center + Vector2(_slide * size.x * 0.6, -sin(_slide * PI) * 40.0)
	draw_circle(c + Vector2(0, 10), _radius, Color(0, 0, 0, 0.25))
	draw_circle(c, _radius, PLATE_RIM)
	draw_circle(c, _radius * 0.78, PLATE)
	draw_arc(c, _radius * 0.78, 0, TAU, 64, Color("c9d0d8"), 3.0)
	if wet > 0.0:
		draw_circle(c, _radius, Color(0.55, 0.8, 1.0, 0.18 * wet))
		draw_arc(c, _radius * 0.62, -2.4, -1.6, 16, Color(1, 1, 1, 0.7 * wet), 6.0)
	draw_texture_rect(_tex, Rect2(c - Vector2(_radius, _radius), Vector2(_radius, _radius) * 2.0), false)
	for b in _bubbles:
		var bp: Vector2 = c + b[0] * _radius
		draw_circle(bp, b[1] * _radius, Color(1, 1, 1, 0.75 * b[2]))
		draw_arc(bp, b[1] * _radius, 0, TAU, 12, Color(0.7, 0.85, 1.0, 0.8 * b[2]), 2.0)
	if stage == "rinse":
		for i in 4:   # sparkles
			var a := Time.get_ticks_msec() / 400.0 + i * 1.7
			_star(c + Vector2.from_angle(a) * _radius * 0.5, 14.0 + 6.0 * sin(a * 2.0))

	# Soap meter on the plate's left
	var meter := Rect2(_soap_btn.position + Vector2(0, _soap_btn.size.y + 16), Vector2(_soap_btn.size.x, 16))
	draw_rect(meter, Color(1, 1, 1, 0.15))
	draw_rect(Rect2(meter.position, Vector2(meter.size.x * soap, meter.size.y)), Color("ff8fd0"))
	draw_string(get_theme_default_font(), meter.position + Vector2(0, 42), "Suds on plate", HORIZONTAL_ALIGNMENT_LEFT, -1, 20)

	# The sponge under your finger
	if _dragging:
		var r := Rect2(_sponge - Vector2(34, 22), Vector2(68, 44))
		draw_rect(r, Color("ffd166"))
		draw_rect(Rect2(r.position, Vector2(r.size.x, 12)), Color("3aa76d"))
		draw_rect(r, INK, false, 3.0)


func _star(p: Vector2, s: float) -> void:
	draw_line(p - Vector2(s, 0), p + Vector2(s, 0), Color.WHITE, 3.0)
	draw_line(p - Vector2(0, s), p + Vector2(0, s), Color.WHITE, 3.0)


func _finish() -> void:
	playing = false
	_soap_btn.hide()
	_rinse_btn.hide()
	_water_btn.hide()
	_hint.text = ""
	var done := _label(36, HORIZONTAL_ALIGNMENT_CENTER)
	done.text = "Shift done! %d sparkling, %d spotty." % [sparkling, spotty]
	done.position = Vector2(size.x * 0.15, size.y * 0.5 - 30)
	done.size = Vector2(size.x * 0.7, 60)
	queue_redraw()
	await get_tree().create_timer(1.6).timeout
	finished.emit(sparkling, spotty)
	queue_free()
