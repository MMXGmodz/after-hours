extends RefCounted
## Fixed smoke test for the whole M1 loop, driven only through session commands:
## start -> buy -> mix -> bottle -> sell -> profit -> upgrade -> save -> reload.
var t

func test_full_m1_loop() -> void:
	var s := TestHelpers.session(2024)
	var start_cash := s.wallet.cash
	t.eq(s.current_quest()["id"], "tut_buy", "tutorial starts with buying")
	# --- buy
	t.check(s.buy("glowspore", 4)["ok"], "buy spores")
	t.check(s.buy("resin", 2)["ok"], "buy resin")
	t.check(s.buy("vial", 8)["ok"], "buy vials")
	t.eq(s.current_quest()["id"], "tut_mix", "buy quest done")
	# --- mix (move ingredients from player into vat input)
	var vat: Station = s.stations["room_vat"]
	for i in s.player_inv.size():
		var st := s.player_inv.get_slot(i)
		if st != null and st.id in ["glowspore", "resin"]:
			s.transfer(s.player_inv, i, vat.input)
	t.check(s.station_start("room_vat", "mix_lumen", 20)["ok"], "start mixing (good minigame)")
	s.advance_minutes(60)
	t.eq(s.collect_output("room_vat"), 8, "collect 8 raw lumen")
	t.eq(s.current_quest()["id"], "tut_bottle", "mix quest done")
	# --- bottle
	var bench: Station = s.stations["room_bench"]
	for i in s.player_inv.size():
		var st := s.player_inv.get_slot(i)
		if st != null and st.id in ["raw_lumen", "vial"]:
			s.transfer(s.player_inv, i, bench.input)
	t.check(s.station_start("room_bench", "bottle_lumen")["ok"], "start bottling")
	s.advance_minutes(40)
	t.eq(s.collect_output("room_bench"), 8, "8 vials")
	t.eq(s.current_quest()["id"], "tut_first_sale", "bottle quest done")
	# --- sell: tutorial created an offer from Otto
	var offers := s.open_deals()
	t.eq(offers.size(), 1, "Otto asks for a deal")
	var x: Deal = offers[0]
	t.check(s.accept_deal(x.id)["ok"], "accept")
	s.advance_minutes(25)
	var r := s.deliver(x.id)
	t.check(r["ok"], "delivered")
	t.check(s.customers["juno"].unlocked, "second customer unlocked after first sale")
	# --- earn enough for the upgrade by serving more deals
	var guard := 0
	while s.wallet.cash < 280 + 40 and guard < 40:
		guard += 1
		_produce_batch(s)
		for d in s.open_deals():
			if d.status == Deal.Status.OFFERED:
				s.accept_deal(d.id)
		s.advance_minutes(30)
		for d in s.open_deals():
			if d.status == Deal.Status.ACCEPTED and s.deliverable_units(d) >= d.qty:
				s.deliver(d.id)
		s.advance_minutes(90)
		if OS.get_environment("AH_VERBOSE") != "":
			print("  iter %d day %d %s cash %d rank %d xp %d deals %d vials %d" % [guard, s.clock.day(), s.clock.time_string(), s.wallet.cash, s.rank, s.xp, s.stats["deals_done"], s.player_inv.count_family(s.db.family_products("lumen"))])
	t.check(s.wallet.cash > start_cash, "profit made (cash %d > %d)" % [s.wallet.cash, start_cash])
	t.check(s.rank >= 1, "reached rank 1 for the Pro vat")
	# --- upgrade (shop must be open)
	while not s.shop_open():
		s.advance_minutes(30)
	var up := s.buy_equipment("vat_pro")
	t.check(up["ok"], "bought Pro vat: %s" % str(up))
	t.eq(s.stations["room_vat"].type_id, "vat_pro", "station upgraded")
	# --- save and reload
	t.check(SaveSystem.save(s, "t_smoke"), "save")
	var s2 := GameSession.new(TestHelpers.db())
	t.check(SaveSystem.load_into(s2, "t_smoke"), "reload")
	t.eq(s2.stations["room_vat"].type_id, "vat_pro", "upgrade persisted")
	t.eq(s2.wallet.cash, s.wallet.cash, "cash persisted")
	t.eq(s2.quests["main"], s.quests["main"], "quest progress persisted")
	t.eq(s2.world_count("lumen_vial"), s.world_count("lumen_vial"), "products persisted")

func _produce_batch(s: GameSession) -> void:
	if not s.shop_open():
		return
	if s.wallet.cash < 40 or s.player_inv.count_family(s.db.family_products("lumen")) >= 12:
		return
	s.buy("glowspore", 4)
	s.buy("resin", 2)
	s.buy("vial", 8)
	var vat: Station = s.stations["room_vat"]
	for i in s.player_inv.size():
		var st := s.player_inv.get_slot(i)
		if st != null and st.id in ["glowspore", "resin"]:
			s.transfer(s.player_inv, i, vat.input)
	s.station_start("room_vat", "mix_lumen", 20)
	s.advance_minutes(60)
	s.collect_output("room_vat")
	var bench: Station = s.stations["room_bench"]
	for i in s.player_inv.size():
		var st := s.player_inv.get_slot(i)
		if st != null and st.id in ["raw_lumen", "vial"]:
			s.transfer(s.player_inv, i, bench.input)
	s.station_start("room_bench", "bottle_lumen")
	s.advance_minutes(40)
	s.collect_output("room_bench")
