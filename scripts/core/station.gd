class_name Station
extends RefCounted
## A production station instance with separate input/output containers.
## Inputs are consumed when a job starts; outputs are created when it ends.
## If the output is full the job waits ("blocked") instead of losing items.

signal changed
signal job_finished(station: Station)

var uid: String = ""
var type_id: String = ""
var db: DataDB
var input: Inventory
var output: Inventory
var job: Dictionary = {}  # {recipe, batches, remaining, total, outputs:[dicts]}
var last_error: String = ""
## Grime from finished jobs, 0..100. Every 10 points cost 1 quality on new
## jobs; cleaning (player or cleaner) brings it back down.
var dirt: float = 0.0
const DIRT_PER_JOB := 6.0

func _init(p_uid: String = "", p_type: String = "", p_db: DataDB = null) -> void:
	uid = p_uid
	type_id = p_type
	db = p_db
	var def := definition()
	input = Inventory.new(int(def.get("input_slots", 4)), db)
	output = Inventory.new(int(def.get("output_slots", 4)), db)

func definition() -> Dictionary:
	return db.stations.get(type_id, {}) if db else {}

func kind() -> String:
	return String(definition().get("kind", ""))

func is_busy() -> bool:
	return not job.is_empty()

## Recipes this station can run: same kind, and the station's tier is at
## least the recipe's min_tier (e.g. the static sieve needs the pro sieve).
func recipes() -> Array:
	var tier := int(definition().get("tier", 1))
	return db.recipes_for_kind(kind()).filter(func(rid): return int(db.recipes[rid].get("min_tier", 0)) <= tier)

## How many batches of recipe could start with the current input.
func possible_batches(recipe_id: String) -> int:
	var r: Dictionary = db.recipes.get(recipe_id, {})
	if r.is_empty():
		return 0
	var n: int = int(definition().get("max_batches", 1))
	var ins: Dictionary = r["inputs"]
	for item_id in ins:
		var have := _additive_count(r) if item_id == "@additive" else input.count(item_id)
		n = mini(n, have / int(ins[item_id]))
	return maxi(n, 0)

## The additive used by "@additive" recipes: the first additive in the input.
## Flavour concentrates only go into "additive_kind": "flavor" recipes,
## the other additives only into the rest.
func _chosen_additive(r: Dictionary) -> String:
	for i in input.size():
		var st := input.get_slot(i)
		if st != null and db.additive_fits(st.id, r):
			return st.id
	return ""

func _additive_count(r: Dictionary) -> int:
	var a := _chosen_additive(r)
	return 0 if a == "" else input.count(a)

## What one batch of the recipe would use and make with the current input,
## without changing anything. Used by the station preview.
## {"inputs": [{id, qty, variant}], "outputs": [{id, qty, variant}], "effect"}
func preview(recipe_id: String) -> Dictionary:
	var r: Dictionary = db.recipes.get(recipe_id, {})
	if r.is_empty():
		return {}
	var src := String(r.get("quality_from", ""))
	var src_variant := ""
	var lowest := 999
	for i in input.size():
		var st := input.get_slot(i)
		if st != null and st.id == src and st.quality < lowest:
			lowest = st.quality
			src_variant = st.variant
	var additive := _chosen_additive(r)
	var effect := ""
	var ins: Array = []
	for item_id in r["inputs"]:
		var real_id := String(item_id)
		var v := ""
		if real_id == "@additive":
			real_id = additive
			effect = db.additive_effect(additive)
		elif db.is_additive(real_id):
			effect = db.additive_effect(real_id)
		elif real_id == src:
			v = src_variant
		ins.append({"id": real_id, "qty": int(r["inputs"][item_id]), "variant": v})
	var outs: Array = []
	for out_id in r["outputs"]:
		var v := Effects.combine(db, src_variant, effect) if src != "" else ""
		outs.append({"id": String(out_id), "qty": int(r["outputs"][out_id]), "variant": v})
	return {"inputs": ins, "outputs": outs, "effect": effect}

## Explains what is missing, for clear UI feedback.
func missing_for(recipe_id: String) -> Dictionary:
	var r: Dictionary = db.recipes.get(recipe_id, {})
	var miss: Dictionary = {}
	for item_id in r.get("inputs", {}):
		var need := int(r["inputs"][item_id])
		var have := _additive_count(r) if item_id == "@additive" else input.count(item_id)
		if have < need:
			miss[item_id] = need - have
	return miss

## quality_bonus: extra points from the hand minigame (up to the recipe's
## "hand_max"). Recipes that inherit quality add it on top.
func start(recipe_id: String, batches: int = -1, quality_bonus: int = 0) -> bool:
	last_error = ""
	if is_busy():
		last_error = "err.station_busy"
		return false
	var r: Dictionary = db.recipes.get(recipe_id, {})
	if r.is_empty() or String(r.get("station_kind", "")) != kind():
		last_error = "err.recipe_invalid"
		return false
	if not (recipe_id in recipes()):
		last_error = "err.station_tier"
		return false
	var possible := possible_batches(recipe_id)
	if batches < 0:
		batches = possible
	batches = mini(batches, possible)
	if batches <= 0:
		last_error = "err.missing_inputs"
		return false
	var def := definition()
	var outputs: Array = []
	var pen := dirt_penalty()
	var src: String = String(r.get("quality_from", ""))
	var consumed: Array = []  # [quality, variant] per consumed source unit
	var effect := ""
	var additive := _chosen_additive(r)
	for item_id in r["inputs"]:
		var real_id: String = additive if item_id == "@additive" else item_id
		if item_id == "@additive":
			effect = db.additive_effect(additive)
		elif db.is_additive(real_id):
			effect = db.additive_effect(real_id)
		# variants: take lowest quality first so better units are kept
		var removed: Array = input.remove(real_id, int(r["inputs"][item_id]) * batches)
		assert(not removed.is_empty())
		if item_id == src:
			for st in removed:
				for k in st.qty:
					consumed.append([st.quality, st.variant])
	for out_id in r["outputs"]:
		var per := int(r["outputs"][out_id])
		if src != "":
			# Each output unit inherits quality + variant of the unit it came
			# from; "@additive" recipes add the additive's effect on top.
			# Recipes that turn several source units into fewer outputs
			# (pressing) average the quality of each batch instead.
			var groups: Dictionary = {}
			var n_src := int(r["inputs"][src])
			if per % n_src == 0:
				for cv in consumed:
					var key := "%d|%s" % [int(cv[0]), Effects.combine(db, String(cv[1]), effect)]
					groups[key] = int(groups.get(key, 0)) + per / n_src
			else:
				for b in batches:
					var qs := 0
					for k in n_src:
						qs += int(consumed[b * n_src + k][0])
					var v0 := String(consumed[b * n_src][1])
					var key := "%d|%s" % [int(round(float(qs) / float(n_src))), Effects.combine(db, v0, effect)]
					groups[key] = int(groups.get(key, 0)) + per
			for key in groups:
				var parts: PackedStringArray = String(key).split("|")
				outputs.append({"id": out_id, "qty": int(groups[key]), "q": clampi(int(parts[0]) + int(r.get("quality_add", 0)) + quality_bonus - pen, 0, 100), "v": parts[1]})
		else:
			var q: int = clampi(int(r.get("base_quality", 50)) + int(def.get("quality_bonus", 0)) + quality_bonus - pen, 0, 100)
			outputs.append({"id": out_id, "qty": per * batches, "q": q})
	var minutes: float = float(r.get("minutes", 10))
	if src != "" and bool(r.get("per_batch_time", true)):
		minutes *= batches  # per-unit work (bottling)
	minutes = ceil(minutes / float(def.get("speed", 1.0)))
	job = {"recipe": recipe_id, "batches": batches, "remaining": int(minutes), "total": int(minutes), "outputs": outputs}
	changed.emit()
	return true

func progress() -> float:
	if job.is_empty():
		return 0.0
	return 1.0 - float(job["remaining"]) / maxf(1.0, float(job["total"]))

func is_blocked() -> bool:
	return is_busy() and int(job["remaining"]) <= 0

func tick(minutes: int = 1) -> void:
	if job.is_empty():
		return
	job["remaining"] = maxi(0, int(job["remaining"]) - minutes)
	if int(job["remaining"]) <= 0:
		_try_complete()
	changed.emit()

func _try_complete() -> void:
	var rest: Array = []
	for o in job["outputs"]:
		var left := output.add(String(o["id"]), int(o["qty"]), int(o["q"]), String(o.get("v", "")))
		if left > 0:
			rest.append({"id": o["id"], "qty": left, "q": o["q"], "v": o.get("v", "")})
	if rest.is_empty():
		job = {}
		if kind() != "storage":
			dirt = minf(100.0, dirt + DIRT_PER_JOB)
		last_error = ""
		job_finished.emit(self)
	else:
		job["outputs"] = rest
		last_error = "err.output_full"

## Swap to an upgraded type; contents and running job are kept.
func upgrade_to(new_type: String) -> void:
	type_id = new_type
	var def := definition()
	input.resize(int(def.get("input_slots", input.size())))
	output.resize(int(def.get("output_slots", output.size())))
	changed.emit()

## Items "inside" a running job count for conservation checks.
func items_in_job() -> int:
	var n := 0
	for o in job.get("outputs", []):
		n += int(o["qty"])
	return n

func dirt_penalty() -> int:
	return int(dirt / 10.0)

func clean(amount: float = 100.0) -> void:
	dirt = maxf(0.0, dirt - amount)
	changed.emit()

func to_dict() -> Dictionary:
	return {"uid": uid, "type": type_id, "in": input.to_array(), "out": output.to_array(), "job": job, "dirt": dirt}

func load_dict(d: Dictionary) -> void:
	type_id = String(d.get("type", type_id))
	var def := definition()
	input = Inventory.new(int(def.get("input_slots", 4)), db)
	output = Inventory.new(int(def.get("output_slots", 4)), db)
	input.load_array(Array(d.get("in", [])))
	output.load_array(Array(d.get("out", [])))
	job = Dictionary(d.get("job", {}))
	dirt = float(d.get("dirt", 0.0))
	changed.emit()

## Hand press: 1 inside the green zone, falling to 0 a little outside of it.
const PRESS_ZONE := 0.08

static func press_points(pressure: float, center: float) -> float:
	return clampf(1.0 - (absf(pressure - center) - PRESS_ZONE) / 0.2, 0.0, 1.0)
