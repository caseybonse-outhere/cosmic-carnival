class_name Interactable
extends Area3D
## Something the player can use: a person, a door, an animal, a job station.
## The owner sets `prompt_func` (returns the button text, or "" when not usable)
## and `action` (what happens when the player uses it).

var prompt_func: Callable
var action: Callable


static func make(parent: Node3D, pos: Vector3, radius: float, prompt: Callable, on_use: Callable) -> Interactable:
	var it := Interactable.new()
	it.position = pos
	it.prompt_func = prompt
	it.action = on_use
	var shape := CollisionShape3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = radius
	shape.shape = sphere
	it.add_child(shape)
	parent.add_child(it)
	return it


func _ready() -> void:
	add_to_group("interactable")
	collision_layer = 1 << 3     # layer 4
	collision_mask = 0
	monitorable = true
	monitoring = false


func prompt() -> String:
	return prompt_func.call() if prompt_func.is_valid() else ""


func is_available() -> bool:
	return prompt() != ""


func use() -> void:
	if action.is_valid():
		action.call()
