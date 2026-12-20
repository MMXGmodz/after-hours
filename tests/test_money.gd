extends RefCounted
var t

func test_spend_never_negative() -> void:
	var w := Wallet.new()
	w.cash = 30
	t.check(not w.spend(31, "x"), "cannot overspend")
	t.eq(w.cash, 30, "unchanged")
	t.check(w.spend(30, "x"), "exact spend")
	t.eq(w.cash, 0, "zero")

func test_ledger_matches_balance() -> void:
	var w := Wallet.new()
	w.earn(100, "sales")
	w.spend(40, "supplies")
	w.earn(25, "sales")
	var sum := 0
	for e in w.ledger:
		sum += int(e["amount"])
	t.eq(sum, w.cash, "ledger sum == cash")
	t.eq(w.summary_by_category()["sales"], 125, "category sum")

func test_charge_returns_unpaid() -> void:
	var w := Wallet.new()
	w.cash = 10
	t.eq(w.charge(25, "rent"), 15, "unpaid part")
	t.eq(w.cash, 0, "cash drained")

func test_bank_moves() -> void:
	var w := Wallet.new()
	w.cash = 50
	t.check(w.deposit(20), "deposit")
	t.check(not w.withdraw(21), "cannot overdraw")
	t.eq(w.cash + w.bank, 50, "total kept")
