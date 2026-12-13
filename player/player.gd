extends CharacterBody3D
## The player. Moves relative to the camera, like a GTA-style chase cam.
## Input comes from the touch joystick (set by the HUD) or WASD / arrow keys. Shift runs.

signal nearest_interactable_changed(target)

@export var walk_speed := 4.0
@export var run_speed := 7.0
@export var turn_speed := 12.0

var camera_rig: Node3D            # set by the world; gives the camera's yaw
var joystick_vector := Vector2.ZERO   # set by the HUD's touch joystick
var joystick_running := false
var can_move := true
var gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")
var visual: Node3D
var _nearby: Array = []
var _nearest = null


func _ready() -> void:
	add_to_group("player")
	collision_layer = 1 << 1     # layer 2: characters (the camera arm ignores it)
	collision_mask = 1           # collide with the world
	var shape := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.35
	capsule.height = 1.7
	shape.shape = capsule
	shape.position.y = 0.85
	add_child(shape)
	visual = CharacterLook.build_player()
	add_child(visual)

	# Finds things the player can use (people, doors, animals, job stations).
	var sensor := Area3D.new()
	sensor.name = "InteractSensor"
	sensor.collision_layer = 0
	sensor.collision_mask = 1 << 3          # layer 4: interactables
	var s_shape := CollisionShape3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = 2.2
	s_shape.shape = sphere
	s_shape.position.y = 0.9
	sensor.add_child(s_shape)
	add_child(sensor)
	sensor.area_entered.connect(func(a): if a.is_in_group("interactable"): _nearby.append(a))
	sensor.area_exited.connect(func(a): _nearby.erase(a))


func input_vector() -> Vector2:
	var keys := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	if keys != Vector2.ZERO:
		return keys
	return joystick_vector.limit_length(1.0)


func is_running() -> bool:
	return Input.is_action_pressed("run") or joystick_running


func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= gravity * delta
	else:
		velocity.y = 0.0

	var input := input_vector() if can_move else Vector2.ZERO
	var yaw: float = camera_rig.yaw if camera_rig else 0.0
	# Forward on the stick = away from the camera.
	var dir := Vector3(input.x, 0.0, input.y).rotated(Vector3.UP, yaw)
	var speed := run_speed if is_running() else walk_speed
	velocity.x = dir.x * speed
	velocity.z = dir.z * speed
	if dir.length() > 0.05:
		var target := atan2(dir.x, dir.z)
		visual.rotation.y = lerp_angle(visual.rotation.y, target, turn_speed * delta)
	move_and_slide()
	_update_nearest()


func is_moving() -> bool:
	return Vector2(velocity.x, velocity.z).length() > 0.3


func facing_yaw() -> float:
	return visual.rotation.y


func _update_nearest() -> void:
	var best = null
	var best_d := INF
	for a in _nearby:
		if not is_instance_valid(a) or not a.is_available():
			continue
		var d := global_position.distance_to(a.global_position)
		if d < best_d:
			best_d = d
			best = a
	if best != _nearest:
		_nearest = best
		nearest_interactable_changed.emit(_nearest)


func nearest_interactable():
	return _nearest


func refresh_nearest() -> void:
	_nearest = null
	_update_nearest()
	nearest_interactable_changed.emit(_nearest)


func clear_nearby() -> void:
	_nearby.clear()
	_nearest = null
	nearest_interactable_changed.emit(null)
