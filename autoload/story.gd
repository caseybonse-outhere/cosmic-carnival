extends Node
## Story - who the player is and what they've done.
## Dialogue files read and change these directly, for example:
##   if Story.flag("met_juno")
##   do Story.set_flag("met_juno")
##   do Story.add_trust("juno", 1)

signal flag_set(id: String)
signal hale_answer_recorded(kind: String)

const ROLES := ["worker", "student", "artist"]

# Hale honesty: one direct lie locks the security deal for good.
const HALE_HONEST := "honest"
const HALE_OMISSION := "omission"
const HALE_LIE := "lie"

var role: String = "worker"
var player_name: String = "Sam"
var flags: Dictionary = {}
var trust: Dictionary = {}          # character id -> int
var hale_lied := false              # any direct lie to Hale
var hale_answers: Array[String] = []
var hale_tipped_off := false        # told Hale about tickets, or gave him one: causes the venue change
var has_ticket := false


# ---------------------------------------------------------------- flags
func flag(id: String) -> bool:
	return flags.get(id, false)


func set_flag(id: String) -> void:
	if not flags.get(id, false):
		flags[id] = true
		flag_set.emit(id)


func clear_flag(id: String) -> void:
	flags.erase(id)


## Flags that reset every day, e.g. petting the cat once a day.
func done_today(id: String) -> bool:
	return flag("%s_day%d" % [id, Clock.day])


func mark_today(id: String) -> void:
	set_flag("%s_day%d" % [id, Clock.day])


# ---------------------------------------------------------------- trust
func get_trust(who: String) -> int:
	return int(trust.get(who, 0))


func add_trust(who: String, amount: int = 1) -> void:
	trust[who] = get_trust(who) + amount


# ---------------------------------------------------------------- Officer Hale
## Call from Hale's dialogue every time he asks a direct question.
## kind: "honest", "omission" or "lie".
func record_hale_answer(kind: String) -> void:
	hale_answers.append(kind)
	match kind:
		HALE_HONEST:
			add_trust("hale", 1)
		HALE_OMISSION:
			pass
		HALE_LIE:
			hale_lied = true
			add_trust("hale", -2)
	hale_answer_recorded.emit(kind)


## In act one, telling Hale about tickets (or handing him one) tips him off.
func tip_off_hale() -> void:
	hale_tipped_off = true
	set_flag("hale_tipped_off")


## The security deal needs: never a direct lie, and a decent relationship.
func can_offer_security_deal() -> bool:
	return not hale_lied and get_trust("hale") >= 1


# ---------------------------------------------------------------- saving
func to_dict() -> Dictionary:
	return {
		"role": role,
		"player_name": player_name,
		"flags": flags.duplicate(),
		"trust": trust.duplicate(),
		"hale_lied": hale_lied,
		"hale_answers": hale_answers.duplicate(),
		"hale_tipped_off": hale_tipped_off,
		"has_ticket": has_ticket,
	}


func from_dict(d: Dictionary) -> void:
	role = str(d.get("role", "worker"))
	player_name = str(d.get("player_name", "Sam"))
	flags = d.get("flags", {}).duplicate()
	trust = d.get("trust", {}).duplicate()
	hale_lied = bool(d.get("hale_lied", false))
	hale_answers.clear()
	for a in d.get("hale_answers", []):
		hale_answers.append(str(a))
	hale_tipped_off = bool(d.get("hale_tipped_off", false))
	has_ticket = bool(d.get("has_ticket", false))


func reset() -> void:
	role = "worker"
	player_name = "Sam"
	flags.clear()
	trust.clear()
	hale_lied = false
	hale_answers.clear()
	hale_tipped_off = false
	has_ticket = false
