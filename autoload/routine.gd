extends Node
## Routine - the role's daily obligations. This slice covers the restaurant worker:
## breakfast and dinner shifts at Bean There for Marta.
## Clock in during the window (talk to Marta) or the shift counts as missed.
## Three missed shifts and Marta fires you, and the moving fund stops growing.

signal shift_started(shift: Dictionary)
signal shift_finished(shift: Dictionary, pay: int, tips: int)
signal shift_missed(shift: Dictionary, misses: int)
signal fired

const WORKER_SHIFTS := [
	{"id": "breakfast", "name": "Breakfast shift", "start": 7.0, "clock_in_by": 8.0, "end": 10.0},
	{"id": "dinner", "name": "Dinner shift", "start": 17.0, "clock_in_by": 18.0, "end": 20.0},
]
const MISSES_TO_BE_FIRED := 3

var today: Dictionary = {}      # shift id -> "pending" | "working" | "worked" | "missed"
var misses := 0
var shifts_worked := 0
var is_fired := false
var current_shift: Dictionary = {}


func _ready() -> void:
	Clock.hour_changed.connect(_on_hour_changed)
	Clock.day_started.connect(func(_d): start_day())
	start_day()


func shifts() -> Array:
	if Story.role == "worker":
		return WORKER_SHIFTS
	return []


func start_day() -> void:
	today.clear()
	current_shift = {}
	for s in shifts():
		today[s["id"]] = "pending"


## The shift the player could clock in to right now, or {} if none.
func open_shift() -> Dictionary:
	if is_fired:
		return {}
	for s in shifts():
		if today.get(s["id"], "") == "pending" and Clock.hour >= s["start"] - 0.25 and Clock.hour < s["clock_in_by"]:
			return s
	return {}


func can_clock_in() -> bool:
	return not open_shift().is_empty()


## One line for the phone and the dish station.
func status_text() -> String:
	if Story.role != "worker":
		return ""
	if is_fired:
		return "Marta let you go. No more shifts at Bean There."
	if not current_shift.is_empty():
		return "On shift: " + current_shift["name"]
	var s := next_shift()
	if s.is_empty():
		return "No more shifts today."
	return "%s: clock in %s to %s" % [s["name"], Clock.time_text(s["start"] - 0.25), Clock.time_text(s["clock_in_by"])]


func next_shift() -> Dictionary:
	for s in shifts():
		if today.get(s["id"], "") == "pending":
			return s
	return {}


func clock_in() -> bool:
	var s := open_shift()
	if s.is_empty():
		return false
	today[s["id"]] = "working"
	current_shift = s
	shift_started.emit(s)
	return true


## Called by the dishes mini game when it ends.
## Sparkling plates tip $1 each, spotty ones 50 cents.
func finish_shift(sparkling: int, spotty: int = 0) -> void:
	if current_shift.is_empty():
		return
	var s := current_shift
	var hours: float = s["end"] - max(Clock.hour, s["start"])
	var pay: int = Money.MIN_WAGE * int(ceil(max(hours, 1.0)))
	var tips: int = sparkling + spotty / 2
	Money.earn(pay, s["name"])
	if tips > 0:
		Money.earn(tips, "Tips")
	today[s["id"]] = "worked"
	shifts_worked += 1
	Story.add_trust("marta", 1)
	current_shift = {}
	Clock.skip_to(s["end"])
	shift_finished.emit(s, pay, tips)


func _on_hour_changed(hour: float) -> void:
	for s in shifts():
		if today.get(s["id"], "") == "pending" and hour >= s["clock_in_by"]:
			today[s["id"]] = "missed"
			if is_fired:
				continue
			misses += 1
			Story.add_trust("marta", -1)
			shift_missed.emit(s, misses)
			if misses >= MISSES_TO_BE_FIRED:
				is_fired = true
				Story.set_flag("fired_from_bean_there")
				fired.emit()


func to_dict() -> Dictionary:
	return {"misses": misses, "shifts_worked": shifts_worked, "is_fired": is_fired}


func from_dict(d: Dictionary) -> void:
	misses = int(d.get("misses", 0))
	shifts_worked = int(d.get("shifts_worked", 0))
	is_fired = bool(d.get("is_fired", false))
	start_day()


func reset() -> void:
	misses = 0
	shifts_worked = 0
	is_fired = false
	start_day()
