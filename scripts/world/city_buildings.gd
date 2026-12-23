class_name CityBuildings
extends RefCounted
## Fills the lots of CityPlan with buildings in five styles: downtown blocks
## with shops, row houses, industry, family homes and villas. Plus the parks'
## equipment (fountain, playground, basketball court, skate park).

const BRICK := [Color(0.48, 0.22, 0.17), Color(0.56, 0.33, 0.22), Color(0.4, 0.3, 0.27), Color(0.62, 0.52, 0.42), Color(0.33, 0.36, 0.42), Color(0.5, 0.42, 0.5), Color(0.35, 0.44, 0.42), Color(0.7, 0.64, 0.55)]
const PASTEL := [Color(0.86, 0.8, 0.66), Color(0.62, 0.75, 0.78), Color(0.83, 0.6, 0.5), Color(0.68, 0.76, 0.58), Color(0.9, 0.87, 0.82), Color(0.74, 0.66, 0.78), Color(0.93, 0.78, 0.48)]
const ROOF := [Color(0.36, 0.17, 0.14), Color(0.22, 0.24, 0.28), Color(0.3, 0.24, 0.2), Color(0.2, 0.3, 0.3)]
const WARM := Color(1.0, 0.76, 0.45)
const COOL := Color(0.55, 0.8, 1.0)
const GLASS := Color(0.09, 0.12, 0.16)
const TRIM := Color(0.82, 0.8, 0.75)
const NEONS := [Color(1.0, 0.25, 0.55), Color(0.2, 0.95, 0.85), Color(1.0, 0.72, 0.2), Color(0.55, 0.45, 1.0), Color(0.45, 1.0, 0.4), Color(1.0, 0.4, 0.25)]
## Shop fronts without an interior; all names are made up.
const SHOPS := ["MOONBEAN CAFE", "TIDE & THREAD", "NEON NOODLES", "VINYL VAULT", "LUCKY ANCHOR", "BLUE LANTERN BAR", "GULL PIZZA", "SODA & SMOKE", "HARBOUR BOOKS", "PIXEL PALACE", "FERN FLORIST", "MIDNIGHT MART", "DOC'S PHARMACY", "THE LAST SLICE", "SALT BARBERS", "ORBIT ARCADE", "WAFFLE WHARF", "KRAKEN SUSHI", "LOST & SOUND", "HOTEL MERIDIAN"]

var city: City
var b: Batch
var f: Transform3D            # frame of the lot being built
var rng := RandomNumberGenerator.new()
var _shop_i := 0
var gardens: Array = []       # [Transform3D, Vector2 size] for Greenery

func build(p_city: City) -> void:
	city = p_city
	b = city.batch
	for l in city.plan.lots:
		var lot: CityPlan.Lot = l
		rng.seed = lot.seed_v
		f = Transform3D(Basis(Vector3.UP, lot.yaw), City.v3(lot.pos))
		match lot.style:
			"downtown": _downtown(lot)
			"row": _row(lot)
			"industrial": _industrial(lot)
			"house": _house(lot)
			"villa": _villa(lot)
	for p in city.plan.parks:
		var c: Vector2 = (p["rect"] as Rect2).get_center()
		f = Transform3D(Basis(), City.v3(c))
		match String(p["id"]):
			"canal_park": _canal_park((p["rect"] as Rect2).size)
			"cedar_park": _playground((p["rect"] as Rect2).size)
			"court": _court((p["rect"] as Rect2).size)
			"skate": _skatepark((p["rect"] as Rect2).size)

func _box(size: Vector3, pos: Vector3, col: Color, mat: String = "solid", collide: bool = false) -> void:
	b.box(f, size, pos, col, mat, collide)

func _sh(kind: String, size: Vector3, pos: Vector3, col: Color, mat: String = "solid", rot: Vector3 = Vector3.ZERO) -> void:
	b.shape(kind, f, size, pos, col, mat, rot)

func _text(t: String, pos: Vector3, px: int, col: Color, rot_y: float = 0.0, far: float = 70.0) -> void:
	var l := Geo.label(city, t, Vector3.ZERO, px, col)
	l.transform = f * Transform3D(Basis(Vector3.UP, rot_y), pos)
	l.double_sided = false
	l.visibility_range_end = far

func _pick(a: Array) -> Variant:
	return a[rng.randi_range(0, a.size() - 1)]

## One window; side: 0 front, 1 back, 2 left, 3 right of a w x d body.
## Glass with a room behind it, set into a frame with lintel and sill.
func _win(side: int, u: float, y: float, w: float, d: float, ww: float, wh: float, frame: Color) -> void:
	var r := rng.randf()
	var mat := "lit" if r < 0.42 else "dark"
	var col: Color = COOL if r >= 0.34 and r < 0.42 else WARM.lerp(Color(1.0, 0.9, 0.7), rng.randf())
	var g := Transform3D(Basis(Vector3.UP, [0.0, PI, -PI / 2, PI / 2][side]), Vector3.ZERO)
	var off := (d if side < 2 else w) / 2.0
	g.origin = [Vector3(u, y, off), Vector3(u, y, -off), Vector3(-off, y, u), Vector3(off, y, u)][side]
	var keep := f
	f = f * g
	_box(Vector3(ww, wh, 0.05), Vector3(0, 0, 0.01), col, mat)
	for sx in [-1.0, 1.0]:
		_box(Vector3(0.1, wh + 0.1, 0.13), Vector3(sx * (ww / 2 + 0.04), 0, 0.03), frame, "plain")
	_box(Vector3(ww + 0.36, 0.17, 0.17), Vector3(0, wh / 2 + 0.12, 0.05), frame, "plaster")
	_box(Vector3(ww + 0.32, 0.1, 0.26), Vector3(0, -wh / 2 - 0.08, 0.08), frame, "plaster")
	if side == 0 and y > 3.0:
		var q := rng.randf()
		if q < 0.07:      # air conditioner
			_box(Vector3(0.72, 0.42, 0.45), Vector3(0, -wh / 2 + 0.2, 0.26), Color(0.72, 0.72, 0.68), "metal")
			for k in 4:
				_box(Vector3(0.6, 0.02, 0.02), Vector3(0, -wh / 2 + 0.08 + k * 0.08, 0.49), Color(0.3, 0.3, 0.3))
		elif q < 0.2:     # flower box
			_box(Vector3(ww, 0.2, 0.24), Vector3(0, -wh / 2 + 0.04, 0.24), Color(0.42, 0.26, 0.17), "wood")
			for k in 5:
				_sh("ball", Vector3(0.24, 0.22, 0.24), Vector3((k - 2) * ww * 0.2, -wh / 2 + 0.2, 0.25), [Color(0.26, 0.42, 0.18), Color(0.9, 0.35, 0.42), Color(0.95, 0.75, 0.3)][(k * 7 + int(q * 100)) % 3], "leaf")
	f = keep

func _windows(w: float, d: float, from_y: float, to_y: float, storey: float, frame: Color, ww: float = 1.15, wh: float = 1.45) -> void:
	var y := from_y + storey / 2.0
	while y < to_y - storey * 0.35:
		for side in 4:
			var span := w if side < 2 else d
			var n := int((span - 0.8) / 2.3)
			for i in n:
				_win(side, (i - (n - 1) / 2.0) * (span / n), y, w, d, ww, wh, frame)
		y += storey

# ------------------------------------------------------------------ downtown
func _downtown(l: CityPlan.Lot) -> void:
	var w := l.size.x
	var d := l.size.y
	var h := 3.6 + maxf(1.0, roundf((l.height - 3.6) / 3.0)) * 3.0 + 0.6
	var wall: Color = _pick(BRICK)
	var skin := "brick" if rng.randf() < 0.72 else "plaster"
	_box(Vector3(w, h, d), Vector3(0, h / 2, 0), wall, skin, true)
	var trim := TRIM.darkened(rng.randf() * 0.3)
	_windows(w, d, 3.6, h - 0.6, 3.0, trim)
	_cornice(w, d, h, trim.lerp(wall, 0.35))
	_box(Vector3(w + 0.2, 0.24, d + 0.2), Vector3(0, 3.5, 0), trim.lerp(wall, 0.3), "plaster")
	# corner stones, alternating long and short
	for sx in [-1.0, 1.0]:
		var yy := 3.9
		var k := 0
		while yy < h - 0.9:
			_box(Vector3(0.6 if k % 2 == 0 else 0.38, 0.36, 0.1), Vector3(sx * (w / 2 - (0.3 if k % 2 == 0 else 0.19)), yy, d / 2 + 0.03), trim.lerp(wall, 0.45), "plaster")
			yy += 0.42
			k += 1
	_wall_clutter(w, d, h)
	_shopfront(w, d)
	_roof_stuff(w, d, h)
	if rng.randf() < 0.4:
		_fire_escape(w, d, h)
	if rng.randf() < 0.45:
		# vertical neon blade
		var nc: Color = _pick(NEONS)
		var hh := minf(h - 4.6, 4.5)
		_box(Vector3(0.16, hh, 0.9), Vector3(w / 2 - 0.7, 4.0 + hh / 2, d / 2 + 0.55), Color(0.08, 0.08, 0.1))
		for sx in [-0.1, 0.1]:
			_box(Vector3(0.03, hh - 0.2, 0.08), Vector3(w / 2 - 0.7 + sx, 4.0 + hh / 2, d / 2 + 0.2), nc, "neon")
			_box(Vector3(0.03, hh - 0.2, 0.08), Vector3(w / 2 - 0.7 + sx, 4.0 + hh / 2, d / 2 + 0.92), nc, "neon")
		for k in int(hh / 0.8):
			_box(Vector3(0.22, 0.32, 0.32), Vector3(w / 2 - 0.7, 4.5 + k * 0.8, d / 2 + 0.56), nc.lightened(0.3), "neon")

## Roof edge: a stepped ledge on little brackets.
func _cornice(w: float, d: float, h: float, col: Color) -> void:
	_box(Vector3(w + 0.5, 0.18, d + 0.5), Vector3(0, h - 0.02, 0), col, "plaster")
	_box(Vector3(w + 0.28, 0.16, d + 0.28), Vector3(0, h - 0.19, 0), col.darkened(0.08), "plaster")
	_box(Vector3(w + 0.1, 0.3, d + 0.1), Vector3(0, h - 0.62, 0), col.darkened(0.15), "plaster")
	var n := int(w / 0.75)
	for i in n:
		_box(Vector3(0.16, 0.26, 0.2), Vector3((i - (n - 1) / 2.0) * (w / n), h - 0.38, d / 2 + 0.1), col.darkened(0.05), "plaster")

## Down pipes, cable box, vents: the things a city wall collects.
func _wall_clutter(w: float, d: float, h: float) -> void:
	var pipe := Color(0.33, 0.35, 0.36)
	var x := (w / 2 - 0.75) * (1.0 if rng.randf() < 0.5 else -1.0)
	_sh("cyl", Vector3(0.13, h - 0.7, 0.13), Vector3(x, h / 2 + 0.1, d / 2 + 0.12), pipe, "metal")
	for k in int(h / 2.6):
		_box(Vector3(0.22, 0.06, 0.16), Vector3(x, 1.4 + k * 2.6, d / 2 + 0.09), pipe.darkened(0.3), "metal")
	for side in [-1.0, 1.0]:
		var z := rng.randf_range(-0.3, 0.3) * d
		_box(Vector3(0.16, 0.8, 0.55), Vector3(side * (w / 2 + 0.07), 1.5, z), Color(0.42, 0.45, 0.46), "metal")
		_sh("cyl", Vector3(0.06, 2.2, 0.06), Vector3(side * (w / 2 + 0.07), 2.9, z + 0.12), Color(0.2, 0.2, 0.21), "metal")
		_box(Vector3(0.1, 0.4, 0.6), Vector3(side * (w / 2 + 0.04), 2.7, -z), Color(0.36, 0.37, 0.38), "metal")
		for k in 4:
			_box(Vector3(0.13, 0.03, 0.54), Vector3(side * (w / 2 + 0.05), 2.57 + k * 0.09, -z), Color(0.16, 0.16, 0.17), "metal")

func _shopfront(w: float, d: float) -> void:
	var z := d / 2 + 0.05
	var base := Color(0.12, 0.13, 0.16).lerp(_pick(NEONS) as Color, 0.12)
	_box(Vector3(w - 1.0, 3.2, 0.12), Vector3(0, 1.6, z), base, "wood")
	var door := (rng.randf_range(-0.25, 0.25)) * w
	var x := -w / 2 + 1.0
	while x < w / 2 - 1.8:
		var cx := x + 0.9
		if absf(cx - door) > 1.4:
			_box(Vector3(1.7, 1.95, 0.06), Vector3(cx, 1.55, z + 0.05), WARM.lerp(Color(1, 0.95, 0.88), 0.5) if rng.randf() < 0.75 else COOL, "shop")
			for sx in [-0.88, 0.88]:
				_box(Vector3(0.09, 2.05, 0.14), Vector3(cx + sx, 1.55, z + 0.06), base.darkened(0.25), "wood")
			_box(Vector3(1.9, 0.09, 0.16), Vector3(cx, 2.55, z + 0.06), base.darkened(0.25), "wood")
			_box(Vector3(1.75, 0.5, 0.16), Vector3(cx, 0.3, z + 0.05), base.lightened(0.12), "wood")
			_box(Vector3(1.35, 0.28, 0.2), Vector3(cx, 0.3, z + 0.05), base.lightened(0.2), "wood")
			_box(Vector3(1.85, 0.07, 0.26), Vector3(cx, 0.58, z + 0.08), base.lightened(0.28), "wood")
		x += 1.95
	_box(Vector3(1.2, 2.3, 0.14), Vector3(door, 1.15, z + 0.03), Color(0.3, 0.17, 0.1), "wood")
	_box(Vector3(0.9, 1.5, 0.16), Vector3(door, 1.4, z + 0.04), WARM, "pane")
	_box(Vector3(0.05, 0.4, 0.08), Vector3(door + 0.48, 1.1, z + 0.12), Color(0.8, 0.7, 0.4))
	# awning in stripes or a plain sign canopy
	var nc: Color = NEONS[_shop_i % NEONS.size()]
	if rng.randf() < 0.6:
		var n := int((w - 1.2) / 0.55)
		for i in n:
			_sh("half", Vector3((w - 1.2) / n, 0.55, 1.2), Vector3((i - (n - 1) / 2.0) * ((w - 1.2) / n), 2.95, z + 0.6), nc.darkened(0.25) if i % 2 == 0 else Color(0.9, 0.88, 0.84), "fabric")
		_box(Vector3(w - 1.2, 0.2, 0.03), Vector3(0, 2.62, z + 1.19), nc.darkened(0.35), "fabric")
	else:
		_box(Vector3(w - 1.0, 0.14, 1.1), Vector3(0, 2.8, z + 0.5), Color(0.1, 0.1, 0.12))
		_box(Vector3(w - 1.0, 0.05, 0.05), Vector3(0, 2.76, z + 1.04), nc, "neon")
	_box(Vector3(minf(w - 1.4, 7.5), 0.75, 0.12), Vector3(0, 3.75, z + 0.06), Color(0.07, 0.07, 0.1), "wood")
	_box(Vector3(minf(w - 1.4, 7.5) + 0.12, 0.05, 0.18), Vector3(0, 4.14, z + 0.07), nc.darkened(0.45), "metal")
	_box(Vector3(minf(w - 1.4, 7.5) + 0.12, 0.05, 0.18), Vector3(0, 3.36, z + 0.07), nc.darkened(0.45), "metal")
	for k in 3:      # lamps leaning over the sign
		var lx := (k - 1) * minf(w - 1.4, 7.5) * 0.33
		_sh("cyl", Vector3(0.035, 0.5, 0.035), Vector3(lx, 4.3, z + 0.28), Color(0.1, 0.1, 0.1), "metal", Vector3(1.2, 0, 0))
		_sh("cone", Vector3(0.24, 0.18, 0.24), Vector3(lx, 4.33, z + 0.52), Color(0.12, 0.13, 0.13), "metal", Vector3(0.35, 0, 0))
		_sh("ball", Vector3(0.1, 0.08, 0.1), Vector3(lx, 4.25, z + 0.5), Color(1.0, 0.85, 0.6), "neon")
	var name: String = SHOPS[_shop_i % SHOPS.size()]
	_shop_i += 1
	_text(name, Vector3(0, 3.75, z + 0.14), int(minf(100.0, 1500.0 / name.length() * minf(w - 1.6, 7.3) / 7.3)), nc.lightened(0.35))

func _roof_stuff(w: float, d: float, h: float) -> void:
	for e in [[Vector3(w, 0.7, 0.2), Vector3(0, h + 0.3, d / 2 - 0.1)], [Vector3(w, 0.7, 0.2), Vector3(0, h + 0.3, -d / 2 + 0.1)], [Vector3(0.2, 0.7, d), Vector3(-w / 2 + 0.1, h + 0.3, 0)], [Vector3(0.2, 0.7, d), Vector3(w / 2 - 0.1, h + 0.3, 0)]]:
		_box(e[0], e[1], Color(0.3, 0.29, 0.29), "concrete")
	_box(Vector3(w - 0.3, 0.08, d - 0.3), Vector3(0, h + 0.03, 0), Color(0.2, 0.2, 0.21), "asphalt")
	for i in rng.randi_range(1, 3):
		var p := Vector3(rng.randf_range(-0.3, 0.3) * w, h + 0.5, rng.randf_range(-0.3, 0.3) * d)
		_box(Vector3(1.5, 1.0, 1.2), p, Color(0.6, 0.62, 0.64))
		_sh("cyl", Vector3(0.9, 0.08, 0.9), p + Vector3(0, 0.53, 0), Color(0.2, 0.2, 0.22))
	if rng.randf() < 0.45:
		var t := Vector3(w * 0.25, h, -d * 0.22)
		for a in 4:
			_box(Vector3(0.12, 1.6, 0.12), t + Vector3(cos(a * PI / 2 + 0.78) * 0.8, 0.8, sin(a * PI / 2 + 0.78) * 0.8), Color(0.25, 0.2, 0.18))
		_sh("cyl", Vector3(2.2, 2.0, 2.2), t + Vector3(0, 2.6, 0), Color(0.42, 0.29, 0.2), "planks")
		_sh("cone", Vector3(2.5, 0.8, 2.5), t + Vector3(0, 4.0, 0), Color(0.25, 0.25, 0.27))
	if rng.randf() < 0.5:
		_sh("cyl", Vector3(0.06, 3.4, 0.06), Vector3(-w * 0.3, h + 1.7, 0), Color(0.5, 0.5, 0.52))
		_box(Vector3(0.12, 0.12, 0.12), Vector3(-w * 0.3, h + 3.45, 0), Color(1.0, 0.15, 0.1), "neon")

func _fire_escape(w: float, d: float, h: float) -> void:
	var col := Color(0.14, 0.13, 0.13)
	var y := 4.1
	var k := 0
	while y < h - 1.5:
		var c := Vector3(-w * 0.22, y, d / 2 + 0.6)
		_box(Vector3(3.0, 0.07, 1.1), c, col)
		_box(Vector3(3.0, 0.05, 0.05), c + Vector3(0, 0.9, 0.52), col)
		for i in 7:
			_box(Vector3(0.04, 0.9, 0.04), c + Vector3(-1.45 + i * 0.483, 0.45, 0.52), col)
		if y + 3.0 < h - 1.5:
			_sh("box", Vector3(0.5, 0.06, 3.7), c + Vector3(0, 1.5, 0), col, "solid", Vector3(-0.95 if k % 2 == 0 else 0.95, PI / 2, 0))
		y += 3.0
		k += 1

# ------------------------------------------------------------------ row houses
func _row(l: CityPlan.Lot) -> void:
	var w := l.size.x
	var d := l.size.y
	var h := roundf(l.height / 3.0) * 3.0 + 0.5
	var wall: Color = _pick(BRICK)
	var trim := TRIM.darkened(rng.randf() * 0.2)
	_box(Vector3(w, h, d), Vector3(0, h / 2, 0), wall, "brick", true)
	_box(Vector3(w + 0.14, 0.6, d + 0.14), Vector3(0, 0.3, 0), Color(0.4, 0.38, 0.36), "concrete")
	_wall_clutter(w, d, h)
	var door := (1.0 if rng.randf() < 0.5 else -1.0) * w * 0.27
	# ground floor windows beside the door, regular grid above
	for u in [-w * 0.3, 0.0, w * 0.3]:
		if absf(u - door) > 1.5:
			_win(0, u, 1.7, w, d, 1.3, 1.4, trim)
	_windows(w, d, 3.2, h, 3.0, trim, 1.05, 1.4)
	_entrance(Vector3(door, 0, d / 2), _pick(PASTEL) as Color, trim)
	if rng.randf() < 0.55:
		_sh("prism", Vector3(w + 0.5, 2.4, d + 0.6), Vector3(0, h + 1.2, 0), _pick(ROOF) as Color, "shingles")
		_box(Vector3(w + 0.55, 0.14, d + 0.7), Vector3(0, h + 0.02, 0), trim, "wood")
		_box(Vector3(0.7, 1.8, 0.7), Vector3(w * 0.28, h + 1.6, -d * 0.12), wall.darkened(0.2), "brick")
		_box(Vector3(0.85, 0.12, 0.85), Vector3(w * 0.28, h + 2.5, -d * 0.12), Color(0.3, 0.29, 0.28), "concrete")
	else:
		_cornice(w, d, h + 0.2, trim)
		_roof_stuff(w, d, h)
	if rng.randf() < 0.6 and h > 6.0:
		# balcony
		var c := Vector3(-signf(door) * w * 0.22, 3.35, d / 2 + 0.6)
		_box(Vector3(2.6, 0.12, 1.2), c, trim)
		_box(Vector3(2.6, 0.06, 0.06), c + Vector3(0, 0.95, 0.56), Color(0.15, 0.15, 0.16))
		for i in 9:
			_box(Vector3(0.03, 0.95, 0.03), c + Vector3(-1.28 + i * 0.32, 0.47, 0.56), Color(0.15, 0.15, 0.16))
		for i in 3:
			_sh("ball", Vector3(0.45, 0.4, 0.45), c + Vector3(-0.8 + i * 0.8, 0.25, 0.4), [Color(0.3, 0.5, 0.2), Color(0.85, 0.3, 0.4), Color(0.3, 0.5, 0.2)][i], "leaf")
	gardens.append([f * Transform3D(Basis(), Vector3(0, 0, d / 2 + 0.6)), Vector2(w, 0.7), door])

func _entrance(p: Vector3, col: Color, trim: Color) -> void:
	_box(Vector3(1.5, 0.18, 1.0), p + Vector3(0, 0.09, 0.45), Color(0.5, 0.49, 0.47), "concrete")
	_box(Vector3(0.8, 0.03, 0.5), p + Vector3(0, 0.19, 0.6), Color(0.3, 0.2, 0.14), "fabric")
	_box(Vector3(1.4, 2.5, 0.1), p + Vector3(0, 1.4, 0.03), trim, "wood")
	_box(Vector3(1.05, 2.15, 0.12), p + Vector3(0, 1.25, 0.05), col.darkened(0.35), "wood")
	for e in [[-0.24, 0.55, 0.62], [0.24, 0.55, 0.62], [-0.24, 1.25, 0.6], [0.24, 1.25, 0.6]]:
		_box(Vector3(0.36, e[2], 0.05), p + Vector3(e[0], e[1] + 0.12, 0.12), col.darkened(0.25), "wood")
	_box(Vector3(0.6, 0.45, 0.14), p + Vector3(0, 2.02, 0.06), WARM, "pane")
	_box(Vector3(0.07, 0.07, 0.1), p + Vector3(0.38, 1.2, 0.13), Color(0.85, 0.72, 0.35))
	_sh("half", Vector3(1.8, 0.45, 0.9), p + Vector3(0, 2.85, 0.45), col.darkened(0.5))
	_box(Vector3(0.14, 0.22, 0.14), p + Vector3(0.95, 2.1, 0.12), WARM, "neon")

# ------------------------------------------------------------------ industry
func _industrial(l: CityPlan.Lot) -> void:
	var w := l.size.x
	var d := l.size.y
	var h := l.height
	var col: Color = _pick([Color(0.38, 0.44, 0.48), Color(0.5, 0.36, 0.26), Color(0.33, 0.4, 0.36), Color(0.5, 0.5, 0.48), Color(0.24, 0.36, 0.5)])
	_box(Vector3(w, h, d), Vector3(0, h / 2, 0), col, "corrugated", true)
	_box(Vector3(w + 0.2, 1.1, d + 0.2), Vector3(0, 0.55, 0), Color(0.42, 0.41, 0.4), "concrete")
	_box(Vector3(w + 0.16, 0.22, d + 0.16), Vector3(0, h - 0.1, 0), col.darkened(0.4), "metal")
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			_box(Vector3(0.24, h, 0.24), Vector3(sx * w / 2, h / 2, sz * d / 2), col.darkened(0.35), "metal")
	# saw-tooth roof
	var teeth := int(w / 5.0)
	for i in teeth:
		_sh("half", Vector3(d, 1.7, w / teeth), Vector3((i - (teeth - 1) / 2.0) * (w / teeth), h + 0.85, 0), Color(0.3, 0.32, 0.34), "corrugated", Vector3(0, PI / 2, 0))
	for sx in [-1.0, 1.0]:
		var x: float = sx * w * 0.24
		_box(Vector3(4.2, 3.9, 0.1), Vector3(x, 1.95, d / 2 + 0.07), Color(0.75, 0.74, 0.7))
		_box(Vector3(3.8, 3.6, 0.12), Vector3(x, 1.8, d / 2 + 0.09), Color(0.42, 0.45, 0.48))
		for k in 10:
			_box(Vector3(3.8, 0.04, 0.05), Vector3(x, 0.3 + k * 0.34, d / 2 + 0.17), Color(0.28, 0.3, 0.33))
	for i in int(w / 3.0):
		_box(Vector3(1.6, 0.8, 0.1), Vector3((i - (int(w / 3.0) - 1) / 2.0) * 3.0, h - 1.1, d / 2 + 0.06), COOL, "lit" if rng.randf() < 0.4 else "dark")
	_text("%s %d" % [_pick(["HALLE", "DOCK", "LAGER", "UNIT"]), rng.randi_range(2, 38)], Vector3(0, h - 2.4, d / 2 + 0.16), 150, Color(0.95, 0.93, 0.85))
	if rng.randf() < 0.6:
		_sh("cyl", Vector3(1.3, h + 7.0, 1.3), Vector3(w / 2 - 1.6, (h + 7.0) / 2, -d / 2 + 1.6), Color(0.5, 0.28, 0.22), "brick")
		for y in [h + 4.0, h + 6.2]:
			_sh("cyl", Vector3(1.36, 0.5, 1.36), Vector3(w / 2 - 1.6, y, -d / 2 + 1.6), Color(0.85, 0.83, 0.8))
	for k in rng.randi_range(2, 5):
		var s := rng.randf_range(0.8, 1.2)
		_box(Vector3(s, s, s), Vector3(-w / 2 + 0.9 + k * 1.15, s / 2, d / 2 + 0.9), Color(0.55, 0.4, 0.24).darkened(rng.randf() * 0.25), "planks", true)

# ------------------------------------------------------------------ homes
func _house(l: CityPlan.Lot) -> void:
	var w := l.size.x
	var d := l.size.y
	var two := l.height > 4.6
	var h := 5.9 if two else 3.2
	var wall: Color = _pick(PASTEL)
	var roof: Color = _pick(ROOF)
	var trim := Color(0.93, 0.92, 0.88)
	_box(Vector3(w, h, d), Vector3(0, h / 2, 0), wall, "siding", true)
	_box(Vector3(w + 0.12, 0.45, d + 0.12), Vector3(0, 0.22, 0), Color(0.45, 0.42, 0.4), "brick")
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			_box(Vector3(0.2, h - 0.4, 0.2), Vector3(sx * (w / 2 - 0.05), h / 2 + 0.2, sz * (d / 2 - 0.05)), trim, "wood")
	var rh := 2.6 + rng.randf() * 0.8
	var side_gable := rng.randf() < 0.5
	_sh("prism", Vector3(d + 1.1, rh, w + 0.9) if side_gable else Vector3(w + 1.0, rh, d + 1.2), Vector3(0, h + rh / 2, 0), roof, "shingles", Vector3(0, PI / 2 if side_gable else 0.0, 0))
	_box(Vector3(w + 0.95, 0.16, d + 1.15), Vector3(0, h + 0.03, 0), trim, "wood")
	_box(Vector3(0.8, 2.6, 0.8), Vector3(w * 0.3, h + rh * 0.6, -d * 0.15), Color(0.5, 0.27, 0.2), "brick")
	_box(Vector3(0.95, 0.12, 0.95), Vector3(w * 0.3, h + rh * 0.6 + 1.32, -d * 0.15), Color(0.4, 0.38, 0.36), "concrete")
	var door := -w * 0.18
	for u in [-w * 0.36, w * 0.12, w * 0.36]:
		if absf(u - door) > 1.35:
			_shuttered(u, 1.75, w, d, roof)
	if two:
		for u in [-w * 0.3, 0.0, w * 0.3]:
			_shuttered(u, 4.4, w, d, roof)
	for side in [1, 2, 3]:
		var span := w if side == 1 else d
		for u in [-span * 0.25, span * 0.25]:
			_win(side, u, 1.75, w, d, 1.1, 1.2, trim)
			if two:
				_win(side, u, 4.4, w, d, 1.1, 1.2, trim)
	# porch
	var pz := d / 2 + 1.0
	_box(Vector3(w * 0.56, 0.3, 2.0), Vector3(door, 0.15, pz), Color(0.5, 0.36, 0.25), "planks")
	_box(Vector3(w * 0.6, 0.14, 2.2), Vector3(door, 2.75, pz), roof, "shingles")
	for sx in [-1.0, 1.0]:
		_box(Vector3(0.16, 2.5, 0.16), Vector3(door + sx * w * 0.26, 1.45, pz + 0.85), trim)
	_box(Vector3(1.05, 2.1, 0.1), Vector3(door, 1.35, d / 2 + 0.05), roof.lightened(0.15), "wood")
	_box(Vector3(0.5, 0.4, 0.12), Vector3(door, 2.0, d / 2 + 0.06), WARM, "pane")
	_box(Vector3(0.18, 0.2, 0.18), Vector3(door, 2.58, pz), WARM, "neon")
	# path to the pavement, mailbox, picket fence
	_box(Vector3(1.2, 0.05, 2.6), Vector3(door, 0.03, d / 2 + 3.2), Color(0.55, 0.52, 0.48), "paving")
	var mz := d / 2 + 4.2
	_box(Vector3(0.09, 1.0, 0.09), Vector3(door + 1.0, 0.5, mz), Color(0.5, 0.36, 0.24))
	_box(Vector3(0.26, 0.26, 0.5), Vector3(door + 1.0, 1.1, mz), Color(0.75, 0.2, 0.16) if rng.randf() < 0.5 else Color(0.2, 0.35, 0.6))
	if rng.randf() < 0.65:
		var x := -w / 2 - 1.0
		while x < w / 2 + 1.0:
			if absf(x - door) > 0.9:
				_box(Vector3(0.12, 0.8, 0.04), Vector3(x, 0.4, mz), trim)
			x += 0.27
		for e in [[-w / 2 - 1.0, door - 0.8], [door + 0.8, w / 2 + 1.0]]:
			for y in [0.25, 0.6]:
				_box(Vector3(e[1] - e[0], 0.06, 0.03), Vector3((e[0] + e[1]) / 2, y, mz - 0.03), trim)
	gardens.append([f * Transform3D(Basis(), Vector3(0, 0, d / 2 + 0.55)), Vector2(w, 1.0), door])

func _shuttered(u: float, y: float, w: float, d: float, col: Color) -> void:
	_win(0, u, y, w, d, 1.1, 1.25, Color(0.93, 0.92, 0.88))
	for sx in [-1.0, 1.0]:
		_box(Vector3(0.34, 1.4, 0.07), Vector3(u + sx * 0.84, y, d / 2 + 0.05), col.lightened(0.08), "siding")

func _villa(l: CityPlan.Lot) -> void:
	var w := l.size.x
	var d := l.size.y
	var white := Color(0.88, 0.87, 0.84)
	var wood := Color(0.45, 0.3, 0.19)
	_box(Vector3(w, 3.2, d), Vector3(0, 1.6, 0), white, "plaster", true)
	_box(Vector3(w + 1.6, 0.3, d + 1.6), Vector3(0, 3.35, 0), Color(0.25, 0.26, 0.28))
	_box(Vector3(w * 0.6, 2.8, d * 0.75), Vector3(-w * 0.16, 4.9, -d * 0.08), wood, "planks", true)
	_box(Vector3(w * 0.6 + 1.2, 0.26, d * 0.75 + 1.2), Vector3(-w * 0.16, 6.4, -d * 0.08), Color(0.25, 0.26, 0.28))
	_box(Vector3(w * 0.5, 2.3, 0.1), Vector3(w * 0.2, 1.6, d / 2 + 0.04), WARM, "lit")
	_box(Vector3(w * 0.5, 2.0, 0.1), Vector3(-w * 0.16, 4.9, d * 0.295 + 0.05), WARM, "lit")
	for i in 5:
		_box(Vector3(0.08, 2.3, 0.14), Vector3(w * 0.2 + (i - 2) * w * 0.125, 1.6, d / 2 + 0.06), Color(0.12, 0.12, 0.13))
	_box(Vector3(1.4, 2.4, 0.12), Vector3(-w * 0.3, 1.2, d / 2 + 0.05), wood.darkened(0.3))
	_box(Vector3(0.05, 0.05, 3.0), Vector3(-w * 0.3 + 1.2, 3.1, d / 2 + 0.7), Color(1.0, 0.8, 0.5), "neon")
	# pool terrace behind the house
	_box(Vector3(w * 0.9, 0.1, 4.6), Vector3(0, 0.05, d / 2 + 2.8), Color(0.72, 0.68, 0.6), "tiles")
	_box(Vector3(6.0, 0.05, 2.8), Vector3(w * 0.14, 0.1, d / 2 + 3.0), Color(0.2, 0.75, 0.85), "neon")
	for k in 2:
		_box(Vector3(0.7, 0.2, 1.8), Vector3(-w * 0.32 + k * 1.1, 0.35, d / 2 + 3.6), Color(0.95, 0.95, 0.95))
	gardens.append([f * Transform3D(Basis(), Vector3(0, 0, d / 2 + 5.4)), Vector2(w, 0.8), -w * 0.3])

# ------------------------------------------------------------------ parks
const PLAZA := Color(0.56, 0.52, 0.46)

func _bench(pos: Vector3, yaw: float) -> void:
	var keep := f
	f = f * Transform3D(Basis(Vector3.UP, yaw), pos)
	_box(Vector3(1.9, 0.08, 0.5), Vector3(0, 0.45, 0), Color(0.5, 0.34, 0.2), "solid", true)
	_box(Vector3(1.9, 0.5, 0.07), Vector3(0, 0.78, -0.26), Color(0.5, 0.34, 0.2))
	for x in [-0.75, 0.75]:
		_box(Vector3(0.08, 0.45, 0.45), Vector3(x, 0.22, 0), Color(0.12, 0.13, 0.14))
	f = keep

func _park_lamp(pos: Vector3) -> void:
	_sh("cyl", Vector3(0.12, 3.0, 0.12), pos + Vector3(0, 1.5, 0), Color(0.1, 0.14, 0.13))
	_sh("ball", Vector3(0.45, 0.45, 0.45), pos + Vector3(0, 3.15, 0), Color(1.0, 0.85, 0.6), "neon")
	city.lamp_points.append(f * (pos + Vector3(0, 3.0, 0)))

func _canal_park(s: Vector2) -> void:
	# crossing paths, round plaza with a fountain
	_box(Vector3(2.4, 0.04, s.y), Vector3(0, 0.03, 0), PLAZA, "paving")
	_box(Vector3(s.x, 0.04, 2.4), Vector3(0, 0.031, 0), PLAZA, "paving")
	_sh("cyl", Vector3(11, 0.05, 11), Vector3(0, 0.035, 0), PLAZA.lightened(0.05), "paving")
	_sh("cyl", Vector3(5.4, 0.55, 5.4), Vector3(0, 0.27, 0), Color(0.62, 0.6, 0.57))
	_sh("cyl", Vector3(4.8, 0.06, 4.8), Vector3(0, 0.56, 0), Color(0.15, 0.5, 0.62), "gloss")
	_sh("cyl", Vector3(0.7, 1.7, 0.7), Vector3(0, 0.95, 0), Color(0.66, 0.64, 0.6))
	_sh("cyl", Vector3(2.2, 0.25, 2.2), Vector3(0, 1.8, 0), Color(0.62, 0.6, 0.57))
	_sh("cyl", Vector3(1.9, 0.06, 1.9), Vector3(0, 1.92, 0), Color(0.2, 0.6, 0.7), "gloss")
	_sh("cyl", Vector3(0.16, 1.1, 0.16), Vector3(0, 2.4, 0), Color(0.75, 0.9, 0.95), "gloss")
	b.collide_cyl(f.origin, 2.7, 1.6)
	for i in 4:
		var a := i * PI / 2 + PI / 4
		_bench(Vector3(sin(a) * 4.4, 0, cos(a) * 4.4), a + PI)
		_park_lamp(Vector3(sin(a) * 6.2, 0, cos(a) * 6.2))

func _playground(s: Vector2) -> void:
	_box(Vector3(12, 0.04, 9), Vector3(-6, 0.03, 0), Color(0.76, 0.64, 0.42))
	_box(Vector3(2.2, 0.04, s.y), Vector3(4.5, 0.03, 0), PLAZA, "paving")
	# swing
	var red := Color(0.85, 0.25, 0.2)
	for sx in [-1.6, 1.6]:
		for sz in [-0.7, 0.7]:
			_sh("box", Vector3(0.1, 2.7, 0.1), Vector3(-9 + sx, 1.25, sz * 0.7), red, "solid", Vector3(-sz * 0.4, 0, 0))
	_box(Vector3(3.4, 0.1, 0.1), Vector3(-9, 2.5, 0), red)
	for sx in [-0.8, 0.8]:
		for k in [-0.22, 0.22]:
			_box(Vector3(0.025, 1.9, 0.025), Vector3(-9 + sx + k, 1.55, 0), Color(0.6, 0.6, 0.62))
		_box(Vector3(0.5, 0.05, 0.24), Vector3(-9 + sx, 0.6, 0), Color(0.15, 0.15, 0.17))
	# slide tower
	_box(Vector3(1.4, 0.1, 1.4), Vector3(-3.6, 1.7, -2), Color(0.95, 0.75, 0.2))
	for sx in [-0.65, 0.65]:
		for sz in [-0.65, 0.65]:
			_box(Vector3(0.12, 3.2, 0.12), Vector3(-3.6 + sx, 1.6, -2 + sz), Color(0.2, 0.45, 0.75))
	_sh("cone", Vector3(2.4, 1.0, 2.4), Vector3(-3.6, 3.7, -2), red)
	_sh("box", Vector3(0.8, 0.08, 3.4), Vector3(-3.6, 0.95, 0.2), Color(0.3, 0.75, 0.6), "solid", Vector3(0.52, 0, 0))
	# gazebo
	var g := Vector3(9.5, 0, -5)
	_sh("cyl", Vector3(5.6, 0.25, 5.6), g + Vector3(0, 0.12, 0), Color(0.6, 0.47, 0.33))
	for i in 6:
		_box(Vector3(0.15, 2.5, 0.15), g + Vector3(cos(i * TAU / 6) * 2.4, 1.4, sin(i * TAU / 6) * 2.4), Color(0.92, 0.9, 0.86))
	_sh("cone", Vector3(6.6, 1.7, 6.6), g + Vector3(0, 3.4, 0), Color(0.25, 0.42, 0.38))
	for e in [[Vector3(6.2, 0, 4), -PI / 2], [Vector3(-6, 0, 5.8), PI], [Vector3(2.6, 0, -4), PI / 2]]:
		_bench(e[0], e[1])
	for p in [Vector3(5.9, 0, -9), Vector3(5.9, 0, 8), Vector3(-11.5, 0, 5)]:
		_park_lamp(p)

func _court(s: Vector2) -> void:
	_box(Vector3(s.x - 2, 0.03, s.y - 4), Vector3(0, 0.03, 0), Color(0.2, 0.36, 0.5))
	_box(Vector3(s.x - 6, 0.02, s.y - 8), Vector3(0, 0.05, 0), Color(0.72, 0.36, 0.22))
	var ln := Color(0.95, 0.95, 0.95)
	var lw := s.x - 6.0
	var ld := s.y - 8.0
	for sz in [-1.0, 1.0]:
		_box(Vector3(lw, 0.02, 0.08), Vector3(0, 0.055, sz * ld / 2), ln)
	for x in [-lw / 2, 0.0, lw / 2]:
		_box(Vector3(0.08, 0.02, ld), Vector3(x, 0.055, 0), ln)
	for i in 24:
		var a := i * TAU / 24
		_sh("box", Vector3(0.5, 0.02, 0.08), Vector3(cos(a) * 1.9, 0.055, sin(a) * 1.9), ln, "solid", Vector3(0, -a + PI / 2, 0))
	for sx in [-1.0, 1.0]:
		var x: float = sx * (lw / 2 + 0.8)
		_sh("cyl", Vector3(0.18, 3.6, 0.18), Vector3(x, 1.8, 0), Color(0.2, 0.2, 0.22))
		_box(Vector3(1.0, 0.1, 0.1), Vector3(x - sx * 0.5, 3.5, 0), Color(0.2, 0.2, 0.22))
		_box(Vector3(0.06, 1.1, 1.8), Vector3(x - sx * 1.0, 3.4, 0), Color(0.92, 0.92, 0.92))
		_box(Vector3(0.07, 0.5, 0.65), Vector3(x - sx * 1.02, 3.2, 0), Color(0.85, 0.25, 0.2))
		for i in 10:
			var a := i * TAU / 10
			_sh("box", Vector3(0.16, 0.04, 0.04), Vector3(x - sx * 1.3 + cos(a) * 0.23, 3.05, sin(a) * 0.23), Color(0.95, 0.4, 0.15), "solid", Vector3(0, -a + PI / 2, 0))
		b.collide_cyl(f * Vector3(x, 0, 0), 0.12, 3.6)
	# fence on three sides, open towards the street
	for sx in [-1.0, 1.0]:
		_park_lamp(Vector3(sx * (s.x / 2 - 0.6), 0, -s.y / 2 + 0.8))
	var keep := f
	f = f * Transform3D(Basis(), Vector3(0, 0, 1.0))
	_fence_three(s.x - 1.0, s.y - 3.0, 3.0)
	f = keep

func _fence_three(w: float, d: float, h: float) -> void:
	var col := Color(0.32, 0.36, 0.38)
	for e in [[Vector3(-w / 2, 0, 0), d, PI / 2], [Vector3(w / 2, 0, 0), d, PI / 2], [Vector3(0, 0, d / 2), w, 0.0]]:
		var g := f * Transform3D(Basis(Vector3.UP, e[2]), e[0])
		var n := int(float(e[1]) / 0.6)
		for y in [0.1, h * 0.5, h]:
			b.box(g, Vector3(e[1], 0.05, 0.05), Vector3(0, y, 0), col)
		for i in n + 1:
			var t := 0.07 if i % 5 == 0 else 0.022
			b.box(g, Vector3(t, h, t), Vector3(-float(e[1]) / 2 + i * float(e[1]) / n, h / 2, 0), col)
		b.collide_box(g, Vector3(e[1], h, 0.12), Vector3(0, h / 2, 0))

func _skatepark(s: Vector2) -> void:
	_box(Vector3(s.x - 1, 0.04, s.y - 1), Vector3(0, 0.03, 0), Color(0.5, 0.5, 0.52), "concrete")
	for sx in [-1.0, 1.0]:
		# quarter pipes made of three wedges, walkable
		for k in 3:
			_ramp(Vector3(sx * (s.x / 2 - 1.6 - k * 1.0), 0, 0), Vector3(s.y - 5, 1.5 - k * 0.55, 1.6), PI / 2 * -sx, Color(0.62, 0.58, 0.52).darkened(k * 0.05))
	_ramp(Vector3(-2.2, 0, 2.5), Vector3(3, 0.8, 2.4), PI / 2, Color(0.3, 0.55, 0.6))
	_ramp(Vector3(2.2, 0, 2.5), Vector3(3, 0.8, 2.4), -PI / 2, Color(0.3, 0.55, 0.6))
	_box(Vector3(2.0, 0.8, 3), Vector3(0, 0.4, 2.5), Color(0.3, 0.55, 0.6), "solid", true)
	_box(Vector3(5, 0.07, 0.07), Vector3(0, 0.55, -4), Color(0.9, 0.7, 0.2))
	for x in [-2.3, 2.3]:
		_box(Vector3(0.07, 0.55, 0.07), Vector3(x, 0.27, -4), Color(0.9, 0.7, 0.2))
	_park_lamp(Vector3(-s.x / 2 + 0.8, 0, s.y / 2 - 0.8))
	_park_lamp(Vector3(s.x / 2 - 0.8, 0, s.y / 2 - 0.8))

## Wedge you can ride up; size = (across, height, run), high side towards -Z.
func _ramp(pos: Vector3, size: Vector3, yaw: float, col: Color) -> void:
	var g := f * Transform3D(Basis(Vector3.UP, yaw), pos)
	b.shape("half", g, size, Vector3(0, size.y / 2, 0), col)
	var sh := ConvexPolygonShape3D.new()
	var h := size / 2.0
	sh.points = PackedVector3Array([Vector3(-h.x, 0, -h.z), Vector3(h.x, 0, -h.z), Vector3(-h.x, size.y, -h.z), Vector3(h.x, size.y, -h.z), Vector3(-h.x, 0, h.z), Vector3(h.x, 0, h.z)])
	b._shape(sh, g)
