class_name GameLog
extends RefCounted
## Tiny logger: prints with a category and keeps the last lines for the debug overlay.

static var lines: Array = []
static var enabled: bool = true

static func info(cat: String, text: String) -> void:
	_add("I", cat, text)

static func warn(cat: String, text: String) -> void:
	_add("W", cat, text)
	push_warning("[%s] %s" % [cat, text])

static func _add(level: String, cat: String, text: String) -> void:
	var line := "%s [%s] %s" % [level, cat, text]
	lines.append(line)
	if lines.size() > 40:
		lines.pop_front()
	if enabled:
		print(line)
