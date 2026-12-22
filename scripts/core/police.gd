class_name Police
extends RefCounted
## Wanted level of the Curfew Wardens (the city police): 0 to 6 badges.
## Heat comes from deals (much more when an officer or a snitch sees it),
## and cools down over time while no officer can see you, faster when you
## hide at home or in the workshop. Getting caught costs your products on
## you and a fine, never the save. The world feeds `seen` and `hidden`.

signal changed(level: int)
signal busted(result: Dictionary)

var s: GameSession
var heat: float = 0.0
var seen: bool = false
var hidden: bool = false
var busts: int = 0
var guns_found: int = 0       # guns taken in the running arrest
## Released people get a pass: until this minute curfew does not apply.
var pass_until: int = 0
var _last_level: int = 0

func _init(p_session: GameSession) -> void:
	s = p_session

func cfg() -> Dictionary:
	return s.db.police

func level() -> int:
	var lv := 0
	for th in cfg().get("thresholds", []):
		if heat >= float(th):
			lv += 1
	return lv

func threshold(stars: int) -> float:
	if stars <= 0:
		return 0.0
	var th: Array = cfg().get("thresholds", [])
	return float(th[mini(stars, th.size()) - 1])

func add_heat(amount: float) -> void:
	heat = clampf(heat + amount, 0.0, float(cfg().get("max_heat", 400)))
	_emit_if_changed()

## Lose the trail (new clothes): keep only a part of the heat.
func cool(factor: float) -> void:
	heat *= factor
	_emit_if_changed()

## Raise heat so the level is at least `stars`.
func at_least(stars: int) -> void:
	if level() < stars:
		heat = threshold(stars) + 1.0
		_emit_if_changed()

## A sale happened. witness: "" (nobody), "civil" (passers-by) or "police".
func on_sale(units: int, witness: String = "", mult: float = 1.0) -> void:
	var c := cfg()
	var h := (float(c.get("deal_heat", 3.0)) + float(c.get("deal_heat_per_unit", 0.5)) * units) * mult
	if s.wardrobe.masked():
		h *= 0.85   # hard to describe afterwards
	if witness != "":
		h *= float(c.get("witness_mult", 3.0))
	add_heat(h)
	if witness == "police":
		at_least(int(c.get("police_witness_min_stars", 2)))

## Someone called the Wardens on you.
func report() -> void:
	add_heat(float(cfg().get("report_heat", 20.0)))
	s.toast.emit(Loc.t("toast.reported"))

## One game minute. Heat only cools while no officer sees you.
func minute() -> void:
	if seen and not hidden and curfew_active():
		# out after curfew in front of a Warden: heat builds up
		add_heat(float(cfg().get("curfew_heat_per_min", 0.5)))
		return
	if heat <= 0.0 or seen:
		return
	var d := float(cfg().get("decay_per_min", 0.06))
	if hidden:
		d *= float(cfg().get("decay_hidden_mult", 5.0))
	# high levels cool faster in absolute terms, so 6 badges isn't a day-long wait
	d *= 1.0 + float(level()) * 0.5
	heat = maxf(0.0, heat - d)
	_emit_if_changed()

## Curfew hours from data (default 21:00 to 05:00).
func curfew_active() -> bool:
	if s.clock.total_minutes < pass_until:
		return false
	var cf: Array = cfg().get("curfew", [21, 5])
	return GameClock.hour_in_range(s.clock.hour(), int(cf[0]), int(cf[1]))

func shop_refuses() -> bool:
	return level() >= int(cfg().get("shop_refuse_from", 3))

func deals_blocked() -> bool:
	return level() >= int(cfg().get("deals_blocked_from", 5))

func officers_wanted() -> int:
	var arr: Array = cfg().get("officers", [1])
	return int(arr[mini(level(), arr.size() - 1)])

func chase_speed() -> float:
	var arr: Array = cfg().get("chase_speed", [1.5])
	return float(arr[mini(level(), arr.size() - 1)])

## Caught: products and intermediates on you are taken, plus a fine per
## badge (only what you have, no debt). From 4 badges the trunk is
## searched too. Heat resets.
func bust(force_trunk: bool = false) -> Dictionary:
	var stars := level()
	guns_found = 0
	var taken := _confiscate(s.player_inv)
	if (force_trunk or stars >= int(cfg().get("trunk_search_from", 4))) and s.storages.has("car_trunk"):
		taken += _confiscate(s.storages["car_trunk"]["inv"])
	if (force_trunk or stars >= int(cfg().get("trunk_search_from", 4))) and s.fleet.active_trunk() != null:
		taken += _confiscate(s.fleet.active_trunk())
	var fine := int(cfg().get("fine_per_star", 60)) * maxi(1, stars) + GUN_FINE * guns_found
	if guns_found > 0:
		s.guns.revoke()
	var paid := mini(fine, s.wallet.cash + s.wallet.bank)
	if paid > 0:
		s.wallet.spend_any(paid, "fines", "wardens", s.clock.day(), s.clock.minute_of_day())
	heat = 0.0
	busts += 1
	pass_until = s.clock.total_minutes + int(cfg().get("release_pass_min", 60))
	var r := {"ok": true, "stars": stars, "taken": taken, "fine": paid}
	s.send_message("wardens", "msg.wardens.bust", {"taken": taken, "fine": paid})
	_emit_if_changed()
	busted.emit(r)
	return r

## Settling at the precinct desk: only while the wanted level is low. Costs
## more than the arrest fine, but you keep your goods and your freedom.
func fine_amount() -> int:
	return int(float(cfg().get("fine_per_star", 60)) * float(cfg().get("desk_fine_mult", 1.5)) * level())

func can_pay_fine() -> bool:
	return level() > 0 and level() <= int(cfg().get("desk_fine_max", 2))

func pay_fine() -> Dictionary:
	var fine := fine_amount()
	if level() == 0:
		return {"ok": false, "error": "say.desk_clean", "fine": 0}
	if not can_pay_fine():
		return {"ok": false, "error": "say.desk_arrest", "fine": fine}
	if s.wallet.cash + s.wallet.bank < fine:
		return {"ok": false, "error": "say.desk_no_money", "fine": fine}
	s.wallet.spend_any(fine, "fines", "wardens", s.clock.day(), s.clock.minute_of_day())
	heat = 0.0
	_emit_if_changed()
	return {"ok": true, "fine": fine}

## Checkpoint: is there anything illegal on you or in the trunk?
func contraband_count() -> int:
	var n := _illegal(s.player_inv)
	if s.storages.has("car_trunk"):
		n += _illegal(s.storages["car_trunk"]["inv"])
	if s.fleet.active_trunk() != null:
		n += _illegal(s.fleet.active_trunk())
	return n

## A checkpoint searches the car. Anything found: busted, trunk included.
func search_vehicle() -> Dictionary:
	if contraband_count() <= 0:
		return {"ok": true, "found": false}
	at_least(1)
	var r := bust(true)
	r["found"] = true
	return r

## Checkpoints run in the evening and whenever you're wanted.
func checkpoint_active() -> bool:
	var h: Array = cfg().get("checkpoint_hours", [18, 2])
	return GameClock.hour_in_range(s.clock.hour(), int(h[0]), int(h[1])) or level() >= 2

const GUN_FINE := 150

## Products and guns without papers; cigarettes and tools are fine.
func is_contraband(id: String) -> bool:
	if s.db.is_legal(id):
		return false
	return String(s.db.item(id).get("category", "")) in ["product", "intermediate"] or s.guns.contraband(id)

## With one or two badges the Wardens only pat you down (BodySearch).
func only_search() -> bool:
	return level() >= 1 and level() <= int(cfg().get("search_max", 2))

## Nothing found: they apologise, your file is closed.
func search_clean() -> void:
	heat = 0.0
	pass_until = s.clock.total_minutes + int(cfg().get("release_pass_min", 60))
	s.add_xp(5)
	_emit_if_changed()

func _illegal(inv: Inventory) -> int:
	var n := 0
	for i in inv.size():
		var st := inv.get_slot(i)
		if st != null and is_contraband(st.id):
			n += st.qty
	return n

func _confiscate(inv: Inventory) -> int:
	var n := 0
	for i in inv.size():
		var st := inv.get_slot(i)
		if st == null:
			continue
		if is_contraband(st.id):
			if s.guns.contraband(st.id):
				guns_found += st.qty
				s.guns.loaded.erase(st.id)
			n += st.qty
			inv.take_from_slot(i)
	return n

func _emit_if_changed() -> void:
	var lv := level()
	if lv != _last_level:
		_last_level = lv
		changed.emit(lv)

func to_dict() -> Dictionary:
	return {"heat": heat, "busts": busts, "pass": pass_until}

func load_dict(d: Dictionary) -> void:
	heat = float(d.get("heat", 0.0))
	busts = int(d.get("busts", 0))
	pass_until = int(d.get("pass", 0))
	_last_level = level()
