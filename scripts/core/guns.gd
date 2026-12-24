class_name Guns
extends RefCounted
## Gun rules: the licence, the legal shop (licence only), the back-room
## dealer (no questions, higher risk), ammunition and what a shot costs you.
## Guns without papers are contraband; so are legal ones without a licence.

const LICENCE_COST := 450
const LICENCE_RANK := 1
const BLOCK_DAYS := 5          # no new licence after losing one
const AMMO_LOT := 10
const LEGAL := ["g_heron", "g_pelican", "g_marsh", "g_kite"]
const ILLEGAL := ["g_stub", "g_sawney", "g_hush", "g_wasp"]
const AMMO := ["ammo_pistol", "ammo_shell", "ammo_rifle"]
const LEGAL_HOURS := [9, 19]
const KEEL_HOURS := [21, 4]
const KEEL_RANK := 2

signal shot(id: String)
signal licence_changed

var s: GameSession
var licence_day := -1
var blocked_until := -1
var loaded: Dictionary = {}    # gun id -> rounds in the magazine

func _init(p_session: GameSession) -> void:
	s = p_session

func gun(id: String) -> Dictionary:
	var it := s.db.item(id)
	return it if String(it.get("category", "")) == "gun" else {}

# ------------------------------------------------------------------ licence
func licensed() -> bool:
	return licence_day >= 0

func licence_error() -> String:
	if licensed():
		return "err.licence_have"
	if s.rank < LICENCE_RANK:
		return "err.licence_rank"
	if s.police.level() > 0:
		return "err.licence_wanted"
	if s.clock.day() < blocked_until:
		return "err.licence_blocked"
	return ""

func buy_licence() -> Dictionary:
	var e := licence_error()
	if e != "":
		return s._err(e)
	if not s.wallet.spend_any(LICENCE_COST, "licence", "", s.clock.day(), s.clock.minute_of_day()):
		return s._err("err.no_money")
	licence_day = s.clock.day()
	s.send_message("wardens", "msg.wardens.licence")
	licence_changed.emit()
	return {"ok": true, "cost": LICENCE_COST}

func revoke() -> void:
	if not licensed():
		return
	licence_day = -1
	blocked_until = s.clock.day() + BLOCK_DAYS
	s.send_message("wardens", "msg.wardens.licence_lost", {"d": BLOCK_DAYS})
	licence_changed.emit()

## Would the Wardens take this off you?
func contraband(id: String) -> bool:
	if s.db.item(id).has("blast"):
		return true
	var g := gun(id)
	return not g.is_empty() and (bool(g.get("illegal", false)) or not licensed())

# ------------------------------------------------------------------ shops
func shop_open(illegal: bool) -> bool:
	var h: Array = KEEL_HOURS if illegal else LEGAL_HOURS
	return GameClock.hour_in_range(s.clock.hour(), h[0], h[1])

func stock(illegal: bool) -> Array:
	return (ILLEGAL if illegal else LEGAL) + (["ammo_pistol", "ammo_shell"] if illegal else AMMO)

## The back room asks more for bullets; both sell ammunition in lots.
func price(id: String, illegal: bool) -> int:
	var v := float(s.db.item(id).get("base_value", 0))
	if id in AMMO:
		return int(round(v * AMMO_LOT * (1.6 if illegal else 1.0)))
	return int(v)

func buy(id: String, illegal: bool) -> Dictionary:
	if not id in stock(illegal):
		return s._err("err.not_sold")
	if not shop_open(illegal):
		return s._err("err.shop_closed")
	if illegal:
		if s.rank < KEEL_RANK:
			return s._err("err.keel_rank")
	else:
		if not licensed():
			return s._err("err.licence_needed")
		if s.police.level() > 0:
			return s._err("err.shop_too_hot")
	var n := AMMO_LOT if id in AMMO else 1
	if s.player_inv.space_for(id) < n:
		return s._err("err.inv_full")
	var cost := price(id, illegal)
	# the back room takes cash only
	var paid := s.wallet.spend(cost, "guns", id, s.clock.day(), s.clock.minute_of_day()) if illegal else s.wallet.spend_any(cost, "guns", id, s.clock.day(), s.clock.minute_of_day())
	if not paid:
		return s._err("err.no_cash" if illegal else "err.no_money")
	s.player_inv.add(id, n)
	return {"ok": true, "cost": cost}

# ------------------------------------------------------------------ use
func rounds(id: String) -> int:
	return int(loaded.get(id, 0))

func spare(id: String) -> int:
	return s.player_inv.count(String(gun(id).get("ammo", "")))

## Fill the magazine from your pockets. Returns the rounds loaded.
func reload(id: String) -> int:
	var g := gun(id)
	if g.is_empty():
		return 0
	var n := mini(int(g["mag"]) - rounds(id), spare(id))
	if n <= 0:
		return 0
	s.player_inv.remove(String(g["ammo"]), n)
	loaded[id] = rounds(id) + n
	return n

func fire(id: String) -> bool:
	if gun(id).is_empty() or rounds(id) <= 0:
		return false
	loaded[id] = rounds(id) - 1
	shot.emit(id)
	return true

## A shot was heard. witness: "" | "civil" | "police"; near: people in
## earshot; range_ok: fired at the shooting range of the legal shop.
func on_shot(id: String, witness: String, near: int, range_ok: bool) -> void:
	if range_ok:
		return
	if witness == "police":
		s.police.at_least(3)
	elif bool(gun(id).get("quiet", false)):
		if witness == "civil":
			s.police.add_heat(4.0)
	elif near > 0:
		s.police.add_heat(14.0)
	else:
		s.police.add_heat(3.0)

func on_hit(kind: String, ko: bool, witness: String, victim: String) -> void:
	s.combat.on_attack(kind, ko, witness, victim)
	if kind == "warden":
		s.police.at_least(5 if ko else 4)
		revoke()

func to_dict() -> Dictionary:
	return {"licence": licence_day, "blocked": blocked_until, "loaded": loaded}

func load_dict(d: Dictionary) -> void:
	licence_day = int(d.get("licence", -1))
	blocked_until = int(d.get("blocked", -1))
	loaded = {}
	for id in d.get("loaded", {}):
		loaded[id] = int(d["loaded"][id])
