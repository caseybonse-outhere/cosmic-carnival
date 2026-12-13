extends Node
## Karma - how the player treats everyone in town, animals included.
## Helping raises it, taking advantage lowers it. It opens and closes story paths.
## Range -100 to 100, starting at 0.

signal karma_changed(value: int, change: int, reason: String)

const MIN := -100
const MAX := 100
const HIGH := 25     # at or above this, high-karma opportunities appear
const LOW := -25     # at or below this, low-karma opportunities appear

var value: int = 0
var history: Array[Dictionary] = []   # last few changes, for the debug overlay


## Positive = kind, negative = unkind. `reason` is a short note for debugging.
func change(amount: int, reason: String = "") -> void:
	var before := value
	value = clampi(value + amount, MIN, MAX)
	history.push_front({"change": amount, "reason": reason})
	if history.size() > 8:
		history.pop_back()
	karma_changed.emit(value, value - before, reason)


func is_high() -> bool:
	return value >= HIGH


func is_low() -> bool:
	return value <= LOW


func label() -> String:
	if value >= 60:
		return "Glowing"
	if is_high():
		return "Good"
	if is_low():
		return "Shady" if value > -60 else "Rotten"
	return "Neutral"


func to_dict() -> Dictionary:
	return {"value": value}


func from_dict(d: Dictionary) -> void:
	value = int(d.get("value", 0))
	history.clear()


func reset() -> void:
	value = 0
	history.clear()
