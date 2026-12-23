class_name Wardrobe
extends RefCounted
## Clothes the player owns and wears (data/clothes.json). One piece per
## slot; the worn pieces patch the player's Character look. Style points
## make street customers a little more willing. A fresh outfit put on
## while nobody watches cools a running search.

signal changed

const SLOTS := ["head", "eyes", "face", "neck", "top", "jacket", "legs", "shoes"]
const BASE := {"skin": "#c99a72", "shirt": "#2f3b52", "pants": "#22232a", "hair": "#2a1a10", "hair_style": "short", "height": 1.78, "lids": 0.15, "shirt_style": "tee", "build": 1.0}
const SKINS := ["#f5c799", "#dba06d", "#c99a72", "#a8734d", "#734c33"]
const HAIRS := ["#2a1a10", "#5a3818", "#bf994d", "#8a8a90", "#99401f", "#d04a8a", "#2f8fc0"]
const HAIR_STYLES := ["short", "side", "curly", "afro", "long", "ponytail", "bun", "mohawk", "bald"]
const DISGUISE_EVERY := 360

var s: GameSession
var owned: Dictionary = {}       # id -> true
var worn: Dictionary = {}        # slot -> id
var body: Dictionary = {}        # own choices: skin, hair, hair_style, beard
var last_disguise := -DISGUISE_EVERY

func _init(p_session: GameSession) -> void:
	s = p_session

func def(id: String) -> Dictionary:
	return s.db.clothes.get(id, {})

func buy(id: String, price: int = -1) -> Dictionary:
	var d := def(id)
	if d.is_empty():
		return s._err("err.not_sold")
	if owned.has(id):
		return s._err("err.already_owned")
	var cost := int(d["price"]) if price < 0 else price
	if not s.wallet.spend_any(cost, "clothes", id, s.clock.day(), s.clock.minute_of_day()):
		return s._err("err.no_money")
	owned[id] = true
	wear(id)
	return {"ok": true, "cost": cost}

## Put a piece on, or take it off when it is already worn.
func wear(id: String) -> bool:
	if not owned.has(id):
		return false
	var slot := String(def(id)["slot"])
	if worn.get(slot, "") == id:
		worn.erase(slot)
	else:
		worn[slot] = id
	_disguise()
	changed.emit()
	return true

func set_body(key: String, value: Variant) -> void:
	body[key] = value
	changed.emit()

func _disguise() -> void:
	var now := s.clock.total_minutes
	if s.police.level() == 0 or s.police.seen or now - last_disguise < DISGUISE_EVERY:
		return
	last_disguise = now
	s.police.cool(0.55)
	s.toast.emit(Loc.t("toast.disguise"))

func style() -> int:
	var n := 0
	for slot in worn:
		n += int(def(worn[slot]).get("style", 0))
	return n

## Added to the chance that street customers accept, at most 10 points.
func charm() -> float:
	return minf(0.1, style() * 0.006)

func masked() -> bool:
	return worn.has("face")

## Look for Character.build; `extra` shows a piece without owning it.
func look(extra: String = "") -> Dictionary:
	var lk := BASE.duplicate()
	for k in body:
		lk[k] = body[k]
	var pieces: Dictionary = worn.duplicate()
	if extra != "":
		pieces[String(def(extra)["slot"])] = extra
	for slot in SLOTS:
		if pieces.has(slot):
			var p: Dictionary = def(pieces[slot]).get("look", {})
			for k in p:
				lk[k] = p[k]
	return lk

func to_dict() -> Dictionary:
	return {"owned": owned.keys(), "worn": worn, "body": body, "last": last_disguise}

func load_dict(d: Dictionary) -> void:
	owned = {}
	for id in d.get("owned", []):
		if s.db.clothes.has(id):
			owned[id] = true
	worn = {}
	var w: Dictionary = d.get("worn", {})
	for slot in w:
		if owned.has(w[slot]):
			worn[slot] = w[slot]
	body = Dictionary(d.get("body", {}))
	last_disguise = int(d.get("last", -DISGUISE_EVERY))
	changed.emit()
