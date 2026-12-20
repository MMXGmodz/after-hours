extends RefCounted
var t

func test_vat_batch_and_time() -> void:
	var db := TestHelpers.db()
	var s := Station.new("v", "vat_basic", db)
	s.input.add("glowspore", 5)
	s.input.add("resin", 3)
	t.eq(s.possible_batches("mix_lumen"), 2, "capped by max_batches=2 and spores 5/2")
	t.check(s.start("mix_lumen", -1, 10), "start")
	t.eq(s.input.count("glowspore"), 1, "inputs consumed on start")
	t.check(not s.start("mix_lumen"), "busy station refuses")
	s.tick(59)
	t.eq(s.output.count("raw_lumen"), 0, "not done yet")
	s.tick(1)
	t.eq(s.output.count("raw_lumen", 55), 8, "8 raw lumen at q>=55 (45 base + 10 bonus)")
	t.check(not s.is_busy(), "job cleared")

func test_missing_inputs_explained() -> void:
	var s := Station.new("v", "vat_basic", TestHelpers.db())
	s.input.add("glowspore", 1)
	t.check(not s.start("mix_lumen"), "cannot start")
	t.eq(s.last_error, "err.missing_inputs", "error key")
	t.eq(s.missing_for("mix_lumen"), {"glowspore": 1, "resin": 1}, "missing list")

func test_bottling_keeps_quality_per_unit() -> void:
	var s := Station.new("b", "bench_basic", TestHelpers.db())
	s.input.add("raw_lumen", 2, 40)
	s.input.add("raw_lumen", 1, 90)
	s.input.add("vial", 5)
	t.check(s.start("bottle_lumen"), "start bottling")
	s.tick(100)
	t.eq(s.output.count("lumen_vial"), 3, "3 vials")
	t.eq(s.output.count("lumen_vial", 90), 1, "high quality unit preserved")
	t.eq(s.input.count("vial"), 2, "vials consumed")

func test_output_full_blocks_without_loss() -> void:
	var db := TestHelpers.db()
	var s := Station.new("v", "vat_basic", db)
	for i in 4:
		s.output.add("vial", 40)  # fill output completely
	s.input.add("glowspore", 2)
	s.input.add("resin", 1)
	s.start("mix_lumen")
	s.tick(60)
	t.check(s.is_blocked(), "blocked")
	t.eq(s.last_error, "err.output_full", "error")
	t.eq(s.items_in_job(), 4, "outputs held in job")
	s.output.take_from_slot(0)
	s.tick(1)
	t.eq(s.output.count("raw_lumen"), 4, "delivered after space freed")
	t.check(not s.is_busy(), "done")

func test_upgrade_keeps_contents_and_is_faster() -> void:
	var db := TestHelpers.db()
	var s := Station.new("v", "vat_basic", db)
	s.input.add("glowspore", 2)
	s.upgrade_to("vat_pro")
	t.eq(s.input.size(), 6, "more slots")
	t.eq(s.input.count("glowspore"), 2, "content kept")
	s.input.add("resin", 1)
	s.start("mix_lumen")
	t.eq(int(s.job["total"]), 30, "pro vat twice as fast")
