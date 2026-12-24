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
	"motel": {"rect": Rect2(-111.7, -19.1, 7.4, 10.4), "door": Rect2(-109.1, -10.9, 2.2, 2.2), "property": "motel"},
	"bungalow": {"rect": Rect2(-105.7, 67.0, 13.4, 9.9), "door": Rect2(-100.1, 74.7, 2.2, 2.2), "property": "bungalow"},
	"warehouse": {"rect": Rect2(-119.7, -85.6, 21.4, 15.4), "door": Rect2(-111.5, -72.6, 5.0, 2.4), "property": "warehouse"},
	"mansion": {"rect": Rect2(118.3, -85.6, 21.4, 15.4), "door": Rect2(127.6, -72.4, 2.8, 2.2), "property": "mansion"},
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
## Mats and rugs ("flat") and hanging lamps ("ceiling") may cross the door strip.
static func fits(area: String, fp: Rect2, others: Array, layer: String = "floor") -> bool:
	if not AREAS.has(area):
		return false
	var r: Rect2 = AREAS[area]["rect"]
	if not r.encloses(fp):
		return false
	if not layer in ["flat", "ceiling"] and (AREAS[area]["door"] as Rect2).intersects(fp):
		return false
	var inner := fp.grow(-0.02)
	for o in others:
		if inner.intersects(o as Rect2):
			return false
	return true

static func quarter_of(yaw: float) -> int:
	return posmod(int(roundf(yaw / (PI / 2.0))), 4)

## Height of the finished floor.
static func floor_y(area: String) -> float:
	return 0.04 if area in ["room", "garage", "barn", ""] else 0.07

## Underside of the ceiling, for lamp cables and wall pieces.
static func ceiling(area: String) -> float:
	return float({"room": 3.2, "garage": 3.6, "barn": 5.0, "lockup": 3.3, "garage_west": 3.9, "loft": 3.5, "house": 3.1, "motel": 2.92, "bungalow": 3.02, "warehouse": 5.52, "mansion": 4.12}.get(area, 3.2))

## Where a wall piece of `size` lands when you aim at floor point (x, z):
## flat against the nearest wall, front (-Z) into the room. [x, z, quarter]
static func wall_spot(area: String, x: float, z: float, size: Vector2) -> Array:
	if not AREAS.has(area):
		return [x, z, 0]
	var r: Rect2 = AREAS[area]["rect"]
	var d := size.y / 2.0 + 0.005
	var w := size.x / 2.0
	var gaps := [absf(r.end.y - z), absf(r.end.x - x), absf(z - r.position.y), absf(x - r.position.x)]
	var q: int = gaps.find(gaps.min())
	if q % 2 == 0:
		return [clampf(snap(x), r.position.x + w, r.end.x - w), r.end.y - d if q == 0 else r.position.y + d, q]
	return [r.end.x - d if q == 1 else r.position.x + d, clampf(snap(z), r.position.y + w, r.end.y - w), q]
