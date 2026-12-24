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
signal variant_discovered(family: String, variant: String)
signal orders_changed
## A finished sale: {customer, name, satisfaction (0..100), trust (0..1)}
signal deal_completed(info: Dictionary)
## A product came out with an effect combination nobody had made before.
signal mix_discovered(item_id: String, variant: String, quality: int)
## A stranger liked your free sample and is now a customer.
signal customer_won(cid: String)
## Reputation in a district changed (0..100).
signal rep_changed(district: String)
signal furniture_changed

const RENT_PER_DAY := 25
const COMPLAINT_HOURS := 12

var db: DataDB
var clock := GameClock.new()
var wallet := Wallet.new()
var rng := RandomNumberGenerator.new()
var seed_value: int = 0
var player_inv: Inventory
var storages: Dictionary = {}    # uid -> {"type": String, "inv": Inventory}
var stations: Dictionary = {}    # uid -> Station
var equipment: Dictionary = {}   # slot -> type id (vat, shelf, bench, desk)
var customers: Dictionary = {}   # id -> CustomerState
var deals: Array = []            # Array[Deal]
var next_deal_id: int = 1
var messages: Array = []         # {from, key, args, t, deal}
var quests: Dictionary = {"main": 0, "side_done": []}
var discovered: Dictionary = {}  # family -> Array of variant strings ("" = plain)
var orders: Array = []           # supplier orders
var next_order_id: int = 1
var xp: int = 0
var rank: int = 0
var debt: int = 0
var stats: Dictionary = {"produced": {}, "deals_done": 0, "sold_units": 0, "orders_received": 0, "refunds": 0}
var flags: Dictionary = {}
var properties: Dictionary = {}  # property id -> {"since": day}
## Hired staff: id -> {"station": uid, "recipe": id, "storage": uid, "status": key, "next": minute}
var staff: Dictionary = {}
## Owned vehicles: id -> {} (rides) or {"pos": [x, z], "yaw": float} (car)
var vehicles: Dictionary = {}
var police: Police
var street: Street
var weather: Weather
var wardrobe: Wardrobe
var fleet: Fleet
var pawn: PawnShop
var combat: Combat
var finds: Finds
var market: Market
var guns: Guns
var night_market: BlackMarket
var mail: MailOrder
var vitals: Vitals
var shisha: Shisha
var grow: Grow
var last_favor_day: int = -10
## Cash in the barn safe: Wardens never take it.
var safe_cash: int = 0
## Hired dealers: id -> {"cash": int, "inv": Inventory, "customers": Array}
var dealers: Dictionary = {}
## Names the player gave to discovered mixes: "family|variant" -> name
var mix_names: Dictionary = {}
## Moved stations/storages: key -> {"x", "z", "yaw"} (world applies them).
var placements: Dictionary = {}
## Bought furniture: key -> {"id", "area", "x", "z", "yaw"}.
var furniture: Dictionary = {}
var next_furn_id: int = 1
## Reputation per district, 0..100.
var rep: Dictionary = {}
## Set by the world from the player's position (not saved).
var player_district: String = "lantern"

func _init(p_db: DataDB = null, p_seed: int = 1337) -> void:
	db = p_db
	if db != null:
		db.clear_pills()
	seed_value = p_seed
	rng.seed = p_seed
	player_inv = Inventory.new(9, db)
	police = Police.new(self)
	street = Street.new(self)
	weather = Weather.new(p_seed)
	wardrobe = Wardrobe.new(self)
	fleet = Fleet.new(self)
	pawn = PawnShop.new(self)
	combat = Combat.new(self)
	finds = Finds.new(self)
	market = Market.new(self)
	guns = Guns.new(self)
	night_market = BlackMarket.new(self)
	mail = MailOrder.new(self)
	vitals = Vitals.new(self)
	shisha = Shisha.new(self)
	grow = Grow.new(self)
	furniture_changed.connect(grow.forget_surroundings)
	police.busted.connect(func(_r: Dictionary) -> void: rep_add(player_district, -8.0))
	clock.minute_passed.connect(_on_minute)

## Fresh game: small room, little cash, one contact.
func new_game() -> void:
	wallet.cash = 150
	equipment = {"vat": "vat_basic", "bench": "bench_basic", "shelf": "shelf_small"}
	stations = {
		"room_vat": Station.new("room_vat", "vat_basic", db),
		"room_bench": Station.new("room_bench", "bench_basic", db),
	}
	_connect_stations()
	storages = {
		"room_shelf": {"type": "shelf_small", "inv": Inventory.new(8, db)},
		"laundry_drop": {"type": "drop_locker", "inv": Inventory.new(10, db)},
	}
	customers = {}
	for cid in db.customers:
		var c := CustomerState.new()
		c.id = cid
		c.trust = float(db.customers[cid].get("trust", 0.2))
		c.unlocked = not db.customers[cid].has("unlock") and not bool(db.customers[cid].get("sample", false))
		c.next_request_at = clock.total_minutes + 10_000_000  # tutorial controls first request
		customers[cid] = c
	_init_rep()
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
	_update_staff()
	_update_customers()
	_update_dealers()
	_update_deals()
	_update_orders()
	police.minute()
	combat.minute()
	mail.minute()
	vitals.minute()
	grow.minute()
	if clock.minute_of_day() == 7 * 60:
		_morning_tick()
	_check_quests()

func _morning_tick() -> void:
	var rent := RENT_PER_DAY
	for pid in properties:
		rent += rent_of(pid)
	_pay_wages()
	street.morning()
	fleet.morning()
	pawn.morning()
	market.morning()
	finds.morning()
	var unpaid := wallet.charge(rent, "rent", "rent", clock.day(), clock.minute_of_day())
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
	if police.shop_refuses() and shop_id == "kessler":
		return _err("err.shop_too_hot")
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
	_check_quests()
	return {"ok": true, "cost": cost}

## Buys a whole cart ([{item, qty}, ...]) at once: either every line goes
## through or nothing is charged. Returns {"ok", "cost", "units"} or an error.
func cart_cost(lines: Array, shop_id: String = "kessler") -> int:
	var total := 0
	for l in lines:
		var entry := _shop_entry(shop_id, "items", "item", String(l["item"]))
		if not entry.is_empty():
			total += int(entry["price"]) * int(l["qty"])
	return total

func buy_cart(lines: Array, shop_id: String = "kessler") -> Dictionary:
	if lines.is_empty():
		return _err("err.cart_empty")
	if not shop_open(shop_id):
		return _err("err.shop_closed")
	if police.shop_refuses() and shop_id == "kessler":
		return _err("err.shop_too_hot")
	var scratch := Inventory.new(player_inv.size(), db)
	scratch.load_array(player_inv.to_array())
	var units := 0
	for l in lines:
		var id := String(l["item"])
		var qty := int(l["qty"])
		var entry := _shop_entry(shop_id, "items", "item", id)
		if entry.is_empty() or qty <= 0:
			return _err("err.not_sold")
		if rank < int(entry.get("min_rank", 0)):
			return _err("err.rank_locked")
		if not scratch.try_add_all(id, qty):
			return _err("err.inventory_full")
		units += qty
	var cost := cart_cost(lines, shop_id)
	if not wallet.can_afford(cost):
		return _err("err.no_money")
	for l in lines:
		var r := buy(String(l["item"]), int(l["qty"]), shop_id)
		assert(r["ok"])
	return {"ok": true, "cost": cost, "units": units}

func buy_equipment(equip_id: String, shop_id: String = "kessler") -> Dictionary:
	if not shop_open(shop_id):
		return _err("err.shop_closed")
	var entry := _shop_entry(shop_id, "equipment", "id", equip_id)
	if entry.is_empty():
		return _err("err.not_sold")
	if rank < int(entry.get("min_rank", 0)):
		return _err("err.rank_locked")
	var slot := String(entry["slot"])
	var needs := String(db.stations[equip_id].get("needs", ""))
	if needs != "" and not properties.has(needs):
		return _err("err.needs_" + needs)
	if equipment.get(slot, "") == equip_id:
		return _err("err.already_owned")
	var cost := int(entry["price"])
	if not wallet.spend_any(cost, "equipment", equip_id, clock.day(), clock.minute_of_day()):
		return _err("err.no_money")
	equipment[slot] = equip_id
	match slot:
		"vat":
			stations["room_vat"].upgrade_to(equip_id)
		"bag":
			player_inv.resize(9 + int(db.stations[equip_id].get("slots", 0)))
		"shelf":
			storages["room_shelf"]["type"] = equip_id
			(storages["room_shelf"]["inv"] as Inventory).resize(int(db.stations[equip_id].get("slots", 8)))
		_:
			var uid := station_uid_for_slot(slot)
			if stations.has(uid):
				stations[uid].upgrade_to(equip_id)
			else:
				stations[uid] = Station.new(uid, equip_id, db)
				_connect_stations()
	if slot == "pill" and pills.is_empty():
		create_pill(PillDesign.default_design(), "Ecstasy")
	equipment_changed.emit(slot)
	toast.emit(Loc.t("toast.upgrade", {"name": Loc.t(String(db.stations[equip_id]["name_key"]))}))
	_apply_unlocks()
	_check_quests()
	return {"ok": true, "cost": cost}

## Station uid for an equipment slot: the desk sits in the room, the
## hash stations in the garage.
func station_uid_for_slot(slot: String) -> String:
	if slot in ["desk", "vat", "bench", "mixer", "roller"]:
		return "room_" + slot
	if slot == "pill":
		return "barn_pill"
	return "garage_" + slot

# ---------------------------------------------------------------- bank
## Cash from deals can only go into the bank slowly: a daily deposit limit
## that grows with rank. Withdrawing is always possible.
func deposit_limit() -> int:
	return 300 + 250 * rank

func deposited_today() -> int:
	var d: Dictionary = flags.get("deposits", {})
	return int(d.get("amount", 0)) if int(d.get("day", -1)) == clock.day() else 0

func bank_deposit(amount: int) -> Dictionary:
	if amount <= 0 or amount > wallet.cash:
		return _err("err.no_money")
	if deposited_today() + amount > deposit_limit():
		return _err("err.deposit_limit")
	wallet.deposit(amount)
	flags["deposits"] = {"day": clock.day(), "amount": deposited_today() + amount}
	return {"ok": true}

func bank_withdraw(amount: int) -> Dictionary:
	if not wallet.withdraw(amount):
		return _err("err.no_bank_money")
	return {"ok": true}

# ---------------------------------------------------------------- staff
## Workers run one station each: they collect finished goods into a storage,
## refill the station from that storage and start the chosen recipe (no stir
## minigame; their own quality bonus instead). Paid every morning by card;
## a worker who is not paid quits.
func hire(wid: String) -> Dictionary:
	var wd: Dictionary = db.workers.get(wid, {})
	if wd.is_empty():
		return _err("err.not_sold")
	if staff.has(wid):
		return _err("err.already_owned")
	if rank < int(wd.get("min_rank", 0)):
		return _err("err.rank_locked")
	if not wallet.spend_any(int(wd["wage"]), "wages", wid, clock.day(), clock.minute_of_day()):
		return _err("err.no_money")
	staff[wid] = {"station": "", "recipe": "", "storage": "room_shelf", "status": "worker.idle", "next": 0, "role": "produce", "from": "", "to": "", "at": ""}
	send_message("mara", "msg.mara.hired", {"name": String(wd["name"])})
	_check_quests()
	return {"ok": true}

func fire(wid: String) -> Dictionary:
	if not staff.has(wid):
		return _err("err.deal_invalid")
	staff.erase(wid)
	return {"ok": true}

func assign(wid: String, station_uid: String, recipe_id: String, storage_uid: String) -> Dictionary:
	if not staff.has(wid):
		return _err("err.deal_invalid")
	if station_uid != "" and not stations.has(station_uid):
		return _err("err.recipe_invalid")
	if station_uid != "" and recipe_id != "" and not (recipe_id in (stations[station_uid] as Station).recipes()):
		return _err("err.recipe_invalid")
	if not storages.has(storage_uid):
		return _err("err.recipe_invalid")
	for other in staff:
		if other != wid and station_uid != "" and String(staff[other]["station"]) == station_uid:
			return _err("err.station_taken")
	staff[wid]["role"] = "produce"
	staff[wid]["station"] = station_uid
	staff[wid]["recipe"] = recipe_id
	staff[wid]["storage"] = storage_uid
	staff[wid]["next"] = clock.total_minutes
	return {"ok": true}

func _update_staff() -> void:
	for wid in staff:
		var w: Dictionary = staff[wid]
		if clock.total_minutes < int(w["next"]):
			continue
		w["next"] = clock.total_minutes + int(db.workers[wid].get("interval", 15))
		w["status"] = _work_step(wid, w)

## One round of work. Returns a status key for the UI.
func _work_step(wid: String, w: Dictionary) -> String:
	match String(w.get("role", "produce")):
		"transport":
			return _transport_step(w)
		"clean":
			return _clean_step(w)
	var st: Station = stations.get(String(w["station"]))
	var rid := String(w["recipe"])
	if st == null or rid == "" or not storages.has(String(w["storage"])):
		return "worker.idle"
	var inv: Inventory = storages[String(w["storage"])]["inv"]
	# 1) bring finished goods to the storage
	for i in st.output.size():
		var o := st.output.get_slot(i)
		if o == null:
			continue
		var id := o.id
		var v := o.variant
		var q := o.quality
		var n := st.output.transfer_slot_to(i, inv)
		if n > 0:
			stats["produced"][id] = int(stats["produced"].get(id, 0)) + n
			_discover(id, v, q)
	if not st.output.is_empty():
		return "worker.storage_full"
	if st.is_busy():
		return "worker.working"
	# 2) refill and start
	var r: Dictionary = db.recipes[rid]
	var batches := int(st.definition().get("max_batches", 1))
	var additive := ""
	for item_id in r["inputs"]:
		var need := int(r["inputs"][item_id])
		var have := 0
		if item_id == "@additive":
			additive = _first_additive(inv, st, r)
			have = inv.count(additive) + st.input.count(additive) if additive != "" else 0
		else:
			have = inv.count(item_id) + st.input.count(item_id)
		batches = mini(batches, have / need)
	if batches <= 0:
		return "worker.missing"
	for item_id in r["inputs"]:
		var real := additive if item_id == "@additive" else String(item_id)
		var want := int(r["inputs"][item_id]) * batches - st.input.count(real)
		if want <= 0:
			continue
		for stack in inv.remove(real, want):
			var left := st.input.add(stack.id, stack.qty, stack.quality, stack.variant)
			if left > 0:
				inv.add(stack.id, left, stack.quality, stack.variant)
	if not st.start(rid, batches, int(db.workers[wid].get("quality_bonus", 0))):
		return "worker.missing"
	_check_quests()
	return "worker.working"

func _first_additive(inv: Inventory, st: Station, r: Dictionary) -> String:
	for source in [st.input, inv]:
		for i in (source as Inventory).size():
			var x := (source as Inventory).get_slot(i)
			if x != null and db.additive_fits(x.id, r):
				return x.id
	return ""

const ROLES := ["produce", "transport", "clean"]
const CARRY := 20  # units a transport worker moves per round

## Give a worker a non-production job. Transport: "from" is a storage uid or
## "@outputs" (finished goods from every station nobody else runs), "to" a
## storage uid. Clean: scrubs the dirtiest station each round.
func assign_role(wid: String, role: String, from_uid: String = "", to_uid: String = "") -> Dictionary:
	if not staff.has(wid) or not (role in ROLES):
		return _err("err.deal_invalid")
	var w: Dictionary = staff[wid]
	if role == "transport":
		if not storages.has(to_uid) or to_uid == from_uid:
			return _err("err.route_invalid")
		if from_uid != "@outputs" and not storages.has(from_uid):
			return _err("err.route_invalid")
	w["role"] = role
	if role != "produce":
		w["station"] = ""
		w["recipe"] = ""
	w["from"] = from_uid if role == "transport" else ""
	w["to"] = to_uid if role == "transport" else ""
	w["at"] = ""
	w["next"] = clock.total_minutes
	w["status"] = "worker.idle"
	return {"ok": true}

## Stations run by a production worker (their output is taken care of).
func _staffed_stations() -> Dictionary:
	var out: Dictionary = {}
	for wid in staff:
		if String(staff[wid].get("role", "produce")) == "produce" and String(staff[wid]["station"]) != "":
			out[String(staff[wid]["station"])] = true
	return out

func _transport_step(w: Dictionary) -> String:
	var to_uid := String(w.get("to", ""))
	var from_uid := String(w.get("from", ""))
	if not storages.has(to_uid):
		return "worker.idle"
	var dst: Inventory = storages[to_uid]["inv"]
	var budget := CARRY
	var moved := 0
	var blocked := false
	if from_uid == "@outputs":
		var staffed := _staffed_stations()
		for uid in stations:
			if staffed.has(uid) or budget <= 0:
				continue
			var st: Station = stations[uid]
			for i in st.output.size():
				var o := st.output.get_slot(i)
				if o == null or budget <= 0:
					continue
				var id := o.id
				var v := o.variant
				var q := o.quality
				var n := st.output.transfer_slot_to(i, dst, mini(o.qty, budget))
				if n < mini(o.qty, budget):
					blocked = true
				if n > 0:
					stats["produced"][id] = int(stats["produced"].get(id, 0)) + n
					_discover(id, v, q)
					w["at"] = uid
				budget -= n
				moved += n
	elif storages.has(from_uid):
		var src: Inventory = storages[from_uid]["inv"]
		for i in src.size():
			var o := src.get_slot(i)
			if o == null or budget <= 0:
				continue
			var want := mini(o.qty, budget)
			var n := src.transfer_slot_to(i, dst, want)
			if n < want:
				blocked = true
			budget -= n
			moved += n
		w["at"] = from_uid
	else:
		return "worker.idle"
	w["moved"] = int(w.get("moved", 0)) + moved
	if moved > 0:
		w["at"] = to_uid
		_check_quests()
		return "worker.moving"
	return "worker.storage_full" if blocked else "worker.nothing_to_move"

func _clean_step(w: Dictionary) -> String:
	var best: Station = null
	for uid in stations:
		var st: Station = stations[uid]
		if st.dirt > 0.0 and (best == null or st.dirt > best.dirt):
			best = st
	if best == null:
		return "worker.all_clean"
	best.clean(35.0)
	w["at"] = best.uid
	return "worker.cleaning"

## Player scrubs a station by hand: spotless, costs 10 minutes.
func clean_station(uid: String) -> Dictionary:
	var st: Station = stations.get(uid)
	if st == null:
		return _err("err.recipe_invalid")
	if st.dirt <= 0.0:
		return _err("err.already_clean")
	st.clean(100.0)
	advance_minutes(10)
	return {"ok": true}

func _pay_wages() -> void:
	for wid in staff.keys():
		var wage := int(db.workers[wid]["wage"])
		if not wallet.spend_any(wage, "wages", wid, clock.day(), clock.minute_of_day()):
			staff.erase(wid)
			send_message("mara", "msg.mara.quit", {"name": String(db.workers[wid]["name"])})

# ---------------------------------------------------------------- vehicles
func buy_vehicle(vid: String) -> Dictionary:
	var vd: Dictionary = db.vehicles.get(vid, {})
	if vd.is_empty():
		return _err("err.not_sold")
	if vehicles.has(vid):
		return _err("err.already_owned")
	if rank < int(vd.get("min_rank", 0)):
		return _err("err.rank_locked")
	if String(vd.get("kind", "")) == "van" and not vehicles.has("car"):
		return _err("err.needs_car")
	var cost := int(vd["price"])
	if not wallet.spend_any(cost, "vehicles", vid, clock.day(), clock.minute_of_day()):
		return _err("err.no_money")
	var state := {}
	if String(vd.get("kind", "")) == "car":
		var park: Array = vd.get("park", [0, 0])
		state = {"pos": [float(park[0]), float(park[1])], "yaw": 0.0}
		storages["car_trunk"] = {"type": "car_trunk", "inv": Inventory.new(int(vd.get("trunk_slots", 12)), db)}
	elif String(vd.get("kind", "")) == "van":
		# the van replaces the car body: same parking spot, bigger cargo hold
		(storages["car_trunk"]["inv"] as Inventory).resize(int(vd.get("trunk_slots", 32)))
	vehicles[vid] = state
	toast.emit(Loc.t("toast.vehicle", {"name": Loc.t(String(vd["name_key"]))}))
	equipment_changed.emit("vehicle")
	_check_quests()
	return {"ok": true, "cost": cost}

## The fastest ride the player owns ("" if none).
func best_ride() -> String:
	var best := ""
	var pick := String(flags.get("ride", ""))
	if vehicles.has(pick):
		return pick
	for vid in vehicles:
		var vd: Dictionary = db.vehicles[vid]
		if String(vd.get("kind", "")) == "ride" and (best == "" or float(vd["speed"]) > float(db.vehicles[best]["speed"])):
			best = vid
	return best

## Top speed of whatever you drive: the van if you own one, else the car.
func car_speed() -> float:
	var vid := "van" if vehicles.has("van") else "car"
	return float(db.vehicles[vid]["speed"])

func park_car(x: float, z: float, yaw: float) -> void:
	if vehicles.has("car"):
		vehicles["car"] = {"pos": [x, z], "yaw": yaw}

# ---------------------------------------------------------------- litter
const LITTER_PAY := 3

## Litter lies around the streets again every morning. Picked pieces are
## remembered for the day so they don't come back after a reload.
func litter_picked(id: String) -> bool:
	var d: Dictionary = flags.get("litter", {})
	return int(d.get("day", -1)) == clock.day() and id in (d.get("picked", []) as Array)

func pick_litter(id: String) -> Dictionary:
	if litter_picked(id):
		return _err("err.deal_invalid")
	if player_inv.add("litter", 1) > 0:
		return _err("err.inventory_full")
	var d: Dictionary = flags.get("litter", {})
	if int(d.get("day", -1)) != clock.day():
		d = {"day": clock.day(), "picked": []}
	(d["picked"] as Array).append(id)
	flags["litter"] = d
	return {"ok": true}

## The recycling machine pays a little cash for every piece.
func recycle_litter() -> Dictionary:
	var n := player_inv.count("litter")
	if n <= 0:
		return _err("err.no_litter")
	player_inv.remove("litter", n)
	wallet.earn(n * LITTER_PAY, "recycling", "machine", clock.day(), clock.minute_of_day())
	return {"ok": true, "paid": n * LITTER_PAY, "count": n}

# ---------------------------------------------------------------- samples
## Strangers marked "sample" become customers after a free sample they like.
func approachable(cid: String) -> bool:
	var c: CustomerState = customers.get(cid)
	if c == null or c.unlocked or not bool(customer_def(cid).get("sample", false)):
		return false
	var u := String(customer_def(cid).get("unlock", ""))
	return u == "" or bool(flags.get("sample_hint_" + cid, false))

func sample_ready(cid: String) -> bool:
	return int(flags.get("sample_cd_" + cid, -1)) < clock.day()

## Chance that the best unit in `inv` wins the stranger over (0..0.95).
func sample_chance(cid: String, inv: Inventory) -> float:
	var d := customer_def(cid)
	var fams: Array = d.get("families", [])
	var liked: Array = d.get("likes_effects", [])
	var best := 0.0
	for i in inv.size():
		var st := inv.get_slot(i)
		if st == null:
			continue
		if not (String(db.item(st.id).get("family", "")) in fams):
			continue
		var ch := 0.35 + float(st.quality - int(d["min_quality"])) / 100.0
		if st.quality < int(d["min_quality"]):
			ch = 0.1
		for e in Effects.tags(st.variant):
			if e in liked:
				ch += 0.2
		if st.id in (d.get("wants", []) as Array):
			ch += 0.1
		best = maxf(best, ch)
	if best > 0.0:
		best += (rep_of(district_of(cid)) - 20.0) / 400.0
	return clampf(best, 0.0, 0.95)

## Hand one unit over. Win: they become a customer. Lose: try again tomorrow.
func give_sample(cid: String, inv: Inventory) -> Dictionary:
	if not approachable(cid):
		return _err("err.deal_invalid")
	if not sample_ready(cid):
		return _err("err.sample_tomorrow")
	var chance := sample_chance(cid, inv)
	if chance <= 0.0:
		return _err("deal.not_interested")
	# the best fitting unit is used: the first stack of a wanted family
	var fams: Array = customer_def(cid).get("families", [])
	var used := ""
	var used_v := ""
	for i in inv.size():
		var st := inv.get_slot(i)
		if st != null and String(db.item(st.id).get("family", "")) in fams:
			used = st.id
			used_v = st.variant
			inv.take_from_slot(i, 1)
			break
	var c: CustomerState = customers[cid]
	if rng.randf() < chance:
		c.unlocked = true
		c.trust = clampf(c.trust + 0.1, 0.0, 1.0)
		c.next_request_at = clock.total_minutes + 60
		send_message(cid, "msg.cust.won", {})
		add_xp(15)
		customer_won.emit(cid)
		_check_quests()
		return {"ok": true, "success": true, "chance": chance, "item": used, "variant": used_v}
	flags["sample_cd_" + cid] = clock.day()
	return {"ok": true, "success": false, "chance": chance, "item": used, "variant": used_v}

# ---------------------------------------------------------------- safe
## The barn safe keeps cash out of the Wardens' reach (fines only take cash
## on you and the account).
func has_safe() -> bool:
	if properties.keys().any(func(pid: String) -> bool: return bool(db.properties.get(pid, {}).get("safe", false))):
		return true
	return furniture.values().any(func(f: Dictionary) -> bool: return bool(db.furniture.get(String(f["id"]), {}).get("safe", false)))

func safe_put(amount: int) -> Dictionary:
	if not has_safe():
		return _err("err.needs_barn")
	if amount <= 0 or amount > wallet.cash:
		return _err("err.no_money")
	wallet.cash -= amount
	safe_cash += amount
	return {"ok": true}

func safe_take(amount: int) -> Dictionary:
	if not has_safe():
		return _err("err.needs_barn")
	if amount <= 0 or amount > safe_cash:
		return _err("err.no_money")
	safe_cash -= amount
	wallet.cash += amount
	return {"ok": true}

# ---------------------------------------------------------------- dealers
## Dealers sell to the customers you assign them, from the goods you hand
## them, and keep their cut. Their takings wait until you pick them up.
func hire_dealer(did: String) -> Dictionary:
	var dd: Dictionary = db.dealers.get(did, {})
	if dd.is_empty():
		return _err("err.not_sold")
	if dealers.has(did):
		return _err("err.already_owned")
	if rank < int(dd.get("min_rank", 0)):
		return _err("err.rank_locked")
	if not wallet.spend_any(int(dd.get("hire_cost", 0)), "wages", did, clock.day(), clock.minute_of_day()):
		return _err("err.no_money")
	dealers[did] = {"cash": 0, "inv": Inventory.new(int(dd.get("slots", 8)), db), "customers": [], "next": 0}
	send_message("mara", "msg.mara.dealer_hired", {"name": String(dd["name"])})
	return {"ok": true}

func dealer_of(cid: String) -> String:
	for did in dealers:
		if cid in (dealers[did]["customers"] as Array):
			return String(did)
	return ""

func dealer_assign(did: String, cid: String) -> Dictionary:
	if not dealers.has(did) or not customers.has(cid):
		return _err("err.deal_invalid")
	if not (customers[cid] as CustomerState).unlocked:
		return _err("err.deal_invalid")
	if dealer_of(cid) != "":
		return _err("err.already_assigned")
	var list: Array = dealers[did]["customers"]
	if list.size() >= int(db.dealers[did].get("max_customers", 8)):
		return _err("err.dealer_full")
	list.append(cid)
	# open offers to you are withdrawn; accepted meetings still happen
	for x in deals:
		if x.customer == cid and x.status == Deal.Status.OFFERED:
			x.status = Deal.Status.DECLINED
	deals_changed.emit()
	return {"ok": true}

func dealer_unassign(did: String, cid: String) -> Dictionary:
	if not dealers.has(did):
		return _err("err.deal_invalid")
	(dealers[did]["customers"] as Array).erase(cid)
	_schedule_next(customers[cid])
	return {"ok": true}

## Pick up a dealer's takings.
func dealer_collect(did: String) -> int:
	if not dealers.has(did):
		return 0
	var cash := int(dealers[did]["cash"])
	if cash > 0:
		dealers[did]["cash"] = 0
		wallet.earn(cash, "sales", did, clock.day(), clock.minute_of_day())
	return cash

func dealer_inv(did: String) -> Inventory:
	return dealers[did]["inv"] if dealers.has(did) else null

func _update_dealers() -> void:
	var now := clock.total_minutes
	for did in dealers:
		var dl: Dictionary = dealers[did]
		if now < int(dl.get("next", 0)):
			continue
		dl["next"] = now + int(db.dealers[did].get("interval", 45))
		for cid in dl["customers"]:
			var c: CustomerState = customers[cid]
			if now < c.next_request_at:
				continue
			var d := customer_def(cid)
			if not GameClock.hour_in_range(clock.hour(), int(d["active_from"]), int(d["active_to"])):
				continue
			if not _dealer_sell(String(did), String(cid)):
				c.next_request_at = now + 60
				var key := "dealer_empty_" + String(did)
				if int(flags.get(key, -1)) != clock.day():
					flags[key] = clock.day()
					send_message("mara", "msg.mara.dealer_empty", {"name": String(db.dealers[did]["name"])})

## One sale from a dealer's stock. Returns false when nothing fits.
func _dealer_sell(did: String, cid: String) -> bool:
	var d := customer_def(cid)
	var c: CustomerState = customers[cid]
	var inv: Inventory = dealers[did]["inv"]
	var fams: Array = d.get("families", []).duplicate()
	fams.shuffle()
	var offers: Array = fams.map(func(f): return family_products(String(f)))
	for id in d.get("also", []):
		offers.append(db.family_products(String(id).substr(1)) if String(id).begins_with("@") else [String(id)])
	for ids in offers:
		var minq := int(d["min_quality"])
		var have := inv.count_family(ids, minq, "")
		if have <= 0:
			continue
		var unit := (0.9 + 0.25 * c.trust) * rep_price_mult(district_of(cid))
		var want := rng.randi_range(int(d["qty_min"]), int(d["qty_max"]))
		var given := inv.remove_any(ids, mini(want, have), minq, "")
		var total := 0.0
		var units := 0
		var spent := 0.0
		for st in given:
			var each := unit * _anchor_price(d, st.id) * pill_fame(st.id) * (1.0 + (Effects.value_mult(db, st.variant) - 1.0) * 0.5)
			for k in st.qty:
				if spent + each > float(d["budget"]) and units > 0:
					inv.add(st.id, 1, st.quality, st.variant)  # over budget: back to stock
					continue
				spent += each
				total += each
				units += 1
				_count_pill(st.id, 1)
		var cut := float(db.dealers[did].get("cut", 0.2))
		dealers[did]["cash"] = int(dealers[did]["cash"]) + int(round(total * (1.0 - cut)))
		c.trust = clampf(c.trust + 0.02, 0.0, 1.0)
		rep_add(district_of(cid), 0.5)
		c.deals_done += 1
		stats["sold_units"] = int(stats["sold_units"]) + units
		stats["dealer_sales"] = int(stats.get("dealer_sales", 0)) + 1
		_schedule_next(c)
		return true
	return false

func _dealers_to_dict() -> Dictionary:
	var out := {}
	for did in dealers:
		var dl: Dictionary = dealers[did]
		out[did] = {"cash": dl["cash"], "inv": (dl["inv"] as Inventory).to_array(), "customers": dl["customers"], "next": dl.get("next", 0)}
	return out

func _dealers_from_dict(d: Dictionary) -> void:
	dealers = {}
	for did in d:
		if not db.dealers.has(did):
			continue
		var inv := Inventory.new(int(db.dealers[did].get("slots", 8)), db)
		inv.load_array(Array(d[did].get("inv", [])))
		dealers[did] = {"cash": int(d[did].get("cash", 0)), "inv": inv, "customers": Array(d[did].get("customers", [])), "next": int(d[did].get("next", 0))}

# ---------------------------------------------------------------- mixes
const MIX_WORDS_A := {
	"de": ["Grüner", "Stiller", "Wilder", "Goldener", "Blauer", "Später", "Kalter", "Heißer", "Leiser", "Dunkler", "Wirrer", "Neon"],
	"en": ["Green", "Silent", "Wild", "Golden", "Blue", "Late", "Cold", "Hot", "Quiet", "Dark", "Dizzy", "Neon"],
}
const MIX_WORDS_B := {
	"de": ["Komet", "Nebel", "Fuchs", "Donner", "Mond", "Funke", "Pirat", "Kobold", "Taifun", "Rabe", "Wal", "Blitz"],
	"en": ["Comet", "Fog", "Fox", "Thunder", "Moon", "Spark", "Pirate", "Goblin", "Typhoon", "Raven", "Whale", "Bolt"],
}

# ---------------------------------------------------------------- tablets
## The player's tablet designs: [{id, name, retired}]. The id holds the
## whole design (see PillDesign), so stock survives even a retired design.
var pills: Array = []
var pill_sold: Dictionary = {}  # id -> units sold, makes a brand famous

func active_pills() -> Array:
	return pills.filter(func(p): return not bool(p.get("retired", false)))

## Save a design. The same look and content again only renames it.
func create_pill(design: Dictionary, pill_name: String) -> Dictionary:
	var n := pill_name.strip_edges().replace("{", "").replace("}", "").left(24)
	if n == "":
		return _err("err.name_empty")
	if not PillDesign.valid(design):
		return _err("err.pill_invalid")
	var additive := String(design.get("additive", ""))
	if additive != "" and (not db.is_additive(additive) or bool(db.item(additive).get("flavor", false))):
		return _err("err.pill_invalid")
	var id := PillDesign.encode(design)
	var entry: Dictionary = {}
	for p in pills:
		if String(p["id"]) == id:
			entry = p
		elif String(p["name"]) == n and not bool(p.get("retired", false)):
			return _err("err.pill_name_taken")
	if (entry.is_empty() or bool(entry.get("retired", false))) and active_pills().size() >= PillDesign.MAX_DESIGNS:
		return _err("err.pill_full")
	if entry.is_empty():
		entry = {"id": id}
		pills.append(entry)
	entry["name"] = n
	entry["retired"] = false
	db.register_pill(id, n)
	return {"ok": true, "id": id}

## Take a design off the press. Tablets already made keep their name.
func retire_pill(id: String) -> void:
	for p in pills:
		if String(p["id"]) == id:
			p["retired"] = true
			db.register_pill(id, String(p["name"]), false)

## A known brand sells for up to 25 % more (full fame after 200 sold).
func pill_fame(id: String) -> float:
	return 1.0 + 0.25 * clampf(float(pill_sold.get(id, 0)) / 200.0, 0.0, 1.0)

func count_pills(inv: Inventory) -> void:
	for i in inv.size():
		var st := inv.get_slot(i)
		if st != null:
			_count_pill(st.id, st.qty)

func _count_pill(id: String, qty: int) -> void:
	if PillDesign.is_pill(id):
		pill_sold[id] = int(pill_sold.get(id, 0)) + qty

func mix_key(item_id: String, variant: String) -> String:
	return String(db.item(item_id).get("family", "")) + "|" + variant

## Custom name of a mix if the player gave one, else its effect list.
func variant_label(item_id: String, variant: String) -> String:
	if variant == "":
		return ""
	var k := mix_key(item_id, variant)
	if mix_names.has(k):
		return String(mix_names[k])
	return Effects.display(db, variant)

func name_mix(item_id: String, variant: String, mix_name: String) -> Dictionary:
	var n := mix_name.strip_edges().left(28)
	if variant == "" or n == "":
		return _err("err.name_empty")
	mix_names[mix_key(item_id, variant)] = n
	return {"ok": true, "name": n}

func random_mix_name(r: RandomNumberGenerator = null) -> String:
	var g := r if r != null else rng
	var lang := "de" if Loc.lang == "de" else "en"
	var a: Array = MIX_WORDS_A[lang]
	var b: Array = MIX_WORDS_B[lang]
	return "%s %s" % [a[g.randi_range(0, a.size() - 1)], b[g.randi_range(0, b.size() - 1)]]

## Rough street value of one unit: base value × effects × quality.
func market_value(item_id: String, variant: String, quality: int) -> int:
	var base := float(db.item(item_id).get("base_value", 1))
	return int(round(base * Effects.value_mult(db, variant) * (0.6 + 0.8 * clampf(float(quality) / 100.0, 0.0, 1.0))))

# ---------------------------------------------------------------- property
## Rent a property: deposit now, daily rent every morning with the room rent.
func rent_property(pid: String) -> Dictionary:
	var pd: Dictionary = db.properties.get(pid, {})
	if pd.is_empty():
		return _err("err.not_sold")
	if properties.has(pid):
		return _err("err.already_owned")
	if rank < int(pd.get("min_rank", 0)):
		return _err("err.rank_locked")
	var cost := int(pd.get("deposit", 0))
	if not wallet.spend_any(cost, "property", pid, clock.day(), clock.minute_of_day()):
		return _err("err.no_money")
	_move_in(pid)
	toast.emit(Loc.t("toast.rented", {"name": Loc.t(String(pd["name_key"]))}))
	return {"ok": true, "cost": cost}

func is_owned(pid: String) -> bool:
	return bool(properties.get(pid, {}).get("owned", false))

func rent_of(pid: String) -> int:
	return 0 if is_owned(pid) else int(db.properties.get(pid, {}).get("rent_per_day", 0))

## What buying costs now: the deposit of a rented place counts.
func price_of(pid: String) -> int:
	var pd: Dictionary = db.properties.get(pid, {})
	return int(pd.get("price", 0)) - (int(pd.get("deposit", 0)) if properties.has(pid) else 0)

## Buy a place for good: no more daily rent. Works for rented ones too.
func buy_property(pid: String) -> Dictionary:
	var pd: Dictionary = db.properties.get(pid, {})
	if not pd.has("price"):
		return _err("err.not_sold")
	if is_owned(pid):
		return _err("err.already_owned")
	if rank < int(pd.get("min_rank", 0)):
		return _err("err.rank_locked")
	var cost := price_of(pid)
	if not wallet.spend_any(cost, "property", pid, clock.day(), clock.minute_of_day()):
		return _err("err.no_money")
	if not properties.has(pid):
		_move_in(pid)
	properties[pid]["owned"] = true
	toast.emit(Loc.t("toast.property_bought", {"name": Loc.t(String(pd["name_key"]))}))
	equipment_changed.emit("property")
	return {"ok": true, "cost": cost}

func _move_in(pid: String) -> void:
	var pd: Dictionary = db.properties[pid]
	properties[pid] = {"since": clock.day()}
	var sto := String(pd.get("storage", ""))
	if sto != "":
		storages[pid + "_rack"] = {"type": sto, "inv": Inventory.new(int(db.stations[sto].get("slots", 16)), db)}
	# furnished properties (the barn) come with their stations and storage
	var sts: Dictionary = pd.get("stations", {})
	for uid in sts:
		stations[uid] = Station.new(String(uid), String(sts[uid]), db)
	_connect_stations()
	var stos: Dictionary = pd.get("storages", {})
	for uid in stos:
		storages[uid] = {"type": String(stos[uid]), "inv": Inventory.new(int(db.stations[String(stos[uid])].get("slots", 16)), db)}
	_apply_unlocks()
	equipment_changed.emit("property")
	_check_quests()

func _shop_entry(shop_id: String, list: String, key: String, value: String) -> Dictionary:
	for e in shop_def(shop_id).get(list, []):
		if String(e.get(key, "")) == value:
			return e
	return {}

# ---------------------------------------------------------------- supplier orders
## Pre-paid bulk order from a supplier. Goods arrive at the supplier's drop
## after delivery_minutes. items: {item_id: qty}
func place_order(supplier: String, items: Dictionary) -> Dictionary:
	var sd := shop_def(supplier)
	if sd.is_empty() or not bool(sd.get("supplier", false)):
		return _err("err.not_sold")
	if rank < int(sd.get("min_rank", 0)):
		return _err("err.rank_locked")
	var cost := 0
	var clean: Dictionary = {}
	for id in items:
		var q := int(items[id])
		if q <= 0:
			continue
		var e := _shop_entry(supplier, "items", "item", String(id))
		if e.is_empty():
			return _err("err.not_sold")
		if rank < int(e.get("min_rank", 0)):
			return _err("err.rank_locked")
		cost += int(e["price"]) * q
		clean[String(id)] = q
	if clean.is_empty():
		return _err("err.order_empty")
	if cost < int(sd.get("min_order", 0)):
		return _err("err.order_too_small")
	if not wallet.spend_any(cost, "supplies", "order:" + supplier, clock.day(), clock.minute_of_day()):
		return _err("err.no_money")
	var o := {"id": next_order_id, "supplier": supplier, "items": clean, "cost": cost,
		"ready_at": clock.total_minutes + int(sd.get("delivery_minutes", 120)), "status": "pending",
		"drop": String(sd.get("drop", "laundry_drop"))}
	next_order_id += 1
	orders.append(o)
	send_message(supplier, "msg.vex.order", {"cost": cost, "t": _fmt_time(int(o["ready_at"]))})
	orders_changed.emit()
	return {"ok": true, "cost": cost, "order": o["id"]}

func _update_orders() -> void:
	var changed := false
	for o in orders:
		if String(o["status"]) == "delivered" or clock.total_minutes < int(o["ready_at"]):
			continue
		var inv: Inventory = storages[String(o["drop"])]["inv"]
		var items: Dictionary = o["items"]
		for id in items.keys():
			var left := inv.add(String(id), int(items[id]))
			if left > 0:
				items[id] = left
			else:
				items.erase(id)
		if items.is_empty():
			o["status"] = "delivered"
			stats["orders_received"] = int(stats.get("orders_received", 0)) + 1
			send_message(String(o["supplier"]), "msg.%s.delivered" % o["supplier"])
		elif String(o["status"]) != "waiting":
			o["status"] = "waiting"
			send_message(String(o["supplier"]), "msg.%s.drop_full" % o["supplier"])
		changed = true
	while orders.size() > 30 and String(orders[0]["status"]) == "delivered":
		orders.pop_front()
	if changed:
		orders_changed.emit()

# ---------------------------------------------------------------- production
func station_start(uid: String, recipe_id: String, quality_bonus: int = 0) -> Dictionary:
	var s: Station = stations.get(uid)
	if s == null:
		return _err("err.recipe_invalid")
	if s.start(recipe_id, -1, quality_bonus + grow_light_bonus(uid) + scissors_bonus(uid)):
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
		var v := st.variant
		var q := st.quality
		var n := s.output.transfer_slot_to(i, player_inv)
		if n > 0:
			stats["produced"][id] = int(stats["produced"].get(id, 0)) + n
			_discover(id, v, q)
		moved += n
	if moved > 0:
		_check_quests()
	return moved

## Harvest by hand: take one share of a bed's crop (parts_left clusters are
## still standing, the last click takes the rest). Returns items moved.
func harvest_part(uid: String, parts_left: int) -> int:
	var s: Station = stations.get(uid)
	if s == null:
		return 0
	for i in s.output.size():
		var st := s.output.get_slot(i)
		if st == null:
			continue
		var share := st.qty if parts_left <= 1 else ceili(float(st.qty) / float(parts_left))
		var id := st.id
		var n := s.output.transfer_slot_to(i, player_inv, share)
		if n > 0:
			stats["produced"][id] = int(stats["produced"].get(id, 0)) + n
			_check_quests()
		return n
	return 0

func _discover(item_id: String, variant: String, quality: int = 50) -> void:
	var fam := String(db.item(item_id).get("family", ""))
	if fam == "" or variant == "":
		return
	var list: Array = discovered.get(fam, [])
	if variant in list:
		return
	list.append(variant)
	discovered[fam] = list
	variant_discovered.emit(fam, variant)
	mix_discovered.emit(item_id, variant, quality)
	send_message("mara", "msg.mara.variant", {"name": Effects.short(db, variant)})
	add_xp(12)

func is_discovered(item_id: String, variant: String) -> bool:
	if variant == "":
		return true
	var fam := String(db.item(item_id).get("family", ""))
	return variant in (discovered.get(fam, []) as Array)

func variants_discovered_count() -> int:
	var n := 0
	for fam in discovered:
		n += (discovered[fam] as Array).size()
	return n

## Generic, conserving transfer between any two containers.
func transfer(from_inv: Inventory, slot: int, to_inv: Inventory, qty: int = -1) -> int:
	var n := from_inv.transfer_slot_to(slot, to_inv, qty)
	if n > 0:
		_check_quests()
	return n

# ---------------------------------------------------------------- customers & deals
func customer_def(cid: String) -> Dictionary:
	return db.customers.get(cid, {})

## Where a customer wants to be right now (place id). Accepted deals win.
func customer_place(cid: String) -> String:
	var d := customer_def(cid)
	for x in deals:
		if x.customer == cid and x.status == Deal.Status.ACCEPTED and clock.total_minutes >= x.window_start - 30:
			return x.spot
	var place := String(d.get("home", ""))
	var h := clock.hour()
	var sched: Array = d.get("schedule", [])
	if sched.is_empty():
		return x_spot_if_active(cid, place)
	# entries [hour, place] sorted by hour; last entry before now wins (wraps)
	place = String(sched[sched.size() - 1][1])
	for e in sched:
		if int(e[0]) <= h:
			place = String(e[1])
	return place

func x_spot_if_active(cid: String, home: String) -> String:
	var d := customer_def(cid)
	if GameClock.hour_in_range(clock.hour(), int(d.get("active_from", 0)), int(d.get("active_to", 0))):
		return String(d.get("spot", home))
	return home

func _update_customers() -> void:
	var now := clock.total_minutes
	for cid in customers:
		var c: CustomerState = customers[cid]
		if not c.unlocked or now < c.next_request_at:
			continue
		if dealer_of(cid) != "":
			continue  # served by a dealer, see _update_dealers
		if _open_deal_for(cid) != null:
			continue
		var d := customer_def(cid)
		if not GameClock.hour_in_range(clock.hour(), int(d["active_from"]), int(d["active_to"])):
			continue
		if not market.will_ask(cid):
			_schedule_next(c)
			continue
		create_offer(cid)

func _open_deal_for(cid: String) -> Deal:
	for x in deals:
		if x.customer == cid and x.is_open():
			return x
	return null

func family_products(family: String) -> Array:
	var ids := db.family_products(family)
	# branded first for label fans is handled at delivery; default plain first
	ids.sort_custom(func(a, b): return not bool(db.item(a).get("branded", false)) and bool(db.item(b).get("branded", false)))
	return ids

func create_offer(cid: String, forced_qty: int = -1, forced_effect: String = "") -> Deal:
	var d := customer_def(cid)
	var c: CustomerState = customers[cid]
	var x := Deal.new()
	x.id = next_deal_id
	next_deal_id += 1
	x.customer = cid
	var fams: Array = d.get("families", ["lumen"])
	var open_fams: Array = fams.filter(func(f: Variant) -> bool: return market.family_open(String(f)))
	if not open_fams.is_empty():
		fams = open_fams
	x.family = String(fams[rng.randi_range(0, fams.size() - 1)])
	x.product = _pick_product(d, x.family)
	var extras := _side_products(d)
	var side := false
	if forced_qty < 0 and forced_effect == "" and not extras.is_empty() and rng.randf() < SIDE_CHANCE:
		side = true
		var pick := String(extras[rng.randi_range(0, extras.size() - 1)])
		x.product = "" if pick.begins_with("@") else pick
		x.family = pick.substr(1) if x.product == "" else String(db.item(pick)["family"])
	var price := (_family_price(x.family) if side and x.product == "" else _anchor_price(d, x.product)) * (0.9 + 0.25 * c.trust) * rep_price_mult(district_of(cid))
	price *= market.factor(x.family, x.product) * (1.0 + 0.1 * c.addiction)
	# Sometimes customers ask for a specific (discovered) effect and pay more.
	x.req_effect = forced_effect
	if x.req_effect == "" and forced_qty < 0 and not side and rng.randf() < float(d.get("effect_request_chance", 0.0)):
		x.req_effect = wanted_effect(cid)
	if x.req_effect != "":
		price *= 1.3
	x.price = int(round(price))
	var max_by_budget: int = maxi(1, int(d["budget"]) / maxi(1, x.price))
	var q := rng.randi_range(int(d["qty_min"]), int(d["qty_max"])) * int(db.item(x.product).get("bulk", 1))
	x.qty = forced_qty if forced_qty > 0 else mini(q, max_by_budget)
	x.min_quality = int(d["min_quality"])
	x.spot = String(d["spot"])
	x.offered_at = clock.total_minutes
	x.respond_by = clock.total_minutes + 90
	x.window_start = clock.total_minutes + 20
	x.window_end = clock.total_minutes + 240
	x.status = Deal.Status.OFFERED
	deals.append(x)
	var key := "msg.cust.request_fx" if x.req_effect != "" else "msg.cust.request"
	send_message(cid, key, {"qty": x.qty, "price": x.price, "grade": db.grade_text(x.family, x.min_quality),
		"product": deal_product_name(x), "fx": _fx_name(x.req_effect)}, x.id)
	deals_changed.emit()
	return x

## Things a customer also buys now and then ("also" list: cigarettes,
## joints, ...), but only once the player has made them.
const SIDE_CHANCE := 0.35

func _side_products(d: Dictionary) -> Array:
	return (d.get("also", []) as Array).filter(func(e): return _produced_of(String(e)).any(func(id: Variant) -> bool: return market.listed(String(id))))

## Items the player has made that match a wish ("cigarette" or "@xtc").
func _produced_of(wish: String) -> Array:
	if not wish.begins_with("@"):
		return [wish] if int(stats["produced"].get(wish, 0)) > 0 else []
	return db.family_products(wish.substr(1)).filter(func(id): return int(stats["produced"].get(String(id), 0)) > 0)

## Asking price for "anything of this family": the average of what you make.
func _family_price(family: String) -> float:
	var ids := _produced_of("@" + family)
	var sum := 0.0
	for id in ids:
		sum += float(db.item(String(id)).get("base_value", 1))
	return sum / maxf(1.0, ids.size()) * 1.25

## Unit price before trust and reputation. The anchor is what a customer
## pays for their usual goods; side products go by their own value.
func _anchor_price(d: Dictionary, product: String) -> float:
	if product == "":
		return float(d["price_anchor"])
	if db.matches(product, d.get("also", [])):
		return float(db.item(product).get("base_value", 1)) * 1.25
	return float(d["price_anchor"]) * float(db.item(product).get("deal_mult", 1.0))

## Customers with a "wants" list ask for one specific product, but only for
## products the player has made before (or the first one in the list), so
## requests grow with what the player can actually produce.
func _pick_product(d: Dictionary, family: String) -> String:
	var wants: Array = d.get("wants", [])
	var pool: Array = []
	for id in wants:
		if String(db.item(String(id)).get("family", "")) != family:
			continue
		if int(stats["produced"].get(String(id), 0)) > 0 and market.listed(String(id)):
			pool.append(String(id))
	if pool.is_empty():
		for id in wants:
			if String(db.item(String(id)).get("family", "")) == family:
				return String(id)
		return ""
	return String(pool[rng.randi_range(0, pool.size() - 1)])

## An effect this customer likes, "" = no wish. The ones that only turn up
## when ingredients change each other are asked for once you have made them.
func wanted_effect(cid: String) -> String:
	var known := Effects.found(db, discovered)
	var pool: Array = (customer_def(cid).get("likes_effects", []) as Array).filter(func(e: String) -> bool:
		return e in known or not db.is_change_result(e))
	return "" if pool.is_empty() else String(pool[rng.randi_range(0, pool.size() - 1)])

func deal_product_name(x: Deal) -> String:
	return db.item_name(x.product) if x.product != "" else Loc.t("family." + x.family)

func deal_ids(x: Deal) -> Array:
	return [x.product] if x.product != "" else db.family_products(x.family)

func _fx_name(e: String) -> String:
	if e == "":
		return ""
	return Loc.t(String(db.effects.get(e, {}).get("name_key", e)))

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
	return player_inv.count_family(deal_ids(x), x.min_quality, x.req_effect)

## Hand over goods at the meeting point. Caller checks the player is there.
## witness: "" / "civil" / "police" (who saw the handover, from the world).
## source: where the goods come from (the deal window's slots), default
## your inventory.
func deliver(deal_id: int, witness: String = "", source: Inventory = null) -> Dictionary:
	var src := source if source != null else player_inv
	var x := get_deal(deal_id)
	if x == null or x.status != Deal.Status.ACCEPTED:
		return _err("err.deal_invalid")
	if police.deals_blocked():
		return _err("err.too_hot")
	if clock.total_minutes < x.window_start:
		return _err("err.too_early")
	if src.count_family(deal_ids(x), x.min_quality, x.req_effect) < x.qty:
		return _err("err.not_enough_product")
	var d := customer_def(x.customer)
	var c: CustomerState = customers[x.customer]
	var order := family_products(x.family) if x.product == "" else [x.product]
	if bool(d.get("likes_branded", false)):
		order.reverse()
	var given := src.remove_any(order, x.qty, x.min_quality, x.req_effect)
	assert(not given.is_empty())
	var q_sum := 0
	var bonus := 0.0
	var liked: Array = d.get("likes_effects", [])
	var liked_hits := 0
	for st in given:
		q_sum += st.quality * st.qty
		var unit_bonus := 0.0
		if bool(d.get("likes_branded", false)) and bool(db.item(st.id).get("branded", false)):
			unit_bonus += 0.10
		# special variants are worth more; liked effects even more
		unit_bonus += (Effects.value_mult(db, st.variant) - 1.0) * 0.5
		for e in Effects.tags(st.variant):
			if e in liked:
				unit_bonus += 0.15
				liked_hits += st.qty
		unit_bonus += pill_fame(st.id) - 1.0
		_count_pill(st.id, st.qty)
		market.on_use(x.customer, st.id, st.qty)
		bonus += unit_bonus * x.price * st.qty
	var avg_q := float(q_sum) / float(x.qty)
	var tip := int(round(bonus))
	var gross := x.total() + tip
	var pay := gross
	if debt > 0:
		var repay: int = mini(debt, pay)
		debt -= repay
		pay -= repay
		wallet.total_earned += repay  # rent paid out of revenue still counts as revenue
	wallet.earn(pay, "sales", x.customer, clock.day(), clock.minute_of_day())
	var satisfaction := clampf((avg_q - float(x.min_quality)) / 40.0, 0.0, 1.0)
	var any_fx := false
	for st in given:
		if st.variant != "":
			any_fx = true
	c.trust = clampf(c.trust + 0.04 + 0.08 * satisfaction + (0.03 if liked_hits > 0 else 0.0), 0.0, 1.0)
	rep_add(district_of(x.customer), 1.5 + 2.5 * satisfaction)
	c.deals_done += 1
	x.status = Deal.Status.DONE
	if avg_q < float(x.min_quality) + 5.0:
		# Barely acceptable: the customer asks for part of the money back.
		c.complaints += 1
		x.complaint = Deal.Complaint.OPEN
		x.refund = maxi(1, int(round(x.total() * 0.2)))
		x.complaint_until = clock.total_minutes + COMPLAINT_HOURS * 60
		send_message(x.customer, "msg.cust.complaint", {"refund": x.refund}, x.id)
	else:
		send_message(x.customer, "msg.cust.thanks", {"tip": tip}, x.id)
	var pct := satisfaction_percent(satisfaction, liked_hits > 0 or x.req_effect != "", any_fx, x.complaint == Deal.Complaint.OPEN)
	if not db.is_legal(given[0].id):
		police.on_sale(x.qty, witness)
	stats["deals_done"] = int(stats["deals_done"]) + 1
	stats["sold_units"] = int(stats["sold_units"]) + x.qty
	add_xp(10 + x.qty * 4 + int(satisfaction * 10))
	_schedule_next(c)
	_maybe_referral(x.customer)
	deals_changed.emit()
	_check_quests()
	deal_completed.emit({"customer": x.customer, "name": String(d["name"]), "satisfaction": pct, "trust": c.trust, "paid": gross})
	return {"ok": true, "paid": gross, "tip": tip, "avg_quality": avg_q, "satisfaction": pct}

## How happy a customer is with a sale, 0..100: quality above their minimum,
## liked or requested effects, and any special effect at all.
static func satisfaction_percent(quality_sat: float, liked: bool, any_fx: bool, complaint: bool) -> int:
	var p := 55.0 + 30.0 * clampf(quality_sat, 0.0, 1.0)
	if liked:
		p += 15.0
	elif any_fx:
		p += 7.0
	if complaint:
		p = minf(p, 40.0)
	return clampi(int(round(p)), 0, 100)

func open_complaints() -> Array:
	return deals.filter(func(x): return x.complaint == Deal.Complaint.OPEN)

## Pay back the requested part to keep the relationship.
func refund_complaint(deal_id: int) -> Dictionary:
	var x := get_deal(deal_id)
	if x == null or x.complaint != Deal.Complaint.OPEN:
		return _err("err.deal_invalid")
	if not wallet.spend(x.refund, "refunds", x.customer, clock.day(), clock.minute_of_day()):
		return _err("err.no_money")
	x.complaint = Deal.Complaint.REFUNDED
	var c: CustomerState = customers[x.customer]
	c.trust = clampf(c.trust + 0.05, 0.0, 1.0)
	stats["refunds"] = int(stats.get("refunds", 0)) + 1
	send_message(x.customer, "msg.cust.refund_thanks", {}, x.id)
	deals_changed.emit()
	return {"ok": true}

func ignore_complaint(deal_id: int) -> Dictionary:
	var x := get_deal(deal_id)
	if x == null or x.complaint != Deal.Complaint.OPEN:
		return _err("err.deal_invalid")
	_ignore(x)
	deals_changed.emit()
	return {"ok": true}

func _ignore(x: Deal) -> void:
	x.complaint = Deal.Complaint.IGNORED
	var c: CustomerState = customers[x.customer]
	c.trust = clampf(c.trust - 0.08, 0.0, 1.0)
	rep_add(district_of(x.customer), -4.0)
	send_message(x.customer, "msg.cust.complaint_ignored", {}, x.id)

## Happy regulars introduce friends (customers with unlock "referral:<id>").
func _maybe_referral(cid: String) -> void:
	var c: CustomerState = customers[cid]
	if c.trust < 0.55 or c.deals_done < 3:
		return
	for other in customers:
		var oc: CustomerState = customers[other]
		if oc.unlocked:
			continue
		if String(customer_def(other).get("unlock", "")) == "referral:" + cid:
			oc.unlocked = true
			oc.next_request_at = clock.total_minutes + 45
			send_message(cid, "msg.cust.referral", {"name": String(customer_def(other)["name"])})

func _schedule_next(c: CustomerState) -> void:
	var d := customer_def(c.id)
	var base := int(d.get("interval_hours", 6)) * 60
	# More trust -> more frequent orders.
	var interval := int(base * (1.2 - 0.5 * c.trust) * (1.0 - 0.4 * c.addiction)) + rng.randi_range(0, 60)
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
			rep_add(district_of(x.customer), -3.0)
			_schedule_next(c)
			send_message(x.customer, "msg.cust.missed", {}, x.id)
			changed = true
		elif x.complaint == Deal.Complaint.OPEN and now > x.complaint_until:
			_ignore(x)
			changed = true
	# keep history bounded
	while deals.size() > 60 and not deals[0].is_open() and deals[0].complaint != Deal.Complaint.OPEN:
		deals.pop_front()
	if changed:
		deals_changed.emit()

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
		var ok := u == "" and bool(customer_def(cid).get("sample", false))
		if u.begins_with("rank_"):
			ok = rank >= int(u.substr(5))
		elif u.begins_with("equip_"):
			ok = equipment.has(u.substr(6))
		elif u.begins_with("property_"):
			ok = properties.has(u.substr(9))
		elif u.begins_with("referral:"):
			ok = false  # handled by _maybe_referral
		elif u.begins_with("rep:"):
			var parts := u.split(":")
			ok = parts.size() == 3 and rep_of(parts[1]) >= float(parts[2])
		elif u != "":
			ok = flags.get("done_" + u, false)
		if ok and bool(customer_def(cid).get("sample", false)):
			# has to be won over with a free sample in person
			if not flags.get("sample_hint_" + cid, false):
				flags["sample_hint_" + cid] = true
				send_message("mara", "msg.mara.sample_hint", {"name": String(customer_def(cid)["name"]), "where": Loc.t("spot." + String(customer_def(cid)["spot"]))})
		elif ok:
			c.unlocked = true
			c.next_request_at = clock.total_minutes + 30
			send_message("mara", "msg.mara.new_contact", {"name": String(customer_def(cid)["name"])})

func main_quests() -> Array:
	return db.quests.get("main", [])

func current_quest() -> Dictionary:
	var list := main_quests()
	var i := int(quests.get("main", 0))
	if i < list.size():
		return list[i]
	return {}

func active_side_quests() -> Array:
	var out: Array = []
	var done: Array = quests.get("side_done", [])
	for q in db.quests.get("side", []):
		if String(q["id"]) in done or rank < int(q.get("min_rank", 0)):
			continue
		out.append(q)
	return out

func _owned_count(item_id: String) -> int:
	var n := player_inv.count(item_id)
	for uid in storages:
		n += (storages[uid]["inv"] as Inventory).count(item_id)
	for uid in stations:
		n += (stations[uid] as Station).input.count(item_id)
	return n

func _goal_met(g: Dictionary) -> bool:
	match String(g["type"]):
		"own_item":
			var ok := _owned_count(String(g["item"])) >= int(g["qty"])
			for k in g.get("also", {}):
				ok = ok and _owned_count(String(k)) >= int(g["also"][k])
			return ok
		"produced":
			return int(stats["produced"].get(String(g["item"]), 0)) >= int(g["qty"])
		"deals_done":
			return int(stats["deals_done"]) >= int(g["qty"])
		"equipment":
			return equipment.values().has(String(g["id"]))
		"cash_total_earned":
			return wallet.total_earned >= int(g["qty"])
		"variants_discovered":
			return variants_discovered_count() >= int(g["qty"])
		"discovered_in":
			return (discovered.get(String(g["family"]), []) as Array).size() >= int(g["qty"])
		"variant_found":
			for fam in discovered:
				for v in discovered[fam]:
					if String(g["effect"]) in Effects.tags(String(v)):
						return true
			return false
		"orders_received":
			return int(stats.get("orders_received", 0)) >= int(g["qty"])
		"property":
			return properties.has(String(g["id"]))
		"staff":
			return staff.size() >= int(g["qty"])
		"vehicle_owned":
			return vehicles.size() + fleet.cars.size() >= int(g["qty"])
		"customers_unlocked":
			var n := 0
			for cid in customers:
				if customers[cid].unlocked:
					n += 1
			return n >= int(g["qty"])
		"trust":
			for cid in customers:
				if customers[cid].trust * 100.0 >= float(g["qty"]):
					return true
			return false
	return false

func _check_quests() -> void:
	var q := current_quest()
	if not q.is_empty() and _goal_met(q["goal"]):
		_complete_main(q)
	for sq in active_side_quests():
		if _goal_met(sq["goal"]):
			_complete_side(sq)

func _complete_main(q: Dictionary) -> void:
	var qid := String(q["id"])
	flags["done_" + qid] = true
	quests["main"] = int(quests.get("main", 0)) + 1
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
			send_message("mara", "msg.mara.m2_desk")
		"m2_desk":
			send_message("mara", "msg.mara.m2_pulse")
		"m2_pulse":
			send_message("mara", "msg.mara.m2_variants")
		"m2_variants":
			send_message("vex", "msg.vex.intro")
		"m2_supplier":
			send_message("mara", "msg.mara.m2_network")
		"m2_network":
			send_message("mara", "msg.mara.m2_done")
	_apply_unlocks()
	quest_changed.emit()
	toast.emit(Loc.t("toast.quest_done"))

func _complete_side(q: Dictionary) -> void:
	var done: Array = quests.get("side_done", [])
	done.append(String(q["id"]))
	quests["side_done"] = done
	var rw: Dictionary = q.get("reward", {})
	if int(rw.get("cash", 0)) > 0:
		wallet.earn(int(rw["cash"]), "rewards", String(q["id"]), clock.day(), clock.minute_of_day())
	add_xp(int(rw.get("xp", 0)))
	send_message("mara", "msg.mara.side_done", {"task": Loc.t(String(q["text_key"])), "cash": int(rw.get("cash", 0))})
	quest_changed.emit()

## Anti-softlock: if broke with nothing to produce or sell, Mara fronts a kit.
func _maybe_favor() -> void:
	if clock.day() - last_favor_day < 1:
		return
	var kit_cost := 2 * 10 + 6 + 2
	if wallet.cash >= kit_cost:
		return
	for id in ["glowspore", "raw_lumen", "lumen_vial", "lumen_vial_branded", "raw_pulse", "pulse_chip"]:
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

# ---------------------------------------------------------------- casino
## Running "Four Lanterns" round: {} or {"bet": int, "cards": Array}.
var card_game: Dictionary = {}

## Gambling uses cash and stays out of the earned/spent totals, so cycling
## bets cannot complete "earn X" tasks. The ledger still shows every line.
func _casino_pay(bet: int) -> bool:
	if not bet in Casino.BETS or not wallet.can_afford(bet):
		return false
	wallet.spend(bet, "casino", "", clock.day(), clock.minute_of_day())
	wallet.total_spent -= bet
	return true

## Won but not yet shown (reels still turning); casino_settle() pays it out.
var casino_pending: int = 0

func casino_settle() -> void:
	var v := casino_pending
	casino_pending = 0
	_casino_win(v)

func _casino_win(amount: int) -> void:
	if amount > 0:
		wallet.earn(amount, "casino", "", clock.day(), clock.minute_of_day())
		wallet.total_earned -= amount

func casino_slot(bet: int) -> Dictionary:
	casino_settle()
	if not _casino_pay(bet):
		return _err("err.no_money")
	var reels := Casino.spin(rng)
	var win := bet * Casino.slot_mult(reels)
	casino_pending = win
	return {"ok": true, "reels": reels, "win": win}

func casino_roulette(bet: int, kind: String, number: int = 0) -> Dictionary:
	if not kind in Casino.roulette_kinds() or number < 0 or number > 36:
		return _err("err.no_money")
	casino_settle()
	if not _casino_pay(bet):
		return _err("err.no_money")
	var n := rng.randi_range(0, 36)
	var win := bet * Casino.roulette_mult(kind, number, n)
	casino_pending = win
	return {"ok": true, "number": n, "win": win}

func casino_card_start(bet: int) -> Dictionary:
	if not card_game.is_empty():
		return _err("err.card_running")
	if not _casino_pay(bet):
		return _err("err.no_money")
	card_game = {"bet": bet, "cards": []}
	return {"ok": true}

## What the player takes home when stopping now (the stake before round 1).
func casino_card_value() -> int:
	if card_game.is_empty():
		return 0
	return int(int(card_game["bet"]) * float(Casino.CARD_MULT[(card_game["cards"] as Array).size()]))

func casino_card_guess(choice: String) -> Dictionary:
	if card_game.is_empty():
		return _err("err.no_card_game")
	var cards: Array = card_game["cards"]
	if not choice in Casino.CHOICES[cards.size()]:
		return _err("err.no_card_game")
	var card := Casino.draw(rng, cards)
	var hit := Casino.card_hit(cards, card, choice)
	cards.append(card)
	var out := {"ok": true, "card": card, "hit": hit, "cards": cards.duplicate(), "win": 0, "over": false}
	if not hit:
		card_game = {}
		out["over"] = true
	elif cards.size() == 4:
		out["win"] = casino_card_cash()
		out["over"] = true
	return out

## Stop and collect. Returns the payout (0 when no round is running).
func casino_card_cash() -> int:
	var v := casino_card_value()
	card_game = {}
	_casino_win(v)
	return v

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
# ---------------------------------------------------------------- furniture
func area_owned(area: String) -> bool:
	if not Layout.AREAS.has(area):
		return false
	var prop := String(Layout.AREAS[area]["property"])
	return prop == "" or properties.has(prop)

## Buy a piece of furniture and put it at (x, z) in `area`. Storage furniture
## (metal shelf) gets its own storage that workers can use too.
func buy_furniture(fid: String, area: String, x: float, z: float, yaw: float = 0.0, stored: bool = false) -> Dictionary:
	var fd: Dictionary = db.furniture.get(fid, {})
	if fd.is_empty():
		return _err("err.not_sold")
	if not area_owned(area):
		return _err("err.not_your_place")
	if stored:
		if not mail.take_stored(fid):
			return _err("err.sold_out")
	elif rank < int(fd.get("min_rank", 0)):
		return _err("err.rank_locked")
	elif not wallet.spend(int(fd["price"]), "furniture", fid, clock.day(), clock.minute_of_day()):
		return _err("err.no_money")
	var key := "f%d" % next_furn_id
	next_furn_id += 1
	furniture[key] = {"id": fid, "area": area, "x": x, "z": z, "yaw": yaw}
	if fd.has("storage"):
		var t := String(fd["storage"])
		storages[key] = {"type": t, "inv": Inventory.new(int(db.stations[t].get("slots", 16)), db)}
	if fd.has("station"):
		stations[key] = Station.new(key, String(fd["station"]), db)
		_connect_stations()
	furniture_changed.emit()
	return {"ok": true, "key": key}

## Sell back for half the price (full price when `undo`, i.e. right after
## buying). Storage furniture has to be empty.
func sell_furniture(key: String, undo: bool = false) -> Dictionary:
	if not furniture.has(key):
		return _err("err.deal_invalid")
	if storages.has(key) and not (storages[key]["inv"] as Inventory).is_empty():
		return _err("err.storage_not_empty")
	var st: Station = stations.get(key)
	if st != null and st.is_busy():
		return _err("err.station_busy")
	if st != null and not (st.input.is_empty() and st.output.is_empty()):
		return _err("err.storage_not_empty")
	if grow.has_seed(key):
		return _err("err.grow_has_seed")
	var fd: Dictionary = db.furniture.get(String(furniture[key]["id"]), {})
	if bool(fd.get("safe", false)) and safe_cash > 0:
		var f: Dictionary = furniture[key]
		furniture.erase(key)
		var other := has_safe()
		furniture[key] = f
		if not other:
			return _err("err.storage_not_empty")
	var back := int(fd.get("price", 0)) if undo else int(fd.get("price", 0)) / 2
	wallet.earn(back, "furniture", String(furniture[key]["id"]), clock.day(), clock.minute_of_day())
	storages.erase(key)
	for wid in staff:
		for f in ["storage", "from", "to"]:
			if String(staff[wid].get(f, "")) == key:
				staff[wid][f] = "room_shelf" if f == "storage" else ""
		if String(staff[wid].get("station", "")) == key:
			staff[wid]["station"] = ""
			staff[wid]["recipe"] = ""
	stations.erase(key)
	grow.plants.erase(key)
	furniture.erase(key)
	furniture_changed.emit()
	return {"ok": true, "refund": back}

## Lamps on and off, TV channels, sign texts: one small state per piece.
const TV_CHANNELS := 4
const SIGN_TEXTS := 6

func toggle_furniture(key: String) -> Dictionary:
	if not furniture.has(key):
		return _err("err.deal_invalid")
	var f: Dictionary = furniture[key]
	match String(db.furniture.get(String(f["id"]), {}).get("act", "")):
		"lamp":
			f["on"] = not bool(f.get("on", true))
		"tv":
			f["mode"] = posmod(int(f.get("mode", 1)) + 1, TV_CHANNELS)
		"sign":
			f["mode"] = posmod(int(f.get("mode", 0)) + 1, SIGN_TEXTS)
		_:
			return _err("err.not_usable")
	grow.forget_surroundings()
	return {"ok": true, "on": bool(f.get("on", true)), "mode": int(f.get("mode", 0))}

## Open sealed goods again: the content becomes loose, reusable packaging
## comes back. id -> [content, amount, packaging, "bag" | "jar"].
const UNPACK := {
	"lumen_vial": ["raw_lumen", 1, "vial", "jar"], "lumen_vial_branded": ["raw_lumen", 1, "vial", "jar"],
	"pulse_chip": ["raw_pulse", 1, "chip_case", "bag"], "vape_pen": ["vape_liquid", 1, "vape_pen_empty", "jar"],
	"thc_vape": ["haze_oil", 1, "vape_pen_empty", "jar"],
	"coke_brick": ["cocaine", 10, "", "bag"], "meth_brick": ["meth", 10, "", "bag"]}

func can_unpack(slot: int) -> bool:
	var st := player_inv.get_slot(slot)
	return st != null and UNPACK.has(st.id)

func unpack_item(slot: int, qty: int = 1) -> Dictionary:
	if not can_unpack(slot):
		return _err("err.deal_invalid")
	var st := player_inv.get_slot(slot)
	var u: Array = UNPACK[st.id]
	var n := clampi(qty, 1, st.qty)
	var q := st.quality
	var v := st.variant
	var id := st.id
	var before := player_inv.to_array().duplicate(true)
	player_inv.take_from_slot(slot, n)
	var left := player_inv.add(u[0], int(u[1]) * n, q, v)
	if String(u[2]) != "":
		left += player_inv.add(u[2], n)
	if left > 0:
		player_inv.load_array(before)
		return _err("err.inv_full")
	return {"ok": true, "id": id, "content": u[0], "qty": int(u[1]) * n}

## Put a piece back into the store room (it keeps its worth).
func store_furniture(key: String) -> Dictionary:
	if not furniture.has(key):
		return _err("err.deal_invalid")
	var fid := String(furniture[key]["id"])
	var before := wallet.to_dict().duplicate(true)
	var r := sell_furniture(key)
	if not r["ok"]:
		return r
	wallet.load_dict(before)
	mail.put_stored(fid)
	return {"ok": true, "id": fid}

## Scissors in your bag: clean cuts at every rolling table.
func scissors_bonus(uid: String) -> int:
	var st: Station = stations.get(uid)
	return 6 if st != null and st.kind() == "roller" and player_inv.count("scissors") > 0 else 0

## Grow lights standing in the same place help the beds along.
func grow_light_bonus(uid: String) -> int:
	var st: Station = stations.get(uid)
	if st == null or String(st.definition().get("kind", "")) != "bed":
		return 0
	var n := 0
	for k in furniture:
		if String(furniture[k]["area"]) == "barn" and bool(db.furniture.get(String(furniture[k]["id"]), {}).get("uv", false)):
			n += 1
	return mini(9, n * 3)

## Remember where something now stands (stations, storages, furniture).
func set_placement(key: String, x: float, z: float, yaw: float) -> void:
	if furniture.has(key):
		furniture[key]["x"] = x
		furniture[key]["z"] = z
		furniture[key]["yaw"] = yaw
		grow.forget_surroundings()
	else:
		placements[key] = {"x": x, "z": z, "yaw": yaw}

# ---------------------------------------------------------------- districts
func _init_rep() -> void:
	for dist in db.districts:
		if not rep.has(dist):
			rep[dist] = float(db.districts[dist].get("start_rep", 0))

func district_at(x: float, z: float = 0.0) -> String:
	for dist in db.districts:
		var dd: Dictionary = db.districts[dist]
		if x >= float(dd.get("x_min", -1e9)) and x < float(dd.get("x_max", 1e9)) and z >= float(dd.get("z_min", -1e9)) and z < float(dd.get("z_max", 1e9)):
			return dist
	return "lantern"

func district_of(cid: String) -> String:
	return String(customer_def(cid).get("district", "lantern"))

func rep_of(dist: String) -> float:
	return float(rep.get(dist, 0.0))

## 0 unknown, 1 known, 2 valued, 3 respected, 4 legend.
func rep_tier(dist: String) -> int:
	return clampi(int(rep_of(dist) / 20.0), 0, 4)

## Prices follow your standing in a district: 0.95 when unknown, 1.0 at
## "known" (20), up to 1.2 as a legend.
func rep_price_mult(dist: String) -> float:
	return 1.0 + (rep_of(dist) - 20.0) / 400.0

func rep_add(dist: String, amount: float) -> void:
	if not db.districts.has(dist):
		return
	var before := rep_tier(dist)
	rep[dist] = clampf(rep_of(dist) + amount, 0.0, 100.0)
	if rep_tier(dist) > before:
		send_message("mara", "msg.mara.rep_up", {"district": Loc.t(String(db.districts[dist]["name_key"])), "tier": Loc.t("rep.tier%d" % rep_tier(dist))})
	_apply_unlocks()
	rep_changed.emit(dist)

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
		"messages": messages, "quests": quests, "discovered": discovered,
		"orders": orders, "next_order_id": next_order_id,
		"xp": xp, "rank": rank, "debt": debt, "stats": stats, "flags": flags,
		"last_favor_day": last_favor_day, "properties": properties, "safe_cash": safe_cash, "mix_names": mix_names, "pills": pills, "pill_sold": pill_sold, "dealers": _dealers_to_dict(), "staff": staff, "vehicles": vehicles,
		"placements": placements, "furniture": furniture, "next_furn_id": next_furn_id, "rep": rep, "card_game": card_game, "casino_pending": casino_pending,
		"police": police.to_dict(), "street": street.to_dict(),
		"wardrobe": wardrobe.to_dict(), "fleet": fleet.to_dict(), "pawn": pawn.to_dict(), "combat": combat.to_dict(), "finds": finds.to_dict(),
		"market": market.to_dict(), "guns": guns.to_dict(), "night_market": night_market.to_dict(), "mail": mail.to_dict(),
		"vitals": vitals.to_dict(), "shisha": shisha.to_dict(), "grow": grow.to_dict(),
	}

func load_dict(d: Dictionary) -> void:
	seed_value = int(d.get("seed", 1337))
	rng.seed = seed_value
	weather = Weather.new(seed_value)
	if d.has("rng_state"):
		rng.state = String(d["rng_state"]).to_int()
	clock.total_minutes = int(d.get("time", 420))
	pills = Array(d.get("pills", []))
	pill_sold = Dictionary(d.get("pill_sold", {}))
	for p in pills:
		db.register_pill(String(p["id"]), String(p["name"]), not bool(p.get("retired", false)))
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
	if not storages.has("laundry_drop"):
		storages["laundry_drop"] = {"type": "drop_locker", "inv": Inventory.new(10, db)}
	customers = {}
	var cd: Dictionary = d.get("customers", {})
	for cid in db.customers:
		var c := CustomerState.new()
		c.id = cid
		c.trust = float(db.customers[cid].get("trust", 0.2))
		c.unlocked = not db.customers[cid].has("unlock") and not bool(db.customers[cid].get("sample", false))
		c.next_request_at = clock.total_minutes + 60
		if cd.has(cid):
			c.load_dict(cd[cid])
		customers[cid] = c
	deals = []
	for x in d.get("deals", []):
		deals.append(Deal.from_dict(x))
	next_deal_id = int(d.get("next_deal_id", 1))
	messages = Array(d.get("messages", []))
	quests = Dictionary(d.get("quests", {"main": 0, "side_done": []}))
	quests["main"] = int(quests.get("main", 0))
	quests["side_done"] = Array(quests.get("side_done", []))
	discovered = Dictionary(d.get("discovered", {}))
	orders = Array(d.get("orders", []))
	next_order_id = int(d.get("next_order_id", 1))
	xp = int(d.get("xp", 0))
	rank = int(d.get("rank", 0))
	debt = int(d.get("debt", 0))
	stats = Dictionary(d.get("stats", stats))
	for k in ["orders_received", "refunds"]:
		if not stats.has(k):
			stats[k] = 0
	flags = Dictionary(d.get("flags", {}))
	last_favor_day = int(d.get("last_favor_day", -10))
	properties = Dictionary(d.get("properties", {}))
	safe_cash = int(d.get("safe_cash", 0))
	mix_names = Dictionary(d.get("mix_names", {}))
	_dealers_from_dict(Dictionary(d.get("dealers", {})))
	staff = Dictionary(d.get("staff", {}))
	for wid in staff:
		for f in ["role", "from", "to", "at"]:
			if not staff[wid].has(f):
				staff[wid][f] = "produce" if f == "role" else ""
	placements = Dictionary(d.get("placements", {}))
	furniture = Dictionary(d.get("furniture", {}))
	next_furn_id = int(d.get("next_furn_id", 1))
	rep = Dictionary(d.get("rep", {}))
	# a card round cut off by saving is paid out at its current value
	card_game = Dictionary(d.get("card_game", {}))
	casino_card_cash()
	casino_pending = int(d.get("casino_pending", 0))
	casino_settle()
	_init_rep()
	vehicles = Dictionary(d.get("vehicles", {}))
	police.load_dict(Dictionary(d.get("police", {})))
	street.load_dict(Dictionary(d.get("street", {})))
	wardrobe.load_dict(Dictionary(d.get("wardrobe", {})))
	fleet.load_dict(Dictionary(d.get("fleet", {})))
	pawn.load_dict(Dictionary(d.get("pawn", {})))
	combat.load_dict(Dictionary(d.get("combat", {})))
	finds.load_dict(Dictionary(d.get("finds", {})))
	market.load_dict(Dictionary(d.get("market", {})))
	guns.load_dict(Dictionary(d.get("guns", {})))
	night_market.load_dict(Dictionary(d.get("night_market", {})))
	mail.load_dict(Dictionary(d.get("mail", {})))
	vitals.load_dict(Dictionary(d.get("vitals", {})))
	shisha.load_dict(Dictionary(d.get("shisha", {})))
	grow.load_dict(Dictionary(d.get("grow", {})))
