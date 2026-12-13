extends CanvasLayer
## On-screen controls and info: cash, the phone (the only clock), the touch joystick,
## the action button, messages, the dishes mini game, the end-of-day screen, and a
## debug overlay (F3) that shows karma and story flags for testing.

const JoystickScript := preload("res://ui/joystick.gd")
const DishesScript := preload("res://minigames/dishes.gd")

var world
var player
var camera_rig
var root: Control
var cash_label: Label
var action_button: Button
var run_button: Button
var phone_button: Button
var phone_panel: PanelContainer
var phone_label: Label
var joystick: Control
var toast_box: VBoxContainer
var fade: ColorRect
var debug_label: Label
var _look_index := -1
var _pending_shift := false
var _in_dialogue := false
var _touch_ui := false


func _ready() -> void:
	add_to_group("hud")
	layer = 10
	_touch_ui = DisplayServer.is_touchscreen_available() or OS.has_feature("mobile") or OS.has_feature("web_ios") or OS.has_feature("web_android")
	root = Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	cash_label = _label(26)
	cash_label.position = Vector2(24, 20)
	root.add_child(cash_label)

	joystick = JoystickScript.new()
	joystick.anchor_left = 0.0
	joystick.anchor_right = 0.42
	joystick.anchor_top = 0.35
	joystick.anchor_bottom = 1.0
	joystick.visible = _touch_ui
	root.add_child(joystick)

	action_button = _button("", 26)
	action_button.anchor_left = 1.0
	action_button.anchor_right = 1.0
	action_button.anchor_top = 1.0
	action_button.anchor_bottom = 1.0
	action_button.offset_left = -330
	action_button.offset_right = -30
	action_button.offset_top = -140
	action_button.offset_bottom = -40
	action_button.pressed.connect(_on_action)
	action_button.hide()
	root.add_child(action_button)

	run_button = _button("RUN", 20)
	run_button.toggle_mode = true
	run_button.anchor_left = 1.0
	run_button.anchor_right = 1.0
	run_button.anchor_top = 1.0
	run_button.anchor_bottom = 1.0
	run_button.offset_left = -150
	run_button.offset_right = -30
	run_button.offset_top = -230
	run_button.offset_bottom = -160
	run_button.visible = _touch_ui
	root.add_child(run_button)

	phone_button = _button("PHONE", 20)
	phone_button.anchor_left = 1.0
	phone_button.anchor_right = 1.0
	phone_button.offset_left = -150
	phone_button.offset_right = -24
	phone_button.offset_top = 20
	phone_button.offset_bottom = 76
	phone_button.pressed.connect(toggle_phone)
	root.add_child(phone_button)

	phone_panel = PanelContainer.new()
	phone_panel.anchor_left = 1.0
	phone_panel.anchor_right = 1.0
	phone_panel.offset_left = -420
	phone_panel.offset_right = -24
	phone_panel.offset_top = 84
	phone_panel.offset_bottom = 460
	var ps := StyleBoxFlat.new()
	ps.bg_color = Color(0.07, 0.07, 0.12, 0.94)
	ps.set_corner_radius_all(18)
	ps.set_content_margin_all(18)
	ps.border_color = Color("3ef0ff")
	ps.set_border_width_all(2)
	phone_panel.add_theme_stylebox_override("panel", ps)
	var pv := VBoxContainer.new()
	pv.add_theme_constant_override("separation", 10)
	phone_panel.add_child(pv)
	phone_label = _label(20)
	phone_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	pv.add_child(phone_label)
	var alarm_btn := _button("Set alarm for next shift", 18)
	alarm_btn.pressed.connect(_on_alarm_for_shift)
	pv.add_child(alarm_btn)
	var clear_btn := _button("Clear alarms", 18)
	clear_btn.pressed.connect(func(): Clock.alarms.clear(); _refresh_phone())
	pv.add_child(clear_btn)
	phone_panel.hide()
	root.add_child(phone_panel)

	toast_box = VBoxContainer.new()
	toast_box.set_anchors_preset(Control.PRESET_CENTER_TOP)
	toast_box.offset_left = -360
	toast_box.offset_right = 360
	toast_box.offset_top = 90
	toast_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	toast_box.alignment = BoxContainer.ALIGNMENT_BEGIN
	root.add_child(toast_box)

	debug_label = _label(16)
	debug_label.position = Vector2(24, 70)
	debug_label.hide()
	root.add_child(debug_label)

	fade = ColorRect.new()
	fade.color = Color(0, 0, 0, 0)
	fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(fade)

	Money.cash_changed.connect(_on_cash_changed)
	Clock.alarm_rang.connect(func(label): toast("Alarm: " + label, Color("ffd166")))
	Clock.alarms_full.connect(func(_h, _l): toast("Your phone holds 3 alarms. Clear one first."))
	Routine.shift_started.connect(_on_shift_started)
	Jobs.job_requested.connect(func(_id): _maybe_start_job())
	Jobs.job_finished.connect(func(id, items, pay): toast("%s: %d done, earned $%d." % [Jobs.JOBS[id]["name"], items, pay], Color("b6ff4f")))
	Routine.shift_missed.connect(func(s, misses): toast("You missed the %s. (%d of %d misses)" % [s["name"].to_lower(), misses, Routine.MISSES_TO_BE_FIRED], Color("ff6b6b")))
	Routine.fired.connect(func(): toast("Marta has let you go. The moving fund will grow slower now.", Color("ff6b6b")))
	Story.hale_answer_recorded.connect(_on_hale_answer)
	Karma.karma_changed.connect(_on_karma_changed)
	var dm := Talk.dialogue_manager()
	if dm:
		dm.dialogue_started.connect(func(_r): _in_dialogue = true)
		dm.dialogue_ended.connect(func(_r): _in_dialogue = false; _maybe_start_dishes(); _maybe_start_job())
	_on_cash_changed(Money.cash, 0, "")


func bind_player(p, rig) -> void:
	player = p
	camera_rig = rig
	player.nearest_interactable_changed.connect(_on_nearest_changed)
	joystick.changed.connect(func(v, r): player.joystick_vector = v; player.joystick_running = r or run_button.button_pressed)
	run_button.toggled.connect(func(on): player.joystick_running = on)


# ------------------------------------------------------------------ building blocks
func _label(size: int) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_constant_override("outline_size", 8)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


func _button(text: String, size: int) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", size)
	return b


# ------------------------------------------------------------------ input
func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("interact"):
		_on_action()
	elif event.is_action_pressed("phone"):
		toggle_phone()
	elif event.is_action_pressed("debug_overlay"):
		debug_label.visible = not debug_label.visible
	elif event.is_action_pressed("debug_skip_hour") and OS.is_debug_build():
		Clock.advance(1.0)
		toast("Debug: skipped ahead to " + Clock.time_text())
	# Look around: drag on the right side of the screen, or hold the right mouse button.
	elif event is InputEventScreenTouch:
		if event.pressed and _look_index == -1 and event.position.x > root.size.x * 0.42:
			_look_index = event.index
		elif not event.pressed and event.index == _look_index:
			_look_index = -1
	elif event is InputEventScreenDrag and event.index == _look_index:
		if camera_rig and player.can_move:
			camera_rig.look(event.relative)
	elif event is InputEventMouseMotion and event.device != InputEvent.DEVICE_ID_EMULATION:
		if event.button_mask & MOUSE_BUTTON_MASK_RIGHT and camera_rig:
			camera_rig.look(event.relative)


func _on_action() -> void:
	if not player or not player.can_move:
		return
	var target = player.nearest_interactable()
	if target and target.is_available():
		phone_panel.hide()
		target.use()


func _on_nearest_changed(target) -> void:
	if target and target.is_available():
		action_button.text = target.prompt() + ("" if _touch_ui else "  [E]")
		action_button.show()
	else:
		action_button.hide()


func set_controls_visible(on: bool) -> void:
	joystick.visible = on and _touch_ui
	run_button.visible = on and _touch_ui
	phone_button.visible = on
	if not on:
		action_button.hide()
		phone_panel.hide()
		joystick.reset()


# ------------------------------------------------------------------ phone
func toggle_phone() -> void:
	phone_panel.visible = not phone_panel.visible
	_refresh_phone()


func _refresh_phone() -> void:
	var t := "%s\n%s\n\nCash: $%d\n" % [Clock.time_text(), Clock.weekday_text(), Money.cash]
	t += "Carnival ticket: %s\n" % ("yes!" if Story.has_ticket else "not yet ($%d)" % Money.TICKET_PRICE)
	var status := Routine.status_text()
	if status != "":
		t += "\n" + status + "\n"
	t += "\nAlarms (%d/%d):" % [Clock.alarms.size(), Clock.MAX_ALARMS]
	if Clock.alarms.is_empty():
		t += "\n  none"
	for a in Clock.alarms:
		t += "\n  %s  %s" % [Clock.time_text(a["hour"]), a["label"]]
	phone_label.text = t


func _on_alarm_for_shift() -> void:
	var s := Routine.next_shift()
	if s.is_empty():
		toast("No more shifts today.")
		return
	var at: float = s["start"] - 0.5
	if at <= Clock.hour:
		toast("Too late for an alarm. Clock in by %s!" % Clock.time_text(s["clock_in_by"]))
		return
	if Clock.add_alarm(at, s["name"]):
		toast("Alarm set for %s." % Clock.time_text(at))
	_refresh_phone()


# ------------------------------------------------------------------ messages
func toast(text: String, color: Color = Color.WHITE) -> void:
	var l := _label(24)
	l.text = text
	l.modulate = color
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(720, 0)
	toast_box.add_child(l)
	while toast_box.get_child_count() > 4:
		toast_box.get_child(0).queue_free()
		toast_box.remove_child(toast_box.get_child(0))
	var tw := create_tween()
	tw.tween_interval(3.0)
	tw.tween_property(l, "modulate:a", 0.0, 0.6)
	tw.tween_callback(l.queue_free)


func _on_cash_changed(cash: int, change: int, reason: String) -> void:
	cash_label.text = "$%d" % cash
	if change > 0:
		toast("+$%d  %s" % [change, reason], Color("90ee90"))
	elif change < 0:
		toast("-$%d  %s" % [-change, reason], Color("ffb4a2"))


func _on_karma_changed(value: int, change: int, reason: String) -> void:
	# Karma is hidden from the player. Shown only with the debug overlay on.
	if debug_label.visible:
		toast("Karma %+d (%s) = %d" % [change, reason, value], Color("c77dff"))


func _on_hale_answer(kind: String) -> void:
	if debug_label.visible:
		toast("Hale answer: " + kind, Color("c77dff"))


func _process(_delta: float) -> void:
	if phone_panel.visible:
		_refresh_phone()
	if debug_label.visible:
		var t := "DEBUG (F3)  %s  %s\n" % [Clock.weekday_text(), Clock.time_text()]
		t += "Karma: %d (%s)\n" % [Karma.value, Karma.label()]
		t += "Hale: lied=%s tipped_off=%s answers=%s deal_possible=%s\n" % [Story.hale_lied, Story.hale_tipped_off, Story.hale_answers, Story.can_offer_security_deal()]
		t += "Trust: %s\n" % [Story.trust]
		t += "Shifts: worked=%d missed=%d fired=%s\n" % [Routine.shifts_worked, Routine.misses, Routine.is_fired]
		t += "Flags: %s\n" % [", ".join(Story.flags.keys())]
		t += "F4 = skip 1 hour"
		debug_label.text = t
	if player and action_button.visible:
		var target = player.nearest_interactable()
		if target == null or not target.is_available():
			action_button.hide()


# ------------------------------------------------------------------ dishes
func _on_shift_started(_s: Dictionary) -> void:
	_pending_shift = true
	_maybe_start_dishes()


func _maybe_start_dishes() -> void:
	if not _pending_shift or _in_dialogue:
		return
	_pending_shift = false
	await get_tree().process_frame   # let the world finish closing the conversation first
	Clock.pause()
	player.can_move = false
	set_controls_visible(false)
	var game := DishesScript.new()
	game.shift_name = Routine.current_shift.get("name", "Shift")
	root.add_child(game)
	var result: Array = await game.finished
	Clock.resume()
	player.can_move = true
	set_controls_visible(true)
	Routine.finish_shift(result[0], result[1])


# ------------------------------------------------------------------ side jobs
func _maybe_start_job() -> void:
	if Jobs.pending == "" or _in_dialogue or _pending_shift:
		return
	var id := Jobs.pending
	Jobs.pending = ""
	await get_tree().process_frame   # let the world finish closing the conversation first
	Clock.pause()
	player.can_move = false
	set_controls_visible(false)
	var game: Control = load(Jobs.JOBS[id]["script"]).new()
	game.shift_name = Jobs.JOBS[id]["name"]
	root.add_child(game)
	var result: Array = await game.finished
	Clock.resume()
	player.can_move = true
	set_controls_visible(true)
	Jobs.finish(id, result[0])


# ------------------------------------------------------------------ screens
func fade_out() -> void:
	var tw := create_tween()
	tw.tween_property(fade, "color:a", 1.0, 0.25)
	await tw.finished


func fade_in() -> void:
	var tw := create_tween()
	tw.tween_property(fade, "color:a", 0.0, 0.3)
	await tw.finished


func show_day_summary(finished_day: int) -> void:
	Clock.pause()
	set_controls_visible(false)
	var panel := PanelContainer.new()
	panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	var s := StyleBoxFlat.new()
	s.bg_color = Color(0.05, 0.04, 0.12, 0.97)
	panel.add_theme_stylebox_override("panel", s)
	var box := VBoxContainer.new()
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 18)
	panel.add_child(box)
	var title := _label(44)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.text = "Day %d is over" % finished_day
	box.add_child(title)
	var body := _label(24)
	body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var left := Clock.CARNIVAL_DAY - finished_day
	var lines := "Cash: $%d\nCarnival ticket: %s\n" % [Money.cash, "yes" if Story.has_ticket else "not yet"]
	if left > 0:
		lines += "%d days until the Cosmic Carnival." % left
	elif finished_day >= Clock.LAST_DAY:
		lines += "That's the end of the story, for now."
	lines += "\n\nThe game saves when the next day starts."
	body.text = lines
	box.add_child(body)
	var next := _button("Next day" if finished_day < Clock.LAST_DAY else "Back to the title", 28)
	next.custom_minimum_size = Vector2(320, 80)
	next.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.add_child(next)
	root.add_child(panel)
	await next.pressed
	panel.queue_free()
	Clock.resume()
	set_controls_visible(true)
