extends RefCounted
## Growing at home, placeable stations, lamps, safes, explosives, new places.
var t

static func _home(money: int = 200000) -> GameSession:
	var s := TestHelpers.session(7)
	s.wallet.earn(money, "debug", "", 0, 0)
	s.rank = 4
	return s

static func _put(s: GameSession, fid: String, x: float, z: float, area: String = "room") -> String:
	var r := s.buy_furniture(fid, area, x, z)
	return String(r.get("key", ""))

static func _wait(s: GameSession, minutes: int) -> void:
	for i in minutes:
		s.grow.minute()

func test_from_seed_to_harvest() -> void:
	var s := _home()
	var k := _put(s, "grow_tent", -18, -12)
	t.check(s.grow.is_place(k), "a tent holds a plant")
	for id in ["soil_long", "seed_og", "watering_can", "fertilizer", "pgr", "speed_grow"]:
		s.player_inv.add(id, 1)
	t.eq(String(s.grow.use_item(k, "seed_og")["err"]), "err.grow_no_soil", "soil first")
	t.check(s.grow.use_item(k, "soil_long")["ok"], "soil in")
	t.eq(s.player_inv.count("soil_long"), 0, "the bag is used up")
	t.check(s.grow.use_item(k, "seed_og")["ok"], "seed in")
	_wait(s, 60)
	t.eq(float(s.grow.plant(k)["growth"]), 0.0, "dry soil: nothing grows")
	t.check(s.grow.use_item(k, "watering_can")["ok"], "watered")
	t.eq(s.player_inv.count("watering_can"), 1, "you keep the can")
	_wait(s, 60)
	t.check(float(s.grow.plant(k)["growth"]) > 0.0, "it grows")
	var q := s.grow.quality_of(k)
	s.grow.use_item(k, "fertilizer")
	t.check(s.grow.quality_of(k) > q, "fertilizer: better")
	var n := s.grow.yield_of(k)
	s.grow.use_item(k, "pgr")
	t.check(s.grow.yield_of(k) > n, "PGR: more")
	var g := float(s.grow.plant(k)["growth"])
	s.grow.use_item(k, "speed_grow")
	t.check(float(s.grow.plant(k)["growth"]) >= g + 0.49, "speed grow skips half")
	t.eq(String(s.grow.harvest(k)["err"]), "err.grow_not_ripe", "patience")
	t.eq(String(s.sell_furniture(k)["err"]), "err.grow_has_seed", "no selling with a plant in it")
	for i in 40:
		s.grow.use_item(k, "watering_can")
		_wait(s, 60)
	t.check(s.grow.is_ripe(k), "ripe in the end")
	var r := s.grow.harvest(k)
	t.check(r["ok"] and int(r["qty"]) > 0 and s.player_inv.count("bud_og") == int(r["qty"]), "harvest is in the pocket")
	t.eq(String(s.grow.plant(k)["soil"]), "soil_long", "long life soil lasts for another plant")
	var s2 := TestHelpers.session(7)
	s2.load_dict(JSON.parse_string(JSON.stringify(s.to_dict())))
	t.eq(String(s2.grow.plant(k).get("soil", "")), "soil_long", "saved and loaded")

func test_lamps_sprinklers_and_pourers() -> void:
	var s := _home()
	var k := _put(s, "suspension_rack", -18, -12)
	var base := float(s.grow.care(k)["speed"])
	var l := _put(s, "lamp_full", -18, -12)
	s.grow.forget_surroundings()
	var lit := float(s.grow.care(k)["speed"])
	t.check(lit > base * 1.5, "a good lamp helps a lot")
	s.toggle_furniture(l)
	t.eq(float(s.grow.care(k)["speed"]), base, "a lamp that is off does not")
	_put(s, "ac_unit", -20, -10)
	s.grow.forget_surroundings()
	t.check(float(s.grow.care(k)["speed"]) > base, "air conditioning")
	var p := _put(s, "soil_pourer", -19, -12)
	(s.storages[p]["inv"] as Inventory).add("soil", 3)
	_put(s, "sprinkler_pot", -17.5, -12)
	s.grow.forget_surroundings()
	s.grow.minute()
	t.eq(String(s.grow.plant(k).get("soil", "")), "soil", "the pourer fills the pots")
	t.check(float(s.grow.plant(k)["water"]) > 0.9, "the sprinkler waters them")
	for id in s.db.items:
		var sd: Dictionary = s.db.items[id].get("seed", {})
		if not sd.is_empty():
			t.check(s.db.items.has(String(sd["out"])), "%s grows into something" % id)

func test_furniture_stations() -> void:
	var s := _home()
	for fid in s.db.furniture:
		var fd: Dictionary = s.db.furniture[fid]
		t.check(String(fd.get("cat", "")) in MailOrder.FURN_CATS, "%s has a tab" % fid)
		if fd.has("station"):
			t.check(not Station.new("x", String(fd["station"]), s.db).recipes().is_empty(), "%s can make something" % fid)
	var k := _put(s, "st_pack", -18, -12)
	t.check(s.stations.has(k), "a bought station works")
	var st: Station = s.stations[k]
	st.input.add("bud_og", 1, 60)
	t.eq(String(s.sell_furniture(k)["err"]), "err.storage_not_empty", "clear it out first")
	st.input.take_from_slot(0, 1)
	t.check(s.sell_furniture(k)["ok"] and not s.stations.has(k), "sold with its station")

func test_tv_and_safe() -> void:
	var s := _home()
	var tv := _put(s, "tv", -18, -12)
	var seen := {}
	for i in GameSession.TV_CHANNELS:
		seen[int(s.toggle_furniture(tv)["mode"])] = true
	t.eq(seen.size(), GameSession.TV_CHANNELS, "all channels")
	t.check(not s.has_safe(), "no safe yet")
	var safe := _put(s, "safe", -18, -12)
	t.check(s.has_safe() and s.safe_put(500)["ok"], "a safe of your own")
	t.check(not s.sell_furniture(safe)["ok"], "not with money in it")

func test_walls_and_mats() -> void:
	var door: Rect2 = Layout.AREAS["room"]["door"]
	var fp := Rect2(door.position, Vector2(1, 1))
	t.check(not Layout.fits("room", fp, []), "the door stays free")
	t.check(Layout.fits("room", fp, [], "flat"), "but a mat may lie there")
	for a: String in Layout.AREAS:
		var r: Rect2 = Layout.AREAS[a]["rect"]
		for p in [Vector2(r.position.x + 0.1, r.get_center().y), Vector2(r.end.x - 0.1, r.get_center().y), Vector2(r.position.x + 0.9, r.position.y + 0.1), Vector2(r.position.x + 0.9, r.end.y - 0.1)]:
			var w := Layout.wall_spot(a, p.x, p.y, Vector2(1.3, 0.12))
			t.check(Layout.fits(a, Layout.footprint(w[0], w[1], Vector2(1.3, 0.12), w[2]), [], "wall"), "%s: wall pieces land inside" % a)

func test_bombs() -> void:
	var s := _home()
	s.player_inv.add("bomb", 1)
	var slot := 0
	for i in s.player_inv.size():
		if s.player_inv.get_slot(i) != null and s.player_inv.get_slot(i).id == "bomb":
			slot = i
	t.check(s.guns.contraband("bomb"), "bombs are illegal to carry")
	t.check(s.combat.light_fuse(slot)["ok"] and s.player_inv.count("bomb") == 0, "lit and gone")
	s.combat.on_blast("bomb", "police")
	t.check(s.police.level() >= 3, "the Wardens do not like that")

func test_new_places() -> void:
	for pid in ["motel", "bungalow", "warehouse", "mansion"]:
		var s := _home()
		var a: Rect2 = Layout.AREAS[pid]["rect"]
		t.check(CityPlan.shared().venues[pid]["rect"].encloses(a), "%s: floor inside its walls" % pid)
		t.check(s.rent_property(pid)["ok"] and s.area_owned(pid), "%s can be rented" % pid)
		for uid in s.db.properties[pid].get("stations", {}):
			t.check(s.stations.has(uid), "%s is there" % uid)
		t.check(_put(s, "mat_4", a.get_center().x, a.get_center().y, pid) != "", "furnish it")
