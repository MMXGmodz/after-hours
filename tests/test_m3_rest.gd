extends RefCounted
## Rest of M3: free placement rules, furniture, transport and cleaning
## workers, station grime, reputation per district (Saltwick).
var t

func _s() -> GameSession:
	var s := TestHelpers.session(33)
	s.wallet.cash = 5000
	s.add_xp(900)
	return s

func test_layout_rules() -> void:
	var fp := Layout.footprint(-20.0, -13.0, Vector2(2.0, 0.8), 0)
	t.check(Layout.fits("room", fp, []), "fits in the middle of the room")
	t.check(not Layout.fits("room", Layout.footprint(-22.0, -13.0, Vector2(2.0, 0.8), 0), []), "pokes into the west wall")
	t.check(Layout.fits("room", Layout.footprint(-21.6, -13.0, Vector2(2.0, 0.8), 1), []), "turned 90° it fits against the wall")
	t.check(not Layout.fits("room", Layout.footprint(-18.0, -9.3, Vector2(1.0, 0.6), 0), []), "door strip stays free")
	var other := Layout.footprint(-19.5, -13.0, Vector2(1.0, 1.0), 0)
	t.check(not Layout.fits("room", fp, [other]), "overlap is refused")
	t.check(Layout.fits("room", Layout.footprint(-16.5, -13.0, Vector2(2.0, 0.8), 0), [other]), "next to it is fine")
	t.eq(Layout.area_at(-40.0, 36.0), "barn", "barn floor found")
	t.eq(Layout.area_at(0.0, 0.0), "", "street is no build area")
	t.eq(Layout.quarter_of(-PI / 2), 3, "yaw to quarter turns")

func test_furniture_buy_sell_and_storage() -> void:
	var s := _s()
	var cash := s.wallet.cash
	t.eq(String(s.buy_furniture("plant", "garage", 49, -13)["err"]), "err.not_your_place", "workshop not rented yet")
	var r := s.buy_furniture("metal_shelf", "room", -20, -12)
	t.check(r["ok"], "shelf bought")
	var key := String(r["key"])
	t.eq(s.wallet.cash, cash - 150, "paid 150")
	t.check(s.storages.has(key), "shelf brings its own storage")
	(s.storages[key]["inv"] as Inventory).add("vial", 3)
	t.eq(String(s.sell_furniture(key)["err"]), "err.storage_not_empty", "must be emptied first")
	(s.storages[key]["inv"] as Inventory).clear()
	var back := s.sell_furniture(key)
	t.eq(int(back["refund"]), 75, "half price back")
	t.check(not s.storages.has(key) and not s.furniture.has(key), "gone")
	var r2 := s.buy_furniture("sofa", "room", -18, -12)
	t.eq(int(s.sell_furniture(String(r2["key"]), true)["refund"]), 220, "undo right after buying refunds all")

func test_placement_and_furniture_survive_save() -> void:
	var s := _s()
	var r := s.buy_furniture("arcade", "room", -20, -12, PI / 2)
	s.set_placement(String(r["key"]), -21.0, -11.0, PI)
	s.set_placement("room_vat", -16.0, -14.0, PI / 2)
	var s2 := GameSession.new(s.db, 1)
	s2.load_dict(s.to_dict())
	t.eq(float(s2.furniture[String(r["key"])]["x"]), -21.0, "furniture position saved")
	t.eq(float(s2.placements["room_vat"]["yaw"]), PI / 2, "moved station saved")
	t.eq(s2.next_furn_id, s.next_furn_id, "furniture counter saved")

func test_transport_worker_moves_goods() -> void:
	var s := _s()
	s.hire("kai")
	var drop: Inventory = s.storages["laundry_drop"]["inv"]
	drop.add("glowspore", 30)
	t.eq(String(s.assign_role("kai", "transport", "laundry_drop", "laundry_drop")["err"]), "err.route_invalid", "same start and goal refused")
	t.check(s.assign_role("kai", "transport", "laundry_drop", "room_shelf")["ok"], "route set")
	s.advance_minutes(1)
	var shelf: Inventory = s.storages["room_shelf"]["inv"]
	t.eq(shelf.count("glowspore"), GameSession.CARRY, "one round carries 20")
	s.advance_minutes(15)
	t.eq(shelf.count("glowspore"), 30, "second round brings the rest")
	t.eq(drop.count("glowspore"), 0, "drop locker empty")
	t.eq(String(s.staff["kai"]["status"]), "worker.moving", "status shows carrying")
	s.advance_minutes(15)
	t.eq(String(s.staff["kai"]["status"]), "worker.nothing_to_move", "then nothing left")

func test_transport_collects_station_outputs() -> void:
	var s := _s()
	s.hire("kai")
	s.hire("mo")
	(s.stations["room_vat"] as Station).output.add("raw_lumen", 6, 55)
	(s.stations["room_bench"] as Station).output.add("lumen_vial", 4, 50)
	s.assign("mo", "room_bench", "bottle_lumen", "room_shelf")
	(s.stations["room_bench"] as Station).output.clear()
	(s.stations["room_bench"] as Station).output.add("lumen_vial", 4, 50)
	s.staff["mo"]["next"] = s.clock.total_minutes + 999  # mo is busy elsewhere for now
	s.assign_role("kai", "transport", "@outputs", "laundry_drop")
	s.advance_minutes(1)
	var drop: Inventory = s.storages["laundry_drop"]["inv"]
	t.eq(drop.count("raw_lumen"), 6, "vat output collected")
	t.eq(drop.count("lumen_vial"), 0, "station run by mo is left to mo")
	t.eq(int(s.stats["produced"].get("raw_lumen", 0)), 6, "collected goods count as produced")

func test_grime_costs_quality_and_cleaner_fixes_it() -> void:
	var s := _s()
	var vat: Station = s.stations["room_vat"]
	for i in 5:
		vat.input.add("glowspore", 2)
		vat.input.add("resin", 1)
		t.check(vat.start("mix_lumen", 1), "batch %d" % i)
		s.advance_minutes(200)
		vat.output.clear()
	t.eq(int(vat.dirt), 30, "6 grime per finished job")
	t.eq(vat.dirt_penalty(), 3, "-3 quality")
	vat.input.add("glowspore", 2)
	vat.input.add("resin", 1)
	vat.start("mix_lumen", 1, 15)
	var q_dirty := int(vat.job["outputs"][0]["q"])
	s.advance_minutes(200)
	vat.output.clear()
	var clean_copy := Station.new("x", vat.type_id, s.db)
	clean_copy.input.add("glowspore", 2)
	clean_copy.input.add("resin", 1)
	clean_copy.start("mix_lumen", 1, 15)
	t.eq(int(clean_copy.job["outputs"][0]["q"]) - q_dirty, 3, "dirty vat gives 3 quality less")
	s.hire("kai")
	t.check(s.assign_role("kai", "clean")["ok"], "kai cleans")
	s.advance_minutes(1)
	t.eq(int(vat.dirt), 1, "36 - 35 after one round")
	t.eq(String(s.staff["kai"]["status"]), "worker.cleaning", "status cleaning")
	s.advance_minutes(31)
	t.eq(String(s.staff["kai"]["status"]), "worker.all_clean", "nothing left to clean")
	vat.dirt = 50.0
	var t0 := s.clock.total_minutes
	t.check(s.clean_station("room_vat")["ok"], "player cleans by hand")
	t.eq(vat.dirt, 0.0, "spotless")
	t.eq(s.clock.total_minutes - t0, 10, "takes 10 minutes")
	t.eq(String(s.clean_station("room_vat")["err"]), "err.already_clean", "already clean")

func test_reputation_per_district() -> void:
	var s := _s()
	t.eq(s.rep_of("lantern"), 20.0, "Lantern Row starts known")
	t.eq(s.rep_of("saltwick"), 0.0, "nobody knows you in Saltwick")
	t.eq(s.district_at(80.0), "saltwick", "east of the canal is Saltwick")
	t.eq(s.district_at(-30.0), "lantern", "west is Lantern Row")
	t.eq(s.district_of("hask"), "saltwick", "Hask lives in Saltwick")
	t.check(not s.customers["hask"].unlocked, "Hask needs standing first")
	var x := s.create_offer("hask", 3)
	t.check(x.price < int(s.db.customers["hask"]["price_anchor"] * (0.9 + 0.25 * 0.2)), "unknown: prices 5 % lower")
	s.accept_deal(x.id)
	s.player_inv.add("cocaine", 10, 70)
	s.player_inv.add("coke_brick", 2, 70)
	s.advance_minutes(30)
	t.check(s.deliver(x.id)["ok"], "delivered in Saltwick")
	t.check(s.rep_of("saltwick") > 1.5, "Saltwick standing grew")
	t.eq(s.rep_of("lantern"), 20.0, "Lantern Row unchanged")
	s.rep_add("saltwick", 30.0)
	t.check(s.customers["hask"].unlocked, "Hask unlocked at 25")
	t.check(not s.customers["mott"].unlocked, "Mott still needs 50")
	t.check(s.rep_price_mult("saltwick") > 1.0, "better prices once valued")
	var before := s.rep_of("saltwick")
	s.player_district = "saltwick"
	s.police.bust()
	t.eq(s.rep_of("saltwick"), before - 8.0, "arrest in Saltwick costs standing there")
	var s2 := GameSession.new(s.db, 1)
	s2.load_dict(s.to_dict())
	t.eq(s2.rep_of("saltwick"), s.rep_of("saltwick"), "standing saved")

func test_missed_deal_costs_standing() -> void:
	var s := _s()
	var x := s.create_offer("otto", 2)
	s.accept_deal(x.id)
	s.advance_minutes(241)
	t.eq(s.rep_of("lantern"), 17.0, "missed deal: -3 in Lantern Row")
