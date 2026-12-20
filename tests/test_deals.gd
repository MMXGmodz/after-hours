extends RefCounted
var t

func _ready_session() -> GameSession:
	var s := TestHelpers.session(99)
	s.customers["otto"].unlocked = true
	return s

func test_offer_accept_deliver_pays() -> void:
	var s := _ready_session()
	var x := s.create_offer("otto", 2)
	t.check(s.accept_deal(x.id)["ok"], "accept")
	s.player_inv.add("lumen_vial", 2, 60)
	t.eq(s.deliver(x.id)["err"], "err.too_early", "window not open yet")
	s.advance_minutes(30)
	var cash_before := s.wallet.cash
	var trust_before: float = s.customers["otto"].trust
	var r := s.deliver(x.id)
	t.check(r["ok"], "delivered")
	t.eq(s.wallet.cash - cash_before, x.total(), "paid in full")
	t.check(s.customers["otto"].trust > trust_before, "trust rises")
	t.eq(s.player_inv.count("lumen_vial"), 0, "goods handed over")
	t.eq(x.status, Deal.Status.DONE, "status done")

func test_quality_below_minimum_refused() -> void:
	var s := _ready_session()
	var x := s.create_offer("otto", 2)
	s.accept_deal(x.id)
	s.player_inv.add("lumen_vial", 2, 10)
	s.advance_minutes(30)
	t.eq(s.deliver(x.id)["err"], "err.not_enough_product", "too low quality is not accepted")
	t.eq(s.player_inv.count("lumen_vial"), 2, "nothing taken")

func test_missed_deal_costs_trust() -> void:
	var s := _ready_session()
	var x := s.create_offer("otto", 2)
	s.accept_deal(x.id)
	var trust_before: float = s.customers["otto"].trust
	s.advance_minutes(241)
	t.eq(x.status, Deal.Status.MISSED, "missed")
	t.check(s.customers["otto"].trust < trust_before, "trust lost")

func test_unanswered_offer_expires() -> void:
	var s := _ready_session()
	var x := s.create_offer("otto", 2)
	s.advance_minutes(91)
	t.eq(x.status, Deal.Status.EXPIRED, "expired")

func test_counter_offer_is_deterministic_per_seed() -> void:
	var results: Array = []
	for run in 2:
		var s := _ready_session()
		var x := s.create_offer("otto", 2)
		results.append(s.counter_deal(x.id, int(x.price * 1.1))["accepted"])
	t.eq(results[0], results[1], "same seed -> same result")

func test_counter_chance_monotonic() -> void:
	var s := _ready_session()
	var x := s.create_offer("otto", 2)
	t.check(s.counter_chance(x, int(x.price * 1.1)) > s.counter_chance(x, int(x.price * 1.3)), "bigger ask, lower chance")

func test_customer_requests_by_itself_in_active_hours() -> void:
	var s := _ready_session()
	s.customers["otto"].next_request_at = s.clock.total_minutes + 5
	# 07:00 now; Otto is active 12-03 -> no request until 12:00
	s.advance_minutes(4 * 60)
	t.eq(s.open_deals().size(), 0, "no request outside active hours")
	s.advance_minutes(65)
	t.eq(s.open_deals().size(), 1, "request in active hours")

func test_rent_and_favor_prevent_softlock() -> void:
	var s := TestHelpers.session(5)
	s.wallet.cash = 0
	s.player_inv.clear()
	s.sleep_until_morning()
	t.check(s.debt > 0, "unpaid rent becomes debt")
	t.check(s.player_inv.count("glowspore") >= 2, "Mara fronts a starter kit")
