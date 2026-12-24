class_name GrowPanel
extends ModalPanel
## One plant: picture, what it has, what it needs, and buttons for every step.

var key := ""
var view: Preview3D
var show: Node3D
var left: VBoxContainer
var right: VBoxContainer
var _drawn := ""

const JOBS := [
	["soil", ["soil_xl", "soil_long", "soil"]], ["seed", []],
	["water", ["watering_can", "spray_bottle"]], ["boost", ["fertilizer", "pgr", "speed_grow"]]]

func setup(p_key: String) -> void:
	key = p_key
	var s := Game.session
	build_frame(Loc.t(String(s.grow.def(key)["name_key"])), Vector2(1080, 620))
	var row := UIKit.hbox(body, 26)
	left = UIKit.vbox(row, 8)
	view = Preview3D.new(Vector2(430, 500), Vector3(0, 1.45, 3.7), Vector3(0, 0.95, 0), 36.0)
	view.auto_turn = 0.0
	left.add_child(view)
	view.stage.rotation.y = PI + 0.3
	var fid := String(s.furniture[key]["id"])
	var m := FurnitureModels.build(view.stage, fid)
	var crop := m.get_node_or_null("Crop") as Node3D
	if crop != null:
		crop.visible = false
	show = m.get_node("Show")
	right = UIKit.vbox(row, 7)
	right.custom_minimum_size.x = 580
	s.grow.changed.connect(_on_changed)
	refresh()

func _on_changed(k: String) -> void:
	if k == key:
		refresh()

func _bar(title: String, v: float, col: Color, text: String) -> void:
	var r := UIKit.hbox(right, 10)
	UIKit.label(r, title, 16, UIKit.DIM).custom_minimum_size.x = 110
	MeterBar.make(r, v, col, 260)
	UIKit.label(r, text, 16)

func refresh() -> void:
	var s := Game.session
	if right == null or not s.furniture.has(key):
		return
	var g := s.grow
	var p := g.plant(key)
	var mark := "%s|%s|%d|%d" % [p.get("soil", ""), p.get("seed", ""), int(float(p.get("growth", 0.0)) * 10.0), int(float(p.get("water", 0.0)) * 5.0)]
	if mark != _drawn:
		_drawn = mark
		HomeItems.draw_plant(show, p, String(s.furniture[key]["id"]))
	UIKit.clear(right)
	var c := g.care(key)
	var soil := String(p.get("soil", ""))
	var seeded := g.has_seed(key)
	UIKit.label(right, Loc.t("grow.no_soil") if soil == "" else Loc.t("grow.soil", {"name": s.db.item_name(soil), "n": int(p["uses"])}), 18, UIKit.TEXT if soil != "" else UIKit.ACCENT2, 560)
	if seeded:
		var gr := float(p["growth"])
		UIKit.label(right, s.db.item_name(String(g.seed_def(String(p["seed"]))["out"])), 24, UIKit.ACCENT)
		_bar(Loc.t("grow.growth"), gr, Color("6fc95a"), Loc.t("grow.ready") if gr >= 1.0 else Loc.t("grow.left", {"p": int(gr * 100.0), "t": _time(g.minutes_left(key))}))
	if soil != "":
		var w := float(p["water"])
		_bar(Loc.t("grow.water"), w, Color("4aa8f0"), "%d %%" % int(w * 100.0) + ("  " + Loc.t("grow.dry") if w <= 0.0 else ""))
	if seeded:
		UIKit.label(right, Loc.t("grow.expect", {"n": g.yield_of(key), "q": g.quality_of(key)}), 17, UIKit.TEXT, 560)
	var help: Array = [Loc.t("grow.lamp", {"name": Loc.t(String(s.db.furniture[c["lamp"]]["name_key"]))}) if String(c["lamp"]) != "" else Loc.t("grow.no_lamp")]
	if c["ac"]:
		help.append(Loc.t("grow.ac"))
	if c["water"]:
		help.append(Loc.t("grow.sprinkler"))
	if not (c["pourers"] as Array).is_empty():
		help.append(Loc.t("grow.pourer"))
	if bool(p.get("fert", false)):
		help.append(s.db.item_name("fertilizer"))
	if bool(p.get("pgr", false)):
		help.append(s.db.item_name("pgr"))
	UIKit.label(right, " · ".join(help) + "   " + Loc.t("grow.speed", {"n": roundi(float(c["speed"]) * 100.0)}), 15, UIKit.DIM, 560)
	right.add_child(HSeparator.new())
	for j in JOBS:
		var job := String(j[0])
		var ids: Array = j[1]
		if job == "seed":
			ids = s.db.items.keys().filter(func(id: String) -> bool: return (s.db.items[id] as Dictionary).has("seed") and s.player_inv.count(id) > 0)
		if (job == "soil" and soil != "") or (job == "seed" and (soil == "" or seeded)) or (job == "water" and soil == "") or (job == "boost" and (not seeded or g.is_ripe(key))):
			continue
		UIKit.label(right, Loc.t("grow.do_" + job), 16, UIKit.ACCENT2)
		var fl := HFlowContainer.new()
		fl.custom_minimum_size.x = 560
		right.add_child(fl)
		var any := false
		for id: String in ids:
			var n := s.player_inv.count(id)
			if n <= 0:
				continue
			any = true
			var h := UIKit.hbox(fl, 2)
			ItemIcon.make(h, id, 42)
			UIKit.button(h, s.db.item_name(id) + (" ×%d" % n if n > 1 else ""), func() -> void:
				root_ui.world.placement.homes.work(key, id)
				refresh())
		if not any:
			UIKit.label(fl, Loc.t("grow.miss_" + job), 14, UIKit.DIM, 550)
	var acts := UIKit.hbox(right, 10)
	if g.is_ripe(key):
		UIKit.button(acts, Loc.t("grow.harvest"), func() -> void:
			root_ui.world.placement.homes.harvest(key)
			refresh(), 200)
	if seeded:
		UIKit.button(acts, Loc.t("grow.clear"), func() -> void:
			g.clear(key)
			refresh(), 160)
	UIKit.focus_first(right)

static func _time(m: int) -> String:
	return "%d h %02d min" % [m / 60, m % 60]
