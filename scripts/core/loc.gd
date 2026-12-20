class_name Loc
extends RefCounted
## Minimal localisation: texts live in res://i18n/<lang>.json, never in code.
## Usage: Loc.t("key", {"n": 3}) -> replaces {n}.

static var lang: String = "de"
static var _tables: Dictionary = {}
static var languages: Array = ["de", "en"]

static func set_language(code: String) -> void:
	lang = code if code in languages else "en"
	_ensure(lang)

static func _ensure(code: String) -> void:
	if _tables.has(code):
		return
	var f := FileAccess.open("res://i18n/%s.json" % code, FileAccess.READ)
	if f == null:
		_tables[code] = {}
		return
	var d: Variant = JSON.parse_string(f.get_as_text())
	_tables[code] = d if d is Dictionary else {}

static func has(key: String) -> bool:
	_ensure(lang)
	return _tables[lang].has(key)

static func t(key: String, args: Dictionary = {}) -> String:
	_ensure(lang)
	var s: String = String(_tables[lang].get(key, ""))
	if s == "":
		_ensure("en")
		s = String(_tables["en"].get(key, key))
	for k in args:
		s = s.replace("{" + String(k) + "}", str(args[k]))
	return s
