class_name Effects
extends RefCounted
## Variant logic: a variant is a sorted set of effect tags joined by "+".
## Adding an effect can trigger a reaction that replaces an existing tag
## (e.g. flicker + violet -> aurora). Max tags per variant comes from data.

static func tags(variant: String) -> Array:
	return Array(variant.split("+", false))

static func join(t: Array) -> String:
	var c := t.duplicate()
	c.sort()
	return "+".join(c)

static func combine(db: DataDB, variant: String, effect: String) -> String:
	if effect == "":
		return variant
	var t := tags(variant)
	if effect in t:
		return variant
	for r in db.effect_reactions:
		var a := String(r["a"])
		var b := String(r["b"])
		var other := ""
		if effect == a:
			other = b
		elif effect == b:
			other = a
		if other != "" and other in t:
			t.erase(other)
			# the result may itself react with what's left
			return combine(db, join(t), String(r["result"]))
	t.append(effect)
	var max_tags := db.effect_max_tags
	while t.size() > max_tags:
		t.pop_front()
	return join(t)

## A "krasser Mix": two or more effects, or one that only a reaction makes.
## Customers who get one need to sit down for a while.
static func is_strong(db: DataDB, variant: String) -> bool:
	var t := tags(variant)
	if t.size() >= 2:
		return true
	for r in db.effect_reactions:
		if String(r["result"]) in t:
			return true
	return false

static func value_mult(db: DataDB, variant: String) -> float:
	var m := 1.0
	for e in tags(variant):
		m *= float(db.effects.get(e, {}).get("mult", 1.0))
	return m

static func display(db: DataDB, variant: String) -> String:
	var names: Array = []
	for e in tags(variant):
		names.append(Loc.t(String(db.effects.get(e, {}).get("name_key", e))))
	return " · ".join(names)
