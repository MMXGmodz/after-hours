class_name Weather
extends RefCounted
## Weather of Port Vesper in blocks of three game hours. Computed from the
## game's seed and the clock only, so it needs no saving, the forecast is
## always right, and other random events are not affected.

const BLOCK := 180
const KINDS := ["clear", "cloudy", "fog", "rain", "storm"]
## sight: how far Wardens and witnesses see; people: share of passers-by out;
## grip: car handling; cloud, rain, fog, wind, wet feed the visuals.
const FX := {
	"clear": {"sight": 1.0, "people": 1.0, "grip": 1.0, "cloud": 0.18, "rain": 0.0, "fog": 0.0, "wind": 0.35, "wet": 0.0},
	"cloudy": {"sight": 1.0, "people": 0.9, "grip": 1.0, "cloud": 0.85, "rain": 0.0, "fog": 0.12, "wind": 0.7, "wet": 0.0},
	"fog": {"sight": 0.55, "people": 0.75, "grip": 1.0, "cloud": 0.6, "rain": 0.0, "fog": 1.0, "wind": 0.1, "wet": 0.25},
	"rain": {"sight": 0.7, "people": 0.5, "grip": 0.8, "cloud": 1.0, "rain": 0.6, "fog": 0.3, "wind": 0.8, "wet": 1.0},
	"storm": {"sight": 0.5, "people": 0.25, "grip": 0.65, "cloud": 1.0, "rain": 1.0, "fog": 0.4, "wind": 1.6, "wet": 1.0}}

var seed_value: int = 1337
## Set by tests and the screenshot tour to force one kind.
var forced := ""

func _init(p_seed: int = 1337) -> void:
	seed_value = p_seed

func _rand(i: int, salt: int) -> float:
	var r := RandomNumberGenerator.new()
	r.seed = hash([seed_value, i, salt])
	return r.randf()

## Smooth 0..1 moisture curve over the blocks.
func _moist(i: int) -> float:
	var x := float(i) / 2.5
	var k := floori(x)
	var t := x - k
	t = t * t * (3.0 - 2.0 * t)
	return lerpf(_rand(k, 1), _rand(k + 1, 1), t)

func kind_of_block(i: int) -> String:
	if i <= 3:
		return "clear"   # the first morning is always friendly
	var m := _moist(i)
	var h := (i * BLOCK / 60) % 24
	if h in [3, 6] and m > 0.25 and m < 0.68 and _rand(i, 2) < 0.4:
		return "fog"
	if m > 0.84:
		return "storm"
	if m > 0.66:
		return "rain"
	if m > 0.48:
		return "cloudy"
	return "clear"

func kind_at(total_minutes: int) -> String:
	return forced if forced != "" else kind_of_block(total_minutes / BLOCK)

func fx(total_minutes: int, key: String) -> float:
	return float(FX[kind_at(total_minutes)][key])

## The next n blocks: [[start minute, kind], ...], the current one first.
func forecast(total_minutes: int, n: int = 5) -> Array:
	var out: Array = []
	var i := total_minutes / BLOCK
	for k in n:
		out.append([(i + k) * BLOCK, kind_at(total_minutes) if k == 0 else kind_of_block(i + k)])
	return out
