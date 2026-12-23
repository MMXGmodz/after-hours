extends RefCounted
## Food, drinks, joints and car supplies you use yourself, the weed shop,
## the shisha lounge, boulders, and the new places to rent or buy.
var t

func _s(cash: int = 90000) -> GameSession:
	var s := TestHelpers.session(77)
	while s.clock.hour() < 15:
		s.advance_minutes(30)
	s.wallet.cash = cash
	s.add_xp(4000)
	return s

func _use(s: GameSession, id: String) -> Dictionary:
	s.player_inv.add(id, 1)
	for i in s.player_inv.size():
		var st := s.player_inv.get_slot(i)
		if st != null and st.id == id:
			return s.vitals.use(i)
	return {}

func test_everything_asked_for_can_be_bought() -> void:
	var s := _s()
	var sold: Dictionary = {}
	for sid in s.db.shops:
		for e in s.db.shops[sid]["items"]:
			sold[e["item"]] = int(e["price"])
	var models := ""
	for f in ["grocery_models", "weapon_models", "smoke_models"]:
		models += FileAccess.get_file_as_string("res://scripts/world/%s.gd" % f)
	for id in ["donut", "mouthwash", "chili", "red_bolt", "cola_can", "beans", "hairspray", "fanto_can", "spryte_can", "coffee_beans", "flour", "milk", "tabasco", "rolling_papers", "filter_tip", "carbon_filter", "preroll_og", "pickaxe", "scissors", "banana", "tomato", "corn", "paracetamol", "petrol", "car_battery", "motor_oil", "lighter"]:
		t.check(sold.has(id), id + " is sold somewhere")
		t.check(models.contains("\"%s\"" % id), id + " has its own model")
		t.eq(s.db.max_stack(id) <= 50, true, id + " stacks to at most 50")

func test_buying_and_reselling_goods_never_pays() -> void:
	var s := _s()
	for day in 8:
		for sid in s.db.shops:
			for e in s.db.shops[sid]["items"]:
				var id := String(e["item"])
				t.check(s.pawn.offer_for(id) <= int(e["price"]), "%s is no money machine (%d for %d)" % [id, s.pawn.offer_for(id), int(e["price"])])
		s.advance_minutes(1440)

func test_food_heals_and_coffee_makes_fast() -> void:
	var s := _s()
	s.combat.hp = 50.0
	t.check(_use(s, "milk")["ok"], "drink milk")
	t.eq(s.combat.hp, 75.0, "milk heals 25")
	t.eq(s.vitals.speed(), 1.0, "normal speed")
	t.check(_use(s, "red_bolt")["ok"], "drink Red Bolt")
	t.check(s.vitals.speed() > 1.3, "fast now")
	s.advance_minutes(120)
	t.eq(s.vitals.speed(), 1.0, "wears off")
	s.combat.hp = 3.0
	_use(s, "tabasco")
	t.check(s.combat.hp > 0.0, "hot food never knocks you out")

func test_paracetamol_has_a_pause() -> void:
	var s := _s()
	t.eq(String(_use(s, "paracetamol")["err"]), "err.hp_full", "not when healthy")
	s.combat.hp = 10.0
	t.check(_use(s, "paracetamol")["ok"], "one helps")
	t.eq(String(_use(s, "paracetamol")["err"]), "err.pill_wait", "no second one right away")
	s.advance_minutes(241)
	s.combat.hp = 10.0
	t.check(_use(s, "paracetamol")["ok"], "hours later again")

func test_smoking_needs_a_lighter() -> void:
	var s := _s()
	t.eq(String(_use(s, "preroll_og")["err"]), "err.need_lighter", "no fire")
	t.eq(s.player_inv.count("preroll_og"), 1, "nothing used up")
	s.player_inv.add("lighter", 1)
	t.check(_use(s, "preroll_og")["ok"], "smoked")
	t.eq(s.player_inv.count("lighter"), 1, "lighter stays")
	t.check(s.vitals.high() > 0.9, "high")
	s.advance_minutes(61)
	t.eq(s.vitals.high(), 0.0, "sober again")

func test_tuning_needs_the_vehicle() -> void:
	var s := _s()
	t.eq(String(_use(s, "petrol")["err"]), "err.need_car", "no car")
	t.eq(String(_use(s, "car_battery")["err"]), "err.need_escooter", "no scooter")
	s.vehicles["car"] = {}
	t.check(_use(s, "petrol")["ok"] and s.vitals.tuned("petrol"), "tank filled")
	s.advance_minutes(241)
	t.check(not s.vitals.tuned("petrol"), "tank empty")

func test_effects_survive_saving() -> void:
	var s := _s()
	_use(s, "coffee_beans")
	s.rent_property("loft")
	s.buy_property("lockup")
	var d: Dictionary = JSON.parse_string(JSON.stringify(s.to_dict()))
	var s2 := TestHelpers.session(77)
	s2.load_dict(d)
	t.eq(s2.vitals.speed(), s.vitals.speed(), "still awake")
	t.check(s2.is_owned("lockup") and not s2.is_owned("loft"), "owned and rented kept")
	t.check(s2.stations.has("loft_roller") and s2.storages.has("lockup_store"), "stations and storage back")

func test_scissors_and_pickaxe_are_tools() -> void:
	var s := _s()
	s.rent_property("loft")
	t.eq(s.scissors_bonus("loft_roller"), 0, "no scissors")
	s.player_inv.add("scissors", 1)
	t.eq(s.scissors_bonus("loft_roller"), 6, "clean cut")
	t.check(not s.combat.weapon("pickaxe").is_empty(), "the pickaxe hits")
	t.check(s.combat.weapon("lighter").is_empty(), "the lighter does not")

func test_boulders() -> void:
	var s := _s()
	var n := CityPlan.shared().shore_spots().size()
	t.check(n >= 14, "enough places on the shore (%d)" % n)
	var there := s.finds.rocks_today(n)
	t.eq(there.size(), Finds.ROCKS_PER_DAY, "seven a day")
	t.check(s.finds.break_rock(there[0], n)["ok"], "broken")
	t.check(not s.finds.break_rock(there[0], n)["ok"], "only once")
	t.eq(s.finds.rocks_today(n).size(), Finds.ROCKS_PER_DAY - 1, "one fewer")
	s.advance_minutes(1440)
	t.eq(s.finds.rocks_today(n).size(), Finds.ROCKS_PER_DAY, "new ones the next day")

func test_lean_is_mixed_from_berries_and_spryte() -> void:
	var s := _s()
	s.rent_property("loft")
	var st: Station = s.stations["loft_mixer"]
	st.input.add("nightberry", 2)
	st.input.add("spryte_can", 2)
	t.check(s.station_start("loft_mixer", "mix_lean")["ok"], "starts")
	s.advance_minutes(60)
	s.collect_output("loft_mixer")
	t.eq(s.player_inv.count("lean"), 3, "three cups")

func test_household_goods_give_named_effects() -> void:
	var s := _s()
	s.rent_property("lockup")
	for id in ["donut", "chili", "beans", "hairspray", "petrol", "car_battery"]:
		var st: Station = s.stations["lockup_mix"]
		st.input.add("joint", 2, 60)
		st.input.add(id, 1)
		t.check(s.station_start("lockup_mix", "boost_joint", )["ok"], id + " goes into the mixer")
		s.advance_minutes(60)
		t.check(st.output.size() > 0 and st.output.get_slot(0) != null and st.output.get_slot(0).variant != "", id + " leaves an effect")
		s.collect_output("lockup_mix")

func test_weed_shop() -> void:
	var s := _s()
	var r := s.buy("preroll_lemon", 3, "weed")
	t.check(r["ok"], "ready-rolled joints for sale")
	t.eq(s.player_inv.count("preroll_lemon"), 3, "in your bag")
	while s.shop_open("weed"):
		s.advance_minutes(30)
	t.eq(String(s.buy("preroll_lemon", 1, "weed")["err"]), "err.shop_closed", "closed at night")

func test_shisha_evening() -> void:
	var s := _s()
	t.check(s.shisha.open_now(), "open in the afternoon")
	var before := s.wallet.cash
	t.check(s.shisha.start("mint")["ok"], "first bowl")
	t.eq(before - s.wallet.cash, 15, "paid")
	t.eq(String(s.shisha.start("mint")["err"]), "err.shisha_busy", "one at a time")
	t.eq(s.shisha.puff(1.0), "cough", "too greedy")
	t.eq(s.shisha.puff(0.2), "thin", "too short")
	for i in 8:
		s.shisha.turn_coal()
		var z := s.shisha.zone()
		t.eq(s.shisha.puff((z.x + z.y) / 2.0), "ring", "ring")
	t.check(s.shisha.done(), "bowl finished")
	var r := s.shisha.finish()
	t.check(r["fame"] and int(r["rings"]) == 8, "the lounge is impressed")
	t.check(s.vitals.speed() > 1.0, "mint makes you fresh")
	t.check(not s.shisha.finish()["ok"], "only once")
	while s.shisha.open_now():
		s.advance_minutes(30)
	t.eq(String(s.shisha.start("mint")["err"]), "err.shop_closed", "closed in the morning")

func test_rent_or_buy_places() -> void:
	var s := _s()
	for pid in ["lockup", "garage_west", "loft", "house", "garage", "barn"]:
		t.check(s.db.properties.has(pid) and Layout.AREAS.has(pid), pid + " exists")
	var price := s.price_of("loft")
	t.check(s.rent_property("loft")["ok"], "rented")
	t.eq(s.price_of("loft"), price - 900, "the deposit counts when you buy later")
	t.check(s.rent_of("loft") > 0, "daily rent")
	t.check(s.buy_property("loft")["ok"], "bought")
	t.eq(s.rent_of("loft"), 0, "no more rent")
	t.eq(String(s.buy_property("loft")["err"]), "err.already_owned", "not twice")
	t.check(s.buy_property("house")["ok"] and s.has_safe(), "the house has a safe")
	t.check(s.safe_put(100)["ok"], "usable")
	var poor := _s(100)
	poor.wallet.bank = 0
	t.eq(String(poor.buy_property("house")["err"]), "err.no_money", "needs money")
	t.check(not poor.properties.has("house"), "and nothing moved in")
