class_name CasinoArt
extends RefCounted
## Slot symbols as small generated textures (our own designs, no files).
## Each symbol is a list of shapes in a -1..1 square: circle [cx, cy, r] or
## polygon (PackedVector2Array), painted in order.

const N := 96
static var _tex: Dictionary = {}

static func texture(sym: String) -> ImageTexture:
	if _tex.has(sym):
		return _tex[sym]
	var shapes := _shapes(sym)
	var img := Image.create(N, N, false, Image.FORMAT_RGBA8)
	img.fill(Color(shapes[0][1], 0.0))
	for s in shapes:
		var col: Color = s[1]
		var box := _bounds(s[0])
		for y in range(maxi(int(box.position.y), 0), mini(int(box.end.y) + 2, N)):
			for x in range(maxi(int(box.position.x), 0), mini(int(box.end.x) + 2, N)):
				var hits := 0
				for k in 4:
					var p := Vector2(x + 0.25 + 0.5 * (k % 2), y + 0.25 + 0.5 * (k / 2)) / N * 2.0 - Vector2.ONE
					if _inside(s[0], p):
						hits += 1
				if hits > 0:
					img.set_pixel(x, y, img.get_pixel(x, y).blend(Color(col, hits / 4.0)))
	img.generate_mipmaps()
	_tex[sym] = ImageTexture.create_from_image(img)
	return _tex[sym]

static func _inside(shape: Variant, p: Vector2) -> bool:
	if shape is Array:
		return p.distance_squared_to(Vector2(shape[0], shape[1])) <= float(shape[2]) * float(shape[2])
	return Geometry2D.is_point_in_polygon(p, shape)

static func _bounds(shape: Variant) -> Rect2:
	var r := Rect2()
	if shape is Array:
		r = Rect2(shape[0] - shape[2], shape[1] - shape[2], shape[2] * 2, shape[2] * 2)
	else:
		r = Rect2(shape[0], Vector2.ZERO)
		for p in shape:
			r = r.expand(p)
	return Rect2((r.position + Vector2.ONE) * N / 2.0, r.size * N / 2.0)

static func _ellipse(c: Vector2, rx: float, ry: float, rot: float = 0.0) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in 28:
		out.append(c + Vector2(cos(TAU * i / 28) * rx, sin(TAU * i / 28) * ry).rotated(rot))
	return out

static func _poly(a: Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in range(0, a.size(), 2):
		out.append(Vector2(a[i], a[i + 1]))
	return out

static func _shapes(sym: String) -> Array:
	match sym:
		"fish":
			var c := Color("2f9fc4")
			return [[_poly([0.35, 0, 0.88, -0.45, 0.78, 0, 0.88, 0.45]), c.darkened(0.25)], [_ellipse(Vector2(-0.15, 0), 0.68, 0.42), c],
				[_ellipse(Vector2(-0.15, 0.16), 0.5, 0.2), c.lightened(0.5)], [_poly([-0.2, -0.36, 0.2, -0.72, 0.25, -0.32]), c.darkened(0.25)],
				[[-0.52, -0.08, 0.13], Color.WHITE], [[-0.55, -0.08, 0.06], Color.BLACK]]
		"anchor":
			var c := Color("37506e")
			var hook := PackedVector2Array()
			for i in 15:
				hook.append(Vector2(0, 0.1) + Vector2(cos(PI * i / 14), sin(PI * i / 14)) * 0.72)
			for i in 15:
				hook.append(Vector2(0, 0.0) + Vector2(cos(PI - PI * i / 14), sin(PI - PI * i / 14)) * 0.54)
			return [[[0, -0.66, 0.22], c], [[0, -0.66, 0.1], Color("f5efe0")], [_poly([-0.1, -0.48, 0.1, -0.48, 0.1, 0.78, -0.1, 0.78]), c],
				[_poly([-0.42, -0.34, 0.42, -0.34, 0.42, -0.18, -0.42, -0.18]), c], [hook, c],
				[_poly([-0.92, 0.2, -0.62, -0.14, -0.42, 0.24]), c], [_poly([0.92, 0.2, 0.62, -0.14, 0.42, 0.24]), c]]
		"lantern":
			return [[_poly([-0.09, -0.92, 0.09, -0.92, 0.09, -0.6, -0.09, -0.6]), Color("6b2a1c")], [_ellipse(Vector2(0, 0.02), 0.62, 0.6), Color("d8442e")],
				[_ellipse(Vector2(0, 0.02), 0.36, 0.6), Color("f07a3a")], [_ellipse(Vector2(0, 0.02), 0.13, 0.58), Color("ffd27a")],
				[_poly([-0.34, -0.66, 0.34, -0.66, 0.34, -0.5, -0.34, -0.5]), Color("6b2a1c")], [_poly([-0.34, 0.54, 0.34, 0.54, 0.34, 0.7, -0.34, 0.7]), Color("6b2a1c")],
				[_poly([-0.05, 0.7, 0.05, 0.7, 0.05, 0.95, -0.05, 0.95]), Color("e0a93a")]]
		"star":
			var a := PackedVector2Array()
			var b := PackedVector2Array()
			for i in 10:
				var d := Vector2.UP.rotated(TAU * i / 10)
				a.append(d * (0.92 if i % 2 == 0 else 0.42) + Vector2(0, 0.06))
				b.append(d * (0.6 if i % 2 == 0 else 0.28) + Vector2(0, 0.06))
			return [[a, Color("d99a1c")], [b, Color("ffd84a")]]
		"moon":
			var m := PackedVector2Array()
			for i in 21:
				m.append(Vector2(0.05, 0) + Vector2.from_angle(lerpf(0.9, TAU - 0.9, i / 20.0)) * 0.84)
			for i in 21:
				m.append(Vector2(0.36, 0) + Vector2.from_angle(lerpf(TAU - 1.18, 1.18, i / 20.0)) * 0.7)
			return [[m, Color("8a62d6")], [[-0.45, -0.2, 0.1], Color("b79af0")], [[-0.38, 0.28, 0.13], Color("b79af0")]]
	# gull: white bird over a gold coin
	return [[[0, 0, 0.93], Color("b8801a")], [[0, 0, 0.8], Color("f2bf3a")],
		[_poly([-0.78, -0.3, -0.42, -0.42, -0.12, -0.02, 0.12, -0.02, 0.42, -0.42, 0.78, -0.3, 0.45, -0.14, 0.16, 0.28, -0.16, 0.28, -0.45, -0.14]), Color.WHITE],
		[[0, 0.02, 0.19], Color.WHITE], [_poly([-0.08, 0.06, 0.08, 0.06, 0, 0.26]), Color("e8742a")], [[-0.08, -0.03, 0.035], Color.BLACK], [[0.08, -0.03, 0.035], Color.BLACK]]
