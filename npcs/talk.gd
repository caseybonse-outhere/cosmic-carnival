class_name Talk
extends RefCounted
## Starts a conversation through the Dialogue Manager plugin.
## If the plugin isn't installed yet, shows a message instead of crashing.


static func dialogue_manager() -> Node:
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null:
		return null
	return tree.root.get_node_or_null("DialogueManager")


static func start(path: String, cue: String) -> bool:
	var dm := dialogue_manager()
	var tree := Engine.get_main_loop() as SceneTree
	if dm == null:
		tree.call_group("hud", "toast", "Install the Dialogue Manager plugin to hear this conversation.")
		return false
	var res = load(path)
	if res == null:
		tree.call_group("hud", "toast", "Missing dialogue file: " + path)
		return false
	dm.show_dialogue_balloon(res, cue)
	return true
