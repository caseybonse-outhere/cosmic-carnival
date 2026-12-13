extends Control
## Shelving mini game at the library.
## Returned books wait in a stack on the cart. Drag the top book up to the bookcase and
## drop it on the section whose letters hold the author's last name. It slides into place
## in alphabetical order. Wrong section: the book flies back to the stack and you lose a moment.
## PC shortcut: keys 1 to 5 put the top book on that section.
## Emits finished(books, 0).

signal finished(items: int, unused: int)

const ROUND_SECONDS := 40.0
const SHELVES := [["A", "E"], ["F", "J"], ["K", "O"], ["P", "T"], ["U", "Z"]]
const AUTHORS := ["Achebe", "Baldwin", "Butler", "Calvino", "Dickinson", "Eliot", "Faulkner", "Gaiman",
	"Hurston", "Ishiguro", "Jemisin", "Kerouac", "Le Guin", "Morrison", "Neruda", "Orwell", "Plath",
	"Pratchett", "Rowling", "Sendak", "Tolkien", "Updike", "Vonnegut", "Walker", "Woolf", "Yeats", "Zafon",
	"Angelou", "Bradbury", "Garcia", "Kafka", "Shelley", "Ellison", "Hughes", "Lorde", "Murakami", "Nabokov",
	"Steinbeck", "Twain", "Wilde", "Austen", "Carver", "Fitzgerald", "Joyce", "King", "Poe", "Salinger"]
const COLORS := [Color("e76f51"), Color("2a9d8f"), Color("e9c46a"), Color("8a5cf6"), Color("3a86ff"), Color("ff8fab")]
const INK := Color("1c1626")
const WOOD := Color("6b4f3a")
const MAX_ON_SHELF := 9

var shift_name := "Shelving at the library"
var books := 0
var time_left := ROUND_SECONDS
var playing := false
var author := ""                     # the book on top of the stack
var book_color := Color.WHITE
var stack: Array = []                # upcoming books under the top one: [author, color]
var shelf_books: Array = []          # per section: Array of [author, color], kept in order

var _stun := 0.0
var _dragging := false
var _drag_pos := Vector2.ZERO
var _grab_offset := Vector2.ZERO
var _fly_back := 0.0                 # animation when a book bounces back
var _flash := -1                     # section that just took a book
var _flash_t := 0.0
var _rng := RandomNumberGenerator.new()
var _info: Label
var _hint: Label


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_rng.randomize()
	_info = _label(28)
	_hint = _label(22)
	_hint.add_theme_color_override("font_color", Color("ffe08a"))
	# A few books already on every shelf, in order
	for i in SHELVES.size():
		var row: Array = []
		var pool := AUTHORS.filter(func(a): return _section_of(a) == i)
		pool.shuffle()
		for a in pool.slice(0, 3):
			row.append([a, COLORS[_rng.randi() % COLORS.size()]])
		row.sort_custom(func(x, y): return x[0] < y[0])
		shelf_books.append(row)
	for i in 4:
		stack.append(_random_book())
	_new_book()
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


func _random_book() -> Array:
	return [AUTHORS[_rng.randi() % AUTHORS.size()], COLORS[_rng.randi() % COLORS.size()]]


func _new_book() -> void:
	var next: Array = stack.pop_front()
	if next[0] == author:
		next = _random_book()
	author = next[0]
	book_color = next[1]
	stack.append(_random_book())


func _section_of(name: String) -> int:
	var letter := name.substr(0, 1).to_upper()
	for i in SHELVES.size():
		if letter >= SHELVES[i][0] and letter <= SHELVES[i][1]:
			return i
	return SHELVES.size() - 1


## The section (0-4) that holds the book on top of the stack.
func correct_shelf() -> int:
	return _section_of(author)


## Put the top book on section i. Returns true if it was the right one.
func shelve(i: int) -> bool:
	if not playing or _stun > 0.0:
		return false
	if i == correct_shelf():
		var row: Array = shelf_books[i]
		row.append([author, book_color])
		row.sort_custom(func(x, y): return x[0] < y[0])
		if row.size() > MAX_ON_SHELF:
			row.remove_at(0 if _rng.randf() < 0.5 else row.size() - 1)   # someone checks one out
		books += 1
		_flash = i
		_flash_t = 0.5
		_new_book()
		return true
	_stun = 0.8
	_fly_back = 1.0
	return false


# ------------------------------------------------------------------ layout
func _case_rect() -> Rect2:
	return Rect2(Vector2(size.x * 0.06, 110), Vector2(size.x * 0.88, size.y * 0.42))


func _section_rect(i: int) -> Rect2:
	var c := _case_rect()
	var w := c.size.x / SHELVES.size()
	return Rect2(c.position + Vector2(i * w, 0), Vector2(w, c.size.y))


func _book_size() -> Vector2:
	return Vector2(min(size.x * 0.22, 260.0), min(size.y * 0.13, 96.0))


func _stack_top_rect() -> Rect2:
	var bs := _book_size()
	var base := Vector2(size.x / 2.0 - bs.x / 2.0, size.y - 70 - bs.y)
	return Rect2(base - Vector2(0, stack.size() * 18), bs)


# ------------------------------------------------------------------ input
func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			var top := _stack_top_rect()
			if playing and _stun <= 0.0 and top.grow(20).has_point(event.position):
				_dragging = true
				_grab_offset = event.position - top.position
				_drag_pos = event.position
		elif _dragging:
			_dragging = false
			for i in SHELVES.size():
				if _section_rect(i).grow(10).has_point(event.position):
					shelve(i)
					break
		accept_event()
	elif event is InputEventMouseMotion and _dragging:
		_drag_pos = event.position
		accept_event()


func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		var k: int = event.physical_keycode - KEY_1
		if k >= 0 and k < SHELVES.size():
			shelve(k)


# ------------------------------------------------------------------ loop
func _process(delta: float) -> void:
	if not playing:
		return
	time_left -= delta
	_stun = max(_stun - delta, 0.0)
	_fly_back = max(_fly_back - delta * 3.0, 0.0)
	_flash_t = max(_flash_t - delta, 0.0)
	if time_left <= 0.0:
		time_left = 0.0
		_finish()
	_info.text = "%s    Time: %d    Shelved: %d" % [shift_name, int(ceil(time_left)), books]
	_info.position = Vector2(0, 18)
	_info.size = Vector2(size.x, 40)
	if _stun > 0.0:
		_hint.text = "Wrong section! %s goes under %s - %s." % [author, SHELVES[correct_shelf()][0], SHELVES[correct_shelf()][1]]
	elif _dragging:
		_hint.text = "Drop it on the section with the author's first letter."
	else:
		_hint.text = "Drag the top book from the cart to the right shelf. Sorted by author's last name."
	_hint.position = Vector2(0, 60)
	_hint.size = Vector2(size.x, 36)
	queue_redraw()


# ------------------------------------------------------------------ drawing
func _draw() -> void:
	var font := get_theme_default_font()
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.09, 0.1, 0.16, 0.94))
	# Bookcase
	var case := _case_rect()
	draw_rect(case.grow(12), WOOD.darkened(0.3))
	var hover := -1
	if _dragging:
		for i in SHELVES.size():
			if _section_rect(i).grow(10).has_point(_drag_pos):
				hover = i
	for i in SHELVES.size():
		var r := _section_rect(i).grow(-6)
		var bg := Color("3b2a20")
		if i == hover:
			bg = Color("5a4630")
		if i == _flash and _flash_t > 0.0:
			bg = bg.lerp(Color("b6ff4f"), _flash_t)
		draw_rect(r, bg)
		# Section sign
		var sign := Rect2(r.position + Vector2(r.size.x * 0.2, 8), Vector2(r.size.x * 0.6, 40))
		draw_rect(sign, Color("f4ead5"))
		draw_rect(sign, INK, false, 3.0)
		draw_string(font, sign.position + Vector2(0, 30), "%s - %s" % SHELVES[i], HORIZONTAL_ALIGNMENT_CENTER, sign.size.x, 26, INK)
		# Shelf board and the spines on it, in order
		var board_y := r.end.y - 14
		draw_rect(Rect2(Vector2(r.position.x, board_y), Vector2(r.size.x, 14)), WOOD)
		var row: Array = shelf_books[i]
		var spine_w := (r.size.x - 16) / MAX_ON_SHELF
		var spine_h := r.size.y - 80
		for j in row.size():
			var h := spine_h * (0.78 + 0.22 * float((row[j][0].length() * 7) % 10) / 10.0)
			var sp := Rect2(Vector2(r.position.x + 8 + j * spine_w, board_y - h), Vector2(spine_w - 3, h))
			draw_rect(sp, row[j][1])
			draw_rect(sp, INK, false, 2.0)
			draw_string(font, sp.position + Vector2(0, 22), row[j][0].substr(0, 1), HORIZONTAL_ALIGNMENT_CENTER, sp.size.x, 18, INK)

	# Cart with the stack of returns
	var bs := _book_size()
	var cart := Rect2(Vector2(size.x / 2.0 - bs.x * 0.75, size.y - 66), Vector2(bs.x * 1.5, 22))
	draw_rect(cart, Color("90a4ae"))
	draw_circle(cart.position + Vector2(24, 34), 12, INK)
	draw_circle(cart.end + Vector2(-24, 12), 12, INK)
	draw_string(font, cart.position + Vector2(cart.size.x + 16, 18), "RETURNS", HORIZONTAL_ALIGNMENT_LEFT, -1, 20)
	var base := Vector2(size.x / 2.0 - bs.x / 2.0, size.y - 70 - bs.y)
	for k in stack.size():
		var under := Rect2(base - Vector2(-4 * (k % 2), k * 18), bs)
		_book(under, stack[stack.size() - 1 - k][1], "")
	# The top book: on the stack, in your hand, or bouncing back
	var top := _stack_top_rect()
	if _dragging:
		top.position = _drag_pos - _grab_offset
		top = top.grow(6)
	elif _fly_back > 0.0:
		top.position += Vector2(sin(_fly_back * 20.0) * 14.0 * _fly_back, -_fly_back * 60.0)
	_book(top, Color("ff6b6b") if _stun > 0.0 else book_color, author)


func _book(r: Rect2, color: Color, title: String) -> void:
	draw_rect(Rect2(r.position + Vector2(6, 6), r.size), Color(0, 0, 0, 0.3))
	draw_rect(r, color.lightened(0.3))
	draw_rect(Rect2(r.position, Vector2(18, r.size.y)), color.darkened(0.15))
	draw_rect(r, INK, false, 3.0)
	if title != "":
		draw_string(get_theme_default_font(), r.position + Vector2(18, r.size.y / 2.0 + 13), title,
			HORIZONTAL_ALIGNMENT_CENTER, r.size.x - 18, 36, INK)


func _finish() -> void:
	playing = false
	_dragging = false
	_hint.text = ""
	_info.text = "Cart done! %d books shelved." % books
	await get_tree().create_timer(1.4).timeout
	finished.emit(books, 0)
	queue_free()
