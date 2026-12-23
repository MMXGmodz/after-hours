class_name Street
extends RefCounted
## Street life: groups of people you can sell to on the spot (business
## people, the Static Choir gang, bikers, hippies) and parties with crowds.
## Uses its own RNG so the deal economy stays reproducible.

var s: GameSession
var rng := RandomNumberGenerator.new()
var walkup_sales: int = 0
var gang_warned: bool = false

func _init(p_session: GameSession) -> void:
	s = p_session
	rng.seed = s.seed_value * 31 + 7

func group(gid: String) -> Dictionary:
	return s.db.groups.get(gid, {})

func group_out(gid: String) -> bool:
	var h: Array = group(gid).get("hours", [0, 24])
	return GameClock.hour_in_range(s.clock.hour(), int(h[0]), int(h[1]))

# ------------------------------------------------------------------ parties
## Party ids running right now (a night party belongs to the evening it
## started: Saturday 22:00 to Sunday 04:00 is Saturday's club night).
func active_parties() -> Array:
	var out: Array = []
	var h := s.clock.hour()
	var wd := s.clock.weekday()
	for pid in s.db.parties:
		var p: Dictionary = s.db.parties[pid]
		var days := _days(p)
		var st := int(p["start"])
		var en := int(p["end"])
		if en > st:
			if wd in days and h >= st and h < en:
				out.append(pid)
		else:
			if (wd in days and h >= st) or (((wd + 6) % 7) in days and h < en):
				out.append(pid)
	return out

## JSON numbers are floats; weekday() is an int.
func _days(p: Dictionary) -> Array:
	var out: Array = []
	for d in p.get("weekdays", []):
		out.append(int(d))
	return out

## Parties that start later today (for the morning message).
func parties_today() -> Array:
	var out: Array = []
	for pid in s.db.parties:
		if s.clock.weekday() in _days(s.db.parties[pid]):
			out.append(pid)
	return out

func morning() -> void:
	for pid in parties_today():
		var p: Dictionary = s.db.parties[pid]
		s.send_message("mara", "msg.mara.party", {"party": Loc.t(String(p["name_key"])), "time": "%02d:00" % int(p["start"]), "spot": Loc.t("spot." + String(p["place"]))})

# ------------------------------------------------------------------ selling
## Offer what lies in `offer` (a small inventory, up to 4 slots) to a member
## of a group at an asking price. fair_price() is what they think it's
## worth; offer_chance() is the shown success chance (0..1).

## Units in the offer this group would not buy (wrong product).
func unwanted_units(gid: String, offer: Inventory) -> int:
	var buys: Array = group(gid).get("buys", [])
	var n := 0
	for i in offer.size():
		var st := offer.get_slot(i)
		if st != null and not s.db.matches(st.id, buys):
			n += st.qty
	return n

func fair_price(gid: String, offer: Inventory, party: String = "") -> int:
	var total := 0
	for i in offer.size():
		var st := offer.get_slot(i)
		if st != null:
			total += unit_price(gid, st.id, st.quality, st.variant, party) * st.qty
	return total

func offer_chance(gid: String, offer: Inventory, price: int, party: String = "") -> float:
	var g := group(gid)
	if g.is_empty() or offer.is_empty() or unwanted_units(gid, offer) > 0:
		return 0.0
	var fair := fair_price(gid, offer, party)
	if fair <= 0:
		return 0.0
	var pd: Dictionary = s.db.parties.get(party, {})
	var base := float(g.get("accept", 0.5)) + float(pd.get("accept_bonus", 0.0)) + 0.25
	var q_sum := 0.0
	var units := 0
	var flavored := false
	for i in offer.size():
		var st := offer.get_slot(i)
		if st == null:
			continue
		q_sum += float(st.quality) * st.qty
		units += st.qty
		for tag in Effects.tags(st.variant):
			if tag in s.db.flavor_tags():
				flavored = true
	base += (q_sum / float(units) - 50.0) / 200.0
	if flavored and bool(g.get("likes_flavor", false)):
		base += 0.15
	# bigger offers make people a bit more careful
	base -= maxf(0.0, float(units - 3)) * 0.03
	base += s.wardrobe.charm() + s.vitals.charm()
	var ratio := float(price) / float(fair)
	return clampf(base - (ratio - 1.0) * 1.4, 0.0, 1.0)

## ctx: {"party": id or "", "witness": "" / "civil" / "police",
##       "in_turf": bool (inside the gang's corner, not selling to them)}
## On success the offer is emptied and paid; on refusal it stays as it is.
func walkup_offer(gid: String, offer: Inventory, price: int, ctx: Dictionary = {}) -> Dictionary:
	if group(gid).is_empty():
		return s._err("err.deal_invalid")
	if s.police.deals_blocked():
		return s._err("err.too_hot")
	if offer.is_empty():
		return s._err("err.walkup_empty")
	if unwanted_units(gid, offer) > 0:
		return s._err("err.walkup_not_interested")
	var party := String(ctx.get("party", ""))
	var chance := offer_chance(gid, offer, price, party)
	if rng.randf() >= chance:
		if rng.randf() < float(group(gid).get("report_chance", 0.0)):
			s.police.report()
		return {"ok": false, "err": "err.walkup_refused", "chance": chance}
	var units := offer.total_items()
	var illegal := 0
	s.count_pills(offer)
	for i in offer.size():
		var st := offer.get_slot(i)
		if st != null and not s.db.is_legal(st.id):
			illegal += st.qty
	offer.clear()
	var cut := 0
	if bool(ctx.get("in_turf", false)) and gid != "gang":
		if not gang_warned:
			gang_warned = true
			s.send_message("mara", "msg.mara.gang_warning")
		else:
			cut = int(round(price * float(group("gang").get("turf_cut", 0.25))))
	s.wallet.earn(price - cut, "sales", "walkup_" + gid, s.clock.day(), s.clock.minute_of_day())
	if cut > 0:
		s.toast.emit(Loc.t("toast.gang_cut", {"cut": cut}))
	var pd: Dictionary = s.db.parties.get(party, {})
	if illegal > 0:
		s.police.on_sale(illegal, String(ctx.get("witness", "")), float(pd.get("heat_mult", 1.0)))
	walkup_sales += 1
	s.stats["sold_units"] = int(s.stats["sold_units"]) + units
	s.add_xp(2 + units * 2)
	s._check_quests()
	return {"ok": true, "price": price - cut, "cut": cut, "chance": chance}

func unit_price(gid: String, item_id: String, quality: int, variant: String, party: String = "") -> int:
	var it := s.db.item(item_id)
	var base := float(it.get("base_value", 10)) * float(it.get("deal_mult", 1.0))
	var q := 0.6 + float(quality) / 100.0
	var p := base * q * float(group(gid).get("price_mult", 1.0)) * Effects.value_mult(s.db, variant)
	p *= float(s.db.parties.get(party, {}).get("price_mult", 1.0))
	p *= s.pill_fame(item_id)
	return maxi(1, int(round(p)))

func to_dict() -> Dictionary:
	return {"walkup": walkup_sales, "gang_warned": gang_warned, "rng": rng.state}

func load_dict(d: Dictionary) -> void:
	walkup_sales = int(d.get("walkup", 0))
	gang_warned = bool(d.get("gang_warned", false))
	if d.has("rng"):
		rng.state = int(d["rng"])
