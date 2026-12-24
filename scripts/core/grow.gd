class_name Grow
extends RefCounted
## Growing plants at home: soil, a seed, water, light and patience. A grow
## tent or suspension rack (furniture with "grow") holds one plant. Lamps,
## sprinklers, soil pourers and AC units nearby help, all from data. Pure
## logic; the world only shows it.

signal changed(key: String)

const DRY_MIN := 480.0        # a full pot is empty after this many minutes
const LAMP_REACH := 1.8
const AC_REACH := 6.0
const SPRAY := 0.35
const LOW_WATER := 0.35

var s: GameSession
var plants: Dictionary = {}   # furniture key -> plant dictionary
var _care: Dictionary = {}    # furniture key -> cached surroundings

func _init(p_session: GameSession) -> void:
	s = p_session

func def(key: String) -> Dictionary:
	return s.db.furniture.get(String(s.furniture.get(key, {}).get("id", "")), {})

func is_place(key: String) -> bool:
	return def(key).has("grow")

func plant(key: String) -> Dictionary:
	return plants.get(key, {})

func empty_pot() -> Dictionary:
	return {"soil": "", "uses": 0, "seed": "", "water": 0.0, "growth": 0.0, "fert": false, "pgr": false, "dry": 0}

func _pot(key: String) -> Dictionary:
	if not plants.has(key):
		plants[key] = empty_pot()
	return plants[key]

func seed_def(id: String) -> Dictionary:
	return s.db.item(id).get("seed", {})

func is_ripe(key: String) -> bool:
	return float(plant(key).get("growth", 0.0)) >= 1.0

func has_seed(key: String) -> bool:
	return String(plant(key).get("seed", "")) != ""

# ------------------------------------------------------------------ surroundings
func forget_surroundings() -> void:
	_care.clear()

func _near(key: String, reach: float, field: String) -> Array:
	var me: Dictionary = s.furniture[key]
	var out: Array = []
	for k in s.furniture:
		var f: Dictionary = s.furniture[k]
		if k == key or String(f["area"]) != String(me["area"]) or not def(k).has(field) or not bool(f.get("on", true)):
			continue
		if Vector2(float(f["x"]) - float(me["x"]), float(f["z"]) - float(me["z"])).length() <= (reach if reach > 0.0 else float(def(k)[field])):
			out.append(k)
	return out

## {"speed", "lamp" (id or ""), "quality", "water" (bool), "pourers": [keys], "ac": bool}
func care(key: String) -> Dictionary:
	if _care.has(key):
		return _care[key]
	var light := float(def(key).get("grow", 1.0))
	var lamp := ""
	for k: String in _near(key, LAMP_REACH, "glow"):
		if float(def(k)["glow"]) > light:
			light = float(def(k)["glow"])
			lamp = String(s.furniture[k]["id"])
	var ac := not _near(key, AC_REACH, "ac").is_empty()
	var c := {"speed": light * (1.15 if ac else 1.0), "lamp": lamp, "ac": ac,
		"quality": (10 if light >= 1.8 else (5 if light >= 1.5 else 0)) + (3 if ac else 0),
		"water": not _near(key, 0.0, "water").is_empty(), "pourers": _near(key, 0.0, "pour")}
	_care[key] = c
	return c

## Minutes until harvest if it never runs dry (-1 = nothing growing).
func minutes_left(key: String) -> int:
	if not has_seed(key):
		return -1
	var p := plant(key)
	var total := float(seed_def(String(p["seed"])).get("hours", 8)) * 60.0
	return ceili(maxf(0.0, 1.0 - float(p["growth"])) * total / float(care(key)["speed"]))

func yield_of(key: String) -> int:
	var p := plant(key)
	return roundi(float(seed_def(String(p.get("seed", ""))).get("n", 0)) * (1.4 if bool(p.get("pgr", false)) else 1.0))

func quality_of(key: String) -> int:
	var p := plant(key)
	var q := int(seed_def(String(p.get("seed", ""))).get("q", 50)) + int(care(key)["quality"])
	q += (15 if bool(p.get("fert", false)) else 0) - (12 if bool(p.get("pgr", false)) else 0)
	return clampi(q - mini(25, int(p.get("dry", 0)) / 60), 5, 100)

# ------------------------------------------------------------------ time
func minute() -> void:
	for key: String in s.furniture:
		if not is_place(key):
			continue
		var c := care(key)
		if String(plant(key).get("soil", "")) == "" and not (c["pourers"] as Array).is_empty():
			_pour(key, c["pourers"])
		if not plants.has(key):
			continue
		var p: Dictionary = plants[key]
		if String(p["soil"]) == "":
			continue
		if c["water"] and float(p["water"]) < LOW_WATER:
			p["water"] = 1.0
			changed.emit(key)
		if String(p["seed"]) == "" or float(p["growth"]) >= 1.0:
			continue
		if float(p["water"]) <= 0.0:
			p["dry"] = int(p["dry"]) + 1
			continue
		p["water"] = maxf(0.0, float(p["water"]) - 1.0 / DRY_MIN)
		var before := float(p["growth"])
		p["growth"] = minf(1.0, before + float(c["speed"]) / (float(seed_def(String(p["seed"])).get("hours", 8)) * 60.0))
		if int(before * 20.0) != int(float(p["growth"]) * 20.0) or float(p["growth"]) >= 1.0:
			changed.emit(key)

func _pour(key: String, pourers: Array) -> void:
	for k: String in pourers:
		if not s.storages.has(k):
			continue
		var inv: Inventory = s.storages[k]["inv"]
		for i in inv.size():
			var st := inv.get_slot(i)
			if st != null and s.db.item(st.id).has("soil"):
				_fill(key, st.id)
				inv.take_from_slot(i, 1)
				return

func _fill(key: String, soil: String) -> void:
	var p := _pot(key)
	p["soil"] = soil
	p["uses"] = int(s.db.item(soil)["soil"])
	changed.emit(key)

# ------------------------------------------------------------------ commands
## What an item in your hand would do here: "soil", "seed", "water", "boost", "".
func job_of(item_id: String) -> String:
	var d := s.db.item(item_id)
	if d.has("soil"):
		return "soil"
	if d.has("seed"):
		return "seed"
	if d.has("boost"):
		return "boost"
	return "water" if item_id in ["watering_can", "spray_bottle"] else ""

func use_item(key: String, item_id: String) -> Dictionary:
	if not is_place(key):
		return s._err("err.deal_invalid")
	var job := job_of(item_id)
	if job == "" or s.player_inv.count(item_id) <= 0:
		return s._err("err.missing_inputs")
	var p := _pot(key)
	match job:
		"soil":
			if String(p["soil"]) != "":
				return s._err("err.grow_has_soil")
			s.player_inv.remove(item_id, 1)
			_fill(key, item_id)
		"seed":
			if String(p["soil"]) == "":
				return s._err("err.grow_no_soil")
			if String(p["seed"]) != "":
				return s._err("err.grow_has_seed")
			s.player_inv.remove(item_id, 1)
			p.merge({"seed": item_id, "growth": 0.0, "fert": false, "pgr": false, "dry": 0}, true)
		"water":
			if String(p["soil"]) == "":
				return s._err("err.grow_no_soil")
			if float(p["water"]) > 0.95:
				return s._err("err.grow_wet")
			p["water"] = 1.0 if item_id == "watering_can" else minf(1.0, float(p["water"]) + SPRAY)
		"boost":
			if String(p["seed"]) == "":
				return s._err("err.grow_no_seed")
			if float(p["growth"]) >= 1.0:
				return s._err("err.grow_ripe")
			var b := String(s.db.item(item_id)["boost"])
			if b == "speed":
				p["growth"] = minf(1.0, float(p["growth"]) + 0.5)
			elif bool(p[b]):
				return s._err("err.grow_twice")
			else:
				p[b] = true
			s.player_inv.remove(item_id, 1)
	changed.emit(key)
	return {"ok": true, "job": job}

func harvest(key: String) -> Dictionary:
	if not is_ripe(key):
		return s._err("err.grow_not_ripe")
	var p: Dictionary = plants[key]
	var out := String(seed_def(String(p["seed"]))["out"])
	var n := yield_of(key)
	var q := quality_of(key) if bool(s.db.item(out).get("has_quality", false)) else 0
	if s.player_inv.space_for(out, q) < n:
		return s._err("err.inv_full")
	s.player_inv.add(out, n, q)
	s.stats["produced"][out] = int(s.stats["produced"].get(out, 0)) + n
	p["uses"] = int(p["uses"]) - 1
	p.merge({"seed": "", "growth": 0.0, "fert": false, "pgr": false, "dry": 0}, true)
	if int(p["uses"]) <= 0:
		p["soil"] = ""
		p["water"] = 0.0
	s.add_xp(4)
	changed.emit(key)
	s._check_quests()
	return {"ok": true, "id": out, "qty": n, "quality": q}

## Pull the plant out (soil stays).
func clear(key: String) -> Dictionary:
	if not has_seed(key):
		return s._err("err.grow_no_seed")
	plants[key].merge({"seed": "", "growth": 0.0, "fert": false, "pgr": false, "dry": 0}, true)
	changed.emit(key)
	return {"ok": true}

func to_dict() -> Dictionary:
	return {"plants": plants}

func load_dict(d: Dictionary) -> void:
	plants = Dictionary(d.get("plants", {}))
	_care.clear()
