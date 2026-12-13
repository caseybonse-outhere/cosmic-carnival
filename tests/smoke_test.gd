extends SceneTree
## Headless smoke test. Run from the project folder:
##   godot --headless --script res://tests/smoke_test.gd
## Builds the world, walks through the areas, works a shift, and saves and loads.

var failures := 0


func check(ok: bool, what: String) -> void:
	if ok:
		print("  ok   ", what)
	else:
		failures += 1
		printerr("  FAIL ", what)


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var Clock = root.get_node("Clock")
	var Money = root.get_node("Money")
	var Karma = root.get_node("Karma")
	var Story = root.get_node("Story")
	var Routine = root.get_node("Routine")
	var SaveGame = root.get_node("SaveGame")

	print("Clock")
	SaveGame.new_game("worker", "Test")
	check(Clock.day == 1 and is_equal_approx(Clock.hour, 7.0), "new game starts Day 1 at 7:00 AM")
	check(Clock.time_text(19.5) == "7:30 PM", "time text 7:30 PM")
	check(Clock.time_text(24.25) == "12:15 AM", "time text past midnight")

	print("World")
	var world := Node3D.new()
	world.set_script(load("res://world/world.gd"))
	root.add_child(world)
	await process_frame
	await process_frame
	check(world.current_area == "home", "player wakes up at home")
	check(world.player != null and world.camera_rig != null, "player and chase camera exist")
	for area in ["downtown", "bean_there", "wax_and_bass", "suds", "library", "home"]:
		world._changing = false
		await world.go_to(area, "door", true)
		await process_frame
		check(world.current_area == area, "area loads: " + area)
	await world.go_to("downtown", "start", true)
	await physics_frame
	await physics_frame
	var npcs := get_nodes_in_group("npc").filter(func(n): return n.visible)
	var names := npcs.map(func(n): return n.id)
	print("     visible downtown at 7 AM: ", names)
	check("biscuit" in names and not ("gus" in names), "Biscuit is downtown at 7 AM, Gus is at work")
	check(not ("juno" in names), "Juno isn't out yet")

	print("Player movement")
	var start: Vector3 = world.player.global_position
	world.player.joystick_vector = Vector2(0, -1)
	for i in 30:
		await physics_frame
	world.player.joystick_vector = Vector2.ZERO
	check(world.player.global_position.distance_to(start) > 1.0, "joystick moves the player")

	print("Shift")
	check(Routine.can_clock_in(), "can clock in for breakfast at 7 AM")
	var cash_before: int = Money.cash
	Routine.clock_in()
	Routine.finish_shift(6, 2)
	check(Money.cash > cash_before, "shift pays (cash %d -> %d)" % [cash_before, Money.cash])
	check(is_equal_approx(Clock.hour, 10.0), "clock jumps to the end of the shift")
	check(Routine.today["breakfast"] == "worked", "breakfast marked worked")

	check(Money.cash - cash_before == Money.MIN_WAGE * 3 + 7, "tips: $1 per sparkling plate, 50 cents per spotty one")

	print("Side jobs")
	var Jobs = root.get_node("Jobs")
	check(Jobs.can_work("folding"), "folding is available")
	var hour_before: float = Clock.hour
	var cash_mid: int = Money.cash
	var paid: int = Jobs.finish("folding", 9)
	check(paid == 13 and Money.cash == cash_mid + 13, "a basket of 9 shirts pays $13")
	check(is_equal_approx(Clock.hour, hour_before + 1.0), "a basket takes an hour")
	Jobs.finish("folding", 1)
	Jobs.finish("folding", 1)
	check(not Jobs.can_work("folding"), "three baskets a day, then Gus is out of work")
	check(Jobs.can_work("shelving"), "shelving is still available")

	print("NPCs in the new buildings")
	await world.go_to("suds", "door", true)
	await physics_frame
	var in_suds := get_nodes_in_group("npc").filter(func(n): return n.visible).map(func(n): return n.id)
	check("gus" in in_suds, "Gus works at Suds %s" % [in_suds])
	await world.go_to("library", "door", true)
	await physics_frame
	var in_lib := get_nodes_in_group("npc").filter(func(n): return n.visible).map(func(n): return n.id)
	check("iris" in in_lib, "Iris works at the library %s" % [in_lib])
	await world.go_to("downtown", "library", true)
	await physics_frame
	var outside := get_nodes_in_group("npc").filter(func(n): return n.visible).map(func(n): return n.id)
	check("pip" in outside, "Pip waits at the bus stop on Day 1 %s" % [outside])

	print("Missed shift")
	Clock.skip_to(18.5)
	check(Routine.today["dinner"] == "missed" and Routine.misses == 1, "skipping dinner counts as a miss")

	print("Karma and Hale")
	Karma.change(5, "test")
	check(Karma.value == 5, "karma goes up")
	Story.record_hale_answer("omission")
	check(not Story.hale_lied, "omission is not a lie")
	Story.record_hale_answer("lie")
	check(Story.hale_lied and not Story.can_offer_security_deal(), "a direct lie locks the security deal")

	print("Alarms")
	Clock.alarms.clear()
	check(Clock.add_alarm(19.0, "a") and Clock.add_alarm(19.5, "b") and Clock.add_alarm(20.0, "c"), "three alarms fit")
	check(not Clock.add_alarm(20.5, "d"), "a fourth alarm is refused")

	print("End of day and save")
	Clock.skip_to(21.0)
	Clock.end_day()
	await process_frame
	check(Clock.day == 2 and is_equal_approx(Clock.hour, 7.0), "next day starts at 7:00 AM")
	check(SaveGame.has_save(), "game saved at the start of Day 2")
	var saved_cash: int = Money.cash
	Money.earn(100, "test")
	check(SaveGame.load_game() and Money.cash == saved_cash, "loading restores the saved cash")
	SaveGame.delete_save()

	print("")
	if failures == 0:
		print("ALL CHECKS PASSED")
	else:
		printerr("%d CHECK(S) FAILED" % failures)
	quit(failures)
