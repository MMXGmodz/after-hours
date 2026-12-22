extends RefCounted
## The barn wave: mushrooms, cocaine and meth with abstract production,
## the furnished barn, safe, brick press, mix station with named mixes,
## dealers, satisfaction and the curfew.
var t

func _s() -> GameSession:
	var s := TestHelpers.session(61)
	while s.clock.hour() < 12:
		s.advance_minutes(30)
	s.wallet.cash = 20000
	s.add_xp(3000)  # top rank, everything unlocked
	return s

func _barn(s: GameSession) -> void:
	t.check(s.rent_property("barn")["ok"], "barn rented")

func _run(s: GameSession, uid: String, rid: String, inputs: Dictionary, minutes: int) -> void:
	var st: Station = s.stations[uid]
	for id in inputs:
		var v = inputs[id]
		if v is Array:
			st.input.add(String(id), int(v[0]), int(v[1]), String(v[2]) if v.size() > 2 else "")
		else:
			st.input.add(String(id), int(v))
	var r := s.station_start(uid, rid)
	t.check(r["ok"], "%s starts (%s)" % [rid, String(r.get("err", ""))])
	s.advance_minutes(minutes)
	s.collect_output(uid)

func test_barn_needs_rank_and_comes_furnished() -> void:
	var s0 := TestHelpers.session(62)
	s0.wallet.cash = 5000
	t.eq(String(s0.rent_property("barn")["err"]), "err.rank_locked", "barn needs rank 3")
	var s := _s()
	_barn(s)
	for uid in ["barn_bed1", "barn_bed4", "barn_rack1", "barn_press", "barn_lab", "barn_reactor", "barn_mix"]:
		t.check(s.stations.has(uid), "station " + uid)
	t.check(s.storages.has("barn_store1") and s.storages.has("barn_store3"), "three big storages")
	t.eq((s.storages["barn_store1"]["inv"] as Inventory).size(), 24, "24 slots each")
	t.check(not s.customers["milo"].unlocked and s.approachable("milo") and s.approachable("vera"), "barn makes new strangers approachable")

func test_mushroom_chain() -> void:
	var s := _s()
	_barn(s)
	_run(s, "barn_bed1", "grow_shrooms", {"spore_syringe": 1, "substrate": 2}, 370)
	t.eq(s.player_inv.count("fresh_shrooms"), 6, "a bed grows 6 fresh mushrooms")
	var fresh := s.player_inv.remove("fresh_shrooms", 6)
	for st in fresh:
		s.stations["barn_rack1"].input.add(st.id, st.qty, st.quality)
	t.check(s.station_start("barn_rack1", "dry_shrooms")["ok"], "drying starts")
	s.advance_minutes(130)
	s.collect_output("barn_rack1")
	t.eq(s.player_inv.count("shrooms"), 3, "2 fresh dry to 1")
	t.eq(s.db.grade_text("shrooms", 50), "★".repeat(DataDB.star_count(50)), "stars for mushrooms")

func test_cocaine_chain_and_brick() -> void:
	var s := _s()
	_barn(s)
	_run(s, "barn_lab", "extract_coca", {"coca_leaf": 12, "lab_reagent": 3}, 100)
	t.eq(s.player_inv.count("coca_paste"), 6, "3 batches of paste")
	for st in s.player_inv.remove("coca_paste", 6):
		s.stations["barn_rack2"].input.add(st.id, st.qty, st.quality)
	t.check(s.station_start("barn_rack2", "dry_coca")["ok"], "paste dries")
	s.advance_minutes(100)
	s.collect_output("barn_rack2")
	t.eq(s.player_inv.count("cocaine"), 6, "paste dries to cocaine")
	s.player_inv.add("cocaine", 4, 60)
	for st in s.player_inv.remove("cocaine", 10):
		s.stations["barn_press"].input.add(st.id, st.qty, st.quality)
	t.check(s.station_start("barn_press", "brick_coke")["ok"], "brick press")
	s.advance_minutes(40)
	s.collect_output("barn_press")
	t.eq(s.player_inv.count("coke_brick"), 1, "10 units pressed into a brick")
	t.eq(s.player_inv.count("cocaine"), 0, "units used up")

func test_meth_chain() -> void:
	var s := _s()
	_barn(s)
	_run(s, "barn_reactor", "cook_meth", {"crystal_base": 4, "catalyst": 2}, 130)
	t.eq(s.player_inv.count("meth"), 8, "2 batches, 4 each")

func test_mix_station_reaction_and_name() -> void:
	var s := _s()
	_barn(s)
	var got := []
	s.mix_discovered.connect(func(id: String, v: String, q: int) -> void: got.append([id, v, q]))
	_run(s, "barn_mix", "mix_meth", {"meth": [2, 60], "glow_gel": 1}, 25)
	t.check(s.is_discovered("meth", "glowing"), "glowing meth discovered")
	t.eq(got.size(), 1, "discovery signal for the new-mix screen")
	var moved := s.player_inv.remove("meth", 2)
	for st in moved:
		s.stations["barn_mix"].input.add(st.id, st.qty, st.quality, st.variant)
	s.stations["barn_mix"].input.add("grave_moss", 1)
	t.check(s.station_start("barn_mix", "mix_meth")["ok"], "second mix")
	s.advance_minutes(25)
	s.collect_output("barn_mix")
	t.check(s.is_discovered("meth", "toxic"), "glowing + zombie react to toxic")
	t.check(s.name_mix("meth", "toxic", "  Grüner Nebel  ")["ok"], "mix named")
	t.eq(s.variant_label("meth", "toxic"), "Grüner Nebel", "custom name shown")
	t.eq(String(s.name_mix("meth", "toxic", "   ")["err"]), "err.name_empty", "empty name refused")
	t.check(s.random_mix_name().contains(" "), "random name has two words")
	t.check(s.market_value("meth", "toxic", 60) > s.market_value("meth", "", 60), "effects raise market value")
	var loaded := GameSession.new(s.db, 1)
	loaded.load_dict(s.to_dict())
	t.eq(loaded.variant_label("meth", "toxic"), "Grüner Nebel", "names survive save/load")

func test_every_new_effect_has_visuals() -> void:
	var db := TestHelpers.db()
	for e in ["glowing", "zombie", "cyclops", "tiny", "toxic", "inferno", "neon", "gnome", "undead_fire", "smoky", "ember", "flicker"]:
		t.check((db.effects[e].get("visuals", []) as Array).size() > 0, "visuals for " + e)

func test_safe_survives_bust() -> void:
	var s := _s()
	t.eq(String(s.safe_put(100)["err"]), "err.needs_barn", "safe needs the barn")
	_barn(s)
	s.wallet.bank = 0
	s.wallet.cash = 1000
	t.check(s.safe_put(800)["ok"], "cash into the safe")
	s.police.at_least(6)
	s.police.bust()
	t.eq(s.safe_cash, 800, "Wardens don't touch the safe")
	t.check(s.safe_take(300)["ok"], "take some out")
	t.eq(s.safe_cash, 500, "rest stays")
	t.eq(String(s.safe_take(9999)["err"]), "err.no_money", "can't take more than inside")

func test_dealer_sells_and_keeps_cut() -> void:
	var s := _s()
	_barn(s)
	s.customers["milo"].unlocked = true
	t.check(s.hire_dealer("nico")["ok"], "dealer hired")
	t.eq(String(s.hire_dealer("nico")["err"]), "err.already_owned", "only once")
	t.check(s.dealer_assign("nico", "milo")["ok"], "Milo goes to Nico")
	t.eq(String(s.dealer_assign("nico", "milo")["err"]), "err.already_assigned", "not twice")
	s.dealer_inv("nico").add("shrooms", 10, 70)
	s.customers["milo"].next_request_at = s.clock.total_minutes
	while s.clock.hour() != 16:
		s.advance_minutes(30)
	s.advance_minutes(60)
	t.check(int(s.dealers["nico"]["cash"]) > 0, "Nico has takings")
	t.check(s.dealer_inv("nico").count("shrooms") < 10, "stock sold")
	t.eq(s.open_deals().filter(func(x): return x.customer == "milo").size(), 0, "Milo no longer texts you")
	var before := s.wallet.cash
	var got := s.dealer_collect("nico")
	t.eq(s.wallet.cash, before + got, "takings collected")
	t.eq(int(s.dealers["nico"]["cash"]), 0, "dealer emptied")
	t.check(s.dealer_unassign("nico", "milo")["ok"], "customer removed")
	t.eq(s.dealer_of("milo"), "", "Milo back to you")
	var loaded := GameSession.new(s.db, 1)
	loaded.load_dict(s.to_dict())
	t.check(loaded.dealers.has("nico"), "dealer saved")

func test_dealer_customer_limit() -> void:
	var s := _s()
	s.hire_dealer("nico")
	var n := 0
	for cid in s.customers:
		s.customers[cid].unlocked = true
		if s.dealer_assign("nico", cid)["ok"]:
			n += 1
	t.eq(n, 8, "8 customers max")

func test_satisfaction_percent() -> void:
	t.eq(GameSession.satisfaction_percent(1.0, true, true, false), 100, "perfect")
	t.eq(GameSession.satisfaction_percent(0.0, false, false, false), 55, "just okay")
	t.check(GameSession.satisfaction_percent(0.5, false, true, false) > GameSession.satisfaction_percent(0.5, false, false, false), "effects please")
	t.eq(GameSession.satisfaction_percent(1.0, true, true, true), 40, "complaint caps it")

func test_curfew_heat() -> void:
	var s := _s()
	while s.clock.hour() != 22:
		s.advance_minutes(30)
	t.check(s.police.curfew_active(), "22:00 is curfew")
	s.police.seen = true
	s.police.hidden = false
	s.advance_minutes(30)
	t.check(s.police.heat >= 14.0, "seen outside after curfew builds heat")
	s.police.seen = false
	while s.clock.hour() != 12:
		s.advance_minutes(30)
	s.police.heat = 0.0
	s.police.seen = true
	s.advance_minutes(30)
	t.eq(s.police.heat, 0.0, "no curfew at noon")

func test_free_sample_wins_customer() -> void:
	var s := _s()
	t.check(s.approachable("bea"), "Bea can be approached from the start")
	t.check(not s.approachable("milo"), "Milo only after the barn")
	var inv := Inventory.new(4, s.db)
	inv.add("haze_block", 1, 80)
	t.eq(s.sample_chance("bea", inv), 0.0, "wrong family: no chance")
	inv.clear()
	inv.add("lumen_vial", 2, 90, "violet")
	var ch := s.sample_chance("bea", inv)
	t.check(ch > 0.8, "good, liked, wanted: high chance (%.2f)" % ch)
	var won := []
	s.customer_won.connect(func(cid: String) -> void: won.append(cid))
	var tries := 0
	while not s.customers["bea"].unlocked and tries < 10:
		var r := s.give_sample("bea", inv)
		if not r["ok"]:
			t.eq(String(r["err"]), "err.sample_tomorrow", "one try per day")
			s.advance_minutes(24 * 60)
		inv.add("lumen_vial", 1, 90, "violet")
		tries += 1
	t.check(s.customers["bea"].unlocked, "Bea won over")
	t.eq(won, ["bea"], "banner signal")
	t.check(not s.approachable("bea"), "no more samples needed")

func test_checkpoint_search() -> void:
	var s := _s()
	s.vehicles["car"] = {"pos": [0, 0], "yaw": 0.0}
	s.storages["car_trunk"] = {"type": "car_trunk", "inv": Inventory.new(16, s.db)}
	t.check(not s.police.search_vehicle()["found"], "clean car passes")
	(s.storages["car_trunk"]["inv"] as Inventory).add("meth", 5, 60)
	s.wallet.cash = 500
	var r := s.police.search_vehicle()
	t.check(r["found"], "goods in the trunk found")
	t.eq((s.storages["car_trunk"]["inv"] as Inventory).count("meth"), 0, "trunk emptied even at low wanted level")
	t.check(int(r["fine"]) > 0, "fined")
	while s.clock.hour() != 19:
		s.advance_minutes(30)
	t.check(s.police.checkpoint_active(), "checkpoints in the evening")

func test_litter_and_recycling() -> void:
	var s := _s()
	t.check(s.pick_litter("l1")["ok"], "pick up")
	t.eq(String(s.pick_litter("l1")["err"]), "err.deal_invalid", "same piece only once a day")
	s.pick_litter("l2")
	var before := s.wallet.cash
	var r := s.recycle_litter()
	t.eq(int(r["paid"]), 2 * GameSession.LITTER_PAY, "paid per piece")
	t.eq(s.wallet.cash, before + 2 * GameSession.LITTER_PAY, "cash added")
	t.eq(String(s.recycle_litter()["err"]), "err.no_litter", "nothing left")
	s.advance_minutes(24 * 60)
	t.check(not s.litter_picked("l1"), "litter back the next day")

func test_packaging_station_adds_quality() -> void:
	var s := _s()
	_barn(s)
	t.check(s.stations.has("barn_pack"), "packaging station in the barn")
	_run(s, "barn_pack", "pack_coke", {"cocaine": [5, 60, "glowing"], "baggie": 5}, 20)
	t.eq(s.player_inv.count("cocaine", 68), 5, "5 packed units at quality 60 + 8")
	t.eq(s.player_inv.count("cocaine", -1, "glowing"), 5, "effect kept when packing")
	t.eq(s.player_inv.count("baggie"), 0, "bags used up")

func test_van_needs_car_and_grows_trunk() -> void:
	var s := _s()
	t.eq(String(s.buy_vehicle("van")["err"]), "err.needs_car", "van needs the car first")
	t.check(s.buy_vehicle("car")["ok"], "car bought")
	var trunk: Inventory = s.storages["car_trunk"]["inv"]
	trunk.add("meth", 4, 50)
	t.eq(trunk.size(), 16, "car trunk 16")
	t.check(s.buy_vehicle("van")["ok"], "van bought")
	t.eq(trunk.size(), 32, "van hold 32 slots")
	t.eq(trunk.count("meth"), 4, "cargo kept when switching to the van")
	t.check(absf(s.car_speed() - 13.5) < 0.01, "van speed used for driving")
	var s2 := TestHelpers.session(63)
	s2.load_dict(s.to_dict())
	t.eq((s2.storages["car_trunk"]["inv"] as Inventory).size(), 32, "hold size survives save/load")
	t.check(s2.vehicles.has("van"), "van saved")

func test_strong_mix_detection() -> void:
	var db := TestHelpers.session(64).db
	t.check(not Effects.is_strong(db, ""), "plain product is not strong")
	t.check(not Effects.is_strong(db, "glowing"), "one plain effect is not strong")
	t.check(Effects.is_strong(db, "toxic"), "reaction result is strong")
	t.check(Effects.is_strong(db, "glowing+tiny"), "two effects are strong")
