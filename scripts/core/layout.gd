class_name Layout
extends RefCounted
## Pure geometry for free placement of stations and furniture inside the
## player's own spaces (room, workshop, barn and the rented places in town). No scene needed, so it is
## covered by unit tests. Positions are on the floor plane (x, z).

## Inner floor of each area (walls excluded) and the strip in front of the
## door that must stay free so the player can always get in and out.
const AREAS := {
	"room": {"rect": Rect2(-22.3, -15.3, 8.6, 6.6), "door": Rect2(-19.0, -10.4, 2.0, 1.8), "property": ""},
	"garage": {"rect": Rect2(45.2, -17.3, 8.6, 8.6), "door": Rect2(47.8, -10.6, 3.4, 2.2), "property": "garage"},
	"barn": {"rect": Rect2(-50.7, 29.2, 21.4, 13.6), "door": Rect2(-42.4, 29.0, 4.8, 2.8), "property": "barn"},
	"lockup": {"rect": Rect2(124.8, 33.8, 8.4, 9.6), "door": Rect2(127.2, 41.2, 3.6, 2.2), "property": "lockup"},
	"garage_west": {"rect": Rect2(-81.7, -19.1, 11.4, 10.4), "door": Rect2(-78.0, -10.9, 4.0, 2.2), "property": "garage_west"},
	"loft": {"rect": Rect2(21.1, -80.3, 8.0, 10.4), "door": Rect2(24.1, -72.1, 2.0, 2.2), "property": "loft"},
	"house": {"rect": Rect2(-13.7, 66.3, 12.4, 9.9), "door": Rect2(-8.6, 74.0, 2.2, 2.2), "property": "house"},
}
const GRID := 0.25

## Which area a floor point is in ("" if none).
static func area_at(x: float, z: float) -> String:
	for a in AREAS:
		if (AREAS[a]["rect"] as Rect2).has_point(Vector2(x, z)):
			return a
	return ""

## Footprint rectangle of an object of `size` (x by z) centred at (x, z),
## turned by `quarter` quarter turns (odd turns swap width and depth).
static func footprint(x: float, z: float, size: Vector2, quarter: int) -> Rect2:
	var s := size if posmod(quarter, 2) == 0 else Vector2(size.y, size.x)
	return Rect2(x - s.x / 2.0, z - s.y / 2.0, s.x, s.y)

static func snap(v: float) -> float:
	return roundf(v / GRID) * GRID

## True if `fp` lies inside the area, leaves the door strip free and does
## not overlap any of `others` (footprints of everything else in the area).
static func fits(area: String, fp: Rect2, others: Array) -> bool:
	if not AREAS.has(area):
		return false
	var r: Rect2 = AREAS[area]["rect"]
	if not r.encloses(fp):
		return false
	if (AREAS[area]["door"] as Rect2).intersects(fp):
		return false
	var inner := fp.grow(-0.02)
	for o in others:
		if inner.intersects(o as Rect2):
			return false
	return true

static func quarter_of(yaw: float) -> int:
	return posmod(int(roundf(yaw / (PI / 2.0))), 4)
