class_name RollView
extends Control
## Picture for rolling by hand: an open paper with filling that closes into
## the finished stick over three steps.

var product := "joint"
var amount := 0.0
var _shown := 0.0

func advance(to: float) -> void:
	amount = to

func _process(delta: float) -> void:
	if _shown < amount:
		_shown = minf(amount, _shown + delta * 1.2)
		queue_redraw()

func _filling() -> Color:
	return {"joint": Color(0.35, 0.55, 0.25), "cigarette": Color(0.6, 0.4, 0.2)}.get(product, Color(0.93, 0.9, 0.86))

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.07, 0.08, 0.13))
	var mid := Vector2(size.x / 2.0, size.y / 2.0)
	var w := 210.0
	var x0 := mid.x - w / 2
	var open := 1.0 - _shown
	var r := 9.0
	var paper := Color(0.97, 0.95, 0.9)
	# the open sheet shrinks towards the stick
	var h := lerpf(r * 2, 84.0, open)
	draw_rect(Rect2(x0, mid.y - h / 2, w, h), paper.darkened(0.06))
	if open > 0.02:
		draw_rect(Rect2(x0, mid.y - h / 2, w, 5), Color(0.85, 0.75, 0.55))
		for i in 60:
			var p := Vector2(x0 + 34 + (i * 47) % int(w - 44), mid.y + ((i * 29) % 17 - 8) * lerpf(0.7, 1.3, open))
			draw_circle(p, 3.2, _filling().lightened(0.08 * (i % 3)))
	if _shown > 0.0:
		var covered := r * 2 * _shown
		var tip := 5.0 if product != "joint" else 14.0
		var pts := PackedVector2Array([Vector2(x0, mid.y + r - covered), Vector2(x0 + w - 4, mid.y + (r if product != "joint" else tip) - covered), Vector2(x0 + w - 4, mid.y + (r if product != "joint" else tip)), Vector2(x0, mid.y + r)])
		draw_colored_polygon(pts, paper)
	draw_rect(Rect2(x0, mid.y - r, 28, r * 2), Color(0.88, 0.6, 0.3) if product != "joint" else Color(0.9, 0.86, 0.74))
	if product == "kokarette" and _shown > 0.9:
		draw_rect(Rect2(x0 + 30, mid.y - r, 5, r * 2), Color(0.85, 0.2, 0.25))
