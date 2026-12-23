class_name Shisha
extends RefCounted
## An evening at the shisha lounge "Blue Anchor": pick a flavour, draw on the
## hose for the right time. Perfect draws make smoke rings, greedy ones make
## you cough, and the coal cools down unless you turn it.

const OPEN := 14
const CLOSE := 4
const PUFFS := 10
const MINUTES := 180          # how long the good mood lasts

var s: GameSession
var flavor := ""
var puffs := 0
var rings := 0
var coal := 1.0
var last_fame_day := -1

func _init(p_session: GameSession) -> void:
	s = p_session

func open_now() -> bool:
	return GameClock.hour_in_range(s.clock.hour(), OPEN, CLOSE)

func start(id: String) -> Dictionary:
	if not open_now():
		return s._err("err.shop_closed")
	if not s.db.shisha.has(id):
		return s._err("err.not_sold")
	if flavor != "":
		return s._err("err.shisha_busy")
	var cost := int(s.db.shisha[id]["price"])
	if not s.wallet.spend_any(cost, "leisure", id, s.clock.day(), s.clock.minute_of_day()):
		return s._err("err.no_money")
	flavor = id
	puffs = 0
	rings = 0
	coal = 1.0
	return {"ok": true, "cost": cost}

## The sweet spot on the draw meter [from, to]; it shrinks as the coal cools.
func zone() -> Vector2:
	var w := lerpf(0.06, 0.2, coal)
	return Vector2(0.72 - w / 2.0, 0.72 + w / 2.0)

## amount 0..1 how long you drew. Returns "ring", "cloud", "thin" or "cough".
func puff(amount: float) -> String:
	if flavor == "" or done():
		return ""
	puffs += 1
	var z := zone()
	var out := "cloud"
	if amount > 0.95:
		out = "cough"
		s.combat.hp = maxf(5.0, s.combat.hp - 2.0)
		s.combat.hp_changed.emit(s.combat.hp)
	elif amount >= z.x and amount <= z.y:
		out = "ring"
		rings += 1
	elif amount < 0.35 or coal < 0.25:
		out = "thin"
	coal = maxf(0.0, coal - 0.16)
	return out

func turn_coal() -> void:
	if flavor != "":
		coal = 1.0

func done() -> bool:
	return puffs >= PUFFS

## Get up: the mood depends on how much you smoked. Good smokers are noticed.
func finish() -> Dictionary:
	if flavor == "":
		return s._err("err.not_sold")
	var id := flavor
	flavor = ""
	if puffs == 0:
		return {"ok": true, "puffs": 0, "rings": 0, "fame": false}
	var part := clampf(float(puffs) / PUFFS, 0.2, 1.0)
	var u: Dictionary = (s.db.shisha[id]["use"] as Dictionary).duplicate()
	u["minutes"] = int(MINUTES * part)
	u["high"] = int(25 * part)
	s.vitals.apply("shisha", u)
	s.police.add_heat(-12.0 * part)
	var fame := rings >= 5 and last_fame_day != s.clock.day()
	if fame:
		last_fame_day = s.clock.day()
		s.rep_add("beacon", 2.0)
	return {"ok": true, "puffs": puffs, "rings": rings, "fame": fame}

func to_dict() -> Dictionary:
	return {"fame": last_fame_day}

func load_dict(d: Dictionary) -> void:
	last_fame_day = int(d.get("fame", -1))
	flavor = ""
