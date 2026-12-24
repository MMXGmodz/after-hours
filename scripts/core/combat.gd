class_name Combat
extends RefCounted
## Rules of melee fights: your health, weapon damage, what a knock-out
## costs and how the Wardens react. The world decides who is in reach and
## moves the people (see Melee and Brawler).

signal hp_changed(hp: float)
signal knocked_out(cash: int)

const MAX_HP := 100.0
## kind of person -> health, punch damage, pause between punches, brave
const FOES := {
	"passer": {"hp": 35.0, "damage": 4.0, "pause": 1.6, "brave": false},
	"customer": {"hp": 40.0, "damage": 4.0, "pause": 1.6, "brave": false},
	"business": {"hp": 35.0, "damage": 4.0, "pause": 1.6, "brave": false},
	"hippies": {"hp": 35.0, "damage": 3.0, "pause": 1.8, "brave": false},
	"gang": {"hp": 60.0, "damage": 9.0, "pause": 1.15, "brave": true},
	"bikers": {"hp": 85.0, "damage": 12.0, "pause": 1.5, "brave": true},
	"mugger": {"hp": 50.0, "damage": 8.0, "pause": 1.1, "brave": true},
	"warden": {"hp": 90.0, "damage": 8.0, "pause": 1.2, "brave": true}}
const KO_MINUTES := 45
const REST := 20             # minutes without a hit until you recover

var s: GameSession
var hp := MAX_HP
var last_hit := -1000
var gang_grudge_until := -1
var kos := 0
var _rng := RandomNumberGenerator.new()

func _init(p_session: GameSession) -> void:
	s = p_session
	_rng.seed = s.seed_value * 13 + 5

func weapon(id: String) -> Dictionary:
	var it := s.db.item(id)
	return it if it.has("damage") and String(it.get("category", "")) in ["weapon", "tool"] else {}

static func foe(kind: String) -> Dictionary:
	return FOES.get(kind, FOES["passer"])

func roll_damage(id: String) -> float:
	return float(weapon(id).get("damage", 0.0)) * _rng.randf_range(0.85, 1.15)

## Glass doesn't last: true when the weapon in this slot just broke.
func wear_out(slot: int) -> bool:
	var st := s.player_inv.get_slot(slot)
	if st == null:
		return false
	if _rng.randf() < float(weapon(st.id).get("break_chance", 0.0)):
		s.player_inv.take_from_slot(slot, 1)
		s.toast.emit(Loc.t("toast.bottle_broke"))
		return true
	return false

## Light the fuse of whatever explosive lies in this slot: {"ok", "id", "blast"}.
func light_fuse(slot: int) -> Dictionary:
	var st := s.player_inv.get_slot(slot)
	if st == null or not s.db.item(st.id).has("blast"):
		return s._err("err.not_usable")
	var id := st.id
	s.player_inv.take_from_slot(slot, 1)
	return {"ok": true, "id": id, "blast": s.db.item(id)["blast"]}

## Everybody hears a blast. witness as in on_attack.
func on_blast(id: String, witness: String) -> void:
	var big := float(s.db.item(id)["blast"]["radius"]) > 5.0
	if witness == "police":
		s.police.at_least(4 if big else 3)
	elif witness == "civil":
		s.police.at_least(3 if big else 2)
	else:
		s.police.add_heat(30.0 if big else 15.0)
	s.rep_add(s.player_district, -3.0 if big else -1.0)

## You hit someone. witness: "" | "civil" | "police" (who saw it).
func on_attack(kind: String, ko: bool, witness: String, victim: String = "") -> void:
	if kind == "warden":
		s.police.at_least(4 if ko else 3)
	elif kind == "gang" or kind == "bikers" or kind == "mugger":
		# nobody calls the Wardens for a thug, unless one is watching
		if witness == "police":
			s.police.at_least(2)
		if kind == "gang":
			gang_grudge_until = s.clock.total_minutes + 24 * 60
	else:
		if witness == "police":
			s.police.at_least(3)
		elif witness == "civil":
			s.police.report()
		else:
			s.police.add_heat(6.0)
		s.rep_add(s.player_district, -1.5 if ko else -0.5)
	if victim != "" and s.customers.has(victim):
		s.customers[victim].trust = maxf(0.0, s.customers[victim].trust - (0.2 if ko else 0.05))
	if ko:
		kos += 1

func gang_angry() -> bool:
	return s.clock.total_minutes < gang_grudge_until

## What a knocked-out thug has on them: {"cash", "item"}.
func loot(kind: String) -> Dictionary:
	if not bool(foe(kind)["brave"]) or kind == "warden":
		return {"cash": 0, "item": ""}
	var items := ["v_lighter", "v_oldphone", "v_ring", "v_watch", "v_watch_silver", "v_chain_silver", "v_chain_gold", "w_knuckles", ""]
	return {"cash": _rng.randi_range(8, 45), "item": items[_rng.randi_range(0, items.size() - 1)]}

func hurt(dmg: float) -> bool:
	hp = maxf(0.0, hp - dmg)
	last_hit = s.clock.total_minutes
	hp_changed.emit(hp)
	if hp > 0.0:
		return false
	var lost := mini(300, int(s.wallet.cash * 0.2))
	if lost > 0:
		s.wallet.spend(lost, "robbed", "", s.clock.day(), s.clock.minute_of_day())
	hp = 50.0
	knocked_out.emit(lost)
	hp_changed.emit(hp)
	return true

func minute() -> void:
	if hp < MAX_HP and s.clock.total_minutes - last_hit > REST:
		hp = minf(MAX_HP, hp + 1.0)
		hp_changed.emit(hp)

func to_dict() -> Dictionary:
	return {"hp": hp, "last": last_hit, "grudge": gang_grudge_until, "kos": kos}

func load_dict(d: Dictionary) -> void:
	hp = float(d.get("hp", MAX_HP))
	last_hit = int(d.get("last", -1000))
	gang_grudge_until = int(d.get("grudge", -1))
	kos = int(d.get("kos", 0))
