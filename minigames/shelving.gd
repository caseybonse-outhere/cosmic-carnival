extends Control
## Shelving mini game at the library. A returned book shows its author's last name.
## Tap the shelf whose letter range holds that name. Wrong shelf: the book comes back
## and you lose a moment. Emits finished(books, 0).

signal finished(items: int, unused: int)

const ROUND_SECONDS := 35.0
const SHELVES := [["A", "E"], ["F", "J"], ["K", "O"], ["P", "T"], ["U", "Z"]]
const AUTHORS := ["Achebe", "Baldwin", "Butler", "Calvino", "Dickinson", "Eliot", "Faulkner", "Gaiman",
	"Hurston", "Ishiguro", "Jemisin", "Kerouac", "Le Guin", "Morrison", "Neruda", "Orwell", "Plath",
	"Pratchett", "Rowling", "Sendak", "Tolkien", "Updike", "Vonnegut", "Walker", "Woolf", "Yeats", "Zafón",
	"Angelou", "Bradbury", "Garcia", "Kafka", "Shelley"]
const COLORS := [Color("e76f51"), Color("2a9d8f"), Color("e9c46a"), Color("8a5cf6"), Color("3a86ff")]
const INK := Color("1c1626")

var shift_name := "Shelving at the library"
var books := 0
var time_left := ROUND_SECONDS
var playing := false
var author := ""
var book_color := Color.WHITE
var _stun := 0.0
var _rng := RandomNumberGenerator.new()
var _info: Label
var _book_label: Label
var _buttons: Array[Button] = []


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_rng.randomize()
	_info = Label.new()
	_info.add_theme_font_size_override("font_size", 28)
	_info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(_info)
	_book_label = Label.new()
	_book_label.add_theme_font_size_override("font_size", 40)
	_book_label.add_theme_color_override("font_color", INK)
	_book_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_book_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	add_child(_book_label)
	for i in SHELVES.size():
		var b := Button.new()
		b.focus_mode = Control.FOCUS_NONE
		b.text = "%s - %s" % SHELVES[i]
		b.add_theme_font_size_override("font_size", 30)
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color("6b4f3a")
		sb.set_corner_radius_all(10)
		sb.set_border_width_all(4)
		sb.border_color = INK
		for st in ["normal", "hover", "pressed"]:
			b.add_theme_stylebox_override(st, sb)
		b.pressed.connect(shelve.bind(i))
		add_child(b)
		_buttons.append(b)
	_new_book()
	playing = true


func _new_book() -> void:
	var last := author
	while author == last:
		author = AUTHORS[_rng.randi() % AUTHORS.size()]
	book_color = COLORS[_rng.randi() % COLORS.size()]


## The shelf index (0-4) that holds the current book.
func correct_shelf() -> int:
	var letter := author.substr(0, 1).to_upper()
	for i in SHELVES.size():
		if letter >= SHELVES[i][0] and letter <= SHELVES[i][1]:
			return i
	return SHELVES.size() - 1


func shelve(i: int) -> bool:
	if not playing or _stun > 0.0:
		return false
	if i == correct_shelf():
		books += 1
		_new_book()
		return true
	_stun = 0.8
	return false


func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		var k: int = event.physical_keycode - KEY_1
		if k >= 0 and k < SHELVES.size():
			shelve(k)


func _process(delta: float) -> void:
	if not playing:
		return
	time_left -= delta
	_stun = max(_stun - delta, 0.0)
	if time_left <= 0.0:
		time_left = 0.0
		_finish()
	var w := size.x
	_info.text = "%s    Time: %d    Shelved: %d" % [shift_name, int(ceil(time_left)), books]
	_info.position = Vector2(0, 20)
	_info.size = Vector2(w, 40)
	var book := Rect2(Vector2(w / 2.0 - 170, size.y * 0.2), Vector2(340, 150))
	_book_label.position = book.position
	_book_label.size = book.size
	_book_label.text = "Wrong shelf!" if _stun > 0.0 else author
	var bw := (w - 80.0) / SHELVES.size()
	for i in _buttons.size():
		_buttons[i].position = Vector2(40 + i * bw + 8, size.y * 0.6)
		_buttons[i].size = Vector2(bw - 16, size.y * 0.3)
	queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.09, 0.1, 0.16, 0.94))
	var book := Rect2(Vector2(size.x / 2.0 - 170, size.y * 0.2), Vector2(340, 150))
	draw_rect(book, Color("ff6b6b") if _stun > 0.0 else book_color.lightened(0.35))
	draw_rect(Rect2(book.position, Vector2(26, book.size.y)), book_color.darkened(0.2))
	draw_rect(book, INK, false, 4.0)
	draw_string(get_theme_default_font(), Vector2(0, book.end.y + 40), "Tap the shelf for this author's last name (or press 1 to 5)", HORIZONTAL_ALIGNMENT_CENTER, size.x, 22)


func _finish() -> void:
	playing = false
	for b in _buttons:
		b.hide()
	_book_label.text = "%d books shelved." % books
	await get_tree().create_timer(1.4).timeout
	finished.emit(books, 0)
	queue_free()
