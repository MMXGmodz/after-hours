class_name GameClock
extends RefCounted
## In-game time. total_minutes counts from day 0, 00:00.

signal minute_passed(total_minutes: int)
signal hour_passed(hour: int)
signal day_started(day: int)

var total_minutes: int = 7 * 60  # start day 0 at 07:00
var _accum: float = 0.0
var minutes_per_second: float = 1.0
var paused: bool = false

func day() -> int:
	return total_minutes / 1440

func minute_of_day() -> int:
	return total_minutes % 1440

func hour() -> int:
	return minute_of_day() / 60

func weekday() -> int:
	return day() % 7

func time_string() -> String:
	var m := minute_of_day()
	return "%02d:%02d" % [m / 60, m % 60]

## Real-time update.
func update(delta: float) -> void:
	if paused:
		return
	_accum += delta * minutes_per_second
	while _accum >= 1.0:
		_accum -= 1.0
		advance(1)

func advance(minutes: int) -> void:
	for i in minutes:
		var prev_hour := hour()
		var prev_day := day()
		total_minutes += 1
		minute_passed.emit(total_minutes)
		if hour() != prev_hour:
			hour_passed.emit(hour())
		if day() != prev_day:
			day_started.emit(day())

## True if hour h lies in [from, to) on a 24h circle (handles wrap past midnight).
static func hour_in_range(h: int, from: int, to: int) -> bool:
	if from == to:
		return true
	if from < to:
		return h >= from and h < to
	return h >= from or h < to

## 0 = midnight, 0.5 = noon; used for lighting.
func day_fraction() -> float:
	return (float(minute_of_day()) + _accum) / 1440.0
