extends RefCounted
## Hash & extracts line: garage property, its stations, recipes, product deals.
var t

func _ready_session() -> GameSession:
	var s := TestHelpers.session(11)
	while s.clock.hour() < 12:
		s.advance_minutes(30)
	s.wallet.cash = 5000
	s.add_xp(400)  # rank 2
	return s

func test_garage_gates_equipment() -> void:
	var s := TestHelpers.session(11)
	while s.clock.hour() < 12:
		s.advance_minutes(30)
	s.wallet.cash = 5000
	t.eq(String(s.rent_property("garage")["err"]), "err.rank_locked", "garage needs rank 2")
	s.add_xp(400)
	t.eq(String(s.buy_equipment("sieve_basic")["err"]), "err.needs_garage", "sieve needs the garage")
	var cash := s.wallet.cash
	t.check(s.rent_property("garage")["ok"], "rented")
	t.eq(s.wallet.cash, cash - 350, "deposit paid")
	t.check(s.storages.has("garage_rack"), "rack storage created")
	t.check(s.buy_equipment("sieve_basic")["ok"], "sieve bought")
	t.check(s.stations.has("garage_sieve"), "station placed in garage")
	t.check(s.customers["dima"].unlocked, "Dima unlocks with the sieve")

func test_daily_rent_includes_garage() -> void:
	var s := _ready_session()
	s.rent_property("garage")
	var cash := s.wallet.cash
	s.sleep_until_morning()
	t.eq(s.wallet.cash, cash - GameSession.RENT_PER_DAY - 40, "room + garage rent")

func test_chain_dry_to_hash_and_mousse() -> void:
	var s := _ready_session()
	s.rent_property("garage")
	s.buy_equipment("sieve_basic")
	s.buy_equipment("press_basic")
	s.buy_equipment("freezer_basic")
	var sieve: Station = s.stations["garage_sieve"]
	sieve.input.add("haze_herb", 6)
	t.check(s.station_start("garage_sieve", "sift_haze", 10)["ok"], "sift")
	s.advance_minutes(60)
	t.eq(sieve.output.count("haze_sift"), 4, "4 dry sift")
	var press: Station = s.stations["garage_press"]
	sieve.output.transfer_slot_to(0, press.input)
	t.check(s.station_start("garage_press", "press_block")["ok"], "press")
	s.advance_minutes(60)
	t.eq(press.output.count("haze_block"), 2, "2 hash from 4 dry sift")
	var fr: Station = s.stations["garage_freezer"]
	fr.input.add("haze_herb", 9)
	fr.input.add("frost_pack", 3)
	t.check(s.station_start("garage_freezer", "freeze_sift")["ok"], "freeze")
	s.advance_minutes(200)
	t.eq(fr.output.count("frost_sift"), 6, "6 frozen")
	press.output.clear()
	fr.output.transfer_slot_to(0, press.input)
	t.check(s.station_start("garage_press", "press_mousse")["ok"], "la mousse")
	s.advance_minutes(120)
	t.eq(press.output.count("haze_mousse"), 4, "3 frozen -> 2 mousse, twice")

func test_static_needs_pro_sieve() -> void:
	var s := _ready_session()
	s.rent_property("garage")
	s.buy_equipment("sieve_basic")
	var sieve: Station = s.stations["garage_sieve"]
	t.check(not ("static_sift" in sieve.recipes()), "basic sieve cannot make static")
	sieve.input.add("frost_sift", 2, 70)
	t.eq(String(s.station_start("garage_sieve", "static_sift")["err"]), "err.station_tier", "tier error")
	s.add_xp(1000)
	t.check(s.buy_equipment("sieve_pro")["ok"], "pro sieve")
	t.check(s.station_start("garage_sieve", "static_sift")["ok"], "static on pro")

func test_pressing_averages_quality() -> void:
	var db := TestHelpers.db()
	var st := Station.new("p", "press_basic", db)
	st.input.add("haze_sift", 1, 40)
	st.input.add("haze_sift", 1, 80)
	t.check(st.start("press_block"), "start")
	st.tick(60)
	t.eq(st.output.count("haze_block"), 1, "one block, not two")
	t.eq(st.output.count("haze_block", 60), 1, "average quality 60")

func test_product_deal_and_stars() -> void:
	var s := _ready_session()
	s.customers["dima"].unlocked = true
	var x := s.create_offer("dima")
	t.eq(x.family, "haze", "hash family")
	t.eq(x.product, "haze_block", "first wanted product before anything was made")
	t.eq(s.deal_product_name(x), s.db.item_name("haze_block"), "named by product")
	s.player_inv.add("haze_sift", 9, 90)
	t.eq(s.deliverable_units(x), 0, "dry sift does not count for a hash order")
	s.player_inv.add("haze_block", 9, 90)
	t.eq(s.deliverable_units(x), 9, "hash counts")
	t.eq(s.db.grade_text("haze_block", 90), "★★★★★★", "6 stars")
	t.eq(s.db.grade_text("haze_block", 30), "★★", "2 stars")
