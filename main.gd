extends Control
## Title screen: Continue, New Game, Quit.
## The character creator and role choice arrive in milestone 3. This slice plays the restaurant worker.

const WORLD_SCRIPT := preload("res://world/world.gd")


func _ready() -> void:
	Clock.running = false
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var bg := ColorRect.new()
	bg.color = Color("1b1440")
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var box := VBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_CENTER)
	box.offset_left = -260
	box.offset_right = 260
	box.offset_top = -230
	box.offset_bottom = 230
	box.add_theme_constant_override("separation", 16)
	add_child(box)
	var title := Label.new()
	title.text = "COSMIC CARNIVAL"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 56)
	title.add_theme_color_override("font_color", Color("3ef0ff"))
	box.add_child(title)
	var sub := Label.new()
	sub.text = "First playable slice: one day as the restaurant worker"
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.add_theme_font_size_override("font_size", 20)
	sub.add_theme_color_override("font_color", Color("ff4fd8"))
	box.add_child(sub)
	if SaveGame.has_save():
		box.add_child(_button("Continue", _on_continue))
	box.add_child(_button("New game", _on_new_game))
	if not OS.has_feature("web") and not OS.has_feature("mobile"):
		box.add_child(_button("Quit", func(): get_tree().quit()))
	var help := Label.new()
	help.text = "PC: WASD to move, Shift to run, hold right mouse to look, E to use, P for phone, F3 debug.\nPhone: left side to move, right side to look."
	help.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	help.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	help.add_theme_font_size_override("font_size", 16)
	box.add_child(help)
	if Talk.dialogue_manager() == null:
		var warn := Label.new()
		warn.text = "Dialogue Manager plugin not found. Conversations won't work until it's installed (see README)."
		warn.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		warn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		warn.add_theme_color_override("font_color", Color("ff6b6b"))
		box.add_child(warn)


func _button(text: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(0, 72)
	b.add_theme_font_size_override("font_size", 28)
	b.pressed.connect(cb)
	return b


func _on_continue() -> void:
	if SaveGame.load_game():
		_start_world()


func _on_new_game() -> void:
	SaveGame.new_game("worker", "Sam")
	_start_world()


func _start_world() -> void:
	var world := Node3D.new()
	world.set_script(WORLD_SCRIPT)
	world.name = "World"
	var tree := get_tree()
	tree.root.add_child(world)
	tree.current_scene = world
	queue_free()
