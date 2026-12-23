class_name Effects
extends RefCounted
## Variant logic: a variant is a sorted set of effect tags joined by "+".
## Adding an effect first turns some tags that are already in into others
## ("changes": ingredient effect X makes Z out of Y, X itself joins the mix).
## Then it can fuse with one tag ("reactions": flicker + violet -> aurora).
## A full mix (max_tags) takes no new effects but can still change.

static func tags(variant: String) -> Array:
	return Array(variant.split("+", false))

static func join(t: Array) -> String:
	var c := t.duplicate()
	c.sort()
	return "+".join(c)

static func combine(db: DataDB, variant: String, effect: String) -> String:
	if effect == "":
		return variant
	var before := tags(variant)
	var t: Array = []
	for tag: String in before:
		var to := db.effect_change(effect, tag)
		if to != "" and not (to in before) and not (to in t):
			t.append(to)
		else:
			t.append(tag)
	if effect in t:
		return join(t)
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
	if t.size() < db.effect_max_tags:
		t.append(effect)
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

## Every effect adds its share, so eight good ones are worth a lot without
## the price running away.
static func value_mult(db: DataDB, variant: String) -> float:
	var m := 1.0
	for e in tags(variant):
		m += float(db.effects.get(e, {}).get("mult", 1.0)) - 1.0
	return m

## What a mix does for you when you use it yourself: best speed and jump.
static func perks(db: DataDB, variant: String) -> Dictionary:
	var out := {"speed": 1.0, "jump": 1.0}
	for e in tags(variant):
		var p: Dictionary = db.effects.get(e, {}).get("perk", {})
		for k: String in out:
			out[k] = maxf(float(out[k]), float(p.get(k, 1.0)))
	return out

## Effect tags found so far in any product, in the order of the data file.
static func found(db: DataDB, discovered: Dictionary) -> Array:
	var have: Dictionary = {}
	for fam in discovered:
		for v in discovered[fam]:
			for e in tags(String(v)):
				have[e] = true
	return db.effects.keys().filter(func(e: String) -> bool: return have.has(e))

## First few effects and how many more, for lines with little room.
static func short(db: DataDB, variant: String, most: int = 3) -> String:
	var t := tags(variant)
	if t.size() <= most:
		return display(db, variant)
	return "%s +%d" % [display(db, join(t.slice(0, most))), t.size() - most]

static func display(db: DataDB, variant: String) -> String:
	var names: Array = []
	for e in tags(variant):
		names.append(Loc.t(String(db.effects.get(e, {}).get("name_key", e))))
	return " · ".join(names)
