class_name GameSession
extends RefCounted
## The whole simulation state. Pure logic, no nodes: runs headless in tests and
## is the single authority (later: the co-op host). All player actions are
## commands that return {"ok": bool, "err": String, ...}.

signal message_received(msg: Dictionary)
signal toast(text: String)
signal deals_changed
signal quest_changed
signal equipment_changed(slot: String)
signal rank_up(rank: int)

const RENT_PER_DAY := 25
const PRODUCT_IDS := ["lumen_vial", "lumen_vial_branded"]

var db: DataDB
var clock := GameClock.new()
var wallet := Wallet.new()
var rng := RandomNumberGenerator.new()
var seed_value: int = 0
var player_inv: Inventory
var storages: Dictionary = {}    # uid -> {"type": String, "inv": Inventory}
var stations: Dictionary = {}    # uid -> Station
var equipment: Dictionary = {}   # slot -> type id (vat, shelf, bench)
var customers: Dictionary = {}   # id -> CustomerState
var deals: Array = []            # Array[Deal]
var next_deal_id: int = 1
var messages: Array = []         # {from, key, args, t, deal}
var quest_index: int = 0
var xp: int = 0
var rank: int = 0
var debt: int = 0
var stats: Dictionary = {"produced": {}, "deals_done": 0, "sold_units": 0}
var flags: Dictionary = {}
var last_favor_day: int = -10

func _init(p_db: DataDB = null, p_seed: int = 1337) -> void:
	db = p_db
	seed_value = p_seed
	rng.seed = p_seed
	player_inv = Inventory.new(9, db)
	clock.minute_passed.connect(_on_minute)
	clock.day_started.connect(_on_day_started)

## Fresh game: small room, little cash, one contact.
func new_game() -> void:
	wallet.cash = 150
	equipment = {"vat": "vat_basic", "bench": "bench_basic", "shelf": "shelf_small"}
	stations = {
		"room_vat": Station.new("room_vat", "vat_basic", db),
		"room_bench": Station.new("room_bench", "bench_basic", db),
	}
	_connect_stations()
	storages = {"room_shelf": {"type": "shelf_small", "inv": Inventory.new(8, db)}}
	customers = {}
	for cid in db.customers:
		var c := CustomerState.new()
		c.id = cid
		c.trust = float(db.customers[cid].get("trust", 0.2))
		c.unlocked = not db.customers[cid].has("unlock")
		c.next_request_at = clock.total_minutes + 10_000_000  # tutorial controls first request
		customers[cid] = c
	send_message("mara", "msg.mara.intro")
	send_message("mara", "msg.mara.tut_buy")

func _connect_stations() -> void:
	for uid in stations:
		var s: Station = stations[uid]
		if not s.job_finished.is_connected(_on_station_finished):
			s.job_finished.connect(_on_station_finished)

# ---------------------------------------------------------------- time
func update(delta: float) -> void:
	clock.update(delta)

func advance_minutes(m: int) -> void:
	clock.advance(m)

func _on_minute(_t: int) -> void:
	for uid in stations:
		stations[uid].tick(1)
	_update_customers()
	_update_deals()
	_check_quest()

func _on_day_started(d: int) -> void:
	pass  # rent etc. handled at 07:00 in _on_minute via hour check below

func _morning_tick() -> void:
	var unpaid := wallet.charge(RENT_PER_DAY, "rent", "room", clock.day(), clock.minute_of_day())
	if unpaid > 0:
		debt += unpaid
		send_message("landlord", "msg.landlord.debt", {"debt": debt})
	_maybe_favor()

func sleep_until_morning() -> int:
	## Skips to the next 07:00. Returns minutes skipped.
	var target := (clock.day() + (1 if clock.hour() >= 7 else 0)) * 1440 + 7 * 60
	var skip: int = maxi(0, target - clock.total_minutes)
	clock.advance(skip)
	return skip

# ---------------------------------------------------------------- shop
func shop_def(shop_id: String = "kessler") -> Dictionary:
	return db.shops.get(shop_id, {})

func shop_open(shop_id: String = "kessler") -> bool:
	var s := shop_def(shop_id)
	return GameClock.hour_in_range(clock.hour(), int(s.get("open_hour", 0)), int(s.get("close_hour", 24)))

func buy(item_id: String, qty: int, shop_id: String = "kessler") -> Dictionary:
	if not shop_open(shop_id):
		return _err("err.shop_closed")
	var entry := _shop_entry(shop_id, "items", "item", item_id)
	if entry.is_empty():
		return _err("err.not_sold")
	if rank < int(entry.get("min_rank", 0)):
		return _err("err.rank_locked")
	var cost := int(entry["price"]) * qty
	if not wallet.can_afford(cost):
		return _err("err.no_money")
	if player_inv.space_for(item_id) < qty:
		return _err("err.inventory_full")
	wallet.spend(cost, "supplies", item_id, clock.day(), clock.minute_of_day())
	var left := player_inv.add(item_id, qty)
	assert(left == 0)
	_check_quest()
	return {"ok": true, "cost": cost}

func buy_equipment(equip_id: String, shop_id: String = "kessler") -> Dictionary:
	if not shop_open(shop_id):
		return _err("err.shop_closed")
	var entry := _shop_entry(shop_id, "equipment", "id", equip_id)
	if entry.is_empty():
		return _err("err.not_sold")
	if rank < int(entry.get("min_rank", 0)):
		return _err("err.rank_locked")
	var slot := String(entry["slot"])
	if equipment.get(slot, "") == equip_id:
		return _err("err.already_owned")
	var cost := int(entry["price"])
	if not wallet.spend(cost, "equipment", equip_id, clock.day(), clock.minute_of_day()):
		return _err("err.no_money")
	equipment[slot] = equip_id
	match slot:
		"vat":
			stations["room_vat"].upgrade_to(equip_id)
		"shelf":
			storages["room_shelf"]["type"] = equip_id
			(storages["room_shelf"]["inv"] as Inventory).resize(int(db.stations[equip_id].get("slots", 8)))
	equipment_changed.emit(slot)
	toast.emit(Loc.t("toast.upgrade", {"name": Loc.t(String(db.stations[equip_id]["name_key"]))}))
	_check_quest()
	return {"ok": true, "cost": cost}

func _shop_entry(shop_id: String, list: String, key: String, value: String) -> Dictionary:
	for e in shop_def(shop_id).get(list, []):
		if String(e.get(key, "")) == value:
			return e
	return {}

# ---------------------------------------------------------------- production
func station_start(uid: String, recipe_id: String, quality_bonus: int = 0) -> Dictionary:
	var s: Station = stations.get(uid)
	if s == null:
		return _err("err.recipe_invalid")
	if s.start(recipe_id, -1, quality_bonus):
		return {"ok": true}
	return _err(s.last_error)

func _on_station_finished(s: Station) -> void:
	toast.emit(Loc.t("toast.station_done", {"name": Loc.t(String(s.definition().get("name_key", "")))}))

## Collect everything from a station's output into the player inventory.
## Returns number of items moved (rest stays in the station).
func collect_output(uid: String) -> int:
	var s: Station = stations.get(uid)
	if s == null:
		return 0
	var moved := 0
	for i in s.output.size():
		var st := s.output.get_slot(i)
		if st == null:
			continue
		var id := st.id
		var n := s.output.transfer_slot_to(i, player_inv)
		if n > 0:
			stats["produced"][id] = int(stats["produced"].get(id, 0)) + n
		moved += n
	if moved > 0:
		_check_quest()
	return moved

## Generic, conserving transfer between any two containers.
func transfer(from_inv: Inventory, slot: int, to_inv: Inventory, qty: int = -1) -> int:
	var n := from_inv.transfer_slot_to(slot, to_inv, qty)
	if n > 0:
		_check_quest()
	return n

# ---------------------------------------------------------------- customers & deals
func customer_def(cid: String) -> Dictionary:
	return db.customers.get(cid, {})

func _update_customers() -> void:
	var now := clock.total_minutes
	for cid in customers:
		var c: CustomerState = customers[cid]
		if not c.unlocked or now < c.next_request_at:
			continue
		if _open_deal_for(cid) != null:
			continue
		var d := customer_def(cid)
		if not GameClock.hour_in_range(clock.hour(), int(d["active_from"]), int(d["active_to"])):
			continue
		create_offer(cid)

func _open_deal_for(cid: String) -> Deal:
	for x in deals:
		if x.customer == cid and x.is_open():
			return x
	return null

func create_offer(cid: String, forced_qty: int = -1) -> Deal:
	var d := customer_def(cid)
	var c: CustomerState = customers[cid]
	var x := Deal.new()
	x.id = next_deal_id
	next_deal_id += 1
	x.customer = cid
	x.price = int(round(float(d["price_anchor"]) * (0.9 + 0.25 * c.trust)))
	var max_by_budget: int = maxi(1, int(d["budget"]) / maxi(1, x.price))
	var q := rng.randi_range(int(d["qty_min"]), int(d["qty_max"]))
	x.qty = forced_qty if forced_qty > 0 else mini(q, max_by_budget)
	x.min_quality = int(d["min_quality"])
	x.spot = String(d["spot"])
	x.offered_at = clock.total_minutes
	x.respond_by = clock.total_minutes + 90
	x.window_start = clock.total_minutes + 20
	x.window_end = clock.total_minutes + 240
	x.status = Deal.Status.OFFERED
	deals.append(x)
	send_message(cid, "msg.cust.request", {"qty": x.qty, "price": x.price, "grade": Loc.t(DataDB.quality_grade(x.min_quality))}, x.id)
	deals_changed.emit()
	return x

func get_deal(deal_id: int) -> Deal:
	for x in deals:
		if x.id == deal_id:
			return x
	return null

func accept_deal(deal_id: int) -> Dictionary:
	var x := get_deal(deal_id)
	if x == null or x.status != Deal.Status.OFFERED:
		return _err("err.deal_invalid")
	x.status = Deal.Status.ACCEPTED
	x.window_start = maxi(x.window_start, clock.total_minutes + 10)
	send_message(x.customer, "msg.cust.accepted", {"spot": Loc.t("spot." + x.spot), "until": _fmt_time(x.window_end)}, x.id)
	deals_changed.emit()
	return {"ok": true}

## Ask for a higher unit price. Success chance falls with the markup and
## rises with trust. A refused counter ends the offer.
func counter_chance(x: Deal, new_price: int) -> float:
	var c: CustomerState = customers[x.customer]
	var markup := float(new_price) / float(maxi(1, x.price)) - 1.0
	return clampf(1.0 - markup * 4.0 + c.trust * 0.5 - 0.2, 0.05, 0.95)

func counter_deal(deal_id: int, new_price: int) -> Dictionary:
	var x := get_deal(deal_id)
	if x == null or x.status != Deal.Status.OFFERED or x.countered:
		return _err("err.deal_invalid")
	if new_price <= x.price:
		return _err("err.counter_low")
	x.countered = true
	var chance := counter_chance(x, new_price)
	if rng.randf() < chance:
		x.price = new_price
		send_message(x.customer, "msg.cust.counter_yes", {"price": new_price}, x.id)
		accept_deal(deal_id)
		return {"ok": true, "accepted": true}
	x.status = Deal.Status.DECLINED
	var c: CustomerState = customers[x.customer]
	c.trust = clampf(c.trust - 0.02, 0.0, 1.0)
	_schedule_next(c)
	send_message(x.customer, "msg.cust.counter_no", {}, x.id)
	deals_changed.emit()
	return {"ok": true, "accepted": false}

func decline_deal(deal_id: int) -> Dictionary:
	var x := get_deal(deal_id)
	if x == null or not x.is_open():
		return _err("err.deal_invalid")
	x.status = Deal.Status.DECLINED
	_schedule_next(customers[x.customer])
	deals_changed.emit()
	return {"ok": true}

func deliverable_units(x: Deal) -> int:
	return player_inv.count_family(PRODUCT_IDS, x.min_quality)

## Hand over goods at the meeting point. Caller checks the player is there.
func deliver(deal_id: int) -> Dictionary:
	var x := get_deal(deal_id)
	if x == null or x.status != Deal.Status.ACCEPTED:
		return _err("err.deal_invalid")
	if clock.total_minutes < x.window_start:
		return _err("err.too_early")
	if deliverable_units(x) < x.qty:
		return _err("err.not_enough_product")
	var d := customer_def(x.customer)
	var c: CustomerState = customers[x.customer]
	# Take lowest qualifying quality first, branded preferred for fans of labels.
	var order: Array = ["lumen_vial_branded", "lumen_vial"] if bool(d.get("likes_branded", false)) else ["lumen_vial", "lumen_vial_branded"]
	var given: Array = []
	var need := x.qty
	for pid in order:
		var take: int = mini(need, player_inv.count(pid, x.min_quality))
		if take > 0:
			given.append_array(player_inv.remove(pid, take, x.min_quality))
			need -= take
	assert(need == 0)
	var q_sum := 0
	var branded := 0
	for st in given:
		q_sum += st.quality * st.qty
		if st.id == "lumen_vial_branded":
			branded += st.qty
	var avg_q := float(q_sum) / float(x.qty)
	var pay := x.total()
	var tip := 0
	if bool(d.get("likes_branded", false)) and branded > 0:
		tip = int(round(float(x.price) * 0.1 * branded))
	pay += tip
	# pay rent debt first
	var gross := pay
	if debt > 0:
		var repay: int = mini(debt, pay)
		debt -= repay
		pay -= repay
	wallet.earn(pay, "sales", x.customer, clock.day(), clock.minute_of_day())
	if gross != pay:
		wallet.total_earned += gross - pay  # still counts as revenue
	var satisfaction := clampf((avg_q - float(x.min_quality)) / 40.0, 0.0, 1.0)
	c.trust = clampf(c.trust + 0.04 + 0.08 * satisfaction, 0.0, 1.0)
	c.deals_done += 1
	if avg_q < float(x.min_quality) + 5.0:
		c.complaints += 1
		send_message(x.customer, "msg.cust.complaint", {}, x.id)
	else:
		send_message(x.customer, "msg.cust.thanks", {"tip": tip}, x.id)
	x.status = Deal.Status.DONE
	stats["deals_done"] = int(stats["deals_done"]) + 1
	stats["sold_units"] = int(stats["sold_units"]) + x.qty
	add_xp(10 + x.qty * 4 + int(satisfaction * 10))
	_schedule_next(c)
	deals_changed.emit()
	_check_quest()
	return {"ok": true, "paid": gross, "tip": tip, "avg_quality": avg_q}

func _schedule_next(c: CustomerState) -> void:
	var d := customer_def(c.id)
	var base := int(d.get("interval_hours", 6)) * 60
	# More trust -> more frequent orders.
	var interval := int(base * (1.2 - 0.5 * c.trust)) + rng.randi_range(0, 60)
	c.next_request_at = clock.total_minutes + interval

func _update_deals() -> void:
	var now := clock.total_minutes
	var changed := false
	for x in deals:
		if x.status == Deal.Status.OFFERED and now > x.respond_by:
			x.status = Deal.Status.EXPIRED
			_schedule_next(customers[x.customer])
			changed = true
		elif x.status == Deal.Status.ACCEPTED and now > x.window_end:
			x.status = Deal.Status.MISSED
			var c: CustomerState = customers[x.customer]
			c.trust = clampf(c.trust - 0.1, 0.0, 1.0)
			c.deals_missed += 1
			_schedule_next(c)
			send_message(x.customer, "msg.cust.missed", {}, x.id)
			changed = true
	# keep history bounded
	while deals.size() > 60 and not deals[0].is_open():
		deals.pop_front()
	if changed:
		deals_changed.emit()
	if clock.minute_of_day() == 7 * 60:
		_morning_tick()

func open_deals() -> Array:
	return deals.filter(func(x): return x.is_open())

# ---------------------------------------------------------------- progression
func add_xp(n: int) -> void:
	xp += n
	var new_rank := 0
	for i in db.ranks.size():
		if xp >= int(db.ranks[i]["xp"]):
			new_rank = i
	if new_rank > rank:
		rank = new_rank
		rank_up.emit(rank)
		send_message("mara", "msg.mara.rank_up", {"rank": Loc.t(String(db.ranks[rank]["name_key"]))})
		_apply_unlocks()

func _apply_unlocks() -> void:
	for cid in customers:
		var c: CustomerState = customers[cid]
		if c.unlocked:
			continue
		var u := String(customer_def(cid).get("unlock", ""))
		var ok := false
		if u.begins_with("rank_"):
			ok = rank >= int(u.substr(5))
		elif u != "":
			ok = flags.get("done_" + u, false)
		if ok:
			c.unlocked = true
			c.next_request_at = clock.total_minutes + 30
			send_message("mara", "msg.mara.new_contact", {"name": String(customer_def(cid)["name"])})

func current_quest() -> Dictionary:
	var list: Array = db.quests.get("tutorial", [])
	if quest_index < list.size():
		return list[quest_index]
	return {}

func _owned_count(item_id: String) -> int:
	var n := player_inv.count(item_id)
	for uid in storages:
		n += (storages[uid]["inv"] as Inventory).count(item_id)
	for uid in stations:
		n += (stations[uid] as Station).input.count(item_id)
	return n

func _check_quest() -> void:
	var q := current_quest()
	if q.is_empty():
		return
	var g: Dictionary = q["goal"]
	var done := false
	match String(g["type"]):
		"own_item":
			done = _owned_count(String(g["item"])) >= int(g["qty"])
			for k in g.get("also", {}):
				done = done and _owned_count(String(k)) >= int(g["also"][k])
		"produced":
			done = int(stats["produced"].get(String(g["item"]), 0)) >= int(g["qty"])
		"deals_done":
			done = int(stats["deals_done"]) >= int(g["qty"])
		"equipment":
			done = equipment.values().has(String(g["id"]))
		"cash_total_earned":
			done = wallet.total_earned >= int(g["qty"])
	if done:
		_complete_quest(q)

func _complete_quest(q: Dictionary) -> void:
	var qid := String(q["id"])
	flags["done_" + qid] = true
	quest_index += 1
	add_xp(15)
	match qid:
		"tut_buy":
			send_message("mara", "msg.mara.tut_mix")
		"tut_mix":
			send_message("mara", "msg.mara.tut_bottle")
		"tut_bottle":
			send_message("mara", "msg.mara.tut_sell")
			# First customer gets introduced and orders a small amount.
			var c: CustomerState = customers["otto"]
			c.unlocked = true
			create_offer("otto", 2)
		"tut_first_sale":
			send_message("mara", "msg.mara.tut_upgrade")
		"tut_upgrade":
			send_message("mara", "msg.mara.tut_free")
		"tut_free":
			send_message("mara", "msg.mara.tut_done")
	_apply_unlocks()
	quest_changed.emit()
	toast.emit(Loc.t("toast.quest_done"))

## Anti-softlock: if broke with nothing to produce or sell, Mara fronts a kit.
func _maybe_favor() -> void:
	if clock.day() - last_favor_day < 1:
		return
	var kit_cost := 2 * 10 + 6 + 2
	if wallet.cash >= kit_cost:
		return
	for id in ["glowspore", "raw_lumen", "lumen_vial", "lumen_vial_branded"]:
		if _owned_count(id) > 0:
			return
	for uid in stations:
		if (stations[uid] as Station).is_busy() or not (stations[uid] as Station).output.is_empty():
			return
	var left := 0
	left += player_inv.add("glowspore", 2)
	left += player_inv.add("resin", 1)
	left += player_inv.add("vial", 4)
	if left > 0:
		(storages["room_shelf"]["inv"] as Inventory).add("vial", left)  # best effort
	last_favor_day = clock.day()
	send_message("mara", "msg.mara.favor")

# ---------------------------------------------------------------- messages
func send_message(from: String, key: String, args: Dictionary = {}, deal_id: int = 0) -> void:
	var m := {"from": from, "key": key, "args": args, "t": clock.total_minutes, "deal": deal_id}
	messages.append(m)
	if messages.size() > 200:
		messages.pop_front()
	message_received.emit(m)

static func message_text(m: Dictionary) -> String:
	return Loc.t(String(m["key"]), Dictionary(m.get("args", {})))

func contact_name(id: String) -> String:
	if db.customers.has(id):
		return String(db.customers[id]["name"])
	return Loc.t("contact." + id)

func _fmt_time(total: int) -> String:
	var m := total % 1440
	return "%02d:%02d" % [m / 60, m % 60]

func _err(key: String) -> Dictionary:
	return {"ok": false, "err": key}

# ---------------------------------------------------------------- conservation
## Total units of an item across every container and running job.
func world_count(item_id: String) -> int:
	var n := _owned_count(item_id)
	for uid in stations:
		var s: Station = stations[uid]
		n += s.output.count(item_id)
		for o in s.job.get("outputs", []):
			if String(o["id"]) == item_id:
				n += int(o["qty"])
	return n

# ---------------------------------------------------------------- save data
func to_dict() -> Dictionary:
	var st: Dictionary = {}
	for uid in stations:
		st[uid] = stations[uid].to_dict()
	var sto: Dictionary = {}
	for uid in storages:
		sto[uid] = {"type": storages[uid]["type"], "inv": (storages[uid]["inv"] as Inventory).to_array()}
	var cu: Dictionary = {}
	for cid in customers:
		cu[cid] = customers[cid].to_dict()
	var de: Array = []
	for x in deals:
		de.append(x.to_dict())
	return {
		"seed": seed_value, "rng_state": str(rng.state),
		"time": clock.total_minutes,
		"wallet": wallet.to_dict(),
		"player_inv": player_inv.to_array(),
		"stations": st, "storages": sto, "equipment": equipment,
		"customers": cu, "deals": de, "next_deal_id": next_deal_id,
		"messages": messages, "quest_index": quest_index,
		"xp": xp, "rank": rank, "debt": debt, "stats": stats, "flags": flags,
		"last_favor_day": last_favor_day,
	}

func load_dict(d: Dictionary) -> void:
	seed_value = int(d.get("seed", 1337))
	rng.seed = seed_value
	if d.has("rng_state"):
		rng.state = String(d["rng_state"]).to_int()
	clock.total_minutes = int(d.get("time", 420))
	wallet.load_dict(Dictionary(d.get("wallet", {})))
	player_inv = Inventory.new(9, db)
	player_inv.load_array(Array(d.get("player_inv", [])))
	equipment = Dictionary(d.get("equipment", {}))
	stations = {}
	var sd: Dictionary = d.get("stations", {})
	for uid in sd:
		var s := Station.new(uid, String(sd[uid].get("type", "")), db)
		s.load_dict(sd[uid])
		stations[uid] = s
	_connect_stations()
	storages = {}
	var so: Dictionary = d.get("storages", {})
	for uid in so:
		var t := String(so[uid].get("type", "shelf_small"))
		var inv := Inventory.new(int(db.stations.get(t, {}).get("slots", 8)), db)
		inv.load_array(Array(so[uid].get("inv", [])))
		storages[uid] = {"type": t, "inv": inv}
	customers = {}
	var cd: Dictionary = d.get("customers", {})
	for cid in db.customers:
		var c := CustomerState.new()
		c.id = cid
		c.trust = float(db.customers[cid].get("trust", 0.2))
		if cd.has(cid):
			c.load_dict(cd[cid])
		customers[cid] = c
	deals = []
	for x in d.get("deals", []):
		deals.append(Deal.from_dict(x))
	next_deal_id = int(d.get("next_deal_id", 1))
	messages = Array(d.get("messages", []))
	quest_index = int(d.get("quest_index", 0))
	xp = int(d.get("xp", 0))
	rank = int(d.get("rank", 0))
	debt = int(d.get("debt", 0))
	stats = Dictionary(d.get("stats", stats))
	flags = Dictionary(d.get("flags", {}))
	last_favor_day = int(d.get("last_favor_day", -10))
