extends RefCounted
var t

func test_every_place_reachable_from_every_place() -> void:
	var g := NavGraph.from_file()
	t.check(g.places.size() >= 12, "places loaded: %d" % g.places.size())
	for a in g.places:
		for b in g.places:
			if a == b:
				continue
			var p := g.path_to_place(g.place_pos(a), b)
			t.check(p.size() >= 2, "path %s -> %s" % [a, b])
			if p.size() > 0:
				t.check(p[p.size() - 1].distance_to(g.place_pos(b)) < 0.01, "path ends on %s" % b)

func test_customer_places_exist() -> void:
	var g := NavGraph.from_file()
	var db := TestHelpers.db()
	for cid in db.customers:
		var d: Dictionary = db.customers[cid]
		t.check(g.has_place(String(d["home"])), "%s home %s" % [cid, d["home"]])
		t.check(g.has_place(String(d["spot"])), "%s spot %s" % [cid, d["spot"]])
		for e in d.get("schedule", []):
			t.check(g.has_place(String(e[1])), "%s schedule place %s" % [cid, e[1]])

func test_crossing_street_uses_crosswalk() -> void:
	var g := NavGraph.from_file()
	# juno_home (north) -> mural_wall (south): some segment must cross the road
	# at a crosswalk x, never diagonally through traffic.
	var p := g.path_to_place(g.place_pos("juno_home"), "mural_wall")
	var crossings: Array = [-44, -20, 8, 28]
	for i in p.size() - 1:
		var a := p[i]
		var b := p[i + 1]
		if (a.z < 0) != (b.z < 0) and absf(a.z) > 3 and absf(b.z) > 3:
			t.check(is_equal_approx(a.x, b.x) and int(a.x) in crossings, "crosses at crosswalk x=%s" % a.x)

func test_schedule_drives_places_through_the_day() -> void:
	var s := TestHelpers.session()
	var seen: Dictionary = {}
	for h in 24:
		s.clock.total_minutes = h * 60
		seen[s.customer_place("juno")] = true
	t.check(seen.size() >= 3, "juno visits several places: %s" % [seen.keys()])
