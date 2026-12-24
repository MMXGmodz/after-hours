extends RefCounted
## Workers run stations from a storage on their own.
var t

func _s() -> GameSession:
	var s := TestHelpers.session(21)
	s.wallet.cash = 3000
	s.add_xp(400)
	return s

func test_hire_and_wages() -> void:
	var s := _s()
	var cash := s.wallet.cash
	t.check(s.hire("mo")["ok"], "hired")
	t.eq(s.wallet.cash, cash - 60, "first day paid")
	t.eq(String(s.hire("rafi")["err"]), "err.rank_locked", "Rafi needs rank 3")
	cash = s.wallet.cash
	s.sleep_until_morning()
	t.eq(s.wallet.cash, cash - 60 - GameSession.RENT_PER_DAY, "wage + rent in the morning")

func test_unpaid_worker_quits() -> void:
	var s := _s()
	s.hire("mo")
	s.wallet.cash = 0
	s.sleep_until_morning()
	t.check(not s.staff.has("mo"), "quit without pay")

func test_worker_runs_vat_from_shelf() -> void:
	var s := _s()
	s.hire("lena")
	var shelf: Inventory = s.storages["room_shelf"]["inv"]
	shelf.add("glowspore", 4)
	shelf.add("resin", 2)
	t.check(s.assign("lena", "room_vat", "mix_lumen", "room_shelf")["ok"], "assigned")
	s.advance_minutes(1)
	t.check(s.stations["room_vat"].is_busy(), "vat started by the worker")
	t.eq(shelf.count("glowspore"), 0, "ingredients taken from the shelf")
	s.advance_minutes(150)
	t.eq(shelf.count("raw_lumen"), 8, "8 raw lumen brought back to the shelf")
	t.eq(int(s.stats["produced"]["raw_lumen"]), 8, "counted as produced")
	t.eq(String(s.staff["lena"]["status"]), "worker.missing", "now waiting for ingredients")
	t.check(s.player_inv.is_empty(), "player inventory untouched")

func test_one_worker_per_station_and_save() -> void:
	var s := _s()
	s.hire("mo")
	s.hire("lena")
	t.check(s.assign("mo", "room_bench", "bottle_lumen", "room_shelf")["ok"], "mo at bench")
	t.eq(String(s.assign("lena", "room_bench", "bottle_lumen", "room_shelf")["err"]), "err.station_taken", "bench taken")
	var s2 := GameSession.new(s.db, 1)
	s2.load_dict(s.to_dict())
	t.eq(String(s2.staff["mo"]["station"]), "room_bench", "assignment saved")
