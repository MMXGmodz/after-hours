extends RefCounted
var t

func test_save_load_roundtrip() -> void:
	var s := TestHelpers.session(11)
	s.wallet.earn(77, "sales")
	s.player_inv.add("raw_lumen", 3, 66)
	s.stations["room_vat"].input.add("glowspore", 2)
	s.stations["room_vat"].input.add("resin", 1)
	s.station_start("room_vat", "mix_lumen", 5)
	s.advance_minutes(13)
	var x := s.create_offer("otto", 3)
	s.accept_deal(x.id)
	t.check(SaveSystem.save(s, "t_save"), "saved")
	var s2 := GameSession.new(TestHelpers.db())
	t.check(SaveSystem.load_into(s2, "t_save"), "loaded")
	t.eq(s2.wallet.cash, s.wallet.cash, "cash")
	t.eq(s2.player_inv.count("raw_lumen", 66), 3, "inventory with quality")
	t.eq(int(s2.stations["room_vat"].job["remaining"]), int(s.stations["room_vat"].job["remaining"]), "job progress")
	t.eq(s2.get_deal(x.id).status, Deal.Status.ACCEPTED, "deal state")
	t.eq(s2.clock.total_minutes, s.clock.total_minutes, "time")
	# continuing both must give identical futures (rng state saved)
	s.advance_minutes(600)
	s2.advance_minutes(600)
	t.eq(_norm(s2.to_dict()), _norm(s.to_dict()), "identical after continuing")

func test_corrupt_main_falls_back_to_backup() -> void:
	var s := TestHelpers.session(3)
	s.wallet.cash = 111
	SaveSystem.save(s, "t_bak")
	s.wallet.cash = 222
	SaveSystem.save(s, "t_bak")  # first save becomes .bak
	var f := FileAccess.open(SaveSystem.slot_path("t_bak", "main"), FileAccess.WRITE)
	f.store_string("{ broken")
	f.close()
	var s2 := GameSession.new(TestHelpers.db())
	t.check(SaveSystem.load_into(s2, "t_bak"), "loads from backup")
	t.eq(s2.wallet.cash, 111, "backup content")

func test_migration_v1() -> void:
	var v1 := {"version": 1, "game": {"money": 345, "hotbar": [{"id": "vial", "qty": 4, "q": 0}], "time": 500}}
	var g := SaveSystem.migrate(v1)
	t.eq(int(g["wallet"]["cash"]), 345, "money -> wallet.cash")
	t.check(g.has("player_inv") and not g.has("hotbar"), "hotbar -> player_inv")
	var s := GameSession.new(TestHelpers.db())
	s.load_dict(g)
	t.eq(s.player_inv.count("vial"), 4, "loads migrated")

func test_newer_version_rejected() -> void:
	t.check(SaveSystem.migrate({"version": 99, "game": {"time": 1}}).is_empty(), "future save refused")

func _norm(d: Dictionary) -> String:
	# JSON turns ints into floats; normalise both sides the same way.
	return JSON.stringify(JSON.parse_string(JSON.stringify(d)))
