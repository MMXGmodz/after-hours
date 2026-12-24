class_name Finds
extends RefCounted
## Lost things lying around town, new ones every day. The world turns the
## numbers into places on the pavements.

const PER_DAY := 16
const POOL := ["v_watch", "v_ring", "v_oldphone", "v_oldphone", "v_camera", "v_handheld", "v_lighter", "v_lighter", "v_record", "v_record", "v_guitar", "v_necklace", "v_watch_silver", "v_chain_silver", "w_bottle", "w_bottle", "w_bottle", "w_tennis"]

var s: GameSession
var day := -1
var taken: Dictionary = {}

func _init(p_session: GameSession) -> void:
	s = p_session

## [{"id": item, "at": 0..1 position along the list of pavement points}]
func today() -> Array:
	if day != s.clock.day():
		day = s.clock.day()
		taken = {}
	var r := RandomNumberGenerator.new()
	r.seed = hash([s.seed_value, day, 77])
	var out: Array = []
	for i in PER_DAY:
		out.append({"id": POOL[r.randi_range(0, POOL.size() - 1)], "at": r.randf()})
	return out

func take(i: int) -> Dictionary:
	var t := today()
	if i < 0 or i >= t.size() or taken.has(i):
		return s._err("err.sold_out")
	var id := String(t[i]["id"])
	if s.player_inv.space_for(id) < 1:
		return s._err("err.inv_full")
	s.player_inv.add(id, 1)
	taken[i] = true
	s.toast.emit(Loc.t("toast.found", {"item": s.db.item_name(id)}))
	return {"ok": true, "id": id}

# ------------------------------------------------------------------- rocks
## Boulders on the shore that a pickaxe can break, a few new ones every day.
const ROCKS_PER_DAY := 7
const ROCK_LOOT := [["copper_wire", 5, 4], ["saltglass", 4, 4], ["static_dust", 3, 2], ["v_crystal", 1, 5], ["v_nugget", 1, 1]]
var rock_day := -1
var broken: Dictionary = {}

## Which of the n boulder places are there today.
func rocks_today(n: int) -> Array:
	if rock_day != s.clock.day():
		rock_day = s.clock.day()
		broken = {}
	var r := RandomNumberGenerator.new()
	r.seed = hash([s.seed_value, rock_day, 41])
	var all := range(n)
	var out: Array = []
	while out.size() < ROCKS_PER_DAY and not all.is_empty():
		out.append(all.pop_at(r.randi_range(0, all.size() - 1)))
	return out.filter(func(i: int) -> bool: return not broken.has(i))

func break_rock(i: int, n: int) -> Dictionary:
	if not i in rocks_today(n):
		return s._err("err.sold_out")
	var r := RandomNumberGenerator.new()
	r.seed = hash([s.seed_value, rock_day, i, 43])
	var pick := r.randi_range(1, 16)
	var got: Array = ROCK_LOOT[0]
	for l in ROCK_LOOT:
		got = l
		pick -= int(l[2])
		if pick <= 0:
			break
	if s.player_inv.space_for(got[0]) < int(got[1]):
		return s._err("err.inv_full")
	s.player_inv.add(got[0], int(got[1]))
	broken[i] = true
	s.toast.emit(Loc.t("toast.found", {"item": "%d × %s" % [int(got[1]), s.db.item_name(got[0])]}))
	return {"ok": true, "id": got[0], "qty": int(got[1])}

# ------------------------------------------------------------------ camper
## The old camper in the woods: things lie around in it, someone brings new
## stuff every few days. Clearing it out in daylight can be noticed.
const RV_DAYS := 4
const RV_LOOT := [["furn", "uv_frame", 1], ["item", "haze_herb", 20], ["item", "baggie", 30], ["cash", "", 120], ["item", "v_camera", 1], ["item", "w_bat", 1]]
var rv_day := -1
var rv_taken: Dictionary = {}

func rv_left() -> Array:
	if rv_day >= 0 and s.clock.day() - rv_day >= RV_DAYS:
		rv_day = -1
		rv_taken = {}
	return range(RV_LOOT.size()).filter(func(i: int) -> bool: return not rv_taken.has(i))

func rv_take(i: int, seen: bool = false) -> Dictionary:
	if not i in rv_left():
		return s._err("err.sold_out")
	var l: Array = RV_LOOT[i]
	match String(l[0]):
		"furn":
			s.mail.put_stored(l[1])
			s.toast.emit(Loc.t("toast.rv_furn", {"item": Loc.t(String(s.db.furniture[l[1]]["name_key"]))}))
		"cash":
			s.wallet.earn(int(l[2]), "found", "", s.clock.day(), s.clock.minute_of_day())
			s.toast.emit(Loc.t("toast.loot", {"cash": int(l[2])}))
		_:
			if s.player_inv.space_for(l[1]) < int(l[2]):
				return s._err("err.inv_full")
			s.player_inv.add(l[1], int(l[2]))
			s.toast.emit(Loc.t("toast.found", {"item": "%d × %s" % [int(l[2]), s.db.item_name(l[1])]}))
	if rv_day < 0:
		rv_day = s.clock.day()
	rv_taken[i] = true
	if seen:
		s.police.report()
	return {"ok": true}

## Hidden places: on the map once somebody told you or you walked in.
func known(id: String) -> bool:
	return bool(s.flags.get("known_" + id, false))

func reveal(id: String) -> void:
	s.flags["known_" + id] = true

## Mara passes on what she hears, one tip per morning.
func morning() -> void:
	for e in [["rv", 0], ["market", BlackMarket.RANK], ["keel", Guns.KEEL_RANK]]:
		if s.clock.day() >= 1 and s.rank >= int(e[1]) and not known(e[0]):
			reveal(e[0])
			s.send_message("mara", "msg.mara.tip_" + String(e[0]))
			return

## An abandoned board lies in the skate park, free for whoever finds it.
func take_board() -> Dictionary:
	if s.vehicles.has("board_drift"):
		return s._err("err.already_owned")
	s.vehicles["board_drift"] = {}
	s.toast.emit(Loc.t("toast.vehicle", {"name": Loc.t("vehicle.board_drift")}))
	s.equipment_changed.emit("vehicle")
	return {"ok": true}

func to_dict() -> Dictionary:
	return {"rv_day": rv_day, "rv": rv_taken.keys(), "day": day, "taken": taken.keys(), "rock_day": rock_day, "broken": broken.keys()}

func load_dict(d: Dictionary) -> void:
	day = int(d.get("day", -1))
	rv_day = int(d.get("rv_day", -1))
	rv_taken = {}
	for i in d.get("rv", []):
		rv_taken[int(i)] = true
	rock_day = int(d.get("rock_day", -1))
	broken = {}
	for i in d.get("broken", []):
		broken[int(i)] = true
	taken = {}
	for i in d.get("taken", []):
		taken[int(i)] = true
