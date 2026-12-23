class_name DataDB
extends RefCounted
## Read-only content database loaded from res://data/*.json.

var items: Dictionary = {}
var recipes: Dictionary = {}
var stations: Dictionary = {}
var shops: Dictionary = {}
var customers: Dictionary = {}
var quests: Dictionary = {}
var properties: Dictionary = {}
var workers: Dictionary = {}
var vehicles: Dictionary = {}
var cars: Dictionary = {}
var clothes: Dictionary = {}
var police: Dictionary = {}
var groups: Dictionary = {}
var parties: Dictionary = {}
var dealers: Dictionary = {}
var furniture: Dictionary = {}
var districts: Dictionary = {}
var shisha: Dictionary = {}
var ranks: Array = []
var effects: Dictionary = {}
var effect_reactions: Array = []
var effect_changes: Dictionary = {}  # ingredient effect -> {tag in the mix: what it becomes}
var effect_max_tags: int = 8

func load_all(base: String = "res://data") -> bool:
	items = _load(base + "/items.json")
	recipes = _load(base + "/recipes.json")
	stations = _load(base + "/stations.json")
	shops = _load(base + "/shop.json")
	customers = _load(base + "/customers.json")
	quests = _load(base + "/quests.json")
	properties = _load(base + "/properties.json")
	workers = _load(base + "/workers.json")
	vehicles = _load(base + "/vehicles.json")
	cars = _load(base + "/cars.json")
	clothes = _load(base + "/clothes.json")
	police = _load(base + "/police.json")
	groups = _load(base + "/groups.json")
	parties = _load(base + "/parties.json")
	dealers = _load(base + "/dealers.json")
	furniture = _load(base + "/furniture.json")
	districts = _load(base + "/districts.json")
	shisha = _load(base + "/shisha.json")
	ranks = _load(base + "/ranks.json").get("ranks", [])
	var fx := _load(base + "/effects.json")
	effects = fx.get("effects", {})
	effect_reactions = fx.get("reactions", [])
	effect_changes = {}
	for c in fx.get("changes", []):
		if not effect_changes.has(c["add"]):
			effect_changes[c["add"]] = {}
		effect_changes[c["add"]][c["from"]] = String(c["to"])
	effect_max_tags = int(fx.get("max_tags", 8))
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

## Player-designed tablets become normal items plus a recipe.
func register_pill(id: String, pill_name: String, with_recipe: bool = true) -> void:
	var d := PillDesign.decode(id)
	if d.is_empty():
		return
	items[id] = PillDesign.item_def(d, pill_name, self)
	if with_recipe:
		recipes[PillDesign.recipe_id(id)] = PillDesign.recipe_def(id, d, pill_name)
	else:
		recipes.erase(PillDesign.recipe_id(id))

## A new game starts without the tablets of the last one.
func clear_pills() -> void:
	for id in items.keys():
		if PillDesign.is_pill(id):
			items.erase(id)
			recipes.erase(PillDesign.recipe_id(id))

func item(id: String) -> Dictionary:
	if PillDesign.is_pill(id) and not items.has(id):
		register_pill(id, Loc.t("pill.unnamed"), false)
	return items.get(id, {})

func max_stack(id: String) -> int:
	return int(item(id).get("max_stack", 20))

func item_name(id: String) -> String:
	if id == "@additive":
		return Loc.t("item.any_additive")
	var key := String(item(id).get("name_key", id))
	return Loc.t(key)

func products() -> Array:
	var out: Array = []
	for id in items:
		if String(items[id].get("category", "")) == "product":
			out.append(id)
	return out

## Product item ids of a family, in a stable order.
func family_products(family: String) -> Array:
	var out: Array = []
	for id in items:
		if String(items[id].get("category", "")) == "product" and String(items[id].get("family", "")) == family:
			out.append(id)
	out.sort()
	return out

## Does `id` match an entry of a wish list? Entries are item ids or
## "@family" for everything of one family.
func matches(id: String, wishes: Array) -> bool:
	return id in wishes or ("@" + String(item(id).get("family", ""))) in wishes

## Legal goods (cigarettes): no heat when sold, not taken by the Wardens.
func is_legal(id: String) -> bool:
	return bool(item(id).get("legal", false))

func is_additive(id: String) -> bool:
	return String(item(id).get("category", "")) == "additive"

## Whether an additive can be used in a recipe: flavour concentrates
## ("flavor": true) only in flavour recipes, the others everywhere else.
func additive_fits(id: String, recipe: Dictionary) -> bool:
	if not is_additive(id):
		return false
	return bool(item(id).get("flavor", false)) == (String(recipe.get("additive_kind", "")) == "flavor")

## All flavour tags (base flavours and the ones you get by combining).
func flavor_tags() -> Array:
	var out: Array = []
	for e in effects:
		if bool(effects[e].get("flavor", false)):
			out.append(e)
	return out

func effect_change(add: String, tag: String) -> String:
	return String((effect_changes.get(add, {}) as Dictionary).get(tag, ""))

## True for effects you only get by changing another one.
func is_change_result(e: String) -> bool:
	return effect_changes.values().any(func(c: Dictionary) -> bool: return e in c.values())

func additive_effect(id: String) -> String:
	return String(item(id).get("effect", ""))

func recipes_for_kind(kind: String) -> Array:
	var out: Array = []
	for rid in recipes:
		if String(recipes[rid].get("station_kind", "")) == kind:
			out.append(rid)
	return out  # file order: the basic recipe of a station comes first

static func quality_grade(q: int) -> String:
	if q >= 85:
		return "grade.radiant"
	if q >= 65:
		return "grade.bright"
	if q >= 40:
		return "grade.clear"
	return "grade.murky"

## Hash & extracts use a star scale (1★–6★) instead of the glow grades.
static func star_count(q: int) -> int:
	return clampi(1 + (q - 5) / 15, 1, 6)

func grade_text(item_or_family: String, q: int) -> String:
	var fam := item_or_family
	if items.has(item_or_family):
		fam = String(items[item_or_family].get("family", ""))
	if fam in ["haze", "vape", "shroom", "coke", "meth", "smoke", "mdma", "xtc", "keta", "c2b", "pill", "lean"]:
		return "★".repeat(star_count(q))
	return Loc.t(quality_grade(q))
