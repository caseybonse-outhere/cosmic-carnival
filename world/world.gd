extends Node3D
## The playable world. Loads one area at a time (downtown, or an interior),
## places the player and the NPCs who are scheduled there, and runs the day/night light.
## Later milestones swap this for district streaming across the whole town.

const PlayerScript := preload("res://player/player.gd")
const CameraRigScript := preload("res://player/camera_rig.gd")
const HudScene := preload("res://ui/hud.gd")

var current_area := ""
var area_root: Node3D
var player: CharacterBody3D
var camera_rig: Node3D
var hud: CanvasLayer
var sun: DirectionalLight3D
var env: Environment
var _changing := false


func _ready() -> void:
	_build_lighting()
	player = PlayerScript.new()
	player.name = "Player"
	add_child(player)
	camera_rig = CameraRigScript.new()
	camera_rig.name = "CameraRig"
	camera_rig.target = player
	add_child(camera_rig)
	player.camera_rig = camera_rig

	hud = HudScene.new()
	hud.name = "HUD"
	hud.world = self
	add_child(hud)
	hud.bind_player(player, camera_rig)

	var dm := Talk.dialogue_manager()
	if dm:
		dm.dialogue_started.connect(_on_dialogue_started)
		dm.dialogue_ended.connect(_on_dialogue_ended)
	Clock.day_ended.connect(_on_day_ended)

	go_to("home", "door", true)
	Clock.running = true


# ------------------------------------------------------------------ areas
func go_to(area_id: String, spawn_name: String, instant := false) -> void:
	if _changing:
		return
	_changing = true
	if not instant:
		await hud.fade_out()
	if area_root:
		area_root.queue_free()
		await get_tree().process_frame
	player.clear_nearby()
	area_root = Node3D.new()
	area_root.name = "Area_" + area_id
	add_child(area_root)
	current_area = area_id
	var spawns: Dictionary = Areas.build(area_id, area_root, self)
	_spawn_npcs(area_id)
	var spawn: Dictionary = spawns.get(spawn_name, spawns.get("start", spawns.values()[0]))
	player.global_position = spawn["pos"] + Vector3(0, 0.1, 0)
	player.velocity = Vector3.ZERO
	player.visual.rotation.y = spawn["yaw"]
	camera_rig.global_position = player.global_position
	camera_rig.set_indoors(is_indoors())
	if is_indoors():
		camera_rig.snap_behind()
	else:
		# Coming out of a door, look back at the player from the street.
		camera_rig.yaw = spawn["yaw"]
	_apply_light()
	_changing = false
	if not instant:
		await hud.fade_in()


func _spawn_npcs(area_id: String) -> void:
	for def in NPCData.all():
		var npc := NPC.new()
		npc.setup(def, area_id)
		npc.name = "NPC_" + def["id"]
		area_root.add_child(npc)


func is_indoors() -> bool:
	return current_area != "downtown"


# ------------------------------------------------------------------ helpers used by areas
func toast(text: String) -> void:
	hud.toast(text)


func talk(path: String, cue: String) -> void:
	Talk.start(path, cue)


func sleep() -> void:
	Clock.end_day()


# ------------------------------------------------------------------ day and night
func _build_lighting() -> void:
	env = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	sun = DirectionalLight3D.new()
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 60.0
	add_child(sun)


func _process(_delta: float) -> void:
	_apply_light()


func _apply_light() -> void:
	var day := Clock.daylight()
	var night_sky := Color("1b1440")
	var day_sky := Color("8ecae6")
	var dusk := Color("f4a261")
	var sky := night_sky.lerp(day_sky, day)
	var h := fmod(Clock.hour, 24.0)
	if (h > 17.5 and h < 21.0) or (h > 5.5 and h < 8.0):
		sky = sky.lerp(dusk, 0.35 * (1.0 - abs(day - 0.5) * 2.0))
	env.background_color = sky
	if is_indoors():
		env.ambient_light_color = Color("fff1dc")
		env.ambient_light_energy = 0.6
		sun.light_energy = 0.2
	else:
		env.ambient_light_color = Color("9fa8ff").lerp(Color("ffffff"), day)
		env.ambient_light_energy = lerp(0.25, 0.45, day)
		sun.light_energy = lerp(0.05, 0.75, day)
	sun.light_color = Color("ffd9b8").lerp(Color("fff7e8"), day)
	# The sun swings across the sky from 6 AM to 8 PM.
	var t: float = clamp((h - 6.0) / 14.0, 0.0, 1.0)
	sun.rotation_degrees = Vector3(-lerp(15.0, 165.0, t) if day > 0.0 else -60.0, -30.0, 0.0)


# ------------------------------------------------------------------ events
func _on_dialogue_started(_res) -> void:
	Clock.pause()
	player.can_move = false
	hud.set_controls_visible(false)


func _on_dialogue_ended(_res) -> void:
	Clock.resume()
	player.can_move = true
	hud.set_controls_visible(true)
	player.refresh_nearest()


func _on_day_ended(finished_day: int) -> void:
	player.can_move = false
	await hud.show_day_summary(finished_day)
	player.can_move = true
	if finished_day >= Clock.LAST_DAY:
		get_tree().change_scene_to_file("res://main.tscn")
		return
	go_to("home", "door")
