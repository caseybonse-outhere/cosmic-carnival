class_name CharacterLook
extends RefCounted
## Builds simple low-poly people and animals out of primitive shapes.
## Placeholder until the real character creator and models arrive.
## The front of every model faces +Z.


static func _part(parent: Node3D, mesh: PrimitiveMesh, color: Color, pos: Vector3, size: Vector3) -> MeshInstance3D:
	if mesh is BoxMesh:
		(mesh as BoxMesh).size = size
	elif mesh is SphereMesh:
		(mesh as SphereMesh).radius = size.x / 2.0
		(mesh as SphereMesh).height = size.y
		(mesh as SphereMesh).radial_segments = 10
		(mesh as SphereMesh).rings = 6
	elif mesh is CapsuleMesh:
		(mesh as CapsuleMesh).radius = size.x / 2.0
		(mesh as CapsuleMesh).height = size.y
		(mesh as CapsuleMesh).radial_segments = 10
		(mesh as CapsuleMesh).rings = 4
	elif mesh is CylinderMesh:
		(mesh as CylinderMesh).top_radius = size.x / 2.0
		(mesh as CylinderMesh).bottom_radius = size.x / 2.0
		(mesh as CylinderMesh).height = size.y
		(mesh as CylinderMesh).radial_segments = 10
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = Toon.mat(color)
	mi.position = pos
	parent.add_child(mi)
	return mi


## A person: body, head, hair, legs. `look` keys: body, skin, hair, legs, hair_long.
static func build_person(look: Dictionary) -> Node3D:
	var root := Node3D.new()
	root.name = "Visual"
	var body: Color = look.get("body", Color("2ec4b6"))
	var skin: Color = look.get("skin", Color("c68642"))
	var hair: Color = look.get("hair", Color("3b2a20"))
	var legs: Color = look.get("legs", Color("2b2d42"))
	_part(root, CylinderMesh.new(), legs, Vector3(-0.12, 0.4, 0), Vector3(0.18, 0.8, 0.18))
	_part(root, CylinderMesh.new(), legs, Vector3(0.12, 0.4, 0), Vector3(0.18, 0.8, 0.18))
	_part(root, CapsuleMesh.new(), body, Vector3(0, 1.1, 0), Vector3(0.56, 0.8, 0.56))
	_part(root, SphereMesh.new(), skin, Vector3(0, 1.62, 0), Vector3(0.4, 0.44, 0.4))
	_part(root, SphereMesh.new(), hair, Vector3(0, 1.74, -0.03), Vector3(0.44, 0.3, 0.44))
	if look.get("hair_long", false):
		_part(root, BoxMesh.new(), hair, Vector3(0, 1.45, -0.17), Vector3(0.4, 0.5, 0.1))
	# Eyes show which way is the front.
	_part(root, BoxMesh.new(), Color("111111"), Vector3(-0.08, 1.65, 0.19), Vector3(0.05, 0.06, 0.02))
	_part(root, BoxMesh.new(), Color("111111"), Vector3(0.08, 1.65, 0.19), Vector3(0.05, 0.06, 0.02))
	if look.has("hat"):
		_part(root, CylinderMesh.new(), look["hat"], Vector3(0, 1.9, 0), Vector3(0.46, 0.14, 0.46))
	return root


## The player's fixed look for this slice (the character creator comes later).
static func build_player() -> Node3D:
	var v := build_person({
		"body": Color("2ec4b6"), "skin": Color("c68642"), "hair": Color("ff4fd8"),
		"legs": Color("33415c"), "hair_long": true,
	})
	_part(v, BoxMesh.new(), Color("3ef0ff"), Vector3(0, 1.7, 0.2), Vector3(0.36, 0.08, 0.04))   # goggles
	_part(v, BoxMesh.new(), Color("ffd166"), Vector3(0, 1.15, -0.33), Vector3(0.38, 0.42, 0.16))  # backpack
	return v


static func build_cat(color: Color) -> Node3D:
	var root := Node3D.new()
	root.name = "Visual"
	_part(root, CapsuleMesh.new(), color, Vector3(0, 0.25, 0), Vector3(0.24, 0.6, 0.24)).rotation_degrees.x = 90
	_part(root, SphereMesh.new(), color, Vector3(0, 0.42, 0.3), Vector3(0.22, 0.2, 0.2))
	_part(root, BoxMesh.new(), color, Vector3(-0.06, 0.54, 0.3), Vector3(0.05, 0.08, 0.04))
	_part(root, BoxMesh.new(), color, Vector3(0.06, 0.54, 0.3), Vector3(0.05, 0.08, 0.04))
	_part(root, CylinderMesh.new(), color, Vector3(0, 0.38, -0.36), Vector3(0.05, 0.4, 0.05)).rotation_degrees.x = -40
	return root
