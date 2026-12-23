extends RefCounted
var t

func test_lots_keep_clear_of_streets_and_each_other() -> void:
	var c := CityPlan.shared()
	# shops and places to rent stand on former building lots
	t.check(c.lots.size() + c.venues.size() >= 92, "many buildings: %d" % (c.lots.size() + c.venues.size()))
	for i in c.lots.size():
		var l: CityPlan.Lot = c.lots[i]
		for v in l.poly(-0.05):
			t.check(c.land_at(v) != "", "lot %d stands on land" % i)
			t.check(c.road_dist(v) > -0.01, "lot %d not on a pavement (%s)" % [i, v])
			t.check(not c.in_keep(v), "lot %d outside the hand-built core" % i)
		for k in range(i + 1, c.lots.size()):
			t.check(not CityPlan.overlap(l.poly(-0.05), (c.lots[k] as CityPlan.Lot).poly(-0.05)), "lots %d and %d apart" % [i, k])

func test_streets_join_into_one_network() -> void:
	var g := NavGraph.from_file()
	var home := g.place_pos("player_room")
	var c := CityPlan.shared()
	for r in c.roads:
		for p in r["pts"]:
			var path := g.path_between(home, Vector3(p.x, 0, p.y))
			t.check(path.size() > 1 and path[path.size() - 1].distance_to(Vector3(p.x, 0, p.y)) < 0.1, "walk to %s %s" % [r["id"], p])

func test_places_are_not_inside_buildings_or_water() -> void:
	var g := NavGraph.from_file()
	var c := CityPlan.shared()
	for pname in g.places:
		var p := Vector2(g.places[pname].x, g.places[pname].z)
		t.check(c.land_at(p) != "", "%s on land" % pname)
		for l in c.lots:
			t.check(not Geometry2D.is_point_in_polygon(p, (l as CityPlan.Lot).poly()), "%s outside buildings" % pname)
