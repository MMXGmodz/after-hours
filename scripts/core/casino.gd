class_name Casino
extends RefCounted
## Rules of the games in "The Gilded Gull" (in-game money only). Pure logic:
## slot machine, the card game "Four Lanterns" and roulette. Every game has a
## small house edge; tests compute the slot and roulette return exactly and
## play the card game with the best strategy.

const BETS := [10, 25, 50, 100, 250, 500]

# ------------------------------------------------------------------- slots
const SYMBOLS := ["fish", "anchor", "lantern", "star", "moon", "gull"]
const WEIGHTS := {"fish": 6, "anchor": 5, "lantern": 4, "star": 3, "moon": 2, "gull": 1}
const TRIPLE := {"fish": 5, "anchor": 10, "lantern": 20, "star": 40, "moon": 100, "gull": 500}
const PAIR := {"fish": 1, "anchor": 1}      # exactly two on the line: stake back

static func spin(rng: RandomNumberGenerator) -> Array:
	var out: Array = []
	for reel in 3:
		var roll := rng.randi_range(1, 21)
		for sym in SYMBOLS:
			roll -= int(WEIGHTS[sym])
			if roll <= 0:
				out.append(sym)
				break
	return out

static func slot_mult(reels: Array) -> int:
	if reels[0] == reels[1] and reels[1] == reels[2]:
		return int(TRIPLE[reels[0]])
	for sym in PAIR:
		if reels.count(sym) == 2:
			return int(PAIR[sym])
	return 0

# ----------------------------------------------------------- Four Lanterns
## Cards are 0..51: suit = card / 13 (0 hearts, 1 diamonds, 2 clubs,
## 3 spades), rank = card % 13 + 2 (14 = ace).
const CARD_MULT := [1.0, 1.9, 2.4, 3.0, 11.0]
const CHOICES := [["red", "black"], ["higher", "lower"], ["inside", "outside"], ["hearts", "diamonds", "clubs", "spades"]]

static func rank_of(card: int) -> int:
	return card % 13 + 2

static func suit_of(card: int) -> int:
	return card / 13

## Next card, never one that already lies on the table.
static func draw(rng: RandomNumberGenerator, cards: Array) -> int:
	while true:
		var c := rng.randi_range(0, 51)
		if not c in cards:
			return c
	return 0

## Was `choice` right for the card drawn after `cards`? Equal ranks lose.
static func card_hit(cards: Array, card: int, choice: String) -> bool:
	match cards.size():
		0:
			return (suit_of(card) < 2) == (choice == "red")
		1:
			var d := rank_of(card) - rank_of(int(cards[0]))
			return d > 0 if choice == "higher" else d < 0
		2:
			var lo := mini(rank_of(int(cards[0])), rank_of(int(cards[1])))
			var hi := maxi(rank_of(int(cards[0])), rank_of(int(cards[1])))
			var r := rank_of(card)
			return (r > lo and r < hi) if choice == "inside" else (r < lo or r > hi)
	return CHOICES[3].find(choice) == suit_of(card)

# ---------------------------------------------------------------- roulette
const RED := [1, 3, 5, 7, 9, 12, 14, 16, 18, 19, 21, 23, 25, 27, 30, 32, 34, 36]

static func roulette_kinds() -> Array:
	return ["red", "black", "even", "odd", "dozen1", "dozen2", "dozen3", "number"]

## Multiplier (stake included) for a bet when the ball lands on n (0..36).
static func roulette_mult(kind: String, number: int, n: int) -> int:
	match kind:
		"number":
			return 36 if number == n else 0
		"red":
			return 2 if n in RED else 0
		"black":
			return 2 if n > 0 and not n in RED else 0
		"even":
			return 2 if n > 0 and n % 2 == 0 else 0
		"odd":
			return 2 if n % 2 == 1 else 0
		"dozen1", "dozen2", "dozen3":
			return 3 if n > 0 and (n - 1) / 12 == int(kind.right(1)) - 1 else 0
	return 0
