class_name MailOrder
extends RefCounted
## GULLBOX, the parcel service: order furniture, shelves, packaging and
## harmless supplies from the phone or laptop. Parcels land on the doorstep
## of the address you chose; furniture then waits in your store room until
## you set it up in build mode.

const EXPRESS_COST := 20
const SHIP_COST := 5
const EXPRESS_MIN := 45
const SHIP_MIN := 180
const MAX_OPEN := 6
const FURN_CATS := ["furniture", "storage", "grow", "stations", "decor"]
const CATS := ["furniture", "storage", "grow", "stations", "decor", "packaging", "supplies"]
const SUPPLIES := ["tobacco", "rolling_papers", "filter_tip", "liquid_base", "press_powder", "aroma_mango", "aroma_berry", "aroma_menthol", "aroma_vanilla", "aroma_citrus", "aroma_cola"]

signal changed

var s: GameSession
var parcels: Array = []        # {"id","items","furn","cost","ready_at","there","addr"}
var next_id := 1
var store: Dictionary = {}     # furniture id -> pieces waiting to be set up

func _init(p_session: GameSession) -> void:
	s = p_session

## [{"id", "furn": bool, "price", "min_rank"}] of one category.
func catalog(cat: String) -> Array:
	var out: Array = []
	if cat in FURN_CATS:
		for fid in s.db.furniture:
			var fd: Dictionary = s.db.furniture[fid]
			if String(fd.get("cat", "furniture")) == cat:
				out.append({"id": fid, "furn": true, "price": int(fd["price"]), "min_rank": int(fd.get("min_rank", 0))})
		return out
	for id in s.db.items:
		if cat == "supplies" and id in SUPPLIES or cat == "packaging" and String(s.db.items[id].get("category", "")) == "packaging" and not id in SUPPLIES:
			out.append({"id": id, "furn": false, "price": maxi(1, int(s.db.items[id]["base_value"])), "min_rank": 0})
	return out

func entry(id: String) -> Dictionary:
	for c in CATS:
		for e in catalog(c):
			if String(e["id"]) == id:
				return e
	return {}

func addresses() -> Array:
	return Layout.AREAS.keys().filter(func(a: String) -> bool: return s.area_owned(a))

## cart: {id: qty}
func total(cart: Dictionary, express: bool) -> int:
	if cart.is_empty():
		return 0
	var sum := EXPRESS_COST if express else SHIP_COST
	for id in cart:
		sum += int(entry(id).get("price", 0)) * int(cart[id])
	return sum

func order(cart: Dictionary, addr: String, express: bool) -> Dictionary:
	var items: Dictionary = {}
	var furn: Dictionary = {}
	for id in cart:
		var q := int(cart[id])
		if q <= 0:
			continue
		var e := entry(id)
		if e.is_empty():
			return s._err("err.not_sold")
		if s.rank < int(e["min_rank"]):
			return s._err("err.rank_locked")
		if e["furn"]:
			furn[id] = q
		else:
			items[id] = q
	if items.is_empty() and furn.is_empty():
		return s._err("err.cart_empty")
	if not addr in addresses():
		return s._err("err.not_your_place")
	if parcels.size() >= MAX_OPEN:
		return s._err("err.parcels_full")
	var cost := total(cart, express)
	if not s.wallet.spend_any(cost, "gullbox", "", s.clock.day(), s.clock.minute_of_day()):
		return s._err("err.no_money")
	var ready := s.clock.total_minutes + (EXPRESS_MIN if express else SHIP_MIN)
	parcels.append({"id": next_id, "items": items, "furn": furn, "cost": cost, "ready_at": ready, "there": false, "addr": addr})
	next_id += 1
	s.send_message("gullbox", "msg.gullbox.order", {"t": s._fmt_time(ready)})
	changed.emit()
	return {"ok": true, "cost": cost, "id": next_id - 1}

func minute() -> void:
	for p in parcels:
		if not p["there"] and s.clock.total_minutes >= int(p["ready_at"]):
			p["there"] = true
			s.send_message("gullbox", "msg.gullbox.there", {"addr": Loc.t("area." + String(p["addr"]))})
			changed.emit()

func parcel(id: int) -> Dictionary:
	for p in parcels:
		if int(p["id"]) == id:
			return p
	return {}

## Unpack: goods go into your pockets as far as they fit, furniture into
## the store room. What doesn't fit stays in the box.
func unpack(id: int) -> Dictionary:
	var p := parcel(id)
	if p.is_empty() or not p["there"]:
		return s._err("err.not_sold")
	var got: Dictionary = {}
	var items: Dictionary = p["items"]
	for k in items.keys():
		var left := s.player_inv.add(k, int(items[k]))
		if left < int(items[k]):
			got[k] = int(items[k]) - left
		if left > 0:
			items[k] = left
		else:
			items.erase(k)
	for f in p["furn"]:
		store[f] = int(store.get(f, 0)) + int(p["furn"][f])
		got[f] = int(p["furn"][f])
	p["furn"] = {}
	if items.is_empty():
		parcels.erase(p)
	changed.emit()
	if got.is_empty():
		return s._err("err.inv_full")
	return {"ok": true, "got": got, "empty": items.is_empty()}

func take_stored(fid: String) -> bool:
	if int(store.get(fid, 0)) <= 0:
		return false
	store[fid] = int(store[fid]) - 1
	if int(store[fid]) <= 0:
		store.erase(fid)
	return true

func put_stored(fid: String) -> void:
	store[fid] = int(store.get(fid, 0)) + 1

func to_dict() -> Dictionary:
	return {"parcels": parcels, "next": next_id, "store": store}

func load_dict(d: Dictionary) -> void:
	parcels = Array(d.get("parcels", []))
	next_id = int(d.get("next", 1))
	store = Dictionary(d.get("store", {}))
