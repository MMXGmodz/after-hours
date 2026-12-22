extends RefCounted
## Wanted level (0-6 badges), heat decay, busts; walk-up offers to groups
## with price and chance; party schedule.
var t

func _s() -> GameSession:
	var s := TestHelpers.session(51)
	while s.clock.hour() < 12:
		s.advance_minutes(30)
	s.wallet.cash = 1000
	return s

func test_levels_from_heat() -> void:
	var s := _s()
	t.eq(s.police.level(), 0, "clean start")
	s.police.add_heat(15)
	t.eq(s.police.level(), 1, "1 badge at 15")
	s.police.add_heat(1000)
	t.eq(s.police.level(), 6, "capped at 6 badges")
	t.check(s.police.heat <= 400.0, "heat capped")

func test_deal_heat_and_police_witness() -> void:
	var s := _s()
	s.police.on_sale(2)
	t.eq(s.police.heat, 4.0, "3 + 2 x 0.5")
	s.police.on_sale(1, "police")
	t.check(s.police.level() >= 2, "a Warden saw it: at least 2 badges")

func test_decay_only_unseen_and_faster_hidden() -> void:
	var s := _s()
	s.police.at_least(2)
	var h := s.police.heat
	s.police.seen = true
	s.advance_minutes(30)
	t.eq(s.police.heat, h, "no cooling while seen")
	s.police.seen = false
	s.advance_minutes(30)
	var open_drop := h - s.police.heat
	t.check(open_drop > 0.0, "cools when out of sight")
	s.police.heat = h
	s.police.hidden = true
	s.advance_minutes(30)
	t.check(h - s.police.heat > open_drop * 3.0, "much faster while hiding")

func test_shop_and_deals_close_when_hot() -> void:
	var s := _s()
	s.police.at_least(3)
	t.eq(String(s.buy("glowspore", 1)["err"]), "err.shop_too_hot", "Kessler won't sell at 3 badges")
	s.police.at_least(5)
	var g := Inventory.new(4, s.db)
	g.add("haze_block", 1, 60)
	t.eq(String(s.street.walkup_offer("bikers", g, 10)["err"]), "err.too_hot", "nobody buys at 5 badges")

func test_bust_takes_products_and_fine() -> void:
	var s := _s()
	s.player_inv.add("haze_block", 3, 60)
	s.player_inv.add("glowspore", 2)
	s.police.at_least(2)
	var r := s.police.bust()
	t.eq(int(r["taken"]), 3, "products taken")
	t.eq(s.player_inv.count("glowspore"), 2, "ingredients stay")
	t.eq(int(r["fine"]), 120, "60 per badge")
	t.eq(s.wallet.cash + s.wallet.bank, 880, "fine paid")
	t.eq(s.police.level(), 0, "clean again")

func test_offer_chance_follows_price() -> void:
	var s := _s()
	var g := Inventory.new(4, s.db)
	g.add("haze_block", 2, 60)
	var fair := s.street.fair_price("bikers", g)
	t.check(fair > 0, "has a fair price")
	var at_fair := s.street.offer_chance("bikers", g, fair)
	var cheap := s.street.offer_chance("bikers", g, int(fair * 0.7))
	var greedy := s.street.offer_chance("bikers", g, fair * 2)
	t.check(cheap > at_fair and at_fair > greedy, "cheaper = more likely")
	t.check(cheap <= 1.0, "never above 100 %")
	t.eq(greedy, 0.0, "double price: no chance")
	var wrong := Inventory.new(4, s.db)
	wrong.add("vape_liquid", 1, 60)
	t.eq(s.street.offer_chance("bikers", wrong, 1), 0.0, "bikers don't want liquid")

func test_offer_sells_and_heats() -> void:
	var s := _s()
	var g := Inventory.new(4, s.db)
	g.add("haze_block", 2, 80)
	var cash := s.wallet.cash
	var r := s.street.walkup_offer("bikers", g, 1)  # practically a gift
	t.check(r["ok"], "sold")
	t.check(g.is_empty(), "offer handed over")
	t.eq(s.wallet.cash, cash + 1, "paid the asking price")
	t.check(s.police.heat > 0.0, "selling makes heat")

func test_party_schedule() -> void:
	var s := _s()
	# find a Saturday 23:00 (weekday 0 = Monday)
	while not (s.clock.weekday() == 5 and s.clock.hour() == 23):
		s.clock.advance(60)
	t.check("club_night" in s.street.active_parties(), "club night Saturday 23:00")
	t.check("park_rave" in s.street.active_parties(), "park rave too")
	s.clock.advance(120)  # Sunday 01:00
	t.check("club_night" in s.street.active_parties(), "still going after midnight")
	s.clock.advance(240)  # Sunday 05:00
	t.check(not ("club_night" in s.street.active_parties()), "over in the morning")

func test_police_state_saved() -> void:
	var s := _s()
	s.police.at_least(3)
	t.check(SaveSystem.save(s, "t_police"), "saved")
	var s2 := GameSession.new(TestHelpers.db())
	t.check(SaveSystem.load_into(s2, "t_police"), "loaded")
	t.eq(s2.police.level(), 3, "badges kept")

func test_desk_fine() -> void:
	var s := _s()
	var r := s.police.pay_fine()
	t.eq([r["ok"], r["error"]], [false, "say.desk_clean"], "nothing to pay")
	s.police.at_least(2)
	t.check(s.police.can_pay_fine(), "2 badges can be settled")
	t.eq(s.police.fine_amount(), 180, "60 x 1.5 x 2")
	s.wallet.cash = 100
	s.wallet.bank = 0
	t.eq(s.police.pay_fine()["error"], "say.desk_no_money", "too poor")
	t.eq([s.wallet.cash, s.police.level()], [100, 2], "nothing changed")
	s.wallet.cash = 1000
	t.check(s.police.pay_fine()["ok"], "paid")
	t.eq([s.wallet.cash, s.police.level()], [820, 0], "clean again")
	s.police.at_least(3)
	t.eq(s.police.pay_fine()["error"], "say.desk_arrest", "3 badges: arrested instead")
	t.eq(s.wallet.cash, 820, "no money taken")

func test_release_pass() -> void:
	var s := _s()
	while s.clock.hour() != 22:
		s.clock.advance(30)
	t.check(s.police.curfew_active(), "curfew at 22:00")
	s.police.at_least(1)
	s.police.bust()
	t.check(not s.police.curfew_active(), "released with a pass")
	var s2 := GameSession.new(TestHelpers.db())
	s2.load_dict(s.to_dict())
	t.check(not s2.police.curfew_active(), "pass is saved")
	s.clock.advance(61)
	t.check(s.police.curfew_active(), "pass runs out after an hour")
