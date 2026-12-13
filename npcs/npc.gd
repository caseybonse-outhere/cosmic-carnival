class_name NPC
extends CharacterBody3D
## A townsperson who follows a daily schedule.
## schedule entries: { "from": hour, "to": hour, "area": "downtown", "spot": Vector3 }
## Days can be limited with "days": [1, 2]. Outside every entry, the NPC is somewhere
## off-screen and doesn't appear.

var id := ""
var display_name := ""
var look: Dictionary = {}
var dialogue_path := ""
var start_cue := ""
var schedule: Array = []
var area_id := ""            # the area currently loaded by the world
var walk_speed := 2.2
var is_animal := false
var prompt_text := "TALK"

var _target := Vector3.ZERO
var _active_entry: Dictionary = {}
var _visual: Node3D
var _label: Label3D
var _interact: Interactable
var _talking := false


func setup(def: Dictionary, current_area: String) -> void:
	id = def["id"]
	display_name = def.get("name", id)
	look = def.get("look", {})
	dialogue_path = def.get("dialogue", "")
	start_cue = def.get("cue", id + "_start")
	schedule = def.get("schedule", [])
	is_animal = def.get("animal", false)
	prompt_text = def.get("prompt", "TALK")
	area_id = current_area


func _ready() -> void:
	add_to_group("npc")
	collision_layer = 1 << 1     # layer 2: characters
	collision_mask = 1           # collide with the world only
	var shape := CollisionShape3D.new()
	shape.name = "Shape"
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.3 if not is_animal else 0.2
	capsule.height = 1.7 if not is_animal else 0.5
	shape.shape = capsule
	shape.position.y = capsule.height / 2.0
	add_child(shape)
	if is_animal:
		_visual = CharacterLook.build_cat(look.get("body", Color("e0a050")))
	else:
		_visual = CharacterLook.build_person(look)
	add_child(_visual)
	_label = Blocks.label(self, display_name, Vector3(0, 2.15 if not is_animal else 0.9, 0), Color.WHITE, 40)
	_interact = Interactable.make(self, Vector3(0, 0.9, 0), 1.6, _prompt, _on_use)
	Clock.hour_changed.connect(func(_h): refresh(false))
	refresh(true)


func _prompt() -> String:
	if not visible or _talking:
		return ""
	return "%s: %s" % [prompt_text, display_name]


func _on_use() -> void:
	var player := get_tree().get_first_node_in_group("player") as Node3D
	if player:
		var to := player.global_position - global_position
		_visual.rotation.y = atan2(to.x, to.z)
	if Talk.start(dialogue_path, start_cue):
		_talking = true
		var dm := Talk.dialogue_manager()
		if dm and not dm.dialogue_ended.is_connected(_on_dialogue_ended):
			dm.dialogue_ended.connect(_on_dialogue_ended, CONNECT_ONE_SHOT)


func _on_dialogue_ended(_res) -> void:
	_talking = false


func current_entry() -> Dictionary:
	for e in schedule:
		if e.has("days") and not (Clock.day in e["days"]):
			continue
		if Clock.hour >= e["from"] and Clock.hour < e["to"]:
			return e
	return {}


## Show, hide or start walking, based on the schedule. `snap` teleports to the spot.
func refresh(snap: bool) -> void:
	var e := current_entry()
	var here: bool = not e.is_empty() and e["area"] == area_id
	if here != visible:
		visible = here
		_interact.monitorable = here
		$Shape.set_deferred("disabled", not here)
		if here:
			snap = true
	if not here:
		_active_entry = {}
		return
	if e != _active_entry:
		_active_entry = e
		_target = e["spot"]
		if snap:
			global_position = _target


func _physics_process(delta: float) -> void:
	if not visible or _talking:
		velocity = Vector3.ZERO
		return
	var to := _target - global_position
	to.y = 0.0
	if to.length() < 0.15:
		velocity = Vector3.ZERO
		return
	var dir := to.normalized()
	velocity = dir * walk_speed
	_visual.rotation.y = lerp_angle(_visual.rotation.y, atan2(dir.x, dir.z), 8.0 * delta)
	move_and_slide()
