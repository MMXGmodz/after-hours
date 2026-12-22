extends RefCounted
## Vapes and e-liquids: mixer in the room, flavours that only go into
## liquids, flavour reactions you discover, filling vapes at the bench.
var t

func _s() -> GameSession:
	var s := TestHelpers.session(41)
	while s.clock.hour() < 12:
		s.advance_minutes(30)
	s.wallet.cash = 3000
	t.check(s.buy_equipment("mixer_basic")["ok"], "mixer bought")
	return s

func _variant_of(inv: Inventory, id: String) -> String:
	for i in inv.size():
		var st := inv.get_slot(i)
		if st != null and st.id == id:
			return st.variant
	return "?"

## Mix 2 base -> 4 liquid, then add flavours one after the other.
func _flavoured(s: GameSession, aromas: Array) -> String:
	var mx: Station = s.stations["room_mixer"]
	mx.input.add("liquid_base", 2)
	t.check(s.station_start("room_mixer", "mix_liquid")["ok"], "mix liquid")
	s.advance_minutes(40)
	s.collect_output("room_mixer")
	s.player_inv.remove("vape_liquid", 2)  # keep one line of 2 to flavour step by step
	for a in aromas:
		var moved := s.player_inv.remove("vape_liquid", 2)
		for st in moved:
			mx.input.add(st.id, st.qty, st.quality, st.variant)
		mx.input.add(a, 1)
		t.check(s.station_start("room_mixer", "flavor_liquid")["ok"], "flavour with " + String(a))
		s.advance_minutes(20)
		s.collect_output("room_mixer")
	return _variant_of(s.player_inv, "vape_liquid") if aromas.size() > 0 else ""

func test_mixer_in_room_unlocks_tess() -> void:
	var s := _s()
	t.check(s.stations.has("room_mixer"), "station in the room")
	t.check(s.customers["tess"].unlocked, "Tess unlocks with the mixer")

func test_flavour_reaction_is_discovered() -> void:
	var s := _s()
	var v := _flavoured(s, ["aroma_berry", "aroma_menthol"])
	t.eq(v, "frost_berry", "berry + menthol react to frost berry")
	t.check(s.is_discovered("vape_liquid", "frost_berry"), "new flavour discovered")
	t.check(s.is_discovered("vape_liquid", "berry"), "plain berry discovered on the way")

func test_second_tier_reaction() -> void:
	var s := _s()
	var v := _flavoured(s, ["aroma_mango", "aroma_citrus", "aroma_menthol"])
	t.eq(v, "tropic_ice", "mango + citrus = tropical, + menthol = tropical ice")

func test_flavours_stay_out_of_other_recipes() -> void:
	var s := _s()
	var vat: Station = s.stations["room_vat"]
	vat.input.add("raw_lumen", 2, 60)
	vat.input.add("aroma_mango", 1)
	t.eq(vat.possible_batches("infuse_lumen"), 0, "no mango lumen")
	var mx: Station = s.stations["room_mixer"]
	mx.input.add("vape_liquid", 2, 50)
	mx.input.add("nightberry", 1)
	t.eq(mx.possible_batches("flavor_liquid"), 0, "glow additives don't flavour liquid")
	mx.input.add("aroma_cola", 1)
	t.eq(mx.possible_batches("flavor_liquid"), 1, "a flavour next to it is picked")

func test_fill_vape_keeps_flavour_and_is_worth_more() -> void:
	var s := _s()
	_flavoured(s, ["aroma_vanilla", "aroma_cola"])
	var bench: Station = s.stations["room_bench"]
	for st in s.player_inv.remove("vape_liquid", 2):
		bench.input.add(st.id, st.qty, st.quality, st.variant)
	bench.input.add("vape_pen_empty", 2)
	t.check(s.station_start("room_bench", "fill_vape")["ok"], "fill vapes")
	s.advance_minutes(10)
	t.eq(_variant_of(bench.output, "vape_pen"), "cream_soda", "vape tastes like cream soda")
	t.eq(bench.output.count("vape_pen"), 2, "2 vapes")
	t.check(Effects.value_mult(s.db, "cream_soda") > 1.3, "flavour raises the value")

func test_flavoured_thc_vape() -> void:
	var s := _s()
	var mx: Station = s.stations["room_mixer"]
	mx.input.add("haze_oil", 2, 70)
	mx.input.add("aroma_mango", 1)
	t.check(s.station_start("room_mixer", "flavor_oil")["ok"], "flavour THC liquid")
	s.advance_minutes(20)
	s.collect_output("room_mixer")
	var bench: Station = s.stations["room_bench"]
	for st in s.player_inv.remove("haze_oil", 1):
		bench.input.add(st.id, st.qty, st.quality, st.variant)
	bench.input.add("vape_pen_empty", 1)
	t.check(s.station_start("room_bench", "fill_thc_vape")["ok"], "fill THC vape")
	s.advance_minutes(10)
	t.eq(_variant_of(bench.output, "thc_vape"), "mango", "mango THC vape")
	t.eq(s.db.grade_text("thc_vape", 70), "★".repeat(s.db.star_count(70)), "stars like the hash line")

func test_flavour_quest() -> void:
	var s := _s()
	_flavoured(s, ["aroma_berry", "aroma_menthol"])
	_flavoured(s, ["aroma_cola"])
	t.check((s.discovered.get("vape", []) as Array).size() >= 3, "3 liquid flavours")
	t.check("side_flavors" in (s.quests["side_done"] as Array), "side quest done")
