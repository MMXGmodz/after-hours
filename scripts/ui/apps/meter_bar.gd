class_name MeterBar
extends Control
## Horizontal scale with a marker: a colour gradient (relationship) or a
## plain fill (addiction, addictiveness).

const REL := [Color("d9433f"), Color("e8923a"), Color("ecd54a"), Color("6fc95a"), Color("4aa8f0")]

var value := 0.0
var fill := Color.TRANSPARENT  # transparent = gradient with marker

static func make(parent: Node, v: float, p_fill: Color = Color.TRANSPARENT, w: float = 300.0) -> MeterBar:
	var b := MeterBar.new()
	b.value = clampf(v, 0.0, 1.0)
	b.fill = p_fill
	b.custom_minimum_size = Vector2(w, 20)
	b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(b)
	return b

## Relationship colour for a trust value.
static func rel_color(v: float) -> Color:
	var x := clampf(v, 0.0, 1.0) * (REL.size() - 1)
	var i := mini(int(x), REL.size() - 2)
	return (REL[i] as Color).lerp(REL[i + 1], x - i)

static func rel_word(v: float) -> String:
	return Loc.t("rel.%d" % clampi(int(v * 5.0), 0, 4))

func _draw() -> void:
	var r := Rect2(0, 4, size.x, size.y - 8)
	if fill.a > 0.0:
		draw_rect(r, Color(0.08, 0.09, 0.13))
		draw_rect(Rect2(r.position, Vector2(r.size.x * value, r.size.y)), fill)
		draw_rect(r, Color(1, 1, 1, 0.25), false, 1.0)
		return
	var n := REL.size() - 1
	for i in n:
		var x0 := r.position.x + r.size.x * i / n
		var x1 := r.position.x + r.size.x * (i + 1) / n
		var y1 := r.end.y
		draw_polygon([Vector2(x0, r.position.y), Vector2(x1, r.position.y), Vector2(x1, y1), Vector2(x0, y1)], [REL[i], REL[i + 1], REL[i + 1], REL[i]])
	var x := r.position.x + r.size.x * value
	draw_rect(Rect2(x - 3, 0, 6, size.y), Color(0.05, 0.05, 0.07))
	draw_rect(Rect2(x - 2, 1, 4, size.y - 2), Color.WHITE)
