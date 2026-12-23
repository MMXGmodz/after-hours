class_name Vitals
extends RefCounted
## Eating, drinking, smoking and tuning: what happens when you use an item
## yourself. Every usable item has a "use" entry in data/items.json:
## kind (eat, drink, rinse, spray, pill, smoke, tune), hp, speed, charm,
## minutes, high (minutes of wobbly view), wait (pause between pills).

signal used(id: String, use: Dictionary)

const LIGHTERS := ["lighter", "v_lighter"]
const MAX_CHARM := 0.25

var s: GameSession
## item id -> {"until", "speed", "charm"}. The same thing twice only lasts longer.
var buffs: Dictionary = {}
var high_until := -1
var pill_until := -1
var tunes: Dictionary = {}     # "petrol" | "oil" | "battery" -> until

func _init(p_session: GameSession) -> void:
	s = p_session

static func use_of(db: DataDB, id: String) -> Dictionary:
	return db.item(id).get("use", {})

func has_lighter() -> bool:
	return LIGHTERS.any(func(l: String) -> bool: return s.player_inv.count(l) > 0)

func has_car() -> bool:
	return s.vehicles.has("car") or s.vehicles.has("van") or not s.fleet.cars.is_empty()

## Why this can't be used right now ("" = go ahead).
func blocked(id: String) -> String:
	var u := use_of(s.db, id)
	if u.is_empty():
		return "err.not_usable"
	match String(u["kind"]):
		"smoke":
			if not has_lighter():
				return "err.need_lighter"
		"pill":
			if now() < pill_until:
				return "err.pill_wait"
			if s.combat.hp >= Combat.MAX_HP:
				return "err.hp_full"
		"tune":
			if String(u["tune"]) == "battery":
				if not s.vehicles.has("escooter"):
					return "err.need_escooter"
			elif not has_car():
				return "err.need_car"
	return ""

func use(slot: int) -> Dictionary:
	var st := s.player_inv.get_slot(slot)
	if st == null:
		return s._err("err.not_usable")
	var why := blocked(st.id)
	if why != "":
		return s._err(why)
	var id := st.id
	var variant := st.variant
	var u := use_of(s.db, id)
	s.player_inv.take_from_slot(slot, 1)
	apply(id, u)
	if variant != "":
		_apply_perks(id, variant)
	used.emit(id, u)
	return {"ok": true, "id": id, "variant": variant, "use": u}

func apply(id: String, u: Dictionary) -> void:
	var m := int(u.get("minutes", 0))
	if u.has("tune"):
		tunes[String(u["tune"])] = maxi(now(), int(tunes.get(String(u["tune"]), 0))) + m
		return
	var hp := float(u.get("hp", 0))
	if hp != 0.0:
		# hot food stings but never knocks you out
		s.combat.hp = clampf(s.combat.hp + hp, minf(s.combat.hp, 5.0), Combat.MAX_HP)
		s.combat.hp_changed.emit(s.combat.hp)
	if u.has("speed") or u.has("charm"):
		buffs[id] = {"until": now() + m, "speed": float(u.get("speed", 1.0)), "charm": float(u.get("charm", 0.0))}
	if u.has("high"):
		high_until = maxi(high_until, now()) + int(u["high"])
	if u.has("wait"):
		pill_until = now() + int(u["wait"])

## A strong mix can make you faster or let you jump higher for a while.
func _apply_perks(id: String, variant: String) -> void:
	var p := Effects.perks(s.db, variant)
	if float(p["speed"]) <= 1.0 and float(p["jump"]) <= 1.0:
		return
	var b: Dictionary = buffs.get(id, {"until": now() + 30, "speed": 1.0, "charm": 0.0})
	b["speed"] = maxf(float(b["speed"]), float(p["speed"]))
	b["jump"] = float(p["jump"])
	buffs[id] = b

func now() -> int:
	return s.clock.total_minutes

func minute() -> void:
	for id in buffs.keys():
		if int(buffs[id]["until"]) <= now():
			buffs.erase(id)

## Walking speed: the best boost counts, and the heaviest drag on top.
func speed() -> float:
	var up := 1.0
	var down := 1.0
	for id in buffs:
		up = maxf(up, float(buffs[id]["speed"]))
		down = minf(down, float(buffs[id]["speed"]))
	return up * down

## How much higher you jump right now.
func jump() -> float:
	var j := 1.0
	for id in buffs:
		j = maxf(j, float(buffs[id].get("jump", 1.0)))
	return j

func charm() -> float:
	var c := 0.0
	for id in buffs:
		c += float(buffs[id]["charm"])
	return minf(c, MAX_CHARM)

## 0..1, fades out over the last 20 minutes.
func high() -> float:
	return clampf(float(high_until - now()) / 20.0, 0.0, 1.0)

func tuned(kind: String) -> bool:
	return int(tunes.get(kind, 0)) > now()

## Lines for the bag: [text key, args].
func active() -> Array:
	var out: Array = []
	for id in buffs:
		out.append([id, int(buffs[id]["until"]) - now()])
	for t: String in tunes:
		if tuned(t):
			out.append([{"petrol": "petrol", "oil": "motor_oil", "battery": "car_battery"}[t], int(tunes[t]) - now()])
	return out

func to_dict() -> Dictionary:
	return {"buffs": buffs, "high": high_until, "pill": pill_until, "tunes": tunes}

func load_dict(d: Dictionary) -> void:
	buffs = {}
	var b: Dictionary = d.get("buffs", {})
	for id in b:
		buffs[id] = {"until": int(b[id]["until"]), "speed": float(b[id]["speed"]), "charm": float(b[id]["charm"]), "jump": float(b[id].get("jump", 1.0))}
	high_until = int(d.get("high", -1))
	pill_until = int(d.get("pill", -1))
	tunes = {}
	var t: Dictionary = d.get("tunes", {})
	for k in t:
		tunes[k] = int(t[k])
