class_name Wallet
extends RefCounted
## Cash + bank account with a ledger. Money is integer dollars; never negative
## cash. Every change is a ledger entry so totals can be audited.

signal changed

var cash: int = 0
var bank: int = 0
var ledger: Array = []  # {day, minute, amount, cat, note}
var total_earned: int = 0
var total_spent: int = 0
const LEDGER_MAX := 400

func can_afford(amount: int) -> bool:
	return amount >= 0 and cash >= amount

func earn(amount: int, cat: String, note: String = "", day: int = 0, minute: int = 0) -> void:
	if amount <= 0:
		return
	cash += amount
	total_earned += amount
	_log(amount, cat, note, day, minute)

func spend(amount: int, cat: String, note: String = "", day: int = 0, minute: int = 0) -> bool:
	if amount < 0 or cash < amount:
		return false
	if amount == 0:
		return true
	cash -= amount
	total_spent += amount
	_log(-amount, cat, note, day, minute)
	return true

func total() -> int:
	return cash + bank

## Card payment: bank first, cash for the rest. For shops that take cards
## (equipment, property, vehicles, supplier orders).
func spend_any(amount: int, cat: String, note: String = "", day: int = 0, minute: int = 0) -> bool:
	if amount < 0 or cash + bank < amount:
		return false
	if amount == 0:
		return true
	var from_bank: int = mini(bank, amount)
	bank -= from_bank
	cash -= amount - from_bank
	total_spent += amount
	_log(-amount, cat, note, day, minute)
	return true

## For unavoidable costs (rent): bank first, then cash; returns the unpaid rest.
func charge(amount: int, cat: String, note: String = "", day: int = 0, minute: int = 0) -> int:
	var paid: int = mini(cash + bank, amount)
	if paid > 0:
		spend_any(paid, cat, note, day, minute)
	return amount - paid

func deposit(amount: int) -> bool:
	if amount <= 0 or cash < amount:
		return false
	cash -= amount
	bank += amount
	changed.emit()
	return true

func withdraw(amount: int) -> bool:
	if amount <= 0 or bank < amount:
		return false
	bank -= amount
	cash += amount
	changed.emit()
	return true

func _log(amount: int, cat: String, note: String, day: int, minute: int) -> void:
	ledger.append({"day": day, "min": minute, "amount": amount, "cat": cat, "note": note})
	if ledger.size() > LEDGER_MAX:
		ledger.pop_front()
	changed.emit()

func summary_by_category(day: int = -1) -> Dictionary:
	var out: Dictionary = {}
	for e in ledger:
		if day >= 0 and int(e["day"]) != day:
			continue
		var c: String = e["cat"]
		out[c] = int(out.get(c, 0)) + int(e["amount"])
	return out

func to_dict() -> Dictionary:
	return {"cash": cash, "bank": bank, "ledger": ledger, "earned": total_earned, "spent": total_spent}

func load_dict(d: Dictionary) -> void:
	cash = int(d.get("cash", 0))
	bank = int(d.get("bank", 0))
	ledger = Array(d.get("ledger", []))
	total_earned = int(d.get("earned", 0))
	total_spent = int(d.get("spent", 0))
	changed.emit()
