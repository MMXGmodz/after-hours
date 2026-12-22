class_name MapView
extends Control
## Top-down map of Lantern Row for the phone: buildings, sidewalks, places,
## the player, active meeting points and known contacts.

const X0 := -57.0
const X1 := 110.0
const Z0 := -20.0
const Z1 := 44.0
var world: Node

func _init() -> void:
	custom_minimum_size = Vector2(920, 470)

func _process(_d: float) -> void:
	queue_redraw()

func _to_px(p: Vector3) -> Vector2:
	var sx := size.x / (X1 - X0)
	var sz := size.y / (Z1 - Z0)
	var s := minf(sx, sz)
	var off := (size - Vector2((X1 - X0) * s, (Z1 - Z0) * s)) / 2.0
	return off + Vector2((p.x - X0) * s, (p.z - Z0) * s)

func _scale() -> float:
	return minf(size.x / (X1 - X0), size.y / (Z1 - Z0))

func _draw() -> void:
	if world == null or Game.session == null:
		return
	var s := _scale()
	draw_rect(Rect2(_to_px(Vector3(X0, 0, Z0)), Vector2(X1 - X0, Z1 - Z0) * s), Color(0.06, 0.07, 0.09))
	# water
	draw_rect(Rect2(_to_px(Vector3(19, 0, 14)), Vector2(30, 8) * s), Color(0.05, 0.14, 0.24))
	# road + sidewalks
	draw_rect(Rect2(_to_px(Vector3(-55, 0, -5)), Vector2(163, 10) * s), Color(0.13, 0.13, 0.15))
	for z in [-6.5, 6.5]:
		draw_rect(Rect2(_to_px(Vector3(-55, 0, z - 1.5)), Vector2(163, 3) * s), Color(0.22, 0.22, 0.25))
	for r in world.map_rects:
		var rect: Rect2 = r[0]
		draw_rect(Rect2(_to_px(Vector3(rect.position.x, 0, rect.position.y)), rect.size * s), r[1])
	var font := get_theme_default_font()
	var nav: NavGraph = world.nav
	# named places
	var labels := {"kessler": "spot.kessler", "laundry": "spot.laundry", "park": "spot.park",
		"club_door": "spot.club_door", "mural_wall": "spot.mural_wall", "pier": "spot.pier",
		"dock_market": "spot.dock_market", "crane_yard": "spot.crane_yard"}
	for pname in labels:
		var p := _to_px(nav.place_pos(pname))
		draw_circle(p, 4, UIKit.DIM)
		var off := Vector2(6, 16) if pname == "laundry" else Vector2(6, -4)
		draw_string(font, p + off, Loc.t(labels[pname]), HORIZONTAL_ALIGNMENT_LEFT, -1, 13, UIKit.TEXT)
	var room := _to_px(nav.place_pos("player_room"))
	draw_circle(room, 5, UIKit.ACCENT)
	draw_string(font, room + Vector2(6, -4), Loc.t("map.home"), HORIZONTAL_ALIGNMENT_LEFT, -1, 13, UIKit.ACCENT)
	# active meeting points
	for x in Game.session.deals:
		if x.status == Deal.Status.ACCEPTED:
			var p := _to_px(nav.place_pos(x.spot))
			draw_arc(p, 11, 0, TAU, 24, UIKit.ACCENT2, 3)
			draw_string(font, p + Vector2(12, 14), "%s %s–%s" % [Game.session.contact_name(x.customer), Game.session._fmt_time(x.window_start), Game.session._fmt_time(x.window_end)], HORIZONTAL_ALIGNMENT_LEFT, -1, 13, UIKit.ACCENT2)
	# contacts that are out and about
	for cid in world.npcs:
		var n: CustomerNPC = world.npcs[cid]
		if n.visible:
			var p := _to_px(n.global_position)
			draw_circle(p, 4, n.color)
			draw_string(font, p + Vector2(5, 12), String(Game.db.customers[cid]["name"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 11, n.color.lightened(0.3))
	# player arrow
	var pl: Node3D = world.player
	var pp := _to_px(pl.global_position)
	var fwd := -pl.global_transform.basis.z
	var dir := Vector2(fwd.x, fwd.z).normalized()
	var side := Vector2(-dir.y, dir.x)
	draw_colored_polygon(PackedVector2Array([pp + dir * 10, pp - dir * 6 + side * 6, pp - dir * 6 - side * 6]), Color(1, 1, 1))
