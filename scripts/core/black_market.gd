class_name BlackMarket
extends RefCounted
## The night market behind the quay, 22:00 to 4:00: changing goods in bulk,
## a buyer who takes your products wholesale, and a forger who makes the
## Wardens lose your file. Some nights it is raided and stays shut. The
## laptop app orders the same goods for a surcharge.

const HOURS := [22, 4]
const RANK := 1
const LOTS := 12
const BOOM := ["rdx", "bomb"]      # every open night, one lot each
const BULK := 0.55             # wholesale share of the street value
const APP_FEE := 1.2
const APP_MINUTES := 180

var s: GameSession
var day := -1
var sold: Dictionary = {}
var _stock: Array = []

func _init(p_session: GameSession) -> void:
	s = p_session

## The night belongs to the evening it started.
func night() -> int:
	return s.clock.day() - (1 if s.clock.hour() < 12 else 0)

func _rng(salt: int) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = hash([s.seed_value, night(), salt, "market"])
	return r

func raided() -> bool:
	return night() > 2 and _rng(9).randf() < 0.14

func is_open() -> bool:
	return GameClock.hour_in_range(s.clock.hour(), HOURS[0], HOURS[1]) and not raided()

func _shop_price(id: String) -> float:
	var best := 0.0
	for sid in s.db.shops:
		var e := s._shop_entry(sid, "items", "item", id)
		if not e.is_empty() and (best == 0.0 or float(e["price"]) < best):
			best = float(e["price"])
	return best if best > 0.0 else float(s.db.item(id).get("base_value", 1))

func stock() -> Array:
	if day != night():
		day = night()
		sold = {}
		_stock = []
	if _stock.is_empty():
		var r := _rng(1)
		var pools := {"ingredient": [], "additive": [], "packaging": [], "weapon": [], "valuable": []}
		for id in s.db.items:
			var c := String(s.db.items[id].get("category", ""))
			if pools.has(c):
				pools[c].append(id)
		for e in [["ingredient", 3], ["additive", 2], ["packaging", 1], ["weapon", 2], ["valuable", 2]]:
			var pool: Array = pools[e[0]]
			for k: int in range(int(e[1])):
				var id: String = pool.pop_at(r.randi_range(0, pool.size() - 1))
				if e[0] in ["weapon", "valuable"]:
					_stock.append({"id": id, "qty": 1, "price": maxi(1, int(round(float(s.db.item(id)["base_value"]) * r.randf_range(0.65, 0.85))))})
				else:
					var q := r.randi_range(2, 5) * 10
					_stock.append({"id": id, "qty": q, "price": maxi(1, int(round(_shop_price(id) * q * r.randf_range(0.6, 0.8))))})
		for id: String in BOOM:
			_stock.append({"id": id, "qty": 1, "price": int(s.db.item(id)["base_value"])})
	return _stock

func is_sold(i: int) -> bool:
	stock()
	return sold.has(i)

func buy(i: int) -> Dictionary:
	if not is_open():
		return s._err("err.shop_closed")
	var st := stock()
	if i < 0 or i >= st.size() or sold.has(i):
		return s._err("err.sold_out")
	var e: Dictionary = st[i]
	if s.player_inv.space_for(e["id"]) < int(e["qty"]):
		return s._err("err.inv_full")
	if not s.wallet.spend(int(e["price"]), "market", e["id"], s.clock.day(), s.clock.minute_of_day()):
		return s._err("err.no_cash")
	s.player_inv.add(e["id"], int(e["qty"]))
	sold[i] = true
	return {"ok": true, "cost": int(e["price"])}

# ------------------------------------------------------------------ app
func app_price(i: int) -> int:
	return int(ceil(int(stock()[i]["price"]) * APP_FEE))

## Order through the laptop: any time, to the drop locker, a bit dearer.
func order(i: int) -> Dictionary:
	if s.rank < RANK:
		return s._err("err.rank_locked")
	var st := stock()
	if i < 0 or i >= st.size() or sold.has(i):
		return s._err("err.sold_out")
	var cost := app_price(i)
	if not s.wallet.spend_any(cost, "market", "app", s.clock.day(), s.clock.minute_of_day()):
		return s._err("err.no_money")
	sold[i] = true
	var ready := s.clock.total_minutes + APP_MINUTES
	s.orders.append({"id": s.next_order_id, "supplier": "deep", "items": {String(st[i]["id"]): int(st[i]["qty"])}, "cost": cost,
		"ready_at": ready, "status": "pending", "drop": "laundry_drop"})
	s.next_order_id += 1
	s.send_message("deep", "msg.deep.order", {"cost": cost, "t": s._fmt_time(ready)})
	s.orders_changed.emit()
	return {"ok": true, "cost": cost}

# ------------------------------------------------------------------ buyer
func bulk_price(st: ItemStack) -> int:
	if String(s.db.item(st.id).get("category", "")) != "product":
		return 0
	return maxi(1, int(round(s.market_value(st.id, st.variant, st.quality) * BULK)))

func sell_bulk(slot: int, qty: int) -> Dictionary:
	if not is_open():
		return s._err("err.shop_closed")
	var st := s.player_inv.get_slot(slot)
	if st == null or bulk_price(st) <= 0:
		return s._err("err.not_for_pawn")
	var n := mini(qty, st.qty)
	var got := bulk_price(st) * n
	s._count_pill(st.id, n)
	s.player_inv.take_from_slot(slot, n)
	s.wallet.earn(got, "bulk", "", s.clock.day(), s.clock.minute_of_day())
	s.stats["sold_units"] = int(s.stats["sold_units"]) + n
	s.add_xp(n)
	s.police.add_heat(1.0 + n * 0.1)
	return {"ok": true, "got": got, "qty": n}

# ------------------------------------------------------------------ forger
func papers_price() -> int:
	return 220 * s.police.level()

func buy_papers() -> Dictionary:
	if s.police.level() <= 0:
		return s._err("err.papers_clean")
	if not is_open():
		return s._err("err.shop_closed")
	var cost := papers_price()
	if not s.wallet.spend(cost, "market", "papers", s.clock.day(), s.clock.minute_of_day()):
		return s._err("err.no_cash")
	s.police.cool(0.0)
	return {"ok": true, "cost": cost}

func to_dict() -> Dictionary:
	return {"day": day, "sold": sold.keys()}

func load_dict(d: Dictionary) -> void:
	_stock = []
	day = int(d.get("day", -1))
	sold = {}
	for i in d.get("sold", []):
		sold[int(i)] = true
