class_name PillDesign
extends RefCounted
## Player-designed tablets. A design is fully described by its item id, so
## models, saves and inventories never need a separate lookup:
##   pill.<main>.<second|0>.<additive|0>.<shape>.<c1>.<c2>.<pattern>.<motif>
## The motif is a 12x12 bitmap as 36 hex digits. Purely a game system:
## contents are game items, there are no real amounts or methods.

const PREFIX := "pill."
const N := 12
const MAX_DESIGNS := 16
const PER_BATCH := 3
const SHAPES := ["round", "oval", "capsule", "square", "triangle", "diamond", "hexagon", "heart", "star", "flower", "shield", "drop"]
const PATTERNS := ["solid", "split", "speckle", "ring", "stripes"]
const COLORS := ["f4f1ea", "ff5f8f", "ff9ad0", "e2383f", "ff8a2a", "ffd23f", "b6e84a", "3fc27a", "39d6c8", "49a7ff", "3d5be0", "8a5cff", "c56bff", "9b6a45", "8b93a3", "2b2d38"]
## Game items that can go into a tablet, with the colour of their powder.
const CONTENTS := {"mdma": "f0d9c4", "c2b": "ffc4dc", "ketamine": "eef6ff", "cocaine": "f8f8fa", "meth": "9fd2f2"}

## Own ready-made motifs; everything else is drawn by the player.
const MOTIFS := {
	"none": [],
	"star": ["............", ".....##.....", ".....##.....", "....####....", ".##########.", "..########..", "...######...", "...######...", "..###..###..", "..##....##..", ".##......##.", "............"],
	"moon": ["............", "....####....", "..#####.....", "..####......", ".####.......", ".####.......", ".####.......", ".####.......", "..####....#.", "..########..", "....#####...", "............"],
	"heart": ["............", "..###..###..", ".##########.", ".##########.", ".##########.", ".##########.", "..########..", "...######...", "....####....", ".....##.....", "............", "............"],
	"bolt": ["......###...", ".....###....", "....###.....", "...###......", "..########..", "..#######...", ".....###....", "....###.....", "...###......", "...##.......", "..##........", "............"],
	"smile": ["............", "..##....##..", "..##....##..", "..##....##..", "............", "............", ".##......##.", ".##......##.", "..##....##..", "...######...", "....####....", "............"],
	"crown": ["............", ".....##.....", ".#...##...#.", ".##.####.##.", ".##########.", ".##########.", ".##########.", "..########..", "............", "..########..", "..########..", "............"],
	"gull": ["............", "............", ".###....###.", "#####..#####", "##..####..##", "#....##....#", ".....##.....", "............", "...##..##...", "..########..", ".##..##..##.", "............"],
	"wave": ["............", "...####.....", "..######....", ".##...##....", ".#.....#....", ".......##..#", "#......#####", "##....#####.", "############", "############", "............", "............"],
	"lantern": [".....##.....", "...######...", "....####....", "..########..", ".##########.", ".##.####.##.", ".##.####.##.", ".##########.", "..########..", "....####....", "...######...", ".....##....."],
	"eye": ["............", "............", "....####....", "..########..", ".###....###.", "###..##..###", "###..##..###", ".###....###.", "..########..", "....####....", "............", "............"],
	"mushroom": ["............", "....####....", "..########..", ".##.####.##.", ".##########.", "####.##.####", "############", "....####....", "....####....", "....####....", "...######...", "............"],
}

static func motif_hex(rows: Array) -> String:
	var out := ""
	for y in N:
		var row := String(rows[y]) if y < rows.size() else ""
		for k in 3:
			var v := 0
			for b in 4:
				var x := k * 4 + b
				v = v * 2 + (1 if x < row.length() and row[x] == "#" else 0)
			out += "%x" % v
	return out

## 144 booleans, row by row.
static func motif_bits(hex: String) -> Array:
	var out: Array = []
	for i in N * 3:
		var v := hex.substr(i, 1).hex_to_int() if i < hex.length() else 0
		for b in 4:
			out.append((v >> (3 - b)) & 1 == 1)
	return out

static func bits_hex(bits: Array) -> String:
	var out := ""
	for i in N * 3:
		var v := 0
		for b in 4:
			v = v * 2 + (1 if bool(bits[i * 4 + b]) else 0)
		out += "%x" % v
	return out

static func default_design() -> Dictionary:
	return {"main": "mdma", "second": "", "additive": "", "shape": "round", "c1": 1, "c2": 0, "pattern": "solid", "motif": motif_hex(MOTIFS["gull"])}

static func is_pill(id: String) -> bool:
	return id.begins_with(PREFIX)

static func encode(d: Dictionary) -> String:
	var second := String(d.get("second", ""))
	var additive := String(d.get("additive", ""))
	return PREFIX + ".".join([String(d["main"]), second if second != "" else "0", additive if additive != "" else "0", String(d["shape"]), str(int(d["c1"])), str(int(d["c2"])), String(d["pattern"]), String(d["motif"])])

## {} when the id is not a well-formed design.
static func decode(id: String) -> Dictionary:
	var p := id.split(".")
	if p.size() != 9 or p[0] != "pill":
		return {}
	var d := {"main": p[1], "second": "" if p[2] == "0" else p[2], "additive": "" if p[3] == "0" else p[3], "shape": p[4],
		"c1": p[5].to_int(), "c2": p[6].to_int(), "pattern": p[7], "motif": p[8]}
	return d if valid(d) else {}

static func valid(d: Dictionary) -> bool:
	var motif := String(d.get("motif", ""))
	return CONTENTS.has(String(d.get("main", ""))) and (String(d.get("second", "")) == "" or CONTENTS.has(String(d["second"]))) \
		and String(d.get("second", "")) != String(d.get("main", "")) \
		and String(d.get("shape", "")) in SHAPES and String(d.get("pattern", "")) in PATTERNS \
		and int(d.get("c1", -1)) in range(COLORS.size()) and int(d.get("c2", -1)) in range(COLORS.size()) \
		and motif.length() == N * 3 and motif.is_valid_hex_number()

static func color(i: int) -> Color:
	return Color.html(String(COLORS[clampi(i, 0, COLORS.size() - 1)]))

## MDMA tablets are the "Ecstasy" family, everything else "own tablets".
static func family(d: Dictionary) -> String:
	return "xtc" if String(d["main"]) == "mdma" else "pill"

## Item entry. The player's name is used as name key: Loc returns unknown
## keys unchanged, so the name shows up everywhere.
static func item_def(d: Dictionary, name: String, db: DataDB) -> Dictionary:
	var v := 2.0 + 0.45 * float(db.items[d["main"]]["base_value"])
	if String(d["second"]) != "":
		v += 0.45 * float(db.items[d["second"]]["base_value"])
	if String(d["additive"]) != "":
		v += 0.5 * float(db.items.get(d["additive"], {}).get("base_value", 0))
	return {"name_key": name, "max_stack": 60, "base_value": int(round(v)), "category": "product", "has_quality": true,
		"family": family(d), "deal_mult": 1.0, "branded": true, "pill": true}

static func recipe_def(id: String, d: Dictionary, name: String) -> Dictionary:
	var ins := {String(d["main"]): 1, "press_powder": 1}
	if String(d["second"]) != "":
		ins[String(d["second"])] = 1
	if String(d["additive"]) != "":
		ins[String(d["additive"])] = 1
	return {"name_key": name, "station_kind": "pillpress", "inputs": ins, "outputs": {id: PER_BATCH}, "minutes": 25,
		"quality_from": String(d["main"]), "per_batch_time": false, "minigame": "press", "hand_max": 12}

static func recipe_id(id: String) -> String:
	return "press." + id
