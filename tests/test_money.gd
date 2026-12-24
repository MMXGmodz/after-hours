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

func test_card_payment_uses_bank_first() -> void:
	var w := Wallet.new()
	w.cash = 30
	w.bank = 50
	t.check(w.spend_any(60, "equipment"), "card pays from both")
	t.eq(w.bank, 0, "bank used first")
	t.eq(w.cash, 20, "rest from cash")
	t.check(not w.spend_any(21, "x"), "not more than total")
	t.eq(w.charge(30, "rent"), 10, "rent takes everything, 10 unpaid")

func test_daily_deposit_limit() -> void:
	var s := TestHelpers.session(5)
	s.wallet.cash = 2000
	var lim := s.deposit_limit()
	t.check(s.bank_deposit(lim)["ok"], "deposit up to the limit")
	t.eq(String(s.bank_deposit(1)["err"]), "err.deposit_limit", "limit reached")
	t.eq(s.wallet.bank, lim, "banked")
	s.sleep_until_morning()
	s.advance_minutes(60 * 20)
	t.check(s.bank_deposit(10)["ok"], "new day, new limit")
	t.check(s.bank_withdraw(s.wallet.bank)["ok"], "withdraw all")
	t.eq(s.wallet.bank, 0, "empty")
