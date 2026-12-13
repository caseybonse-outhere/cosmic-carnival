extends SceneTree
## Takes screenshots of the slice for checking the look. Needs a display (not --headless).
##   godot --rendering-driver opengl3 --script res://tests/screenshot.gd -- <output folder>

func _initialize() -> void:
	_run.call_deferred()


func _shot(name: String) -> void:
	for i in 12:
		await process_frame
	var out: String = OS.get_cmdline_user_args()[0] if OS.get_cmdline_user_args().size() > 0 else "user://"
	root.get_viewport().get_texture().get_image().save_png(out.path_join(name + ".png"))
	print("saved ", name)


func _run() -> void:
	root.get_node("SaveGame").new_game("worker", "Test")
	var world := Node3D.new()
	world.set_script(load("res://world/world.gd"))
	root.add_child(world)
	await process_frame
	await _shot("1_home")
	world._changing = false
	await world.go_to("downtown", "start", true)
	await _shot("2_downtown_morning")
	world.camera_rig.yaw += PI
	await _shot("3_downtown_other_way")
	world._changing = false
	await world.go_to("bean_there", "door", true)
	await _shot("4_bean_there")
	root.get_node("Clock").skip_to(20.5)
	world._changing = false
	await world.go_to("downtown", "bean_there", true)
	await _shot("5_downtown_evening")
	root.get_node("Clock").skip_to(9.0)
	world.hud.toggle_phone()
	await _shot("6_phone")
	quit()
