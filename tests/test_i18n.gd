extends RefCounted
## Every text key used in code or data must exist in DE and EN.
var t

func _tables() -> Array:
	var out: Array = []
	for code in ["de", "en"]:
		var f := FileAccess.open("res://i18n/%s.json" % code, FileAccess.READ)
		out.append(JSON.parse_string(f.get_as_text()))
	return out

func _scan(dir: String, keys: Dictionary) -> void:
	var re := RegEx.new()
	re.compile("Loc\\.t\\(\"([a-z_0-9]+\\.[a-z_0-9.]*[a-z_0-9])\"[,)]")
	var d := DirAccess.open(dir)
	for f in d.get_files():
		if f.ends_with(".gd"):
			var txt := FileAccess.get_file_as_string(dir.path_join(f))
			for m in re.search_all(txt):
				keys[m.get_string(1)] = dir.path_join(f)
	for sub in d.get_directories():
		_scan(dir.path_join(sub), keys)

func test_all_keys_translated() -> void:
	var keys: Dictionary = {}
	_scan("res://scripts", keys)
	var db := TestHelpers.db()
	for id in db.items:
		keys[db.items[id]["name_key"]] = "items"
	for id in db.recipes:
		keys[db.recipes[id]["name_key"]] = "recipes"
	for id in db.stations:
		keys[db.stations[id]["name_key"]] = "stations"
	for id in db.customers:
		keys[db.customers[id]["bio_key"]] = "customers"
		keys["spot." + String(db.customers[id]["spot"])] = "customers"
		keys["npc.%s.idle" % id] = "npc"
	for track in ["main", "side"]:
		for q in db.quests[track]:
			keys[q["text_key"]] = "quests"
	for e in db.effects:
		keys[db.effects[e]["name_key"]] = "effects"
	for f in ["lumen", "pulse", "haze", "vape", "shroom", "coke", "meth", "mdma", "xtc", "keta", "c2b", "pill", "smoke", "lean"]:
		keys["family." + f] = "families"
	for id in db.items:
		if db.item(id).has("use"):
			keys["use.verb_" + String(db.item(id)["use"]["kind"])] = "use"
			keys["toast.used_" + String(db.item(id)["use"]["kind"])] = "use"
			if db.item(id)["use"].has("tune"):
				keys["use.tune_" + String(db.item(id)["use"]["tune"])] = "use"
	for id in db.shisha:
		keys[db.shisha[id]["name_key"]] = "shisha"
	for o in ["ring", "cloud", "thin", "cough"]:
		keys["shisha.out_" + o] = "shisha"
	for pid in db.properties:
		keys[db.properties[pid]["name_key"]] = "properties"
		keys["property.%s.desc" % pid] = "properties"
	for sid in db.shops:
		keys[db.shops[sid]["name_key"]] = "shops"
	for r in db.ranks:
		keys[r["name_key"]] = "ranks"
	for i in 7:
		keys["weekday.%d" % i] = "hud"
	for c in ["sales", "supplies", "equipment", "rent", "debug"]:
		keys["cat." + c] = "finance"
	for a in InputSetup.REBINDABLE:
		keys["action." + a] = "options"
	var tables := _tables()
	for k in keys:
		t.check(tables[0].has(k), "missing DE key %s (%s)" % [k, keys[k]])
		t.check(tables[1].has(k), "missing EN key %s (%s)" % [k, keys[k]])
	t.check(keys.size() > 150, "scanned %d keys" % keys.size())
