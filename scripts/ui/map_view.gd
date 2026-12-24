class_name MapView
extends Control
## Top-down phone map of Port Vesper in a clean atlas look: sea, green land,
## grey roads and plazas, dark building footprints, and round icons for shops,
## the ATM, the warden checkpoint, properties, dealers and meeting points.
## Icons are drawn from primitives (no image assets).

const X0 := -64.0
const X1 := 140.0
const Z0 := -30.0
const Z1 := 56.0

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

## Coastline of the town (world x, z), clockwise.
const COAST := [
	Vector2(-60, -21), Vector2(-46, -24), Vector2(-30, -22), Vector2(-12, -24), Vector2(6, -22),
	Vector2(24, -24.5), Vector2(42, -22.5), Vector2(56, -24), Vector2(74, -22), Vector2(92, -24.5),
	Vector2(108, -22), Vector2(124, -20), Vector2(135, -14), Vector2(137, 0), Vector2(135, 13),
	Vector2(124, 19), Vector2(112, 18), Vector2(104, 21),
	Vector2(92, 20), Vector2(80, 21.5), Vector2(66, 20), Vector2(56, 18), Vector2(50, 15.5),
	Vector2(38, 15), Vector2(26, 16), Vector2(20, 19), Vector2(18.6, 30), Vector2(19.5, 42),
	Vector2(15, 50), Vector2(0, 51.5), Vector2(-16, 50), Vector2(-32, 52), Vector2(-48, 50),
	Vector2(-59, 48), Vector2(-61, 34), Vector2(-59.5, 18), Vector2(-61, 2), Vector2(-59, -10)]
const TREES := [
	Vector2(-52, 17), Vector2(-45, 18.5), Vector2(-50.5, 10.5), Vector2(-43.5, 13),
	Vector2(-54, 31), Vector2(-53, 44), Vector2(-27, 31), Vector2(-26, 41), Vector2(-24, 45),
	Vector2(-1.5, 31.5), Vector2(-0.5, 42), Vector2(12, 41), Vector2(15, 31), Vector2(-20, 37),
	Vector2(3, 44.5), Vector2(14.5, 45)]

var world: Node

func _init() -> void:
	custom_minimum_size = Vector2(920, 440)

func _process(_d: float) -> void:
	queue_redraw()

func _scale() -> float:
	return minf(size.x / (X1 - X0), size.y / (Z1 - Z0))

func _origin() -> Vector2:
	var s := _scale()
	return (size - Vector2((X1 - X0) * s, (Z1 - Z0) * s)) / 2.0

func _px(x: float, z: float) -> Vector2:
	return _origin() + Vector2(x - X0, z - Z0) * _scale()

func _to_px(p: Vector3) -> Vector2:
	return _px(p.x, p.z)

func _rect(r: Rect2, col: Color) -> void:
	draw_rect(Rect2(_px(r.position.x, r.position.y), r.size * _scale()), col)

## Rounded rectangle in world units (r = corner radius in metres).
func _rrect(r: Rect2, rad: float, col: Color) -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = col
	sb.set_corner_radius_all(int(rad * _scale()))
	draw_style_box(sb, Rect2(_px(r.position.x, r.position.y), r.size * _scale()))

func _draw() -> void:
	if world == null or Game.session == null:
		return
	var s := _scale()
	draw_rect(Rect2(Vector2.ZERO, size), SEA)
	var coast := PackedVector2Array()
	for c in COAST:
		coast.append(_px(c.x, c.y))
	draw_colored_polygon(coast, LAND)
	_draw_ground(s)
	_draw_buildings()
	_draw_district_names()
	_draw_icons()
	_draw_live()
	_draw_legend()

# ------------------------------------------------------------------ ground
func _draw_ground(s: float) -> void:
	# canal and harbour basins
	_rect(Rect2(57.2, -30, 5.6, 84), SEA)
	_rrect(Rect2(95, 14, 14, 14), 2.0, SEA)
	# pavements as light plazas, then the asphalt
	_rect(Rect2(-57, -8.2, 165, 16.4), LOT)
	_rect(Rect2(-57, 20.5, 75, 8.5), LOT)
	_rect(Rect2(-57, -5, 165, 10), ROAD)
	# park: grass, dirt paths down to the south road and to the barn
	_rrect(Rect2(-55, 8, 13, 12), 1.5, PARK)
	_rect(Rect2(-50, 8, 3, 13), DIRT)
	_rect(Rect2(-41.2, 26, 2.4, 4), DIRT)
	# pier planks
	_rect(Rect2(24, 8, 20, 8.5), WOOD)
	for t in TREES:
		draw_circle(_px(t.x, t.y), 1.6 * s, TREE)
	# world-built areas: roads, water, lots, green (buildings come later)
	for r in world.map_rects:
		var kind := String(r[2]) if r.size() > 2 else "building"
		var rect: Rect2 = r[0]
		match kind:
			"road":
				_rect(rect, ROAD)
			"water":
				pass  # drawn above with the coast
			"green":
				pass  # the park is drawn above
			"lot":
				_rect(rect.grow(0.6), LOT)
	# bridge deck over the canal
	_rect(Rect2(56.5, -5, 7, 10), Color("5a5a5c"))
	# lane markings
	var dash := Color(0.85, 0.8, 0.45, 0.7)
	for x in range(-54, 106, 6):
		draw_line(_px(x, 0), _px(x + 2.5, 0), dash, maxf(1.0, s * 0.18))
	for x in range(-54, 16, 6):
		draw_line(_px(x, 24.5), _px(x + 2.5, 24.5), dash, maxf(1.0, s * 0.18))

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
	_center_text(font, Loc.t("district.lantern").to_upper(), _px(-8, -25), 22, c)
	_center_text(font, Loc.t("district.saltwick").to_upper(), _px(86, -25), 22, c)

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
		_center_text(font, Loc.t(SPOTS[pname]), p + Vector2(0, 15), 11, LABEL)
	for poi in pois():
		var p := _px(poi[1].x, poi[1].y)
		draw_icon(String(poi[0]), p, 8.0 if poi[0] == "atm" else 11.0, bool(poi[3]))
		# shops and properties get a name above the icon; the rest is in the legend
		var key := String(poi[2])
		if key != "" and String(poi[0]) in ["shop", "home", "casino", "station"]:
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
	var items := [["shop", "map.legend_shop"], ["atm", "map.atm"], ["station", "map.police_station"], ["police", "map.checkpoint"],
		["home", "map.legend_property"], ["dealer", "map.legend_dealer"], ["casino", "map.legend_casino"], ["player", "map.legend_you"]]
	var x := 14.0
	var y := size.y - 15.0
	draw_rect(Rect2(4, size.y - 29, size.x - 8, 26), Color(0.1, 0.12, 0.15, 0.75))
	for it in items:
		draw_icon(String(it[0]), Vector2(x, y - 1), 7.0)
		var t := Loc.t(String(it[1]))
		draw_string(font, Vector2(x + 12, y + 4), t, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, LABEL)
		x += 26.0 + font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x
