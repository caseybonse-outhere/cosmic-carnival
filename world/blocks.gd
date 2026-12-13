class_name Blocks
extends RefCounted
## Gray-box building kit. Every shape is cel shaded (see Toon) so the gray-box
## already reads like the final style. Real low-poly models replace these later.


static func box(parent: Node3D, size: Vector3, pos: Vector3, color: Color, solid := true) -> Node3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = Toon.mat(color)
	if not solid:
		mi.position = pos
		parent.add_child(mi)
		return mi
	var body := StaticBody3D.new()
	body.position = pos
	var shape := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = size
	shape.shape = b
	body.add_child(shape)
	body.add_child(mi)
	parent.add_child(body)
	return body


## An invisible wall.
static func wall(parent: Node3D, size: Vector3, pos: Vector3) -> void:
	var body := StaticBody3D.new()
	body.position = pos
	var shape := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = size
	shape.shape = b
	body.add_child(shape)
	parent.add_child(body)


## Flat ground or path (no collision unless solid).
static func ground(parent: Node3D, size: Vector2, pos: Vector3, color: Color) -> void:
	box(parent, Vector3(size.x, 1.0, size.y), pos + Vector3(0, -0.5, 0), color, true)


static func decal(parent: Node3D, size: Vector2, pos: Vector3, color: Color) -> void:
	box(parent, Vector3(size.x, 0.02, size.y), pos + Vector3(0, 0.01, 0), color, false)


static func label(parent: Node3D, text: String, pos: Vector3, color: Color = Color.WHITE, size := 64) -> Label3D:
	var l := Label3D.new()
	l.text = text
	l.modulate = color
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.font_size = size
	l.outline_size = 12
	l.pixel_size = 0.01
	l.position = pos
	parent.add_child(l)
	return l


## A building with a roof, a sign, and a door on one face.
## face: "east" (+X), "west" (-X), "north" (-Z) or "south" (+Z).
## Returns the world position just outside the door, for spawning and door triggers.
static func building(parent: Node3D, title: String, center: Vector3, size: Vector3,
		wall_color: Color, roof_color: Color, sign_color: Color, face: String) -> Dictionary:
	box(parent, size, center + Vector3(0, size.y / 2.0, 0), wall_color)
	box(parent, Vector3(size.x + 0.6, 0.5, size.z + 0.6), center + Vector3(0, size.y + 0.25, 0), roof_color, false)
	var normal := Vector3.ZERO
	match face:
		"east": normal = Vector3.RIGHT
		"west": normal = Vector3.LEFT
		"north": normal = Vector3.FORWARD
		_: normal = Vector3.BACK
	var half := Vector3(size.x / 2.0, 0, size.z / 2.0)
	var door_center := center + Vector3(normal.x * half.x, 0, normal.z * half.z)
	# Door slab, slightly proud of the wall
	var door_size := Vector3(0.1, 2.2, 1.4) if normal.x != 0.0 else Vector3(1.4, 2.2, 0.1)
	box(parent, door_size, door_center + normal * 0.05 + Vector3(0, 1.1, 0), Color("5a3e2b"), false)
	if title != "":
		label(parent, title, door_center + normal * 0.3 + Vector3(0, size.y + 0.2, 0), sign_color, 72)
	var outside := door_center + normal * 1.4
	return {"outside": outside, "normal": normal, "yaw": atan2(normal.x, normal.z)}


static func tree(parent: Node3D, pos: Vector3) -> void:
	box(parent, Vector3(0.4, 2.0, 0.4), pos + Vector3(0, 1.0, 0), Color("6b4f3a"))
	var mi := MeshInstance3D.new()
	var cone := CylinderMesh.new()
	cone.top_radius = 0.0
	cone.bottom_radius = 1.4
	cone.height = 3.0
	cone.radial_segments = 7
	mi.mesh = cone
	mi.material_override = Toon.mat(Color("4f9d4a"))
	mi.position = pos + Vector3(0, 3.4, 0)
	parent.add_child(mi)


static func bench(parent: Node3D, pos: Vector3, yaw_deg := 0.0) -> void:
	var b := Node3D.new()
	b.position = pos
	b.rotation_degrees.y = yaw_deg
	parent.add_child(b)
	box(b, Vector3(2.0, 0.15, 0.6), Vector3(0, 0.5, 0), Color("a0522d"))
	box(b, Vector3(2.0, 0.6, 0.12), Vector3(0, 0.85, -0.28), Color("a0522d"), false)
