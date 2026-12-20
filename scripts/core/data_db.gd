class_name DataDB
extends RefCounted
## Read-only content database loaded from res://data/*.json.

var items: Dictionary = {}
var recipes: Dictionary = {}
var stations: Dictionary = {}
var shops: Dictionary = {}
var customers: Dictionary = {}
var quests: Dictionary = {}
var ranks: Array = []

func load_all(base: String = "res://data") -> bool:
	items = _load(base + "/items.json")
	recipes = _load(base + "/recipes.json")
	stations = _load(base + "/stations.json")
	shops = _load(base + "/shop.json")
	customers = _load(base + "/customers.json")
	quests = _load(base + "/quests.json")
	ranks = _load(base + "/ranks.json").get("ranks", [])
	return not items.is_empty() and not recipes.is_empty()

func _load(path: String) -> Dictionary:
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		push_error("DataDB: cannot open " + path)
		return {}
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	if parsed is Dictionary:
		return parsed
	push_error("DataDB: invalid JSON in " + path)
	return {}

func item(id: String) -> Dictionary:
	return items.get(id, {})

func max_stack(id: String) -> int:
	return int(item(id).get("max_stack", 20))

func item_name(id: String) -> String:
	var key := String(item(id).get("name_key", id))
	return Loc.t(key)

func products() -> Array:
	var out: Array = []
	for id in items:
		if String(items[id].get("category", "")) == "product":
			out.append(id)
	return out

func recipes_for_kind(kind: String) -> Array:
	var out: Array = []
	for rid in recipes:
		if String(recipes[rid].get("station_kind", "")) == kind:
			out.append(rid)
	out.sort()
	return out

static func quality_grade(q: int) -> String:
	if q >= 85:
		return "grade.radiant"
	if q >= 65:
		return "grade.bright"
	if q >= 40:
		return "grade.clear"
	return "grade.murky"
