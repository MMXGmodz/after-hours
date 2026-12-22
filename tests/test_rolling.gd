extends RefCounted
## Rolling table (joints, cigarettes, kokarettes) and the hand press.
var t

func _s() -> GameSession:
	var s := TestHelpers.session(77)
	while s.clock.hour() < 12:
		s.advance_minutes(30)
	s.wallet.cash = 5000
	t.check(s.buy_equipment("roll_table")["ok"], "rolling table at rank 0")
	return s

func _roll(s: GameSession, rid: String, inputs: Array, bonus: int = 0) -> void:
	var st: Station = s.stations["room_roller"]
	for e in inputs:
		st.input.add(String(e[0]), int(e[1]), int(e[2]) if e.size() > 2 else 50, String(e[3]) if e.size() > 3 else "")
	var r := s.station_start("room_roller", rid, bonus)
	t.check(r["ok"], "%s starts (%s)" % [rid, String(r.get("err", ""))])
	s.advance_minutes(70)
	s.collect_output("room_roller")

func test_cigarettes_and_kokarettes() -> void:
	var s := _s()
	for id in ["tobacco", "rolling_papers", "filter_tip"]:
		t.check(not s._shop_entry("kessler", "items", "item", id).is_empty(), "Kessler sells " + id)
	_roll(s, "roll_cigarette", [["tobacco", 2], ["rolling_papers", 8], ["filter_tip", 8]], 20)
	t.eq(s.player_inv.count("cigarette", 70), 8, "2 batches, 50 + 20 quality")
	s.player_inv.remove("cigarette", 4)
	_roll(s, "roll_kokarette", [["cocaine", 2, 60, "neon"], ["cigarette", 4]], 10)
	t.eq(s.player_inv.count("kokarette", 70, "neon"), 4, "quality +10 and effect come from the cocaine")

func test_joints() -> void:
	var s := _s()
	_roll(s, "roll_joint", [["haze_herb", 4], ["rolling_papers", 4], ["filter_tip", 4]])
	t.eq(s.player_inv.count("joint"), 4, "plain joints")
	_roll(s, "roll_joint_hash", [["haze_sift", 1, 60, "crisp"], ["haze_herb", 1], ["rolling_papers", 2], ["filter_tip", 2]])
	t.eq(s.player_inv.count("joint", 65, "crisp"), 2, "hash joints keep the effect")
	t.eq(s.db.grade_text("joint", 65), "★★★★★", "stars")

func test_press_bonus_on_brick() -> void:
	var st := Station.new("p", "brick_press", TestHelpers.db())
	st.input.add("cocaine", 10, 60)
	t.check(st.start("brick_coke", -1, 12), "starts")
	st.tick(30)
	t.eq(st.output.count("coke_brick", 72), 1, "hand pressing adds quality")
	t.eq(Station.press_points(0.7, 0.7), 1.0, "centre")
	t.eq(Station.press_points(0.1, 0.7), 0.0, "far too early")

func test_side_products_only_after_making_them() -> void:
	var s := _s()
	var cid := "otto"
	for i in 40:
		t.eq(s.create_offer(cid).family, "lumen", "nobody asks before you made any")
	s.stats["produced"]["cigarette"] = 8
	var hits := 0
	for i in 60:
		var x := s.create_offer(cid)
		if x.product == "cigarette":
			hits += 1
			t.check(x.price >= 5 and x.price <= 12, "cigarette price %d" % x.price)
			t.eq(x.qty % 3, 0, "sold in threes")
	t.check(hits > 8 and hits < 40, "asked for cigarettes %d of 60 times" % hits)

func test_cigarettes_are_legal() -> void:
	var s := _s()
	var g := Inventory.new(4, s.db)
	g.add("cigarette", 6, 80)
	t.check(s.street.walkup_offer("bikers", g, 1)["ok"], "sold")
	t.eq(s.police.heat, 0.0, "no heat")
	s.player_inv.add("cigarette", 5, 60)
	s.player_inv.add("joint", 5, 60)
	t.eq(s.police.contraband_count(), 5, "only the joints count")
	s.police.at_least(1)
	s.police.bust()
	t.eq([s.player_inv.count("cigarette"), s.player_inv.count("joint")], [5, 0], "cigarettes stay")
	var g2 := Inventory.new(4, s.db)
	g2.add("joint", 2, 80)
	t.check(s.street.walkup_offer("hippies", g2, 1)["ok"], "joint sold")
	t.check(s.police.heat > 0.0, "joints make heat")

func test_dealer_sells_side_products() -> void:
	var s := _s()
	s.add_xp(3000)
	t.check(s.hire_dealer("nico")["ok"], "hired")
	s.customers["otto"].unlocked = true
	t.check(s.dealer_assign("nico", "otto")["ok"], "assigned")
	(s.dealers["nico"]["inv"] as Inventory).add("cigarette", 20, 60)
	s.customers["otto"].next_request_at = 0
	for i in 30:
		s.advance_minutes(60)
	t.check(int(s.dealers["nico"]["cash"]) > 0, "dealer sold cigarettes")
	t.check((s.dealers["nico"]["inv"] as Inventory).count("cigarette") < 20, "stock went down")
