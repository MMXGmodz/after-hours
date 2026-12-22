extends RefCounted
var t

func _s() -> GameSession:
	var s := TestHelpers.session(77)
	s.rank = 4
	s.wallet.cash = 20000
	s.wallet.bank = 20000
	return s

func _at(s: GameSession, hour: int) -> void:
	s.clock.total_minutes = s.clock.day() * 1440 + hour * 60

func _reload(s: GameSession) -> GameSession:
	var d: Dictionary = JSON.parse_string(JSON.stringify(s.to_dict()))
	var n := GameSession.new(TestHelpers.db(), 1)
	n.load_dict(d)
	return n

func test_licence_first_then_guns() -> void:
	var s := _s()
	_at(s, 11)
	t.eq(s.guns.buy("g_heron", false)["err"], "err.licence_needed", "no licence, no gun")
	s.rank = 0
	t.eq(s.guns.buy_licence()["err"], "err.licence_rank", "licence needs a rank")
	s.rank = 4
	t.check(s.guns.buy_licence()["ok"], "licence bought")
	t.check(s.guns.buy("g_heron", false)["ok"], "gun bought")
	t.eq(s.guns.buy("g_stub", false)["err"], "err.not_sold", "no illegal guns over the counter")
	t.check(not s.guns.contraband("g_heron"), "licensed gun is fine")
	_at(s, 22)
	t.eq(s.guns.buy("g_heron", false)["err"], "err.shop_closed", "closed at night")

func test_back_room_is_night_and_cash_only() -> void:
	var s := _s()
	_at(s, 12)
	t.eq(s.guns.buy("g_stub", true)["err"], "err.shop_closed", "keel closed by day")
	_at(s, 23)
	t.check(s.guns.buy("g_stub", true)["ok"], "no licence needed")
	t.check(s.guns.contraband("g_stub"), "illegal gun is contraband")
	s.wallet.cash = 0
	t.eq(s.guns.buy("g_sawney", true)["err"], "err.no_cash", "cash only")
	t.check(s.guns.price("ammo_pistol", true) > s.guns.price("ammo_pistol", false), "ammo dearer there")

func test_magazine() -> void:
	var s := _s()
	s.player_inv.add("g_heron", 1)
	t.check(not s.guns.fire("g_heron"), "empty gun does not fire")
	s.player_inv.add("ammo_pistol", 50)
	var mag := int(s.guns.gun("g_heron")["mag"])
	t.eq(s.guns.reload("g_heron"), mag, "full magazine")
	t.check(s.guns.fire("g_heron"), "fires")
	t.eq(s.guns.rounds("g_heron"), mag - 1, "one round gone")
	t.eq(s.guns.spare("g_heron"), 50 - mag, "rounds came from the pockets")
	var r := _reload(s)
	t.eq(r.guns.rounds("g_heron"), mag - 1, "magazine saved")

func test_shots_have_consequences() -> void:
	var s := _s()
	s.guns.on_shot("g_heron", "", 3, true)
	t.eq(s.police.heat, 0.0, "range is allowed")
	s.guns.on_shot("g_heron", "police", 3, false)
	t.check(s.police.level() >= 3, "firing in front of a Warden")
	s.police.cool(0.0)
	s.guns.licence_day = 0
	s.guns.on_hit("warden", false, "police", "")
	t.check(s.police.level() >= 4 and not s.guns.licensed(), "shooting a Warden costs the licence")
	t.eq(s.guns.licence_error() != "", true, "blocked for a while")

func test_asking_price_and_listing() -> void:
	var s := _s()
	var sug := s.market.suggested("lumen_vial")
	t.eq(s.market.price("lumen_vial"), sug, "default is the suggestion")
	s.stats["produced"]["lumen_vial"] = 5
	for cid in s.customers:
		s.customers[cid].unlocked = true
	var a := s.create_offer("juno", 2)
	s.decline_deal(a.id)
	s.market.set_price("lumen_vial", sug * 9)
	t.eq(s.market.price("lumen_vial"), sug * 2, "capped at twice the suggestion")
	var b := s.create_offer("juno", 2)
	t.check(b.price > a.price, "higher price, higher offer (%d > %d)" % [b.price, a.price])
	t.check(s.market.walk_away("juno") > 0.0, "some walk away")
	s.market.set_listed("lumen_vial", false)
	t.check(not s.market.family_open("lumen"), "nothing listed")
	s.market.toggle_fav("lumen_vial")
	var r := _reload(s)
	t.check(not r.market.listed("lumen_vial") and r.market.fav.has("lumen_vial") and r.market.price("lumen_vial") == sug * 2, "price list saved")

func test_addiction_grows_and_fades() -> void:
	var s := _s()
	s.market.on_use("juno", "meth", 3)
	var a: float = s.customers["juno"].addiction
	t.check(a > 0.0, "hooked a little")
	s.market.morning()
	t.check(s.customers["juno"].addiction < a, "fades")
	s.market.on_use("juno", "meth", 3)
	t.check(absf(_reload(s).customers["juno"].addiction - s.customers["juno"].addiction) < 0.001, "saved")

func test_night_market() -> void:
	var s := _s()
	_at(s, 12)
	t.eq(s.night_market.buy(0)["err"], "err.shop_closed", "closed by day")
	_at(s, 23)
	t.check(s.night_market.is_open(), "open at night")
	t.eq(s.night_market.stock().size(), BlackMarket.LOTS, "ten lots")
	var e: Dictionary = s.night_market.stock()[0]
	t.check(s.night_market.buy(0)["ok"], "lot bought")
	t.eq(s.player_inv.count(e["id"]), int(e["qty"]), "goods in the pockets")
	t.eq(s.night_market.buy(0)["err"], "err.sold_out", "only once")
	var r := _reload(s)
	t.check(r.night_market.is_sold(0) and not r.night_market.is_sold(1), "sold lots saved")
	t.eq(String(r.night_market.stock()[3]["id"]), String(s.night_market.stock()[3]["id"]), "same goods after loading")
	s.player_inv.add("cocaine", 10, 70)
	var slot := -1
	for i in s.player_inv.size():
		var st := s.player_inv.get_slot(i)
		if st != null and st.id == "cocaine":
			slot = i
	var cash := s.wallet.cash
	t.check(int(s.night_market.sell_bulk(slot, 10)["got"]) == s.wallet.cash - cash and s.wallet.cash > cash, "bulk sale pays")
	s.police.at_least(3)
	t.check(s.night_market.buy_papers()["ok"], "file bought")
	t.eq(s.police.level(), 0, "file gone")

func test_deep_app_order_arrives() -> void:
	var s := _s()
	_at(s, 14)
	var n := s.orders.size()
	t.check(s.night_market.order(1)["ok"], "ordered by day")
	t.eq(s.orders.size(), n + 1, "order placed")
	s.advance_minutes(BlackMarket.APP_MINUTES + 5)
	t.check(String(s.orders[-1]["status"]) != "pending", "arrived")

func test_parcel_service() -> void:
	var s := _s()
	t.eq(s.mail.order({}, "room", false)["err"], "err.cart_empty", "empty cart")
	for c in MailOrder.CATS:
		t.check(s.mail.catalog(c).size() > 1, "goods in " + c)
	var cart := {"uv_frame": 2, "baggie": 40}
	var cost := s.mail.total(cart, true)
	var before := s.wallet.cash + s.wallet.bank
	t.check(s.mail.order(cart, "room", true)["ok"], "ordered")
	t.eq(before - s.wallet.cash - s.wallet.bank, cost, "charged once")
	var id := int(s.mail.parcels[0]["id"])
	t.check(not s.mail.unpack(id)["ok"], "not there yet")
	s = _reload(s)
	s.advance_minutes(MailOrder.EXPRESS_MIN + 1)
	t.check(s.mail.parcels[0]["there"], "arrived after loading")
	t.check(s.mail.unpack(id)["ok"], "unpacked")
	t.eq(s.player_inv.count("baggie"), 40, "bags in the pockets")
	t.eq(int(s.mail.store["uv_frame"]), 2, "frames in store")
	t.check(s.mail.parcels.is_empty(), "box gone")
	s.wallet.cash = 0
	var r := s.buy_furniture("uv_frame", "room", 0, 0, 0.0, true)
	t.check(r["ok"], "set up for free")
	t.eq(int(s.mail.store["uv_frame"]), 1, "one left")
	t.check(s.store_furniture(String(s.furniture.keys()[-1]))["ok"], "back into store")
	t.eq(int(s.mail.store["uv_frame"]), 2, "two again")
	t.eq(s.wallet.cash, 0, "storing pays nothing")

func test_parcel_keeps_what_does_not_fit() -> void:
	var s := _s()
	for i in s.player_inv.size() - 1:
		s.player_inv.add("v_guitar", int(s.db.item("v_guitar").get("max_stack", s.db.item("v_guitar").get("stack", 50))))
	var free := s.player_inv.space_for("baggie")
	s.mail.order({"baggie": free + 5}, "room", true)
	s.advance_minutes(60)
	var r := s.mail.unpack(int(s.mail.parcels[0]["id"]))
	t.check(r["ok"] and not r["empty"], "partly unpacked")
	t.eq(int(s.mail.parcels[0]["items"]["baggie"]), 5, "rest stays in the box")

func test_pat_down() -> void:
	var s := _s()
	s.player_inv.add("cocaine", 3, 60)
	var b := BodySearch.new(s)
	while not b.done:
		b.update(0.05, -1)
	t.eq(b.found, 0, "found when not hidden")
	b = BodySearch.new(s)
	while not b.done:
		b.update(0.05, 0)
	t.check(b.clean(), "hidden in time")
	s.police.at_least(2)
	t.check(s.police.only_search(), "two badges: pat-down")
	s.police.search_clean()
	t.eq(s.police.level(), 0, "file closed")
	s.police.at_least(4)
	t.check(not s.police.only_search(), "four badges: straight to the station")

func test_unpack_goods() -> void:
	var s := _s()
	s.player_inv.add("coke_brick", 1, 66)
	t.check(s.can_unpack(0), "brick opens")
	t.check(s.unpack_item(0)["ok"], "opened")
	t.eq(s.player_inv.count("cocaine"), 10, "ten portions")
	t.check(not s.can_unpack(0), "loose goods can't be opened")
	s = _s()
	s.player_inv.add("lumen_vial", 4, 80)
	s.unpack_item(0, 3)
	t.eq([s.player_inv.count("lumen_vial"), s.player_inv.count("raw_lumen"), s.player_inv.count("vial")], [1, 3, 3], "vials emptied")

func test_camper_board_and_tips() -> void:
	var s := _s()
	var n := s.finds.rv_left().size()
	for i in n:
		s.finds.rv_take(i)
	t.eq(s.finds.rv_left().size(), 0, "camper empty")
	t.eq(_reload(s).finds.rv_left().size(), 0, "stays empty after loading")
	t.eq(int(s.mail.store.get("uv_frame", 0)), 1, "grow frame in store")
	s.clock.total_minutes += 1440 * Finds.RV_DAYS
	t.eq(s.finds.rv_left().size(), n, "new things after some days")
	for i in 3:
		s.finds.morning()
	t.check(s.finds.known("rv") and s.finds.known("market") and s.finds.known("keel"), "Mara told you")
	t.check(s.finds.take_board()["ok"], "board found")
	t.eq(s.best_ride(), "board_drift", "you ride it")

func test_six_boards() -> void:
	var s := _s()
	var boards := s.db.vehicles.keys().filter(func(v: Variant) -> bool: return bool(s.db.vehicles[v].get("board", false)))
	t.eq(boards.size(), 6, "six boards")
	for b in boards:
		if not bool(s.db.vehicles[b].get("found", false)):
			t.check(s.buy_vehicle(b)["ok"], "bought " + String(b))
	s.flags["ride"] = "skateboard"
	t.eq(_reload(s).best_ride(), "skateboard", "chosen board is saved")

func test_uv_frames_help_beds() -> void:
	var s := _s()
	s.rent_property("barn")
	t.eq(s.grow_light_bonus("barn_bed1"), 0, "no lamp, no bonus")
	for k in 4:
		s.mail.store["uv_frame"] = 1
		s.buy_furniture("uv_frame", "barn", k, 0, 0.0, true)
	t.eq(s.grow_light_bonus("barn_bed1"), 9, "three lamps count")
	t.eq(s.grow_light_bonus("barn_press"), 0, "only beds profit")

func test_stack_limit() -> void:
	var s := _s()
	for id in s.db.items:
		t.check(int(s.db.items[id]["max_stack"]) <= 50, "%s stacks to 50 at most" % id)
