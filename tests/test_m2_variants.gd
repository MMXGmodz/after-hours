extends RefCounted
var t

func test_combine_adds_sorted_tags() -> void:
	var db := TestHelpers.db()
	t.eq(Effects.combine(db, "", "violet"), "violet", "first tag")
	t.eq(Effects.combine(db, "violet", "crisp"), "crisp+violet", "sorted join")
	t.eq(Effects.combine(db, "crisp+violet", "violet"), "crisp+violet", "duplicate ignored")

func test_reactions_replace_tags() -> void:
	var db := TestHelpers.db()
	t.eq(Effects.combine(db, "violet", "flicker"), "aurora", "flicker+violet -> aurora")
	t.eq(Effects.combine(db, "smoky+violet", "crisp"), "mirage+violet", "crisp+smoky -> mirage")
	t.eq(Effects.combine(db, "aurora", "crisp"), "prism", "aurora+crisp -> prism")
	t.eq(Effects.combine(db, "flicker", "violet"), "aurora", "order independent")

func test_max_tags_cap() -> void:
	var db := TestHelpers.db()
	var v := ""
	for e in ["crisp", "violet", "cyclops", "smoky", "amber", "sugar_high", "tomato_red", "gassy", "electric", "popcorn", "awake", "oily"]:
		v = Effects.combine(db, v, e)
	t.check(Effects.tags(v).size() <= db.effect_max_tags, "capped: " + v)

func test_value_mult_grows() -> void:
	var db := TestHelpers.db()
	t.check(Effects.value_mult(db, "prism") > Effects.value_mult(db, "aurora"), "prism > aurora")
	t.check(Effects.value_mult(db, "aurora") > Effects.value_mult(db, "violet"), "aurora > violet")
	t.eq(Effects.value_mult(db, ""), 1.0, "plain = 1")

func test_infusion_adds_effect_and_keeps_quality() -> void:
	var db := TestHelpers.db()
	var s := Station.new("v", "vat_basic", db)
	s.input.add("raw_lumen", 2, 70)
	s.input.add("nightberry", 1)
	t.check(s.start("infuse_lumen"), "start infusion")
	s.tick(30)
	t.eq(s.output.count("raw_lumen", 70, "violet"), 2, "2 violet raw lumen q70")
	t.check(s.input.is_empty(), "inputs consumed")

func test_variant_survives_bottling_and_does_not_stack_with_plain() -> void:
	var db := TestHelpers.db()
	var b := Station.new("b", "bench_basic", db)
	b.input.add("raw_lumen", 1, 60, "violet")
	b.input.add("raw_lumen", 1, 60)
	b.input.add("vial", 2)
	t.check(b.start("bottle_lumen"), "bottle")
	b.tick(20)
	t.eq(b.output.count("lumen_vial", -1, "violet"), 1, "violet vial")
	t.eq(b.output.count("lumen_vial"), 2, "two vials total")
	var stacks := 0
	for i in b.output.size():
		if b.output.get_slot(i) != null:
			stacks += 1
	t.eq(stacks, 2, "plain and violet in separate stacks")

func test_discovery_recorded_once() -> void:
	var s := TestHelpers.session(8)
	var vat: Station = s.stations["room_vat"]
	vat.input.add("raw_lumen", 2, 50)
	vat.input.add("static_dust", 1)
	s.station_start("room_vat", "infuse_lumen")
	s.advance_minutes(30)
	s.collect_output("room_vat")
	t.eq(s.discovered.get("lumen", []), ["flicker"], "infusing already records the blend")
	var bench: Station = s.stations["room_bench"]
	for i in s.player_inv.size():
		if s.player_inv.get_slot(i) != null:
			s.transfer(s.player_inv, i, bench.input)
	bench.input.add("vial", 2)
	s.station_start("room_bench", "bottle_lumen")
	s.advance_minutes(10)
	s.collect_output("room_bench")
	t.eq(s.discovered.get("lumen", []), ["flicker"], "bottling the same blend adds nothing")
	t.eq(s.variants_discovered_count(), 1, "count 1")
