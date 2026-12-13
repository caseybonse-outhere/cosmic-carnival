extends Node
## Jobs - side jobs around town. Each one is a short mini game that pays per item
## and takes an in-game hour. Dialogue asks for a job with `do Jobs.request("folding")`;
## the HUD starts the mini game once the conversation closes.

signal job_requested(job_id: String)
signal job_finished(job_id: String, items: int, pay: int)

const JOBS := {
	"folding": {
		"name": "Folding at Suds", "script": "res://minigames/folding.gd",
		"base": 4, "per_item": 1, "hours": 1.0, "per_day": 3, "who": "gus",
	},
	"shelving": {
		"name": "Shelving at the library", "script": "res://minigames/shelving.gd",
		"base": 4, "per_item": 1, "hours": 1.0, "per_day": 2, "who": "iris",
	},
}

var pending := ""
var _counts: Dictionary = {}      # job id -> times worked today
var _count_day := -1


func runs_today(job_id: String) -> int:
	if _count_day != Clock.day:
		_counts.clear()
		_count_day = Clock.day
	return int(_counts.get(job_id, 0))


func can_work(job_id: String) -> bool:
	return JOBS.has(job_id) and runs_today(job_id) < int(JOBS[job_id]["per_day"])


func request(job_id: String) -> void:
	if not can_work(job_id):
		return
	pending = job_id
	job_requested.emit(job_id)


## Called when the mini game ends. Pays, uses up the hour, and counts the run.
func finish(job_id: String, items: int) -> int:
	var job: Dictionary = JOBS[job_id]
	runs_today(job_id)
	_counts[job_id] = int(_counts.get(job_id, 0)) + 1
	var pay: int = int(job["base"]) + int(job["per_item"]) * items
	Money.earn(pay, job["name"])
	Story.add_trust(job["who"], 1)
	Clock.advance(float(job["hours"]))
	job_finished.emit(job_id, items, pay)
	return pay
