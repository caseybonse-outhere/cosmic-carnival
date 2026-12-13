extends Node
## Clock - the game's one source of time.
## 1 in-game hour = 1 real minute, so a full day is 24 real minutes.
## Hours run on one scale per day: 7.0 = 7:00 AM, 24.0 = midnight, 26.0 = 2:00 AM.
## The game lasts 14 days: 7 before the Carnival, 7 after.

signal hour_changed(hour: float)
signal day_started(day: int)
signal day_ended(day: int)
signal alarm_rang(label: String)
signal alarms_full(hour: float, label: String)

const WAKE_HOUR := 7.0
const PASS_OUT_HOUR := 26.0          # 2:00 AM: the player falls asleep wherever they are
const LAST_DAY := 14
const CARNIVAL_DAY := 7
const HOURS_PER_SECOND := 1.0 / 60.0  # 1 hour per real minute
const MAX_ALARMS := 3

var day: int = 1
var hour: float = WAKE_HOUR
var running := false          # false on menus
var pause_count := 0          # talking, mini games and menus pause the clock
var alarms: Array[Dictionary] = []   # { "hour": float, "label": String }
var _last_whole_minute := -1


func _process(delta: float) -> void:
	if not running or pause_count > 0:
		return
	advance(delta * HOURS_PER_SECOND)


## Move the clock forward, e.g. a finished shift jumps to the end of the shift.
func advance(hours: float) -> void:
	var before := hour
	hour = min(hour + hours, PASS_OUT_HOUR)
	_check_alarms(before, hour)
	var whole := int(hour * 60.0)
	if whole != _last_whole_minute:
		_last_whole_minute = whole
		hour_changed.emit(hour)
	if hour >= PASS_OUT_HOUR:
		end_day()


## Jump straight to a time later today.
func skip_to(target_hour: float) -> void:
	if target_hour > hour:
		advance(target_hour - hour)


func pause() -> void:
	pause_count += 1


func resume() -> void:
	pause_count = max(0, pause_count - 1)


## Sleep or pass out. The day ends and the next one starts at 7:00 AM.
func end_day() -> void:
	var finished := day
	day_ended.emit(finished)
	if day >= LAST_DAY:
		running = false
		return
	day += 1
	hour = WAKE_HOUR
	_last_whole_minute = -1
	alarms.clear()
	day_started.emit(day)
	hour_changed.emit(hour)


func is_between(from_hour: float, to_hour: float) -> bool:
	return hour >= from_hour and hour < to_hour


## "8:40 PM" style text for the phone.
func time_text(h: float = -1.0) -> String:
	if h < 0.0:
		h = hour
	var total_minutes := int(floor(h * 60.0 + 0.001))
	var hh := (total_minutes / 60) % 24
	var mm := total_minutes % 60
	var suffix := "AM" if hh < 12 else "PM"
	var h12 := hh % 12
	if h12 == 0:
		h12 = 12
	return "%d:%02d %s" % [h12, mm, suffix]


func weekday_text() -> String:
	return "Day %d of %d" % [day, LAST_DAY]


## 0.0 at midnight, 1.0 at noon. Used for lighting.
func daylight() -> float:
	var h := fmod(hour, 24.0)
	if h < 5.5 or h > 21.0:
		return 0.0
	if h < 8.0:
		return (h - 5.5) / 2.5
	if h > 18.5:
		return 1.0 - (h - 18.5) / 2.5
	return 1.0


# ---------------------------------------------------------------- alarms
func add_alarm(at_hour: float, label: String) -> bool:
	if alarms.size() >= MAX_ALARMS:
		alarms_full.emit(at_hour, label)
		return false
	alarms.append({"hour": at_hour, "label": label})
	return true


func remove_alarm(index: int) -> void:
	if index >= 0 and index < alarms.size():
		alarms.remove_at(index)


func _check_alarms(before: float, after: float) -> void:
	for a in alarms.duplicate():
		if a["hour"] > before and a["hour"] <= after:
			alarms.erase(a)
			alarm_rang.emit(a["label"])


# ---------------------------------------------------------------- saving
func to_dict() -> Dictionary:
	return {"day": day, "hour": hour, "alarms": alarms.duplicate(true)}


func from_dict(d: Dictionary) -> void:
	day = int(d.get("day", 1))
	hour = float(d.get("hour", WAKE_HOUR))
	alarms.clear()
	for a in d.get("alarms", []):
		alarms.append({"hour": float(a["hour"]), "label": str(a["label"])})
	_last_whole_minute = -1


func reset() -> void:
	day = 1
	hour = WAKE_HOUR
	alarms.clear()
	pause_count = 0
	_last_whole_minute = -1
