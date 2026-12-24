class_name Finds
extends RefCounted
## Lost things lying around town, new ones every day. The world turns the
## numbers into places on the pavements.

const PER_DAY := 16
const POOL := ["v_watch", "v_ring", "v_oldphone", "v_oldphone", "v_camera", "v_handheld", "v_lighter", "v_lighter", "v_record", "v_record", "v_guitar", "v_necklace", "w_bottle", "w_bottle", "w_bottle", "w_tennis"]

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

func to_dict() -> Dictionary:
	return {"day": day, "taken": taken.keys()}

func load_dict(d: Dictionary) -> void:
	day = int(d.get("day", -1))
	taken = {}
	for i in d.get("taken", []):
		taken[int(i)] = true
