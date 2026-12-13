extends Node
## Money - the player's cash.
## Prices are set against the ticket: bike = 3 tickets, moped = 6, car = 18.

signal cash_changed(cash: int, change: int, reason: String)

const TICKET_PRICE := 40
const BIKE_PRICE := TICKET_PRICE * 3      # 120
const MOPED_PRICE := TICKET_PRICE * 6     # 240
const CAR_PRICE := MOPED_PRICE * 3        # 720
const MIN_WAGE := 9                       # per task, as in Level 1

var cash: int = 5


func earn(amount: int, reason: String = "") -> void:
	if amount <= 0:
		return
	cash += amount
	cash_changed.emit(cash, amount, reason)


func can_afford(amount: int) -> bool:
	return cash >= amount


## Returns false (and spends nothing) if the player can't afford it.
func spend(amount: int, reason: String = "") -> bool:
	if amount > cash:
		return false
	cash -= amount
	cash_changed.emit(cash, -amount, reason)
	return true


func to_dict() -> Dictionary:
	return {"cash": cash}


func from_dict(d: Dictionary) -> void:
	cash = int(d.get("cash", 5))


func reset() -> void:
	cash = 5
