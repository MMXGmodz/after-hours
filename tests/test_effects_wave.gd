extends RefCounted
## The 75 mix effects: rules, reachability, eight-effect mixes, value,
## perks when you use a mix yourself, and the visible looks.
var t

const FROM_PICTURE := ["weightless", "high_beams", "cyclops", "turbo", "carrot_top", "makeover", "big_ideas", "monsoon"]

func _new_effects(db: DataDB) -> Array:
	var out: Array = []
	for add in db.effect_changes:
		for from in db.effect_changes[add]:
			if not db.effect_changes[add][from] in out:
				out.append(db.effect_changes[add][from])
	return out

func _additives(db: DataDB) -> Array:
	var out: Array = []
	for id in db.items:
		var e := db.additive_effect(id)
		if db.is_additive(id) and not bool(db.item(id).get("flavor", false)) and not e in out:
			out.append(e)
	return out

func test_75_new_effects_and_the_picture() -> void:
	var db := TestHelpers.db()
	t.eq(_new_effects(db).size(), 75, "75 effects come from changes")
	for e in FROM_PICTURE:
		t.check(db.effects.has(e), "from the picture: " + e)

func test_rules_only_name_known_effects() -> void:
	var db := TestHelpers.db()
	var adds := _additives(db)
	for add in db.effect_changes:
		t.check(add in adds, "an ingredient brings " + add)
		for from in db.effect_changes[add]:
			t.check(db.effects.has(from) and db.effects.has(db.effect_changes[add][from]), "%s on %s" % [add, from])
			for r in db.effect_reactions:
				t.check(not (add in [r["a"], r["b"]] and from in [r["a"], r["b"]]), "%s on %s does not hide a reaction" % [add, from])

## Search with the real mixing rule, starting from plain product.
func test_every_effect_can_be_mixed_with_ingredients_from_shops() -> void:
	var db := TestHelpers.db()
	var found: Dictionary = {}
	var seen: Dictionary = {"": true}
	var front: Array = [""]
	var adds := _additives(db)
	for depth in 4:
		var next: Array = []
		for v: String in front:
			for a: String in adds:
				var w := Effects.combine(db, v, a)
				if seen.has(w):
					continue
				seen[w] = true
				var fresh := depth < 2
				for e in Effects.tags(w):
					if not found.has(e):
						found[e] = depth + 1
						fresh = true
				if fresh:
					next.append(w)
		front = next
	for e in _new_effects(db):
		t.check(found.has(e), "reachable: " + e)

func test_change_keeps_the_ingredient_effect() -> void:
	var db := TestHelpers.db()
	t.eq(Effects.combine(db, "chill", "cloud_nine"), "cloud_nine+weightless", "chill becomes weightless")
	t.eq(Effects.combine(db, "chill+weightless", "cloud_nine"), "chill+cloud_nine+weightless", "never twice in one mix")

func test_a_mix_holds_eight_effects() -> void:
	var db := TestHelpers.db()
	var v := ""
	for e in _additives(db):
		v = Effects.combine(db, v, e)
		t.check(Effects.tags(v).size() <= 8, "at most 8: " + v)
	t.eq(Effects.tags(v).size(), 8, "eight in the end")
	var full := "+".join(FROM_PICTURE)
	t.eq(Effects.tags(Effects.combine(db, full, "violet")).size(), 8, "a full mix takes nothing new")
	t.check(Effects.value_mult(db, full) > 3.0 and Effects.value_mult(db, full) < 5.0, "worth a lot, but in bounds (%.2f)" % Effects.value_mult(db, full))

func test_station_makes_and_saves_a_big_mix() -> void:
	var s := TestHelpers.session(5)
	var full := Effects.join(FROM_PICTURE)
	s.player_inv.add("lumen_vial", 2, 80, full)
	s.discovered["lumen"] = [full]
	var s2 := GameSession.new(TestHelpers.db(), 1)
	s2.load_dict(JSON.parse_string(JSON.stringify(s.to_dict())))
	t.eq(s2.player_inv.count("lumen_vial", -1, "weightless"), 2, "mix survives saving")
	t.eq(Effects.found(s2.db, s2.discovered).size(), 8, "eight in the effect book")

func test_using_a_mix_yourself() -> void:
	var s := TestHelpers.session(5)
	s.player_inv.add("lighter", 1)
	s.player_inv.add("joint", 1, 70, "turbo+weightless")
	for i in s.player_inv.size():
		var st := s.player_inv.get_slot(i)
		if st != null and st.id == "joint":
			t.check(s.vitals.use(i)["ok"], "smoke it")
			break
	t.check(s.vitals.speed() >= 1.2, "faster")
	t.check(s.vitals.jump() > 1.5, "jumps higher")
	s.advance_minutes(600)
	t.eq(s.vitals.jump(), 1.0, "wears off")

func test_customers_only_ask_for_effects_you_have_made() -> void:
	var s := TestHelpers.session(9)
	for i in 60:
		var e := s.wanted_effect("sable")
		t.eq(e in ["", "aurora", "prism", "flicker"], true, "nothing unknown and hard to make")
	s.discovered["lumen"] = ["wizard+violet"]
	var hits := 0
	for i in 60:
		if s.wanted_effect("sable") == "wizard":
			hits += 1
	t.check(hits > 0, "asks for it once you made it")

## Putting looks on people and taking them off again: tools/effect_shots.tscn -- --check
func test_every_effect_has_its_own_look() -> void:
	var db := TestHelpers.db()
	var looks: Dictionary = {}
	for e in _new_effects(db):
		var vis: Array = db.effects[e].get("visuals", [])
		t.check(not vis.is_empty(), "visible: " + e)
		looks[str(vis)] = e
	t.eq(looks.size(), 75, "every effect has a look of its own")
