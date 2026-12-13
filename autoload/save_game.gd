extends Node
## SaveGame - saves at the start of every new day (after sleeping), which suits phone play.

signal saved
signal loaded

const PATH := "user://save.json"
const VERSION := 1


func _ready() -> void:
	Clock.day_started.connect(func(_d): save())


func has_save() -> bool:
	return FileAccess.file_exists(PATH)


func save() -> void:
	var data := {
		"version": VERSION,
		"clock": Clock.to_dict(),
		"money": Money.to_dict(),
		"karma": Karma.to_dict(),
		"story": Story.to_dict(),
		"routine": Routine.to_dict(),
	}
	var f := FileAccess.open(PATH, FileAccess.WRITE)
	if f == null:
		push_error("Could not write save file: %s" % FileAccess.get_open_error())
		return
	f.store_string(JSON.stringify(data, "\t"))
	f.close()
	saved.emit()


func load_game() -> bool:
	if not has_save():
		return false
	var f := FileAccess.open(PATH, FileAccess.READ)
	if f == null:
		return false
	var parsed = JSON.parse_string(f.get_as_text())
	f.close()
	if typeof(parsed) != TYPE_DICTIONARY:
		push_error("Save file is damaged.")
		return false
	var data: Dictionary = parsed
	Clock.from_dict(data.get("clock", {}))
	Money.from_dict(data.get("money", {}))
	Karma.from_dict(data.get("karma", {}))
	Story.from_dict(data.get("story", {}))
	Routine.from_dict(data.get("routine", {}))
	loaded.emit()
	return true


func new_game(role: String = "worker", player_name: String = "Sam") -> void:
	Clock.reset()
	Money.reset()
	Karma.reset()
	Story.reset()
	Story.role = role
	Story.player_name = player_name
	Routine.reset()


func delete_save() -> void:
	if has_save():
		DirAccess.remove_absolute(ProjectSettings.globalize_path(PATH))
