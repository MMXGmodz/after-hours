extends RefCounted
var t

func test_add_stacks_and_overflow() -> void:
	var inv := Inventory.new(2, TestHelpers.db())
	t.eq(inv.add("glowspore", 15), 0, "first add fits")
	t.eq(inv.add("glowspore", 90), 5, "overflow returned (2 slots * 50 = 100)")
	t.eq(inv.count("glowspore"), 100, "count")

func test_quality_does_not_mix() -> void:
	var inv := Inventory.new(3, TestHelpers.db())
	inv.add("raw_lumen", 3, 50)
	inv.add("raw_lumen", 3, 70)
	t.eq(inv.get_slot(0).quality, 50, "slot0 q")
	t.eq(inv.get_slot(1).quality, 70, "slot1 q")
	t.eq(inv.count("raw_lumen", 60), 3, "count above min quality")

func test_remove_all_or_nothing() -> void:
	var inv := Inventory.new(3, TestHelpers.db())
	inv.add("vial", 5)
	t.eq(inv.remove("vial", 6).size(), 0, "cannot remove more than present")
	t.eq(inv.count("vial"), 5, "nothing removed")
	t.eq(inv.remove("vial", 5).size(), 1, "removed")
	t.check(inv.is_empty(), "empty after remove")

func test_transfer_conserves_items() -> void:
	var db := TestHelpers.db()
	var a := Inventory.new(3, db)
	var b := Inventory.new(1, db)
	a.add("resin", 50)
	a.add("resin", 15)
	b.add("resin", 42)
	var moved := a.transfer_slot_to(0, b)
	t.eq(moved, 8, "only what fits moves")
	t.eq(a.count("resin") + b.count("resin"), 107, "total conserved")
	t.eq(a.transfer_slot_to(0, b), 0, "target full")
	t.eq(a.count("resin") + b.count("resin"), 107, "still conserved")

func test_random_transfers_never_dupe_or_lose() -> void:
	var db := TestHelpers.db()
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var invs := [Inventory.new(4, db), Inventory.new(3, db), Inventory.new(2, db)]
	invs[0].add("vial", 60)
	invs[0].add("raw_lumen", 10, 55)
	invs[1].add("raw_lumen", 7, 80)
	for i in 500:
		var from: Inventory = invs[rng.randi_range(0, 2)]
		var to: Inventory = invs[rng.randi_range(0, 2)]
		from.transfer_slot_to(rng.randi_range(0, from.size() - 1), to, rng.randi_range(-1, 15))
	var v := 0
	var r := 0
	for inv in invs:
		v += inv.count("vial")
		r += inv.count("raw_lumen")
	t.eq(v, 60, "vials conserved")
	t.eq(r, 17, "raw lumen conserved")

func test_serialize_roundtrip() -> void:
	var db := TestHelpers.db()
	var a := Inventory.new(4, db)
	a.add("raw_lumen", 5, 61)
	a.add("vial", 3)
	var b := Inventory.new(4, db)
	b.load_array(JSON.parse_string(JSON.stringify(a.to_array())))
	t.eq(b.count("raw_lumen", 61), 5, "quality kept")
	t.eq(b.count("vial"), 3, "vials kept")

func test_swap_slots() -> void:
	var inv := Inventory.new(12, TestHelpers.db())
	inv.add("resin", 3)
	inv.swap(0, 10)
	t.check(inv.get_slot(0) == null, "slot 0 empty")
	t.eq(inv.get_slot(10).qty, 3, "moved to bag slot")

func test_bag_upgrade_grows_inventory() -> void:
	var s := TestHelpers.session(4)
	while s.clock.hour() < 12:
		s.advance_minutes(30)
	s.wallet.cash = 1000
	t.check(s.buy_equipment("bag_small")["ok"], "bag bought")
	t.eq(s.player_inv.size(), 15, "9 + 6 slots")
	s.add_xp(400)
	t.check(s.buy_equipment("bag_large")["ok"], "backpack")
	t.eq(s.player_inv.size(), 21, "9 + 12 slots")
	var s2 := GameSession.new(s.db, 1)
	s2.load_dict(s.to_dict())
	t.eq(s2.player_inv.size(), 21, "size survives save")
