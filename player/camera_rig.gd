extends Node3D
## Chase camera. Sits behind the player and swings back behind them while they move,
## unless the player has just turned it by hand (drag on the right side of the screen,
## or hold the right mouse button on PC).

@export var distance := 5.5
@export var height := 1.6
@export var min_pitch := -55.0
@export var max_pitch := 10.0
@export var follow_delay := 1.2       # seconds after a manual look before auto-follow
@export var follow_speed := 2.5

var target: Node3D
var yaw := 0.0           # radians, 0 = camera behind a player facing +Z... see _ready
var pitch := deg_to_rad(-22.0)
var camera: Camera3D
var arm: SpringArm3D
var _since_manual_look := 99.0


func _ready() -> void:
	arm = SpringArm3D.new()
	arm.spring_length = distance
	arm.margin = 0.2
	arm.position.y = height
	var shape := SphereShape3D.new()
	shape.radius = 0.25
	arm.shape = shape
	arm.collision_mask = 1       # only the world blocks the camera, not people
	add_child(arm)
	camera = Camera3D.new()
	camera.fov = 65.0
	camera.current = true
	arm.add_child(camera)


## Feed look input in pixels (from touch drag or mouse motion).
func look(delta_pixels: Vector2) -> void:
	yaw -= delta_pixels.x * 0.006
	pitch = clamp(pitch - delta_pixels.y * 0.004, deg_to_rad(min_pitch), deg_to_rad(max_pitch))
	_since_manual_look = 0.0


## Indoors the camera sits closer and looks down more, so walls don't block it.
func set_indoors(on: bool) -> void:
	arm.spring_length = 3.2 if on else distance
	pitch = deg_to_rad(-42.0 if on else -22.0)


func snap_behind() -> void:
	if target and target.has_method("facing_yaw"):
		yaw = target.facing_yaw() + PI


func _physics_process(delta: float) -> void:
	if target == null:
		return
	global_position = global_position.lerp(target.global_position, clamp(12.0 * delta, 0.0, 1.0))
	_since_manual_look += delta
	if _since_manual_look > follow_delay and target.has_method("is_moving") and target.is_moving():
		var behind: float = target.facing_yaw() + PI
		yaw = lerp_angle(yaw, behind, follow_speed * delta)
	# The arm points backwards from the player; the camera looks along -Z of the rig.
	rotation = Vector3(0.0, yaw, 0.0)
	arm.rotation = Vector3(pitch, 0.0, 0.0)
