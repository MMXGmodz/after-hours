class_name Graffiti
extends Node3D
## Sprayed tags and big pieces on the side walls of houses in the denser
## parts of town. All words are our own.

const WORDS := ["VESPER", "NITE", "TIDE", "GULLS", "MOONS", "SALT", "HAZE", "ECHO", "NOPE", "STATIC", "KRKN", "LUV", "ZZZ", "OK COOL", "WAKE UP", "FERN", "404", "LATE"]
const COLS := [Color(1.0, 0.3, 0.6), Color(0.25, 0.9, 0.95), Color(1.0, 0.8, 0.2), Color(0.6, 0.4, 1.0), Color(0.45, 0.95, 0.4), Color(1.0, 0.5, 0.2), Color(0.95, 0.95, 0.95)]
var count := 0

func build(plan: CityPlan) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 90210
	for l in plan.lots:
		var lot: CityPlan.Lot = l
		if not lot.style in ["downtown", "row", "industrial"] or rng.randf() > 0.5:
			continue
		var side := 1.0 if rng.randf() < 0.5 else -1.0
		var ax := Vector2(cos(lot.yaw), -sin(lot.yaw)) * side
		var wall := lot.pos + ax * (lot.size.x / 2.0)
		# only walls with room in front of them can be seen
		var open := true
		for o in plan.lots:
			if not is_same(o, lot) and Geometry2D.is_point_in_polygon(wall + ax * 1.6, (o as CityPlan.Lot).poly()):
				open = false
				break
		if not open:
			continue
		var n := Node3D.new()
		add_child(n)
		n.position = Vector3(wall.x + ax.x * 0.05, 0, wall.y + ax.y * 0.05)
		n.rotation.y = atan2(ax.x, ax.y)
		_piece(n, rng, lot.size.y)
		count += 1

func _piece(n: Node3D, rng: RandomNumberGenerator, depth: float) -> void:
	var a: Color = COLS[rng.randi_range(0, COLS.size() - 1)]
	var b: Color = COLS[rng.randi_range(0, COLS.size() - 1)]
	var word: String = WORDS[rng.randi_range(0, WORDS.size() - 1)]
	var tilt := rng.randf_range(-0.12, 0.12)
	var size := int(minf(330.0, depth * 150.0 / word.length()))
	var x := rng.randf_range(-0.8, 0.8)
	# shadow, body, highlight: three offset layers make a chunky piece
	for k in 3:
		var l := _tag(n, word, Vector3(x + [0.09, 0.0, -0.015][k], 1.75 + [-0.08, 0.0, 0.03][k], k * 0.012), size, [Color(0.07, 0.05, 0.1), a, a.lightened(0.45)][k], tilt)
		l.outline_size = [60, 34, 0][k]
		l.outline_modulate = [Color(0.07, 0.05, 0.1), b if b != a else Color.WHITE, Color.WHITE][k]
		if k == 2:
			l.modulate.a = 0.35
	for k in rng.randi_range(1, 3):
		_tag(n, WORDS[rng.randi_range(0, WORDS.size() - 1)].to_lower(), Vector3(rng.randf_range(-depth, depth) * 0.36, rng.randf_range(0.6, 3.0), 0.005), rng.randi_range(50, 90), COLS[rng.randi_range(0, COLS.size() - 1)], rng.randf_range(-0.4, 0.4))

func _tag(n: Node3D, t: String, p: Vector3, size: int, c: Color, tilt: float) -> Label3D:
	var l := Geo.label(n, t, p, size, c)
	l.rotation.z = tilt
	l.shaded = true
	l.outline_size = 0
	l.visibility_range_end = 75.0
	return l
