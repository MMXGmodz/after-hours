extends RefCounted
## Skateboard, e-scooter and car: buying, riding choice, parking, trunk, save.
var t

func _s() -> GameSession:
	var s := TestHelpers.session(31)
	s.wallet.cash = 500
	return s

func test_buy_needs_rank_and_money() -> void:
	var s := _s()
	t.check(s.buy_vehicle("skateboard")["ok"], "skateboard at rank 0")
	t.eq(String(s.buy_vehicle("skateboard")["err"]), "err.already_owned", "only once")
	t.eq(String(s.buy_vehicle("escooter")["err"]), "err.rank_locked", "e-scooter needs rank 1")
	s.add_xp(400)
	t.check(s.rank >= 2, "rank 2 reached")
	t.eq(String(s.buy_vehicle("car")["err"]), "err.no_money", "car is 1800")
	t.eq(String(s.buy_vehicle("plane")["err"]), "err.not_sold", "unknown id")

func test_car_paid_by_card_gets_trunk() -> void:
	var s := _s()
	s.add_xp(400)
	s.wallet.cash = 300
	s.wallet.bank = 1600
	t.check(s.buy_vehicle("car")["ok"], "bank + cash cover 1800")
	t.eq(s.wallet.bank + s.wallet.cash, 100 + 30, "100 left plus the 30 $ side-quest reward")
	t.eq(s.wallet.bank, 0, "bank used first")
	t.check(s.storages.has("car_trunk"), "trunk storage created")
	t.eq((s.storages["car_trunk"]["inv"] as Inventory).slots.size(), 16, "16 trunk slots")
	t.eq(s.best_ride(), "", "the car is not a personal ride")

func test_best_ride_is_fastest() -> void:
	var s := _s()
	t.eq(s.best_ride(), "", "nothing owned")
	s.buy_vehicle("skateboard")
	t.eq(s.best_ride(), "skateboard", "board")
	s.add_xp(100)
	s.buy_vehicle("escooter")
	t.eq(s.best_ride(), "escooter", "scooter is faster")

func test_park_and_trunk_survive_save() -> void:
	var s := _s()
	s.add_xp(400)
	s.wallet.cash = 2000
	s.buy_vehicle("car")
	s.park_car(12.5, -3.0, 1.2)
	(s.storages["car_trunk"]["inv"] as Inventory).add("haze_herb", 5)
	t.check(SaveSystem.save(s, "t_vehicles"), "saved")
	var s2 := GameSession.new(TestHelpers.db())
	t.check(SaveSystem.load_into(s2, "t_vehicles"), "loaded")
	t.check(s2.vehicles.has("car"), "car owned after load")
	var st: Dictionary = s2.vehicles["car"]
	t.eq(float(st["pos"][0]), 12.5, "parked x")
	t.eq(float(st["yaw"]), 1.2, "parked yaw")
	t.eq((s2.storages["car_trunk"]["inv"] as Inventory).count("haze_herb"), 5, "trunk content")
