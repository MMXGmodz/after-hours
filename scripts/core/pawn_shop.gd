class_name PawnShop
extends RefCounted
## "Three Moons" pawn shop. Buys valuables, weapons and leftover supplies at
## prices that move every day, lends money on pawn tickets, and sells used
## goods: weapons, second-hand clothes, boards and cheap supplies. The daily
## stock comes from its own generator, so nothing else in the game shifts.

const LOAN := 0.7            # part of the sale price you get as a loan
const FEE := 1.2             # what it costs to get the piece back
const DAYS := 3
const MAX_TICKETS := 5
const BUYS := {"valuable": 0.8, "weapon": 0.5, "tool": 0.4, "additive": 0.4, "packaging": 0.4, "ingredient": 0.35}

var s: GameSession
var sold: Dictionary = {}    # stock index -> true (today)
var stock_day := -1
var _stock: Array = []
var extra: Array = []        # lapsed tickets go on sale: [{"kind","id","price"}]
var tickets: Array = []      # {"stack": Dictionary, "loan": int, "due": day}

func _init(p_session: GameSession) -> void:
	s = p_session

func _rng(salt: int) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = hash([s.seed_value, s.clock.day(), salt])
	return r

## 0.75 to 1.3: today's demand for a kind of thing.
func demand(id: String) -> float:
	return snappedf(_rng(hash(id)).randf_range(0.75, 1.3), 0.05)

func offer_for(id: String) -> int:
	var it := s.db.item(id)
	var f := float(BUYS.get(String(it.get("category", "")), 0.0))
	return int(round(float(it.get("base_value", 0)) * f * demand(id)))

func sell(slot: int, qty: int = 1) -> Dictionary:
	var st := s.player_inv.get_slot(slot)
	if st == null or offer_for(st.id) <= 0:
		return s._err("err.not_for_pawn")
	var n := mini(qty, st.qty)
	var got := offer_for(st.id) * n
	s.player_inv.take_from_slot(slot, n)
	s.wallet.earn(got, "pawn", "", s.clock.day(), s.clock.minute_of_day())
	return {"ok": true, "got": got}

func loan_for(id: String) -> int:
	return int(round(offer_for(id) * LOAN))

func pawn(slot: int) -> Dictionary:
	var st := s.player_inv.get_slot(slot)
	if st == null or loan_for(st.id) <= 0:
		return s._err("err.not_for_pawn")
	if tickets.size() >= MAX_TICKETS:
		return s._err("err.pawn_limit")
	var loan := loan_for(st.id)
	var one := s.player_inv.take_from_slot(slot, 1)
	tickets.append({"stack": one.to_dict(), "loan": loan, "due": s.clock.day() + DAYS})
	s.wallet.earn(loan, "pawn", "", s.clock.day(), s.clock.minute_of_day())
	return {"ok": true, "got": loan}

func redeem_price(i: int) -> int:
	return int(ceil(int(tickets[i]["loan"]) * FEE))

func redeem(i: int) -> Dictionary:
	if i < 0 or i >= tickets.size():
		return s._err("err.not_sold")
	var st := ItemStack.from_dict(tickets[i]["stack"])
	if s.player_inv.space_for(st.id, st.quality, st.variant) < 1:
		return s._err("err.inv_full")
	var cost := redeem_price(i)
	if not s.wallet.spend_any(cost, "pawn", "", s.clock.day(), s.clock.minute_of_day()):
		return s._err("err.no_money")
	s.player_inv.add(st.id, 1, st.quality, st.variant)
	tickets.remove_at(i)
	return {"ok": true, "cost": cost}

func morning() -> void:
	for i in range(tickets.size() - 1, -1, -1):
		if s.clock.day() > int(tickets[i]["due"]):
			var id := String(tickets[i]["stack"]["id"])
			extra.append({"kind": "item", "id": id, "price": int(round(float(s.db.item(id)["base_value"]) * 0.95))})
			s.send_message("pawn", "msg.pawn.lost", {"item": s.db.item_name(id)})
			tickets.remove_at(i)

## Today's shelf: [{"kind": "item" | "clothes" | "vehicle", "id", "price", "qty"}].
func stock() -> Array:
	if stock_day != s.clock.day():
		stock_day = s.clock.day()
		sold = {}
		_stock = []
	if _stock.is_empty():
		_stock = _roll()
	return _stock + extra

func _roll() -> Array:
	var r := _rng(1)
	var out: Array = []
	var groups := {"weapon": [], "valuable": [], "additive": []}
	for id in s.db.items:
		var cat := String(s.db.items[id].get("category", ""))
		if groups.has(cat):
			groups[cat].append(id)
	for g in groups:
		_shuffle(groups[g], r)
	# six of the eight weapons are always around, so nobody waits for days
	for id in groups["weapon"].slice(0, 6):
		out.append(_entry("item", id, float(s.db.items[id]["base_value"]), r, 0.85, 1.15))
	for id in groups["valuable"].slice(0, 2):
		out.append(_entry("item", id, float(s.db.items[id]["base_value"]), r, 1.0, 1.2))
	for id in groups["additive"].slice(0, 2):
		var e := _entry("item", id, float(s.db.items[id]["base_value"]) * 5.0, r, 0.55, 0.75)
		e["qty"] = 5
		out.append(e)
	var cl: Array = s.db.clothes.keys()
	_shuffle(cl, r)
	for id in cl.slice(0, 4):
		out.append(_entry("clothes", id, float(s.db.clothes[id]["price"]), r, 0.45, 0.65))
	var rides := ["skateboard", "escooter"]
	var v: String = rides[r.randi_range(0, 1)]
	out.append(_entry("vehicle", v, float(s.db.vehicles[v]["price"]), r, 0.55, 0.7))
	return out

func _shuffle(a: Array, r: RandomNumberGenerator) -> void:
	for i in range(a.size() - 1, 0, -1):
		var j := r.randi_range(0, i)
		var x: Variant = a[i]
		a[i] = a[j]
		a[j] = x

func _entry(kind: String, id: String, base: float, r: RandomNumberGenerator, lo: float, hi: float) -> Dictionary:
	return {"kind": kind, "id": id, "price": maxi(1, int(round(base * r.randf_range(lo, hi)))), "qty": 1}

func is_sold(i: int) -> bool:
	stock()
	return sold.has(i)

func buy(i: int) -> Dictionary:
	var st := stock()
	if i < 0 or i >= st.size() or sold.has(i):
		return s._err("err.sold_out")
	var e: Dictionary = st[i]
	var cost := int(e["price"])
	match String(e["kind"]):
		"clothes":
			var r := s.wardrobe.buy(e["id"], cost)
			if not r["ok"]:
				return r
		"vehicle":
			if s.vehicles.has(e["id"]):
				return s._err("err.already_owned")
			if not s.wallet.spend_any(cost, "vehicles", e["id"], s.clock.day(), s.clock.minute_of_day()):
				return s._err("err.no_money")
			s.vehicles[e["id"]] = {}
			s.equipment_changed.emit("vehicle")
		_:
			var n := int(e.get("qty", 1))
			if s.player_inv.space_for(e["id"]) < n:
				return s._err("err.inv_full")
			if not s.wallet.spend_any(cost, "pawn", e["id"], s.clock.day(), s.clock.minute_of_day()):
				return s._err("err.no_money")
			s.player_inv.add(e["id"], n)
	if i >= _stock.size():
		extra.remove_at(i - _stock.size())
	else:
		sold[i] = true
	return {"ok": true, "cost": cost}

func to_dict() -> Dictionary:
	return {"day": stock_day, "sold": sold.keys(), "extra": extra, "tickets": tickets}

func load_dict(d: Dictionary) -> void:
	_stock = []
	stock_day = int(d.get("day", -1))
	sold = {}
	for i in d.get("sold", []):
		sold[int(i)] = true
	extra = Array(d.get("extra", []))
	tickets = Array(d.get("tickets", []))
