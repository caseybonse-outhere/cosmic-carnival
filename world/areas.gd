class_name Areas
extends RefCounted
## Gray-box layouts for every area in the first slice.
## Each build function fills `root` and returns spawn points: { name: {"pos": Vector3, "yaw": float} }.
## `world` is world.gd; doors call world.go_to(area_id, spawn_name).
##
## Downtown layout (meters, -Z is north):
##   Main street runs north-south along x = 0. Cross street along z = 0.
##   Bean There (west) and Suds (east) face each other at z = -8.
##   Wax & Bass hides behind Suds, down the alley at z = -24.
##   Home and three locked houses sit south at z = 16 and 28.
##   The Riverwalk runs along the south edge (z = 36 to 42), then the river.

const STREET := Color("8a8d91")
const SIDEWALK := Color("c9c4b8")
const GRASS := Color("6fbf5a")
const PATH := Color("e0c08f")
const WATER := Color("3a86c8")


static func build(area_id: String, root: Node3D, world) -> Dictionary:
	match area_id:
		"downtown":
			return downtown(root, world)
		"bean_there":
			return bean_there(root, world)
		"wax_and_bass":
			return wax_and_bass(root, world)
		"home":
			return home(root, world)
		"suds":
			return suds(root, world)
		"library":
			return library(root, world)
	push_error("Unknown area: " + area_id)
	return {}


static func _spawn(pos: Vector3, yaw: float) -> Dictionary:
	return {"pos": pos, "yaw": yaw}


# ------------------------------------------------------------------ doors
## kind: "open" (walk in), "locked" (nobody answers), "hours" (open only between hours).
static func door(root: Node3D, world, at: Vector3, kind: String, to_area: String = "", to_spawn: String = "",
		open_from: float = 0.0, open_to: float = 99.0, locked_text: String = "Locked. Nobody answers.") -> void:
	var is_open := func() -> bool:
		return kind == "open" or (kind == "hours" and Clock.is_between(open_from, open_to))
	Interactable.make(root, at + Vector3(0, 1.0, 0), 1.3,
		func() -> String: return "ENTER" if is_open.call() else "KNOCK",
		func() -> void:
			if is_open.call():
				world.go_to(to_area, to_spawn)
			elif kind == "hours":
				world.toast("Closed. Opens at %s." % Clock.time_text(open_from))
			else:
				world.toast(locked_text))


# ------------------------------------------------------------------ downtown
static func downtown(root: Node3D, world) -> Dictionary:
	# Ground, streets, sidewalks
	Blocks.ground(root, Vector2(80, 110), Vector3(0, 0, 0), GRASS)
	Blocks.decal(root, Vector2(8, 70), Vector3(0, 0, 0), STREET)
	Blocks.decal(root, Vector2(60, 7), Vector3(0, 0, 0), STREET)
	Blocks.decal(root, Vector2(2, 70), Vector3(-5, 0.005, 0), SIDEWALK)
	Blocks.decal(root, Vector2(2, 70), Vector3(5, 0.005, 0), SIDEWALK)
	Blocks.decal(root, Vector2(6, 2.5), Vector3(7, 0.005, -24), SIDEWALK)   # alley to Wax & Bass
	for z in [-30, -20, -10, 10, 20, 30]:
		Blocks.decal(root, Vector2(0.25, 2.5), Vector3(0, 0.01, z), Color("f2e8cf"))   # lane marks

	# Buildings
	var bean := Blocks.building(root, "BEAN THERE", Vector3(-11, 0, -8), Vector3(10, 5, 8),
		Color("f0dfb6"), Color("d0584a"), Color("ffd166"), "east")
	door(root, world, bean["outside"], "hours", "bean_there", "door", 6.5, 21.0)
	var suds := Blocks.building(root, "SUDS", Vector3(11, 0, -8), Vector3(10, 5, 8),
		Color("e3e9f0"), Color("3f72b0"), Color("9fd3ff"), "west")
	door(root, world, suds["outside"], "hours", "suds", "door", 7.0, 22.0)
	var wax := Blocks.building(root, "WAX & BASS", Vector3(13, 0, -24), Vector3(8, 4, 6),
		Color("3b2d52"), Color("7a48b0"), Color("ff4fd8"), "west")
	door(root, world, wax["outside"], "hours", "wax_and_bass", "door", 10.0, 24.0)
	var lib := Blocks.building(root, "LIBRARY", Vector3(-12, 0, -24), Vector3(10, 6, 8),
		Color("b7a99a"), Color("6b705c"), Color("ffffff"), "east")
	door(root, world, lib["outside"], "hours", "library", "door", 9.0, 18.0)

	var home_info := Blocks.building(root, "HOME", Vector3(-12, 0, 16), Vector3(8, 4, 6),
		Color("e9c46a"), Color("8d5a3b"), Color("ffffff"), "east")
	door(root, world, home_info["outside"], "open", "home", "door")
	for h in [[Vector3(-12, 0, 28), "east", Color("90be6d")], [Vector3(12, 0, 16), "west", Color("f4a261")], [Vector3(12, 0, 28), "west", Color("a8dadc")]]:
		var info := Blocks.building(root, "", h[0], Vector3(8, 4, 6), h[2], Color("6d4c41"), Color.WHITE, h[1])
		door(root, world, info["outside"], "locked")

	# Bus stop
	Blocks.box(root, Vector3(3, 0.15, 1.2), Vector3(5.5, 2.6, 6), Color("8899aa"), false)
	Blocks.box(root, Vector3(0.12, 2.6, 0.12), Vector3(4.2, 1.3, 6), Color("555555"))
	Blocks.label(root, "BUS STOP", Vector3(5.5, 3.2, 6), Color.WHITE, 48)
	Blocks.bench(root, Vector3(5.6, 0, 6.3), 180)
	Interactable.make(root, Vector3(5.5, 1, 5.2), 1.5,
		func() -> String: return "BUS",
		func() -> void: world.toast("The bus runs in a later update. For now, Wubbland is on foot."))

	# Carnival poster on the cross street (Day 1: the announcement)
	Blocks.box(root, Vector3(0.1, 2.0, 1.4), Vector3(-6.05, 1.6, 3.0), Color("ff4fd8"), false)
	Blocks.label(root, "COSMIC\nCARNIVAL", Vector3(-5.9, 2.1, 3.0), Color("3ef0ff"), 40)
	Interactable.make(root, Vector3(-5.2, 1, 3.0), 1.4,
		func() -> String: return "READ POSTER",
		func() -> void: world.talk("res://dialogue/town.dialogue", "poster"))

	# A dropped wallet on the sidewalk: return it or keep it (a karma moment)
	if not Story.flag("wallet_done"):
		var wallet := Blocks.box(root, Vector3(0.35, 0.08, 0.25), Vector3(-4.8, 0.05, 23.0), Color("3a2a1a"), false)
		var it := Interactable.make(root, Vector3(-4.8, 0.5, 23.0), 1.2,
			func() -> String: return "" if Story.flag("wallet_done") else "PICK UP WALLET",
			func() -> void: world.talk("res://dialogue/town.dialogue", "wallet"))
		Story.flag_set.connect(func(id):
			if id == "wallet_done" and is_instance_valid(wallet):
				wallet.queue_free()
				it.queue_free())

	# Trees and benches along the street
	for z in [-34, -16, 8, 22, 34]:
		Blocks.tree(root, Vector3(-7.5, 0, z))
		Blocks.tree(root, Vector3(7.5, 0, z + 4))

	# The Riverwalk and the river
	Blocks.decal(root, Vector2(70, 6), Vector3(0, 0.005, 39), PATH)
	Blocks.label(root, "RIVERWALK", Vector3(0, 3, 40.5), Color("ffffff"), 56)
	for x in [-24, -12, 12, 24]:
		Blocks.bench(root, Vector3(x, 0, 41.0), 180)
	Blocks.box(root, Vector3(70, 1.0, 0.25), Vector3(0, 0.5, 42.2), Color("6b4f3a"))   # railing
	Blocks.box(root, Vector3(80, 0.2, 14), Vector3(0, -0.4, 49.5), WATER, false)
	Blocks.wall(root, Vector3(80, 6, 1), Vector3(0, 3, 42.5))

	# Edges of the slice
	Blocks.wall(root, Vector3(80, 6, 1), Vector3(0, 3, -40))
	Blocks.wall(root, Vector3(1, 6, 90), Vector3(-30, 3, 0))
	Blocks.wall(root, Vector3(1, 6, 90), Vector3(30, 3, 0))
	Blocks.label(root, "The rest of Wubbland\ncomes in a later update", Vector3(0, 3, -38), Color("ffffff"), 48)

	return {
		"start": _spawn(home_info["outside"], home_info["yaw"]),
		"home": _spawn(home_info["outside"], home_info["yaw"]),
		"bean_there": _spawn(bean["outside"], bean["yaw"]),
		"wax_and_bass": _spawn(wax["outside"], wax["yaw"]),
		"suds": _spawn(suds["outside"], suds["yaw"]),
		"library": _spawn(lib["outside"], lib["yaw"]),
	}


# ------------------------------------------------------------------ interiors
## A simple room: floor, four walls with a gap for the door on the south side (+Z).
static func _room(root: Node3D, w: float, d: float, floor_color: Color, wall_color: Color) -> void:
	Blocks.ground(root, Vector2(w, d), Vector3.ZERO, floor_color)
	var h := 3.2
	Blocks.box(root, Vector3(w, h, 0.3), Vector3(0, h / 2, -d / 2), wall_color)
	Blocks.box(root, Vector3(0.3, h, d), Vector3(-w / 2, h / 2, 0), wall_color)
	Blocks.box(root, Vector3(0.3, h, d), Vector3(w / 2, h / 2, 0), wall_color)
	var side := (w - 1.6) / 2.0
	Blocks.box(root, Vector3(side, h, 0.3), Vector3(-w / 2 + side / 2, h / 2, d / 2), wall_color)
	Blocks.box(root, Vector3(side, h, 0.3), Vector3(w / 2 - side / 2, h / 2, d / 2), wall_color)
	Blocks.box(root, Vector3(1.6, 2.4, 0.1), Vector3(0, 1.2, d / 2 + 0.1), Color("5a3e2b"), false)
	Blocks.wall(root, Vector3(2, 3, 0.3), Vector3(0, 1.5, d / 2 + 0.6))


static func _exit_door(root: Node3D, world, d: float, to_spawn: String) -> void:
	Interactable.make(root, Vector3(0, 1, d / 2 - 0.4), 1.2,
		func() -> String: return "LEAVE",
		func() -> void: world.go_to("downtown", to_spawn))


static func bean_there(root: Node3D, world) -> Dictionary:
	_room(root, 14, 10, Color("a47551"), Color("f0dfb6"))
	_exit_door(root, world, 10, "bean_there")
	Blocks.box(root, Vector3(7, 1.1, 1.0), Vector3(0, 0.55, -2.2), Color("6f4e37"))   # counter
	Blocks.box(root, Vector3(2.0, 1.0, 1.0), Vector3(5, 0.5, -4.0), Color("b0c4de"))  # dish sink
	Blocks.label(root, "DISH STATION", Vector3(5, 1.9, -4.0), Color("ffffff"), 36)
	Interactable.make(root, Vector3(5, 1, -3.0), 1.3,
		func() -> String:
			if Routine.can_clock_in():
				return "START SHIFT"
			return "DISHES" if Story.role == "worker" else "",
		func() -> void:
			if Routine.can_clock_in():
				Routine.clock_in()
			else:
				world.toast(Routine.status_text()))
	for t in [Vector3(-4, 0, 2), Vector3(0, 0, 2.5), Vector3(4, 0, 2)]:
		Blocks.box(root, Vector3(1.4, 0.8, 1.4), t + Vector3(0, 0.4, 0), Color("deb887"))
	# Listening spot near Dee and Rook's table
	Interactable.make(root, Vector3(-2.6, 1, 0.6), 1.0,
		func() -> String:
			return "LISTEN" if Clock.is_between(7.0, 11.0) and Clock.day <= 3 and not Story.flag("heard_dee_rook") else "",
		func() -> void: world.talk("res://dialogue/overheard.dialogue", "dee_and_rook"))
	Blocks.label(root, "BEAN THERE", Vector3(0, 2.8, -4.8), Color("ffd166"), 56)
	return {"door": _spawn(Vector3(0, 0, 2.0), PI)}


static func wax_and_bass(root: Node3D, world) -> Dictionary:
	_room(root, 10, 8, Color("2b2d42"), Color("3b2d52"))
	_exit_door(root, world, 8, "wax_and_bass")
	Blocks.box(root, Vector3(4, 1.1, 0.8), Vector3(0, 0.55, -1.6), Color("1f1f1f"))   # counter
	for x in [-3.8, 3.8]:
		Blocks.box(root, Vector3(0.8, 1.4, 5), Vector3(x, 0.7, 0), Color("7a48b0"))    # record racks
	Blocks.box(root, Vector3(2.4, 1.6, 0.1), Vector3(0, 2.0, -3.8), Color("ff4fd8"), false)
	Blocks.label(root, "WAX & BASS", Vector3(0, 2.9, -3.7), Color("3ef0ff"), 56)
	return {"door": _spawn(Vector3(0, 0, 1.6), PI)}


static func home(root: Node3D, world) -> Dictionary:
	_room(root, 8, 6, Color("c9a37c"), Color("fefae0"))
	_exit_door(root, world, 6, "home")
	Blocks.box(root, Vector3(2.0, 0.5, 1.2), Vector3(-2.4, 0.25, -1.8), Color("457b9d"))   # bed
	Blocks.box(root, Vector3(0.6, 0.3, 1.2), Vector3(-3.1, 0.6, -1.8), Color("f1faee"), false)
	Interactable.make(root, Vector3(-2.4, 1, -1.0), 1.3,
		func() -> String: return "SLEEP",
		func() -> void:
			if Clock.hour >= 20.0:
				world.sleep()
			else:
				world.toast("Too early to sleep. You can go to bed after 8:00 PM."))
	Blocks.box(root, Vector3(1.2, 0.9, 0.6), Vector3(2.6, 0.45, -2.4), Color("8d5a3b"))    # dresser
	Blocks.label(root, "Moving fund jar", Vector3(2.6, 1.4, -2.4), Color("ffd166"), 32)
	return {"door": _spawn(Vector3(0, 0, 1.6), PI)}


static func suds(root: Node3D, world) -> Dictionary:
	_room(root, 12, 9, Color("d9e2ec"), Color("e3e9f0"))
	_exit_door(root, world, 9, "suds")
	# Washers down the left wall, dryers down the right
	for i in 4:
		var z := -3.2 + i * 1.6
		Blocks.box(root, Vector3(1.1, 1.1, 1.1), Vector3(-5.2, 0.55, z), Color("f8f9fa"))
		Blocks.box(root, Vector3(0.05, 0.6, 0.6), Vector3(-4.62, 0.65, z), Color("4a6fa5"), false)
		Blocks.box(root, Vector3(1.1, 1.1, 1.1), Vector3(5.2, 0.55, z), Color("cfd8e3"))
		Blocks.box(root, Vector3(0.05, 0.6, 0.6), Vector3(4.62, 0.65, z), Color("2b2d42"), false)
	Blocks.label(root, "WASH", Vector3(-5.2, 1.8, -0.8), Color("3f72b0"), 40)
	Blocks.label(root, "DRY", Vector3(5.2, 1.8, -0.8), Color("3f72b0"), 40)
	# Counter at the back, lost and found box on it
	Blocks.box(root, Vector3(4.0, 1.1, 0.9), Vector3(0, 0.55, -3.4), Color("3f72b0"))
	Blocks.box(root, Vector3(0.9, 0.5, 0.6), Vector3(1.4, 1.35, -3.4), Color("c8a165"))
	Blocks.label(root, "LOST & FOUND", Vector3(1.4, 1.95, -3.3), Color("ffd166"), 28)
	Interactable.make(root, Vector3(1.4, 1.0, -2.6), 1.0,
		func() -> String: return "LOST & FOUND",
		func() -> void: world.talk("res://dialogue/suds.dialogue", "lost_found"))
	# Folding table in the middle
	Blocks.box(root, Vector3(2.6, 0.9, 1.2), Vector3(0, 0.45, 0.6), Color("d8c3a5"))
	for i in 3:
		Blocks.box(root, Vector3(0.5, 0.12 + i * 0.06, 0.4), Vector3(-0.8 + i * 0.8, 0.96, 0.6), [Color("ff8fab"), Color("7ee8fa"), Color("b6ff4f")][i], false)
	Interactable.make(root, Vector3(0, 1.0, 1.4), 1.0,
		func() -> String:
			if not Story.flag("gus_hired"):
				return ""
			return "FOLD LAUNDRY" if Jobs.can_work("folding") else "",
		func() -> void: Jobs.request("folding"))
	Blocks.label(root, "SUDS", Vector3(0, 2.8, -4.3), Color("3f72b0"), 56)
	return {"door": _spawn(Vector3(0, 0, 3.1), PI)}


static func library(root: Node3D, world) -> Dictionary:
	_room(root, 14, 10, Color("8d6e63"), Color("d7ccc8"))
	_exit_door(root, world, 10, "library")
	# Shelves along the back and in two rows
	for x in [-4.5, -1.5, 1.5, 4.5]:
		Blocks.box(root, Vector3(2.4, 2.4, 0.5), Vector3(x, 1.2, -4.5), Color("6b4f3a"))
	for z in [-2.0, 0.2]:
		Blocks.box(root, Vector3(0.5, 1.8, 2.6), Vector3(-5.0, 0.9, z), Color("6b4f3a"))
		Blocks.box(root, Vector3(0.5, 1.8, 2.6), Vector3(5.0, 0.9, z), Color("6b4f3a"))
	# Front desk, returns cart and the public computer
	Blocks.box(root, Vector3(3.2, 1.1, 0.9), Vector3(-1.0, 0.55, -0.6), Color("a1887f"))
	Blocks.box(root, Vector3(1.0, 0.9, 0.6), Vector3(2.4, 0.45, -0.4), Color("90a4ae"))
	Blocks.label(root, "RETURNS", Vector3(2.4, 1.4, -0.4), Color("ffffff"), 28)
	Interactable.make(root, Vector3(2.4, 1.0, 0.4), 1.0,
		func() -> String:
			if not Story.flag("iris_hired"):
				return ""
			return "SHELVE BOOKS" if Jobs.can_work("shelving") else "",
		func() -> void: Jobs.request("shelving"))
	Blocks.box(root, Vector3(1.2, 0.8, 0.8), Vector3(3.6, 0.4, 2.4), Color("a1887f"))
	Blocks.box(root, Vector3(0.7, 0.5, 0.1), Vector3(3.6, 1.1, 2.2), Color("2b2d42"))
	Blocks.box(root, Vector3(0.6, 0.4, 0.02), Vector3(3.6, 1.1, 2.26), Color("7ee8fa"), false)
	Interactable.make(root, Vector3(3.6, 1.0, 3.0), 1.0,
		func() -> String: return "USE COMPUTER",
		func() -> void: world.talk("res://dialogue/library.dialogue", "computer"))
	Blocks.label(root, "WUBBLAND PUBLIC LIBRARY", Vector3(0, 2.9, -4.2), Color("fff3b0"), 44)
	return {"door": _spawn(Vector3(0, 0, 3.6), PI)}
