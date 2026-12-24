extends RefCounted
## Station preview (UI pass): shows what a batch would make, changes nothing.
var t

func test_preview_infusion_reaction() -> void:
	var db := TestHelpers.db()
	var s := Station.new("v", "vat_basic", db)
	s.input.add("raw_lumen", 2, 60, "violet")
	s.input.add("static_dust", 1)
	var before := s.input.to_array()
	var pv := s.preview("infuse_lumen")
	t.eq(String(pv["effect"]), "flicker", "additive effect")
	t.eq(String(pv["outputs"][0]["variant"]), "aurora", "violet + flicker -> aurora")
	t.eq(String(pv["inputs"][1]["id"]), "static_dust", "@additive resolved")
	t.eq(JSON.stringify(s.input.to_array()), JSON.stringify(before), "input unchanged")
	t.check(s.start("infuse_lumen"), "real start")
	s.tick(30)
	t.eq(s.output.count("raw_lumen", -1, "aurora"), 2, "preview matched the real result")

func test_preview_without_additive() -> void:
	var db := TestHelpers.db()
	var s := Station.new("v", "vat_basic", db)
	s.input.add("raw_lumen", 2, 60)
	var pv := s.preview("infuse_lumen")
	t.eq(String(pv["inputs"][1]["id"]), "", "missing additive shown as empty")
	t.eq(String(pv["outputs"][0]["variant"]), "", "no effect yet")

func test_discovered_lookup() -> void:
	var s := TestHelpers.session(3)
	t.check(s.is_discovered("lumen_vial", ""), "plain is always known")
	t.check(not s.is_discovered("lumen_vial", "aurora"), "aurora unknown at start")
	s.discovered["lumen"] = ["aurora"]
	t.check(s.is_discovered("raw_lumen", "aurora"), "known for the whole family")
