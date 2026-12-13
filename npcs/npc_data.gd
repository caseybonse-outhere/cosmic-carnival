class_name NPCData
extends RefCounted
## Who lives in this slice of Wubbland, what they look like, and where they are each hour.
## Spots are in each area's own coordinates (see world/areas.gd for the layouts).


static func _hale_patrol() -> Array:
	var spots := [Vector3(1.5, 0, -14), Vector3(1.5, 0, 8), Vector3(-1.5, 0, 30), Vector3(1.5, 0, -2)]
	var out := []
	for h in range(9, 18):
		out.append({"from": float(h), "to": float(h + 1), "area": "downtown", "spot": spots[h % spots.size()]})
	return out


static func all() -> Array:
	return [
		{
			"id": "marta", "name": "Marta", "dialogue": "res://dialogue/marta.dialogue",
			"look": {"body": Color("e76f51"), "skin": Color("8d5524"), "hair": Color("cfcfcf"), "legs": Color("3d405b")},
			"schedule": [
				{"from": 6.5, "to": 7.0, "area": "downtown", "spot": Vector3(-4.0, 0, -6.0)},
				{"from": 7.0, "to": 21.0, "area": "bean_there", "spot": Vector3(0, 0, -3.4)},
				{"from": 21.0, "to": 22.0, "area": "downtown", "spot": Vector3(-2.5, 0, 26.0)},
			],
		},
		{
			"id": "juno", "name": "Juno", "dialogue": "res://dialogue/juno.dialogue",
			"look": {"body": Color("b6ff4f"), "skin": Color("f1c27d"), "hair": Color("1d1d1d"), "legs": Color("222222"), "hair_long": true},
			"schedule": [
				{"from": 9.5, "to": 10.0, "area": "downtown", "spot": Vector3(6.5, 0, -23.0)},
				{"from": 10.0, "to": 24.0, "area": "wax_and_bass", "spot": Vector3(0, 0, -2.6)},
			],
		},
		{
			"id": "hale", "name": "Officer Hale", "dialogue": "res://dialogue/hale.dialogue",
			"look": {"body": Color("1d3557"), "skin": Color("e0ac69"), "hair": Color("4a3728"), "legs": Color("1d3557"), "hat": Color("14213d")},
			"schedule": _hale_patrol(),
		},
		{
			"id": "gus", "name": "Gus", "dialogue": "res://dialogue/suds.dialogue",
			"look": {"body": Color("9fd3ff"), "skin": Color("c68642"), "hair": Color("555555"), "legs": Color("6c584c")},
			"schedule": [
				{"from": 6.5, "to": 7.0, "area": "downtown", "spot": Vector3(5.2, 0, -11.5)},
				{"from": 7.0, "to": 22.0, "area": "suds", "spot": Vector3(-0.8, 0, -2.6)},
			],
		},
		{
			"id": "tank", "name": "Tank", "dialogue": "res://dialogue/suds.dialogue",
			"look": {"body": Color("6c757d"), "skin": Color("8d5524"), "hair": Color("1d1d1d"), "legs": Color("343a40"), "hat": Color("e76f51")},
			"schedule": [
				{"from": 13.0, "to": 16.0, "area": "suds", "spot": Vector3(3.6, 0, 1.2), "days": [1, 2, 3, 4]},
			],
		},
		{
			"id": "pip", "name": "Pip", "dialogue": "res://dialogue/pip.dialogue",
			"look": {"body": Color("ff4fd8"), "skin": Color("f1c27d"), "hair": Color("3ef0ff"), "legs": Color("22223b")},
			"schedule": [
				{"from": 8.0, "to": 18.0, "area": "downtown", "spot": Vector3(6.8, 0, 7.8), "days": [1, 2, 3]},
			],
		},
		{
			"id": "iris", "name": "Iris", "dialogue": "res://dialogue/library.dialogue",
			"look": {"body": Color("588157"), "skin": Color("e0ac69"), "hair": Color("c9ada7"), "legs": Color("3a5a40"), "hair_long": true},
			"schedule": [
				{"from": 8.5, "to": 9.0, "area": "downtown", "spot": Vector3(-6.0, 0, -21.0)},
				{"from": 9.0, "to": 18.0, "area": "library", "spot": Vector3(-1.0, 0, -1.5)},
			],
		},
		{
			"id": "dee", "name": "Dee", "dialogue": "res://dialogue/overheard.dialogue", "cue": "dee_start",
			"look": {"body": Color("ffd166"), "skin": Color("8d5524"), "hair": Color("2b2118"), "legs": Color("264653"), "hair_long": true},
			"schedule": [
				{"from": 7.0, "to": 11.0, "area": "bean_there", "spot": Vector3(-4.6, 0, 1.6), "days": [1, 2, 3]},
			],
		},
		{
			"id": "rook", "name": "Rook", "dialogue": "res://dialogue/overheard.dialogue", "cue": "rook_start",
			"look": {"body": Color("6d597a"), "skin": Color("f1c27d"), "hair": Color("b5651d"), "legs": Color("22223b")},
			"schedule": [
				{"from": 7.0, "to": 11.0, "area": "bean_there", "spot": Vector3(-3.0, 0, 2.6), "days": [1, 2, 3]},
			],
		},
		{
			"id": "biscuit", "name": "Biscuit the cat", "dialogue": "res://dialogue/biscuit.dialogue",
			"animal": true, "prompt": "PET",
			"look": {"body": Color("e0a050")},
			"schedule": [
				{"from": 6.0, "to": 13.0, "area": "downtown", "spot": Vector3(8.0, 0, 39.0)},
				{"from": 13.0, "to": 22.0, "area": "downtown", "spot": Vector3(-9.0, 0, 38.5)},
			],
		},
	]
