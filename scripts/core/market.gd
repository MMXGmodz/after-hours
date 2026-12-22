class_name Market
extends RefCounted
## Your own price list (product app): asking price, on sale or not, and
## favourites per product. The suggested price is what customers pay by
## default, so an untouched list changes nothing. Also knows how addictive
## a product is; regulars who get hooked order more often.

const ADDICTIVE := {"lumen": 0.12, "pulse": 0.18, "haze": 0.08, "vape": 0.2, "smoke": 0.3, "shroom": 0.03,
	"c2b": 0.05, "mdma": 0.25, "xtc": 0.22, "pill": 0.22, "keta": 0.35, "coke": 0.6, "meth": 0.85}
const MIN_RATIO := 0.5
const MAX_RATIO := 2.0

var s: GameSession
var prices: Dictionary = {}    # id -> asking price
var off: Dictionary = {}       # id -> true (not for sale)
var fav: Dictionary = {}       # id -> true
var rng := RandomNumberGenerator.new()

func _init(p_session: GameSession) -> void:
	s = p_session
	rng.seed = s.seed_value * 17 + 3

func suggested(id: String) -> int:
	var it := s.db.item(id)
	return maxi(1, int(round(float(it.get("base_value", 1)) * float(it.get("deal_mult", 1.0)) * 1.25)))

func price(id: String) -> int:
	return int(prices.get(id, suggested(id)))

func set_price(id: String, p: int) -> void:
	var sug := suggested(id)
	p = clampi(p, maxi(1, int(ceil(sug * MIN_RATIO))), int(sug * MAX_RATIO))
	if p == sug:
		prices.erase(id)
	else:
		prices[id] = p

func listed(id: String) -> bool:
	return not off.has(id)

func set_listed(id: String, on: bool) -> void:
	if on:
		off.erase(id)
	else:
		off[id] = true

func toggle_fav(id: String) -> void:
	if fav.has(id):
		fav.erase(id)
	else:
		fav[id] = true

func ratio(id: String) -> float:
	return float(price(id)) / float(suggested(id))

## Everything you have made so far, by family in database order.
func made() -> Dictionary:
	var out: Dictionary = {}
	for id in s.db.products():
		if int(s.stats["produced"].get(id, 0)) <= 0:
			continue
		var f := String(s.db.item(id).get("family", ""))
		if not out.has(f):
			out[f] = []
		out[f].append(id)
	return out

func addictiveness(id: String) -> float:
	var it := s.db.item(id)
	return float(it.get("addictive", ADDICTIVE.get(String(it.get("family", "")), 0.0)))

# ------------------------------------------------------------------ demand
## A family is closed when you make something of it and sell none of it.
func family_open(family: String) -> bool:
	var ids: Array = made().get(family, [])
	return ids.is_empty() or ids.any(func(id: String) -> bool: return listed(id))

## Price factor for a request: your price for this product, or the average
## of what you offer when they just want "some of this family".
func factor(family: String, product: String) -> float:
	if product != "":
		return ratio(product)
	var ids: Array = (made().get(family, []) as Array).filter(func(id: String) -> bool: return listed(id))
	if ids.is_empty():
		return 1.0
	var sum := 0.0
	for id in ids:
		sum += ratio(id)
	return sum / ids.size()

## Too expensive? Loyal and hooked customers put up with more. 0..1.
func walk_away(cid: String) -> float:
	var c: CustomerState = s.customers[cid]
	var worst := 1.0
	for f in s.customer_def(cid).get("families", []):
		worst = maxf(worst, factor(String(f), ""))
	return clampf((worst - 1.0) * 1.1 - 0.25 * c.trust - 0.35 * c.addiction, 0.0, 0.95) if worst > 1.0 else 0.0

## Does this customer write today? False = nothing on sale or too dear.
func will_ask(cid: String) -> bool:
	var fams: Array = s.customer_def(cid).get("families", ["lumen"])
	if not fams.any(func(f: Variant) -> bool: return family_open(String(f))):
		return false
	var w := walk_away(cid)
	return w <= 0.0 or rng.randf() >= w

## Goods handed over: the more addictive, the sooner they come back.
func on_use(cid: String, id: String, qty: int) -> void:
	var c: CustomerState = s.customers.get(cid)
	if c != null:
		c.addiction = clampf(c.addiction + (1.0 - c.addiction) * addictiveness(id) * minf(0.25, 0.05 * qty), 0.0, 1.0)

func morning() -> void:
	for cid in s.customers:
		var c: CustomerState = s.customers[cid]
		c.addiction = maxf(0.0, c.addiction - 0.02)

func to_dict() -> Dictionary:
	return {"prices": prices, "off": off.keys(), "fav": fav.keys()}

func load_dict(d: Dictionary) -> void:
	prices = {}
	for id in d.get("prices", {}):
		prices[id] = int(d["prices"][id])
	off = {}
	for id in d.get("off", []):
		off[String(id)] = true
	fav = {}
	for id in d.get("fav", []):
		fav[String(id)] = true
