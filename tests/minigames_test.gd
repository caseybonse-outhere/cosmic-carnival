extends SceneTree
## Plays each mini game with a scripted player.
##   godot --headless --script res://tests/minigames_test.gd

func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var game: Control = load("res://minigames/dishes.gd").new()
	root.add_child(game)
	game.size = Vector2(1280, 720)
	game._layout()
	await process_frame
	game.set_process(false)   # drive time by hand
	var r: float = game._radius
	var c: Vector2 = game._center
	var ok := true
	# Scrubbing a dry, soapless plate barely works
	var before: float = game.grime_left()
	_zigzag(game, c, r, 60)
	var dry_progress: float = before - game.grime_left()
	print("dry, no soap: removed %.0f%% in 60 frames" % (dry_progress * 100))
	game._new_plate()
	var frames_total := 0
	var pumps_total := 0
	for plate in 6:
		game.rinse()
		var frames := 0
		while game.stage == "scrub" and frames < 2000:
			if game.soap <= 0.02:
				game.pump_soap()
				pumps_total += 1
				if game._busy > 0.0:
					frames += int(game._busy * 60)
					game._busy = 0.0
			if game.wet < 0.2:
				game.rinse()
			_zigzag(game, c, r, 1, frames)
			game.wet = max(game.wet - game.DRY_PER_SECOND / 60.0, 0.0)
			frames += 1
		frames_total += frames
		print("plate %d: %d frames (%.1f s), clarity %.2f" % [plate + 1, frames, frames / 60.0, game.clarity])
		if game.stage != "rinse":
			ok = false
		game.rinse()
		game._new_plate()
	print("sparkling %d spotty %d, pumps used %d, avg %.1f s per plate" % [game.sparkling, game.spotty, pumps_total, frames_total / 6.0 / 60.0])
	ok = ok and dry_progress < 0.2 and game.sparkling + game.spotty == 6
	print("dishes: ", "ok" if ok else "FAIL")
	game.queue_free()

	# Folding: right swipes fold, a wrong one rumples the shirt
	var fold: Control = load("res://minigames/folding.gd").new()
	root.add_child(fold)
	await process_frame
	var wrong := "up" if fold.folds[0] != "up" else "down"
	var f_ok: bool = not fold.fold(wrong) and fold._stun > 0.0
	fold._stun = 0.0
	for i in 3:
		fold.fold(fold.folds[0])
	f_ok = f_ok and fold.shirts == 1
	print("folding: ", "ok" if f_ok else "FAIL")
	fold.queue_free()

	# Shelving: the right shelf takes the book, the wrong one doesn't
	var shelf: Control = load("res://minigames/shelving.gd").new()
	root.add_child(shelf)
	await process_frame
	var s_ok := true
	var names := ["Achebe", "Gaiman", "Le Guin", "Pratchett", "Zafon"]
	for a in names:
		shelf.author = a
		s_ok = s_ok and shelf.correct_shelf() == names.find(a)
	shelf.author = "Orwell"
	s_ok = s_ok and not shelf.shelve(0)
	shelf._stun = 0.0
	s_ok = s_ok and shelf.shelve(2) and shelf.books == 1
	# Drag the top book from the stack and drop it on its section
	var target: int = shelf.correct_shelf()
	var press := InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_LEFT
	press.pressed = true
	press.position = shelf._stack_top_rect().get_center()
	shelf._gui_input(press)
	var move := InputEventMouseMotion.new()
	move.position = shelf._section_rect(target).get_center()
	shelf._gui_input(move)
	var release := InputEventMouseButton.new()
	release.button_index = MOUSE_BUTTON_LEFT
	release.pressed = false
	release.position = move.position
	shelf._gui_input(release)
	s_ok = s_ok and shelf.books == 2
	var on_shelf: Array = shelf.shelf_books[target].map(func(b): return b[0])
	var sorted := on_shelf.duplicate()
	sorted.sort()
	s_ok = s_ok and on_shelf == sorted
	print("shelving: ", "ok" if s_ok else "FAIL")

	ok = ok and f_ok and s_ok
	print("MINIGAMES TEST ", "PASSED" if ok else "FAILED")
	quit(0 if ok else 1)


## One sweep frame: the sponge moves ~0.1 plate radii per frame in a zigzag over the whole plate.
func _zigzag(game, c: Vector2, r: float, n: int, t0: int = 0) -> void:
	for i in n:
		var t := float(t0 + i)
		var a := Vector2(sin(t * 0.23) * 0.8, sin(t * 0.037) * 0.8) * r + c
		var b := Vector2(sin((t + 1) * 0.23) * 0.8, sin((t + 1) * 0.037) * 0.8) * r + c
		game.scrub_stroke(a, b)
