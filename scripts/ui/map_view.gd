class_name MapView
extends Control
## Top-down phone map of Port Vesper in a clean atlas look: sea, green land,
## grey roads and plazas, dark building footprints, and round icons for shops,
## the ATM, the warden checkpoint, properties, dealers and meeting points.
## Icons are drawn from primitives (no image assets).

const SEA := Color("33404d")
const LAND := Color("4a5c3b")
const PARK := Color("587148")
const TREE := Color("3d5230")
const LOT := Color("8b8d8f")
const ROAD := Color("474747")
const BUILDING := Color("3a3a3c")
const BUILDING_EDGE := Color("2c2c2e")
const DIRT := Color("6b5a47")
const WOOD := Color("5e4636")
const RIM := Color("2a2a2c")
const LABEL := Color(0.92, 0.92, 0.9)

const PATH := Color("9a876a")
const SAND := Color("a8976c")
const LOT_COL := {"downtown": Color("4a3f43"), "row": Color("57433b"), "industrial": Color("43474c"), "house": Color("6e5b49"), "villa": Color("7a6a58")}

var world: Node
var plan: CityPlan
## Pixels per metre and the world point in the middle of the view.
var zoom := 4.0
var centre := Vector2.ZERO
var follow := true
var _drag := false
var _base: Control
var _bounds := Rect2()

func _init() -> void:
	custom_minimum_size = Vector2(920, 440)
	clip_contents = true
	plan = CityPlan.shared()
	var first := true
	for id in plan.lands:
		for p in plan.lands[id]:
			if first:
				_bounds = Rect2(p, Vector2.ZERO)
				first = false
			_bounds = _bounds.expand(p)
	_bounds = _bounds.grow(14)
	# the ground layer is only drawn again when the view moves
	_base = Control.new()
	_base.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_base.show_behind_parent = true
	_base.set_anchors_preset(Control.PRESET_FULL_RECT)
	_base.draw.connect(_draw_base)
	add_child(_base)
	resized.connect(_view_changed)

func _process(_d: float) -> void:
	if follow and world != null and world.player != null:
		var p := Vector2(world.player.global_position.x, world.player.global_position.z)
		if p.distance_to(centre) > 0.05:
			centre = p
			_view_changed()
	queue_redraw()

func min_zoom() -> float:
	return minf(size.x / _bounds.size.x, size.y / _bounds.size.y)

func _view_changed() -> void:
	zoom = clampf(zoom, min_zoom(), 14.0)
	var half := size / 2.0 / zoom
	for a in 2:
		var lo := _bounds.position[a] + half[a]
		var hi := _bounds.end[a] - half[a]
		centre[a] = clampf(centre[a], lo, hi) if lo < hi else _bounds.get_center()[a]
	_base.queue_redraw()
	queue_redraw()

func show_all() -> void:
	follow = false
	zoom = min_zoom()
	_view_changed()

func _gui_input(ev: InputEvent) -> void:
	if ev is InputEventMouseButton:
		var mb := ev as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			_drag = mb.pressed
			if mb.double_click:
				follow = true
			accept_event()
		elif mb.pressed and mb.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			var before := centre + (mb.position - size / 2.0) / zoom
			zoom = clampf(zoom * (1.2 if mb.button_index == MOUSE_BUTTON_WHEEL_UP else 1.0 / 1.2), min_zoom(), 14.0)
			if not follow:
				centre = before - (mb.position - size / 2.0) / zoom
			_view_changed()
			accept_event()
	elif ev is InputEventMouseMotion and _drag:
		follow = false
		centre -= (ev as InputEventMouseMotion).relative / zoom
		_view_changed()
		accept_event()

func _scale() -> float:
	return zoom

func _px(x: float, z: float) -> Vector2:
	return size / 2.0 + (Vector2(x, z) - centre) * zoom

func _to_px(p: Vector3) -> Vector2:
	return _px(p.x, p.z)

func _poly(p: PackedVector2Array, col: Color) -> void:
	var o := PackedVector2Array()
	for v in p:
		o.append(_px(v.x, v.y))
	_base.draw_colored_polygon(o, col)

func _line(p: PackedVector2Array, w: float, col: Color) -> void:
	var o := PackedVector2Array()
	for v in p:
		o.append(_px(v.x, v.y))
	_base.draw_polyline(o, col, w * zoom, true)
	for v in o:
		_base.draw_circle(v, w * zoom / 2.0, col)

func _rect(r: Rect2, col: Color) -> void:
	_base.draw_rect(Rect2(_px(r.position.x, r.position.y), r.size * zoom), col)

func _draw() -> void:
	if world == null or Game.session == null:
		return
	_draw_district_names()
	_draw_icons()
	_draw_live()
	_draw_legend()

# ------------------------------------------------------------------ ground
func _draw_base() -> void:
	if world == null or Game.session == null:
		return
	_base.draw_rect(Rect2(Vector2.ZERO, size), SEA)
	for id in plan.lands:
		var land: PackedVector2Array = plan.lands[id]
		_poly(land, LAND)
		var ring := land.duplicate()
		ring.append(land[0])
		_line(ring, 2.4, SAND)
	for k in plan.parks:
		_rect(k["rect"], PARK)
	for path in plan.paths:
		_line(path, 2.6, PATH)
	for r in plan.keep.slice(0, 1):
		_rect(r, LOT.darkened(0.25))
	for r in plan.roads:
		_line(plan.full_line(r, false), float(r["w"]) + 2.0 * float(r["sw"]), LOT)
	for r in plan.roads:
		_line(plan.full_line(r, false), float(r["w"]), ROAD)
	for r in world.map_rects:
		var kind := String(r[2]) if r.size() > 2 else "building"
		var rect: Rect2 = r[0]
		if kind == "road":
			_rect(rect, ROAD)
		elif kind == "lot":
			_rect(rect.grow(0.6), LOT)
	_rect(Rect2(24, 8, 20, 8.5), WOOD)
	if zoom > 2.0:
		var dash := Color(0.85, 0.8, 0.45, 0.7)
		for r in plan.roads:
			var pts := CityPlan.resample(r["pts"], 3.0)
			for i in range(0, pts.size() - 1, 2):
				_base.draw_line(_px(pts[i].x, pts[i].y), _px(pts[i + 1].x, pts[i + 1].y), dash, maxf(1.0, zoom * 0.18))
	var view := Rect2(centre - size / 2.0 / zoom, size / zoom).grow(4)
	for t in world.city.greenery.trees:
		var tp := Vector2(t.x, t.z) if t is Vector3 else t as Vector2
		if view.has_point(tp):
			_base.draw_circle(_px(tp.x, tp.y), 1.5 * zoom, TREE)
	for l in plan.lots:
		_poly((l as CityPlan.Lot).poly(0.25), BUILDING_EDGE)
		_poly((l as CityPlan.Lot).poly(-0.2), LOT_COL.get((l as CityPlan.Lot).style, BUILDING))
	_draw_buildings()
	if zoom > 2.6:
		_draw_road_names()

func _draw_road_names() -> void:
	var font := get_theme_default_font()
	for r in plan.roads:
		var pts: PackedVector2Array = r["pts"]
		var best := 0
		for i in pts.size() - 1:
			if pts[i].distance_to(pts[i + 1]) > pts[best].distance_to(pts[best + 1]):
				best = i
		var a := pts[best]
		var b := pts[best + 1]
		var ang := (b - a).angle()
		if absf(ang) > PI / 2.0 + 0.01:
			ang += PI
		var w := font.get_string_size(r["name"], HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x
		var n := maxi(1, int(a.distance_to(b) / 70.0))
		for k in n:
			_base.draw_set_transform(_px(a.lerp(b, (k + 0.5) / n).x, a.lerp(b, (k + 0.5) / n).y), ang)
			_base.draw_string_outline(font, Vector2(-w / 2.0, 4), r["name"], HORIZONTAL_ALIGNMENT_LEFT, -1, 12, 4, Color(0.15, 0.15, 0.16))
			_base.draw_string(font, Vector2(-w / 2.0, 4), r["name"], HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(0.95, 0.93, 0.8, 0.9))
	_base.draw_set_transform(Vector2.ZERO)

func _draw_buildings() -> void:
	for r in world.map_rects:
		var kind := String(r[2]) if r.size() > 2 else "building"
		if kind != "building":
			continue
		var rect: Rect2 = r[0]
		_rect(rect.grow(0.7), LOT)
	for r in world.map_rects:
		var kind := String(r[2]) if r.size() > 2 else "building"
		if kind != "building":
			continue
		var rect: Rect2 = r[0]
		_rect(rect, BUILDING_EDGE)
		_rect(rect.grow(-0.35), BUILDING)

func _draw_district_names() -> void:
	var font := get_theme_default_font()
	var c := Color(1, 1, 1, 0.28)
	for d in [["district.lantern", -8, -30], ["district.saltwick", 100, -36], ["district.beacon", -70, -100], ["district.cedar", -60, 76], ["city.heron", 218, -24]]:
		_center_text(font, Loc.t(d[0]).to_upper(), _px(d[1], d[2]), 22, c)

func _center_text(font: Font, t: String, p: Vector2, fs: int, col: Color) -> void:
	var w := font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var at := p - Vector2(w / 2.0, 0)
	draw_string_outline(font, at, t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 3, Color(0.1, 0.1, 0.12, col.a * 0.8))
	draw_string(font, at, t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)

# ------------------------------------------------------------------ icons
## Every fixed point of interest: [kind, world xz, label key or text, dim].
func pois() -> Array:
	var out: Array = []
	var s: GameSession = Game.session
	out.append(["shop", Vector2(World.SHOP.x, World.SHOP.z + 2.5), "spot.kessler", false])
	out.append(["shop", Vector2(SouthSide.FUEL.x, SouthSide.FUEL.z), "map.fuel", false])
	out.append(["shop", Vector2(World.DEALER.x, World.DEALER.z), "map.pier_motors", false])
	for a in World.ATMS:
		out.append(["atm", Vector2(a[0].x, a[0].z + (2.6 if a[0].z < 0.0 and a[1] == 0.0 else -2.6 if a[1] == PI else 0.0)), "map.atm", false])
	out.append(["casino", Vector2(CasinoBuilding.C.x, CasinoBuilding.C.z), "map.casino", false])
	out.append(["recycle", Vector2(SouthSide.RECYCLE.x + 2.5, SouthSide.FUEL.z + 3.0), "", false])
	out.append(["station", Vector2(PoliceStation.C.x, PoliceStation.C.z), "map.police_station", false])
	var cp: Array = Game.db.police.get("checkpoint", [-32, 0])
	out.append(["police", Vector2(float(cp[0]), float(cp[1])), "map.checkpoint", false])
	out.append(["home", Vector2(World.ROOM.x, World.ROOM.z), "map.home", false])
	out.append(["home", Vector2(Garage.CENTER.x, Garage.CENTER.z), "area.garage", not s.properties.has("garage")])
	out.append(["home", Vector2(Barn.CENTER.x, Barn.CENTER.z), "area.barn", not s.properties.has("barn")])
	for v in plan.venues:
		if bool(plan.venues[v].get("secret", false)) and not s.finds.known(v):
			continue
		var vr: Rect2 = plan.venues[v]["rect"]
		if Game.db.properties.has(v):
			out.append(["home", vr.get_center(), String(plan.venues[v]["name_key"]), not s.properties.has(v)])
			continue
		out.append([v, vr.get_center(), String(plan.venues[v]["name_key"]), false])
	for did in Game.db.dealers:
		var sp: Array = Game.db.dealers[did].get("spot", [0, 0])
		out.append(["dealer", Vector2(float(sp[0]), float(sp[1])), String(Game.db.dealers[did]["name"]).get_slice(" ", 0), not s.dealers.has(did)])
	return out

const SPOTS := {"laundry": "spot.laundry", "park": "spot.park", "club_door": "spot.club_door",
	"mural_wall": "spot.mural_wall", "pier": "spot.pier", "dock_market": "spot.dock_market",
	"crane_yard": "spot.crane_yard"}

func _draw_icons() -> void:
	var font := get_theme_default_font()
	var nav: NavGraph = world.nav
	# small named spots (meeting places)
	for pname in SPOTS:
		var p := _to_px(nav.place_pos(pname))
		draw_circle(p, 4.5, RIM)
		draw_circle(p, 3.0, LABEL)
		if zoom > 2.6:
			_center_text(font, Loc.t(SPOTS[pname]), p + Vector2(0, 15), 11, LABEL)
	for poi in pois():
		var p := _px(poi[1].x, poi[1].y)
		draw_icon(String(poi[0]), p, 8.0 if poi[0] == "atm" else 11.0, bool(poi[3]))
		# shops and properties get a name above the icon; the rest is in the legend
		var key := String(poi[2])
		if key != "" and String(poi[0]) in ["shop", "home", "casino", "station", "clothes", "pawn", "autos", "weed", "shisha"] and zoom > 1.8:
			_center_text(font, Loc.t(key), p + Vector2(0, -16), 11, LABEL if not poi[3] else LABEL.darkened(0.35))

## One round map icon; also used by the legend.
func draw_icon(kind: String, p: Vector2, r: float, dim: bool = false) -> void:
	draw_circle(p, r + 2.0, RIM)
	var a := 0.45 if dim else 1.0
	match kind:
		"shop":
			draw_circle(p, r, Color(0.93, 0.9, 0.82, a))
			var top := p.y - r * 0.55
			var w := r * 1.3
			for i in 4:
				var x0 := p.x - w / 2 + i * w / 4
				var col := Color(0.86, 0.22, 0.18, a) if i % 2 == 0 else Color(1, 1, 1, a)
				draw_rect(Rect2(x0, top, w / 4, r * 0.45), col)
			draw_rect(Rect2(p.x - w * 0.42, top + r * 0.45, w * 0.84, r * 0.75), Color(0.95, 0.55, 0.2, a))
			draw_rect(Rect2(p.x - r * 0.16, top + r * 0.7, r * 0.32, r * 0.5), Color(0.25, 0.2, 0.18, a))
		"atm":
			draw_circle(p, r, Color(0.18, 0.62, 0.36, a))
			draw_rect(Rect2(p.x - r * 0.6, p.y - r * 0.38, r * 1.2, r * 0.76), Color(0.75, 0.95, 0.7, a))
			var f := get_theme_default_font()
			var fs := int(r * 1.0)
			var tw := f.get_string_size("$", HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
			draw_string(f, p + Vector2(-tw / 2.0, r * 0.32), "$", HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(0.1, 0.4, 0.2, a))
		"police":
			draw_circle(p, r, Color(0.98, 0.78, 0.15, a))
			var pts := PackedVector2Array()
			for i in 10:
				var ang := -PI / 2 + i * PI / 5
				var rr := r * (0.62 if i % 2 == 0 else 0.27)
				pts.append(p + Vector2(cos(ang), sin(ang)) * rr)
			draw_colored_polygon(pts, Color(0.35, 0.25, 0.05, a))
		"station":
			draw_circle(p, r, Color(0.15, 0.32, 0.72, a))
			var sh := PackedVector2Array()
			for q in [Vector2(-0.5, -0.5), Vector2(0, -0.66), Vector2(0.5, -0.5), Vector2(0.48, 0.1), Vector2(0, 0.68), Vector2(-0.48, 0.1)]:
				sh.append(p + q * r)
			draw_colored_polygon(sh, Color(1, 1, 1, a))
			draw_circle(p + Vector2(0, -r * 0.05), r * 0.22, Color(0.98, 0.75, 0.2, a))
		"home":
			draw_circle(p, r, Color(0.2, 0.42, 0.75, a) if dim else Color(0.98, 0.72, 0.2))
			var base := p + Vector2(0, r * 0.15)
			draw_colored_polygon(PackedVector2Array([base + Vector2(-r * 0.7, 0), base + Vector2(0, -r * 0.7), base + Vector2(r * 0.7, 0)]), Color(0.75, 0.2, 0.15, a))
			draw_rect(Rect2(base.x - r * 0.45, base.y, r * 0.9, r * 0.55), Color(1, 0.95, 0.85, a))
			draw_rect(Rect2(base.x - r * 0.12, base.y + r * 0.18, r * 0.24, r * 0.37), Color(0.45, 0.3, 0.2, a))
		"dealer":
			draw_circle(p, r, Color(0.55, 0.3, 0.8, a))
			draw_circle(p + Vector2(0, -r * 0.25), r * 0.28, Color(1, 1, 1, a))
			draw_colored_polygon(PackedVector2Array([p + Vector2(-r * 0.5, r * 0.6), p + Vector2(0, r * 0.05), p + Vector2(r * 0.5, r * 0.6)]), Color(1, 1, 1, a))
		"recycle":
			draw_circle(p, r, Color(0.25, 0.55, 0.3, a))
			draw_arc(p, r * 0.5, 0.3, TAU - 0.6, 16, Color(1, 1, 1, a), maxf(1.5, r * 0.18))
			var tip := p + Vector2(cos(0.3), sin(0.3)) * r * 0.5
			draw_colored_polygon(PackedVector2Array([tip + Vector2(-r * 0.25, 0), tip + Vector2(r * 0.25, 0), tip + Vector2(0, -r * 0.3)]), Color(1, 1, 1, a))
		"casino":
			draw_circle(p, r, Color(0.75, 0.15, 0.4, a))
			draw_rect(Rect2(p - Vector2(r, r) * 0.52, Vector2(r, r) * 1.04), Color(1, 1, 1, a))
			for d in [Vector2(-0.27, -0.27), Vector2(0.27, 0.27), Vector2.ZERO, Vector2(0.27, -0.27), Vector2(-0.27, 0.27)]:
				draw_circle(p + d * r, r * 0.12, Color(0.6, 0.1, 0.3, a))
		"clothes":
			draw_circle(p, r, Color(0.2, 0.62, 0.68, a))
			var ts := PackedVector2Array()
			for q in [Vector2(-0.24, -0.5), Vector2(0, -0.34), Vector2(0.24, -0.5), Vector2(0.68, -0.2), Vector2(0.48, 0.08), Vector2(0.32, -0.02), Vector2(0.32, 0.56), Vector2(-0.32, 0.56), Vector2(-0.32, -0.02), Vector2(-0.48, 0.08), Vector2(-0.68, -0.2)]:
				ts.append(p + q * r)
			draw_colored_polygon(ts, Color(1, 1, 1, a))
		"pawn":
			draw_circle(p, r, Color(0.42, 0.24, 0.1, a))
			for q in [Vector2(-0.34, 0.2), Vector2(0.34, 0.2), Vector2(0, -0.3)]:
				draw_circle(p + q * r, r * 0.27, Color(1.0, 0.78, 0.25, a))
		"autos":
			draw_circle(p, r, Color(0.85, 0.32, 0.12, a))
			draw_rect(Rect2(p + Vector2(-0.66, -0.08) * r, Vector2(1.32, 0.38) * r), Color(1, 1, 1, a))
			draw_colored_polygon(PackedVector2Array([p + Vector2(-0.4, -0.06) * r, p + Vector2(-0.24, -0.42) * r, p + Vector2(0.2, -0.42) * r, p + Vector2(0.42, -0.06) * r]), Color(1, 1, 1, a))
			for q in [-0.36, 0.36]:
				draw_circle(p + Vector2(q, 0.32) * r, r * 0.17, Color(0.2, 0.1, 0.05, a))
		"weed":
			draw_circle(p, r, Color(0.2, 0.5, 0.22, a))
			for k in 5:
				var d := Vector2.UP.rotated((k - 2) * 0.62)
				var q := Vector2(-d.y, d.x)
				var l := r * (0.82 - 0.1 * absf(k - 2))
				var o := p + Vector2(0, 0.3) * r
				draw_colored_polygon(PackedVector2Array([o, o + d * l * 0.55 + q * r * 0.13, o + d * l, o + d * l * 0.55 - q * r * 0.13]), Color(0.75, 1.0, 0.6, a))
			draw_line(p + Vector2(0, 0.3) * r, p + Vector2(0, 0.66) * r, Color(0.75, 1.0, 0.6, a), 1.5)
		"shisha":
			draw_circle(p, r, Color(0.42, 0.2, 0.55, a))
			draw_circle(p + Vector2(0, 0.38) * r, r * 0.3, Color(0.5, 0.85, 1.0, a))
			draw_rect(Rect2(p + Vector2(-0.07, -0.42) * r, Vector2(0.14, 0.6) * r), Color(1.0, 0.85, 0.5, a))
			draw_rect(Rect2(p + Vector2(-0.24, -0.54) * r, Vector2(0.48, 0.16) * r), Color(1.0, 0.5, 0.2, a))
			draw_arc(p + Vector2(0.3, 0.05) * r, r * 0.3, -PI / 2, PI / 2, 10, Color(1, 1, 1, a), 1.5)
		"player":
			draw_circle(p, r, Color(0.2, 0.5, 1.0))
		_:
			draw_circle(p, r, Color(0.6, 0.6, 0.6, a))

# ------------------------------------------------------------------ live
func _draw_live() -> void:
	var font := get_theme_default_font()
	var nav: NavGraph = world.nav
	for x in Game.session.deals:
		if x.status == Deal.Status.ACCEPTED:
			var p := _to_px(nav.place_pos(x.spot))
			draw_arc(p, 14, 0, TAU, 28, UIKit.ACCENT2, 3)
			draw_string(font, p + Vector2(16, -8), "%s %s–%s" % [Game.session.contact_name(x.customer), Game.session._fmt_time(x.window_start), Game.session._fmt_time(x.window_end)], HORIZONTAL_ALIGNMENT_LEFT, -1, 13, UIKit.ACCENT2)
	for cid in world.npcs:
		var n: CustomerNPC = world.npcs[cid]
		if n.visible:
			var p := _to_px(n.global_position)
			draw_circle(p, 5, RIM)
			draw_circle(p, 3.5, n.color)
	var pl: Node3D = world.player
	var pp := _to_px(pl.global_position)
	var fwd := -pl.global_transform.basis.z
	var dir := Vector2(fwd.x, fwd.z).normalized()
	var side := Vector2(-dir.y, dir.x)
	draw_icon("player", pp, 9.0)
	draw_colored_polygon(PackedVector2Array([pp + dir * 6.5, pp - dir * 4 + side * 4.5, pp - dir * 4 - side * 4.5]), Color(1, 1, 1))

func _draw_legend() -> void:
	var font := get_theme_default_font()
	var items := [["shop", "map.legend_shop"], ["clothes", "map.clothes"], ["pawn", "map.pawn"], ["autos", "map.autos"], ["weed", "map.weed"], ["shisha", "map.shisha"], ["atm", "map.atm"], ["station", "map.police_station"], ["police", "map.checkpoint"],
		["home", "map.legend_property"], ["dealer", "map.legend_dealer"], ["casino", "map.legend_casino"], ["player", "map.legend_you"]]
	var x := 14.0
	var y := size.y - 15.0
	draw_rect(Rect2(4, size.y - 29, size.x - 8, 26), Color(0.1, 0.12, 0.15, 0.75))
	for it in items:
		draw_icon(String(it[0]), Vector2(x, y - 1), 7.0)
		var t := Loc.t(String(it[1]))
		draw_string(font, Vector2(x + 12, y + 4), t, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, LABEL)
		x += 23.0 + font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x
	draw_rect(Rect2(size.x - 262, 4, 258, 20), Color(0.1, 0.12, 0.15, 0.6))
	draw_string(font, Vector2(size.x - 256, 18), Loc.t("map.zoom_hint"), HORIZONTAL_ALIGNMENT_LEFT, -1, 12, LABEL)
