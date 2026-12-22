extends RefCounted
var t

func _reload(s: GameSession) -> GameSession:
	var d: Dictionary = JSON.parse_string(JSON.stringify(s.to_dict()))
	var n := GameSession.new(TestHelpers.db(), 1)
	n.load_dict(d)
	return n

func test_clothes_change_the_look_and_survive_saving() -> void:
	var s := TestHelpers.session()
	s.wallet.cash = 1000
	t.eq(s.wardrobe.look()["shirt"], Wardrobe.BASE["shirt"], "starts plain")
	t.check(s.wardrobe.buy("hoodie_neon")["ok"], "buys a hoodie")
	t.check(not s.wardrobe.buy("hoodie_neon")["ok"], "only once")
	t.eq(s.wardrobe.look()["shirt"], "#38d06b", "hoodie shows")
	s.wardrobe.buy("fedora")
	var n := _reload(s)
	t.eq(n.wardrobe.look()["hair_style"], "fedora", "hat survives a reload")
	n.wardrobe.wear("fedora")
	t.eq(n.wardrobe.look()["hair_style"], "short", "taking it off shows the hair")
	t.check(n.wardrobe.charm() > 0.0 and n.wardrobe.charm() <= 0.1, "style helps a little")

func test_new_outfit_cools_a_search_once() -> void:
	var s := TestHelpers.session()
	s.wallet.cash = 1000
	s.police.at_least(3)
	var h := s.police.heat
	s.wardrobe.buy("tee_red")
	t.check(s.police.heat < h * 0.6, "search cools")
	h = s.police.heat
	s.wardrobe.buy("tee_white")
	t.eq(s.police.heat, h, "not twice in a row")

func test_buying_and_leasing_cars() -> void:
	var s := TestHelpers.session()
	t.eq(s.fleet.buy("harrow", 0)["err"], "err.rank_locked", "needs a rank")
	s.rank = 4
	t.eq(s.fleet.buy("harrow", 0)["err"], "err.no_money", "needs money")
	s.wallet.bank = 20000
	var r := s.fleet.buy("harrow", 1)
	t.check(r["ok"], "bought")
	var l := s.fleet.lease("docker", 0)
	t.check(l["ok"], "leased")
	t.eq(int(l["cost"]), 820, "deposit is a tenth")
	(s.fleet.trunks[int(l["id"])] as Inventory).add("resin", 7)
	var n := _reload(s)
	t.eq(n.fleet.cars.size(), 2, "both saved")
	t.eq((n.fleet.trunks[int(l["id"])] as Inventory).count("resin"), 7, "trunk saved")
	t.eq((n.fleet.trunks[int(l["id"])] as Inventory).size(), 60, "truck has a big trunk")

func test_unpaid_lease_is_taken_back() -> void:
	var s := TestHelpers.session()
	s.rank = 4
	s.wallet.bank = 5000
	s.wallet.cash = 0
	var id := int(s.fleet.lease("bandit", 0)["id"])
	var before := s.fleet.buyout_price(id)
	s.fleet.morning()
	t.check(s.fleet.buyout_price(id) < before, "paid rates lower the buy-out")
	s.wallet.bank = 0
	s.fleet.morning()
	t.eq(s.fleet.cars.size(), 1, "one missed rate is a warning")
	s.fleet.morning()
	t.eq(s.fleet.cars.size(), 0, "the second takes the car")

func test_pawn_buys_lends_and_sells() -> void:
	var s := TestHelpers.session()
	s.player_inv.add("v_watch", 2)
	var offer := s.pawn.offer_for("v_watch")
	t.check(offer >= 60 and offer <= 130, "fair offer: %d" % offer)
	var cash := s.wallet.cash
	t.check(s.pawn.sell(0)["ok"], "sold one")
	t.eq(s.wallet.cash, cash + offer, "paid")
	t.check(s.pawn.pawn(0)["ok"], "pawned one")
	t.eq(s.player_inv.count("v_watch"), 0, "both gone")
	t.check(s.pawn.redeem(0)["ok"], "redeemed")
	t.eq(s.player_inv.count("v_watch"), 1, "watch is back")
	s.pawn.pawn(0)
	s.clock.total_minutes += 5 * 1440
	s.pawn.morning()
	t.eq(s.pawn.tickets.size(), 0, "ticket lapses")
	t.check(s.pawn.stock().any(func(e: Dictionary) -> bool: return e["id"] == "v_watch"), "and is on sale")
	s.wallet.cash = 3000
	var st := s.pawn.stock()
	for i in st.size():
		if String(st[i]["id"]).begins_with("w_"):
			t.check(s.pawn.buy(i)["ok"], "weapon bought")
			t.eq(s.pawn.buy(i)["err"], "err.sold_out", "only one there")
			break
	var n := _reload(s)
	t.eq(n.pawn.sold.size(), 1, "sold goods stay sold after loading")

func test_all_weapons_turn_up() -> void:
	var s := TestHelpers.session()
	var seen := {}
	for d in 12:
		s.clock.total_minutes = d * 1440 + 600
		for e in s.pawn.stock():
			if String(e["id"]).begins_with("w_"):
				seen[e["id"]] = true
	t.eq(seen.size(), 8, "all eight weapons can be bought")

func test_combat_rules() -> void:
	var s := TestHelpers.session()
	t.check(s.combat.roll_damage("w_machete") > s.combat.roll_damage("w_tennis"), "weapons differ")
	s.combat.on_attack("passer", false, "civil")
	t.check(s.police.heat > 10.0, "witnesses call the Wardens")
	s.combat.on_attack("warden", true, "police")
	t.check(s.police.level() >= 4, "knocking out a Warden is serious")
	s.combat.on_attack("gang", true, "")
	t.check(s.combat.gang_angry(), "the gang remembers")
	s.wallet.cash = 500
	t.check(not s.combat.hurt(60.0), "still standing")
	t.check(s.combat.hurt(60.0), "knocked out")
	t.eq(s.wallet.cash, 400, "robbed of a fifth")
	t.eq(s.combat.hp, 50.0, "wakes up half fit")
	s.advance_minutes(60)
	t.check(s.combat.hp > 70.0, "recovers")

func test_finds_once_a_day() -> void:
	var s := TestHelpers.session()
	t.eq(s.finds.today().size(), Finds.PER_DAY, "things lie around")
	t.check(s.finds.take(0)["ok"], "picked up")
	t.check(not s.finds.take(0)["ok"], "gone")
	s.clock.total_minutes += 1440
	t.check(s.finds.take(0)["ok"], "new day, new things")
