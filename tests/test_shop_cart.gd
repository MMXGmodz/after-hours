extends RefCounted
## Cart checkout used by the grid shop: all lines or nothing.
var t

func _at_noon(s: GameSession) -> void:
	while s.clock.minute_of_day() < 12 * 60 or s.clock.minute_of_day() > 13 * 60:
		s.advance_minutes(30)

func test_cart_buys_every_line() -> void:
	var s := TestHelpers.session(7)
	_at_noon(s)
	var cash := s.wallet.cash
	var lines := [{"item": "glowspore", "qty": 2}, {"item": "vial", "qty": 5}]
	t.eq(s.cart_cost(lines), 2 * 10 + 5 * 2, "cost from shop prices")
	var r := s.buy_cart(lines)
	t.check(r["ok"], "cart bought")
	t.eq(int(r["units"]), 7, "units")
	t.eq(s.wallet.cash, cash - 30, "charged once in total")
	t.eq(s.player_inv.count("glowspore"), 2, "spores in inventory")
	t.eq(s.player_inv.count("vial"), 5, "vials in inventory")

func test_cart_all_or_nothing_on_money() -> void:
	var s := TestHelpers.session(7)
	_at_noon(s)
	s.wallet.cash = 25
	var r := s.buy_cart([{"item": "glowspore", "qty": 2}, {"item": "resin", "qty": 1}])
	t.check(not r["ok"], "too expensive")
	t.eq(String(r["err"]), "err.no_money", "money error")
	t.eq(s.wallet.cash, 25, "nothing charged")
	t.eq(s.player_inv.count("glowspore"), 0, "nothing added")

func test_cart_all_or_nothing_on_space() -> void:
	var s := TestHelpers.session(7)
	_at_noon(s)
	s.wallet.cash = 10000
	# 9 slots: 8 full stacks of vials + one line that needs two more slots
	var r := s.buy_cart([{"item": "vial", "qty": 40 * 8}, {"item": "glowspore", "qty": 25}])
	t.check(not r["ok"], "does not fit")
	t.eq(String(r["err"]), "err.inventory_full", "space error")
	t.eq(s.wallet.cash, 10000, "nothing charged")
	t.eq(s.player_inv.total_items(), 0, "nothing added")

func test_cart_respects_rank_and_empty() -> void:
	var s := TestHelpers.session(7)
	_at_noon(s)
	t.eq(String(s.buy_cart([])["err"]), "err.cart_empty", "empty cart")
	t.eq(String(s.buy_cart([{"item": "static_dust", "qty": 1}])["err"]), "err.rank_locked", "rank locked")
