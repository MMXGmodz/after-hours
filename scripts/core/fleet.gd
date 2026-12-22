class_name Fleet
extends RefCounted
## Cars and trucks from Vesper Autos (data/cars.json): bought outright or
## leased. A lease costs a deposit, then a rate every morning. One missed
## rate is a warning, the second in a row takes the vehicle back with its
## trunk. Every vehicle has its own trunk and its own parking place.

signal changed

const MAX := 6
const DEPOSIT := 0.1
const RATE := 0.035
## Share of the paid rates that counts toward buying the leased car.
const CREDIT := 0.6
const YARD := [[71.0, -75.0], [75.5, -75.0], [80.0, -75.0], [84.5, -75.0], [89.0, -75.0], [93.0, -75.0]]

var s: GameSession
var cars: Array = []             # {"id","model","color","pos","yaw","lease","paid","missed"}
var trunks: Dictionary = {}      # car id -> Inventory
var next_id := 1
## The car you drove last: Wardens search its trunk as well.
var active := 0

func _init(p_session: GameSession) -> void:
	s = p_session

func model(m: String) -> Dictionary:
	return s.db.cars.get(m, {})

func get_car(id: int) -> Dictionary:
	for c in cars:
		if int(c["id"]) == id:
			return c
	return {}

func price(m: String) -> int:
	return int(model(m).get("price", 0))

func deposit(m: String) -> int:
	return int(round(price(m) * DEPOSIT / 10.0)) * 10

func rate(m: String) -> int:
	return maxi(10, int(round(price(m) * RATE / 5.0)) * 5)

func _check(m: String) -> String:
	if model(m).is_empty():
		return "err.not_sold"
	if s.rank < int(model(m)["min_rank"]):
		return "err.rank_locked"
	if cars.size() >= MAX:
		return "err.fleet_full"
	return ""

func buy(m: String, color: int) -> Dictionary:
	return _take(m, color, price(m), false)

func lease(m: String, color: int) -> Dictionary:
	return _take(m, color, deposit(m), true)

func _take(m: String, color: int, cost: int, leased: bool) -> Dictionary:
	var e := _check(m)
	if e != "":
		return s._err(e)
	if not s.wallet.spend_any(cost, "vehicles", m, s.clock.day(), s.clock.minute_of_day()):
		return s._err("err.no_money")
	var spot := _free_spot()
	var c := {"id": next_id, "model": m, "color": color, "pos": spot, "yaw": PI, "lease": leased, "paid": 0, "missed": 0}
	next_id += 1
	cars.append(c)
	trunks[int(c["id"])] = Inventory.new(int(model(m)["trunk_slots"]), s.db)
	s.send_message("autos", "msg.autos.welcome", {"car": String(model(m)["name"])})
	changed.emit()
	s._check_quests()
	return {"ok": true, "cost": cost, "id": c["id"]}

func _free_spot() -> Array:
	for p in YARD:
		var free := true
		for c in cars:
			if Vector2(c["pos"][0], c["pos"][1]).distance_to(Vector2(p[0], p[1])) < 3.5:
				free = false
		if free:
			return p.duplicate()
	return YARD[0].duplicate()

func buyout_price(id: int) -> int:
	var c := get_car(id)
	return maxi(0, int(price(c["model"]) - deposit(c["model"]) - float(c["paid"]) * CREDIT))

func buy_out(id: int) -> Dictionary:
	var c := get_car(id)
	if c.is_empty() or not bool(c["lease"]):
		return s._err("err.not_sold")
	var cost := buyout_price(id)
	if not s.wallet.spend_any(cost, "vehicles", String(c["model"]), s.clock.day(), s.clock.minute_of_day()):
		return s._err("err.no_money")
	c["lease"] = false
	c["missed"] = 0
	changed.emit()
	return {"ok": true, "cost": cost}

## Hand a leased car back for free, or sell your own for 55 %.
func give_back(id: int) -> Dictionary:
	var c := get_car(id)
	if c.is_empty():
		return s._err("err.not_sold")
	if not (trunks[id] as Inventory).is_empty():
		return s._err("err.trunk_full")
	var got := 0
	if not bool(c["lease"]):
		got = resale(id)
		s.wallet.earn(got, "vehicles", String(c["model"]), s.clock.day(), s.clock.minute_of_day())
	_remove(id)
	return {"ok": true, "got": got}

func resale(id: int) -> int:
	return int(price(get_car(id)["model"]) * 0.55)

func _remove(id: int) -> void:
	cars.erase(get_car(id))
	trunks.erase(id)
	if active == id:
		active = 0
	changed.emit()

## Every morning at 7: collect rates, warn once, then repossess.
func morning() -> void:
	for c in cars.duplicate():
		if not bool(c["lease"]):
			continue
		var id := int(c["id"])
		var r := rate(c["model"])
		var due := r * (1 + int(c["missed"]))
		if s.wallet.spend_any(due, "leasing", String(c["model"]), s.clock.day(), s.clock.minute_of_day()):
			c["paid"] = int(c["paid"]) + due
			c["missed"] = 0
		elif int(c["missed"]) == 0:
			c["missed"] = 1
			s.send_message("autos", "msg.autos.missed", {"car": String(model(c["model"])["name"]), "rate": r})
		else:
			s.send_message("autos", "msg.autos.repo", {"car": String(model(c["model"])["name"])})
			_remove(id)

func park(id: int, x: float, z: float, yaw: float) -> void:
	var c := get_car(id)
	if not c.is_empty():
		c["pos"] = [x, z]
		c["yaw"] = yaw

func active_trunk() -> Inventory:
	return trunks.get(active)

func to_dict() -> Dictionary:
	var tr := {}
	for id in trunks:
		tr[str(id)] = (trunks[id] as Inventory).to_array()
	return {"cars": cars, "trunks": tr, "next": next_id, "active": active}

func load_dict(d: Dictionary) -> void:
	cars = []
	trunks = {}
	next_id = int(d.get("next", 1))
	active = int(d.get("active", 0))
	var tr: Dictionary = d.get("trunks", {})
	for c in d.get("cars", []):
		if not s.db.cars.has(c["model"]):
			continue
		for k in ["id", "color", "paid", "missed"]:
			c[k] = int(c[k])
		cars.append(c)
		var inv := Inventory.new(int(model(c["model"])["trunk_slots"]), s.db)
		inv.load_array(Array(tr.get(str(c["id"]), [])))
		trunks[c["id"]] = inv
	changed.emit()
