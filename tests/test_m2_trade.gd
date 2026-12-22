extends RefCounted
var t

func _s(seed: int = 21) -> GameSession:
	var s := TestHelpers.session(seed)
	for cid in s.customers:
		s.customers[cid].unlocked = true
	return s

func test_pulse_family_deal_needs_pulse_chips() -> void:
	var s := _s()
	var x := s.create_offer("wren", 2)
	t.eq(x.family, "pulse", "wren buys pulse")
	s.accept_deal(x.id)
	s.player_inv.add("lumen_vial", 5, 90)
	s.advance_minutes(30)
	t.eq(s.deliver(x.id)["err"], "err.not_enough_product", "lumen does not count for pulse")
	s.player_inv.add("pulse_chip", 2, 60)
	t.check(s.deliver(x.id)["ok"], "pulse delivered")

func test_effect_request_requires_effect_and_pays_more() -> void:
	var s := _s()
	var plain := s.create_offer("juno", 2)
	s.decline_deal(plain.id)
	var x := s.create_offer("juno", 2, "violet")
	t.check(x.price > plain.price, "effect request pays more (%d > %d)" % [x.price, plain.price])
	s.accept_deal(x.id)
	s.advance_minutes(30)
	s.player_inv.add("lumen_vial", 2, 80)
	t.eq(s.deliver(x.id)["err"], "err.not_enough_product", "plain vials refused")
	s.player_inv.add("lumen_vial", 2, 80, "violet")
	var r := s.deliver(x.id)
	t.check(r["ok"], "violet delivered")
	t.check(int(r["tip"]) > 0, "liked effect tips")
	t.eq(s.player_inv.count("lumen_vial"), 2, "plain vials kept")

func test_complaint_refund_and_ignore() -> void:
	var s := _s()
	var x := s.create_offer("otto", 2)
	s.accept_deal(x.id)
	s.advance_minutes(30)
	s.player_inv.add("lumen_vial", 2, 21)  # barely above Otto's 20
	s.deliver(x.id)
	t.eq(x.complaint, Deal.Complaint.OPEN, "complaint opened")
	var cash := s.wallet.cash
	var trust: float = s.customers["otto"].trust
	t.check(s.refund_complaint(x.id)["ok"], "refund")
	t.eq(s.wallet.cash, cash - x.refund, "refund paid")
	t.check(s.customers["otto"].trust > trust, "trust restored a bit")
	var y := s.create_offer("otto", 2)
	s.accept_deal(y.id)
	s.advance_minutes(30)
	s.player_inv.add("lumen_vial", 2, 21)
	s.deliver(y.id)
	trust = s.customers["otto"].trust
	s.advance_minutes(GameSession.COMPLAINT_HOURS * 60 + 1)
	t.eq(y.complaint, Deal.Complaint.IGNORED, "unanswered complaint ignored")
	t.check(s.customers["otto"].trust < trust, "ignoring costs trust")

func test_referral_unlocks_friend() -> void:
	var s := TestHelpers.session(4)
	s.customers["otto"].unlocked = true
	s.customers["otto"].trust = 0.6
	t.check(not s.customers["pike"].unlocked, "pike locked")
	for i in 3:
		var x := s.create_offer("otto", 2)
		s.accept_deal(x.id)
		s.advance_minutes(30)
		s.player_inv.add("lumen_vial", 2, 70)
		s.deliver(x.id)
	t.check(s.customers["pike"].unlocked, "otto referred pike")
	t.check(not s.customers["ines"].unlocked, "juno's friend still locked")

func test_supplier_order_arrives_at_drop() -> void:
	var s := TestHelpers.session(6)
	t.eq(s.place_order("vex", {"glowspore": 10})["err"], "err.rank_locked", "needs rank 1")
	s.add_xp(150)
	t.eq(s.place_order("vex", {"vial": 5})["err"], "err.order_too_small", "minimum order")
	s.wallet.cash = 500
	var r := s.place_order("vex", {"glowspore": 10, "resin": 5})
	t.check(r["ok"], "ordered")
	t.eq(int(r["cost"]), 10 * 8 + 5 * 5, "bulk prices")
	var drop: Inventory = s.storages["laundry_drop"]["inv"]
	s.advance_minutes(119)
	t.eq(drop.count("glowspore"), 0, "not yet")
	s.advance_minutes(1)
	t.eq(drop.count("glowspore"), 10, "arrived")
	t.eq(drop.count("resin"), 5, "arrived")
	t.eq(int(s.stats["orders_received"]), 1, "counted")

func test_order_waits_if_drop_full_without_loss() -> void:
	var s := TestHelpers.session(6)
	s.add_xp(150)
	s.wallet.cash = 2000
	var drop: Inventory = s.storages["laundry_drop"]["inv"]
	for i in drop.size():
		drop.add("ash_bloom", 50)
	s.place_order("vex", {"glowspore": 20})
	s.advance_minutes(121)
	t.eq(String(s.orders[0]["status"]), "waiting", "waiting for space")
	drop.take_from_slot(0)
	s.advance_minutes(1)
	t.eq(drop.count("glowspore"), 20, "delivered after space")
	t.eq(String(s.orders[0]["status"]), "delivered", "status delivered")

func test_desk_unlocks_wren_and_pulse_chain() -> void:
	var s := TestHelpers.session(9)
	s.add_xp(150)
	s.wallet.cash = 1000
	t.check(s.buy_equipment("desk_basic")["ok"], "buy desk")
	t.check(s.stations.has("room_desk"), "desk station exists")
	t.check(s.customers["wren"].unlocked, "wren unlocked by desk")
	var desk: Station = s.stations["room_desk"]
	desk.input.add("blank_board", 2)
	desk.input.add("copper_wire", 4)
	t.check(s.station_start("room_desk", "solder_pulse", 10)["ok"], "solder")
	s.advance_minutes(45)
	t.eq(desk.output.count("raw_pulse", 65), 4, "4 raw pulse q65 (50+5+10)")

func test_schedule_places() -> void:
	var s := TestHelpers.session(1)
	# day 0 07:00: Juno at home (0..9), then kessler at 9, mural at 10
	t.eq(s.customer_place("juno"), "juno_home", "07:00 home")
	s.advance_minutes(2 * 60 + 5)
	t.eq(s.customer_place("juno"), "kessler", "09:05 shopping")
	s.advance_minutes(60)
	t.eq(s.customer_place("juno"), "mural_wall", "10:05 at the wall")
	s.customers["juno"].unlocked = true
	var x := s.create_offer("juno", 2)
	s.accept_deal(x.id)
	t.eq(s.customer_place("juno"), "mural_wall", "deal spot wins")

func test_side_quest_rewards() -> void:
	var s := TestHelpers.session(3)
	s.customers["otto"].unlocked = true
	s.customers["otto"].trust = 0.69
	var cash := s.wallet.cash
	var x := s.create_offer("otto", 2)
	s.accept_deal(x.id)
	s.advance_minutes(30)
	s.player_inv.add("lumen_vial", 2, 90)
	s.deliver(x.id)
	t.check("side_regular" in s.quests["side_done"], "trust 70 side quest done")
	t.check(s.wallet.cash >= cash + x.total() + 50, "reward paid")
