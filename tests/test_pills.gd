extends RefCounted
## MDMA, ketamine, 2C-B and the tablet designer.
var t

func _s() -> GameSession:
	var s := TestHelpers.session(88)
	while s.clock.hour() < 12:
		s.advance_minutes(30)
	s.wallet.cash = 20000
	s.add_xp(3000)
	t.check(s.rent_property("barn")["ok"], "barn")
	return s

func _press(s: GameSession, id: String, inputs: Array) -> void:
	var st: Station = s.stations["barn_pill"]
	for e in inputs:
		st.input.add(String(e[0]), int(e[1]), int(e[2]) if e.size() > 2 else 50, String(e[3]) if e.size() > 3 else "")
	var r := s.station_start("barn_pill", PillDesign.recipe_id(id))
	t.check(r["ok"], "press starts (%s)" % String(r.get("err", "")))
	s.advance_minutes(30)
	s.collect_output("barn_pill")

func test_new_substances() -> void:
	var s := _s()
	for e in [["mdma", "glimmer_oil"], ["ketamine", "mist_salt"], ["c2b", "prism_powder"]]:
		var st: Station = s.stations["barn_reactor"]
		st.input.add(e[1], 2)
		st.input.add("catalyst", 1)
		t.check(s.station_start("barn_reactor", "make_" + e[0])["ok"], e[0] + " starts")
		s.advance_minutes(115)
		s.collect_output("barn_reactor")
		t.eq(s.player_inv.count(e[0]), 4, "4 " + e[0])

func test_design_roundtrip() -> void:
	var d := PillDesign.default_design()
	d["second"] = "ketamine"
	d["additive"] = "glow_gel"
	d["shape"] = "heart"
	for m in PillDesign.MOTIFS:
		d["motif"] = PillDesign.motif_hex(PillDesign.MOTIFS[m])
		t.eq(PillDesign.bits_hex(PillDesign.motif_bits(d["motif"])), d["motif"], "motif " + m)
		for row in PillDesign.MOTIFS[m]:
			t.eq(String(row).length(), 12, "row width in " + m)
		t.eq(PillDesign.decode(PillDesign.encode(d)), d, "id holds the design")
	for bad in ["pill.", "pill.gold.0.0.round.1.0.solid." + d["motif"], "pill.mdma.mdma.0.round.1.0.solid." + d["motif"], "pill.mdma.0.0.round.99.0.solid." + d["motif"], "cocaine"]:
		t.check(PillDesign.decode(bad).is_empty(), "refused: " + bad.left(24))

func test_press_own_pill() -> void:
	var s0 := TestHelpers.session(89)
	s0.wallet.cash = 5000
	s0.add_xp(3000)
	t.eq(String(s0.buy_equipment("pill_press")["err"]), "err.needs_barn", "needs the barn")
	var s := _s()
	t.check(s.buy_equipment("pill_press")["ok"], "press bought")
	t.eq(s.active_pills().size(), 1, "Ecstasy comes as a first design")
	t.eq(s.db.item_name(String(s.pills[0]["id"])), "Ecstasy", "named")
	var d := PillDesign.default_design()
	d["main"] = "c2b"
	d["second"] = "ketamine"
	d["additive"] = "glow_gel"
	d["shape"] = "star"
	t.eq(String(s.create_pill(d, "  ")["err"]), "err.name_empty", "needs a name")
	t.eq(String(s.create_pill(d, "Ecstasy")["err"]), "err.pill_name_taken", "name taken")
	var id := String(s.create_pill(d, "Nordstern")["id"])
	_press(s, id, [["c2b", 2, 60], ["ketamine", 2, 60], ["glow_gel", 2], ["press_powder", 2]])
	t.eq(s.player_inv.count(id, 60, "glowing"), 6, "2 batches of 3 with the effect")
	t.eq(s.db.item_name(id), "Nordstern", "own name")
	t.check(int(s.db.item(id)["base_value"]) > 40, "two contents are worth more")
	t.check(s.db.family_products("pill").has(id), "family own tablets")
	# save and load in a fresh database
	var s2 := GameSession.new(TestHelpers.db())
	s2.load_dict(JSON.parse_string(JSON.stringify(s.to_dict())))
	t.eq(s2.player_inv.count(id, 60, "glowing"), 6, "tablets saved")
	t.eq(s2.db.item_name(id), "Nordstern", "name saved")
	t.check(PillDesign.recipe_id(id) in (s2.stations["barn_pill"] as Station).recipes(), "recipe saved")
	s2.retire_pill(id)
	t.check(not (PillDesign.recipe_id(id) in (s2.stations["barn_pill"] as Station).recipes()), "design removed from the press")
	t.eq(s2.db.item_name(id), "Nordstern", "stock keeps its name")

func test_design_limit() -> void:
	var s := _s()
	var d := PillDesign.default_design()
	for i in PillDesign.COLORS.size():
		d["c1"] = i
		t.check(s.create_pill(d, "P%d" % i)["ok"], "design %d" % i)
	d["shape"] = "oval"
	t.eq(String(s.create_pill(d, "zu viel")["err"]), "err.pill_full", "16 designs at most")

func test_selling_and_fame() -> void:
	var s := _s()
	s.buy_equipment("pill_press")
	var id := String(s.pills[0]["id"])
	var g := Inventory.new(4, s.db)
	g.add(id, 10, 70)
	t.eq(s.street.unwanted_units("hippies", g), 0, "hippies want Ecstasy")
	var before := s.street.unit_price("hippies", id, 70, "")
	t.check(s.street.walkup_offer("hippies", g, 1)["ok"], "sold")
	t.eq(int(s.pill_sold[id]), 10, "sales counted")
	s.pill_sold[id] = 200
	t.check(s.street.unit_price("hippies", id, 70, "") > before, "famous brand sells for more")
	t.eq(s.pill_fame(id), 1.25, "capped at 25 %")
	# a customer who wants "any Ecstasy"
	s.customers["kiki"].unlocked = true
	var x := s.create_offer("kiki", 3)
	t.eq([x.family, x.product], ["xtc", ""], "any Ecstasy will do")
	s.accept_deal(x.id)
	s.advance_minutes(30)
	s.player_inv.add(id, 3, 80)
	t.check(s.deliver(x.id)["ok"], "own tablet delivered")
	# side wish for a whole family
	s.stats["produced"][id] = 5
	var hits := 0
	for i in 60:
		if s.create_offer("vera").family == "xtc":
			hits += 1
	t.check(hits > 5, "Vera asks for Ecstasy now (%d of 60)" % hits)
