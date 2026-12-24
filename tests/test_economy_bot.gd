extends RefCounted
## Balancing bot: plays 10 in-game days with a simple, honest strategy
## (Lumen + infusions, then the soldering desk and Pulse chips, accepts every
## offer, refunds complaints). Guards against economy regressions in both
## directions: the game must stay winnable, and must not explode.
## AH_VERBOSE=1 prints a per-day table.
var t
const DAYS := 10

func test_ten_day_economy() -> void:
	var s := TestHelpers.session(4711)
	var start_cash := s.wallet.cash
	var daily: Array = []
	var last_day := s.clock.day()
	var day_start_cash := s.wallet.cash
	var min_cash := s.wallet.cash
	var guard := 0
	while s.clock.day() < DAYS and guard < 2000:
		guard += 1
		_step(s)
		min_cash = mini(min_cash, s.wallet.cash)
		if s.clock.day() != last_day:
			daily.append({"day": last_day, "delta": s.wallet.cash - day_start_cash, "cash": s.wallet.cash,
				"rank": s.rank, "quest": int(s.quests["main"]), "deals": int(s.stats["deals_done"]), "found": s.variants_discovered_count()})
			last_day = s.clock.day()
			day_start_cash = s.wallet.cash
	if OS.get_environment("AH_VERBOSE") != "":
		for d in daily:
			print("  day %d  %+5d $  cash %5d  rank %d  quest %2d  deals %3d  blends %d  %s" % [d["day"], d["delta"], d["cash"], d["rank"], d["quest"], d["deals"], d["found"], str(s.wallet.summary_by_category(int(d["day"])))])
		print("  pulse deals %d, refunds %d, debt %d" % [_family_deals(s, "pulse"), int(s.stats.get("refunds", 0)), s.debt])
	t.check(s.wallet.cash > start_cash, "profit over 10 days (%d > %d)" % [s.wallet.cash, start_cash])
	t.check(s.rank >= 2, "reaches rank 2 within 10 days (rank %d)" % s.rank)
	var qids: Array = s.main_quests().map(func(q): return String(q["id"]))
	t.check(int(s.quests["main"]) > qids.find("m2_pulse"), "desk + pulse chain done (main quest %d)" % int(s.quests["main"]))
	t.check(_family_deals(s, "pulse") >= 1, "sold Pulse chips at least once")
	t.check(s.variants_discovered_count() >= 2, "discovered blends: %d" % s.variants_discovered_count())
	var late := 0
	for d in daily.slice(5):
		late += int(d["delta"])
	var avg := late / maxi(1, daily.slice(5).size())
	t.check(avg >= 40, "late-game daily profit not too low (avg %d $/day)" % avg)
	t.check(avg <= 2500, "late-game daily profit not exploding (avg %d $/day)" % avg)

func _family_deals(s: GameSession, fam: String) -> int:
	var n := 0
	for x in s.deals:
		if x.status == Deal.Status.DONE and x.family == fam:
			n += 1
	return n

func _move_all(s: GameSession, ids: Array, to: Inventory) -> void:
	for i in s.player_inv.size():
		var st := s.player_inv.get_slot(i)
		if st != null and st.id in ids:
			s.transfer(s.player_inv, i, to)

func _step(s: GameSession) -> void:
	for x in s.deals:
		if x.complaint == Deal.Complaint.OPEN:
			s.refund_complaint(x.id)
	# like a player: scrub a station once it gets grimy (costs 10 minutes)
	for uid in s.stations:
		if (s.stations[uid] as Station).dirt >= 20.0:
			s.clean_station(uid)
	if s.shop_open():
		_maybe_buy_desk(s)
		_produce_lumen(s)
		_produce_pulse(s)
	for d in s.open_deals():
		if d.status == Deal.Status.OFFERED:
			s.accept_deal(d.id)
	s.advance_minutes(30)
	for d in s.open_deals():
		if d.status == Deal.Status.ACCEPTED and s.clock.total_minutes >= d.window_start and s.deliverable_units(d) >= d.qty:
			s.deliver(d.id)
	s.advance_minutes(30)
	var h := s.clock.hour()
	if h >= 23 or h < 6:
		s.sleep_until_morning()

func _maybe_buy_desk(s: GameSession) -> void:
	if s.stations["room_vat"].type_id != "vat_pro" and s.rank >= 1 and s.wallet.cash >= 280 + 80:
		s.buy_equipment("vat_pro")
	if not s.stations.has("room_desk") and s.rank >= 1 and s.wallet.cash >= 220 + 120:
		s.buy_equipment("desk_basic")

func _produce_lumen(s: GameSession) -> void:
	if s.wallet.cash < 60 or s.player_inv.count_family(s.db.family_products("lumen")) >= 14:
		return
	var vat: Station = s.stations["room_vat"]
	if vat.is_busy():
		return
	s.buy("glowspore", 4)
	s.buy("resin", 2)
	s.buy("vial", 8)
	_move_all(s, ["glowspore", "resin"], vat.input)
	s.station_start("room_vat", "mix_lumen", 15)
	s.advance_minutes(60)
	s.collect_output("room_vat")
	# infuse half of it once we can afford additives
	if s.rank >= 1 and s.wallet.cash > 120:
		var add := "nightberry" if s.clock.day() % 2 == 0 else "saltglass"
		if s.buy(add, 1)["ok"]:
			var moved := 0
			for i in s.player_inv.size():
				var st := s.player_inv.get_slot(i)
				if st != null and st.id == "raw_lumen" and moved == 0:
					moved = s.transfer(s.player_inv, i, vat.input, 4)
			_move_all(s, [add], vat.input)
			s.station_start("room_vat", "infuse_lumen", 0)
			s.advance_minutes(35)
			s.collect_output("room_vat")
	var bench: Station = s.stations["room_bench"]
	_move_all(s, ["raw_lumen", "vial"], bench.input)
	s.station_start("room_bench", "bottle_lumen")
	s.advance_minutes(40)
	s.collect_output("room_bench")

func _produce_pulse(s: GameSession) -> void:
	if not s.stations.has("room_desk") or s.wallet.cash < 60:
		return
	if s.player_inv.count_family(s.db.family_products("pulse")) >= 8:
		return
	var desk: Station = s.stations["room_desk"]
	s.buy("blank_board", 2)
	s.buy("copper_wire", 4)
	s.buy("chip_case", 4)
	_move_all(s, ["blank_board", "copper_wire"], desk.input)
	s.station_start("room_desk", "solder_pulse", 10)
	s.advance_minutes(95)
	s.collect_output("room_desk")
	var bench: Station = s.stations["room_bench"]
	_move_all(s, ["raw_pulse", "chip_case"], bench.input)
	s.station_start("room_bench", "case_pulse")
	s.advance_minutes(20)
	s.collect_output("room_bench")
