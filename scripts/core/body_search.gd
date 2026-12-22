class_name BodySearch
extends RefCounted
## A Warden pats you down pocket by pocket. Hold a pocket to palm what is in
## it: hiding takes a moment and so does letting go, and you only have one
## free hand. Contraband that is not hidden when the Warden gets there is
## found. Pure logic; SearchPanel draws it.

const STEP := 1.05             # seconds per pocket
const FAST := 2.2              # speed-up while the player hurries them
const HIDE := 0.45             # seconds to hide something completely

var s: GameSession
var at := 0.0                  # where the Warden is, in pockets
var hidden: PackedFloat32Array = []
var found := -1
var done := false
var n := 0

func _init(p_session: GameSession) -> void:
	s = p_session
	n = s.player_inv.size()
	hidden.resize(n)
	at = -1.0

func hot(i: int) -> bool:
	var st := s.player_inv.get_slot(i)
	return st != null and s.police.is_contraband(st.id)

func current() -> int:
	return int(floor(at))

func update(delta: float, held: int, fast: bool = false) -> void:
	if done:
		return
	for i in n:
		hidden[i] = move_toward(hidden[i], 1.0 if i == held else 0.0, delta / HIDE)
	var before := current()
	at += delta / STEP * (FAST if fast else 1.0)
	# judged in the middle of each pocket
	var i := current()
	if i >= 0 and i < n and at - i >= 0.5 and hot(i) and hidden[i] < 0.95:
		found = i
		done = true
	elif i >= n and before < n:
		done = true

func clean() -> bool:
	return done and found < 0
