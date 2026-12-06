extends Node
## Everything the game remembers while the player moves between screens.
##
## Registered as the autoload "GameState" (Project Settings > Globals), so one
## copy exists and every screen reads and writes the same values.
##
## There is no save system: one playthrough is 15-20 minutes and a refresh
## starts over. XP, studio levels and score are gone - treats are the only
## resource.

# --- Rules ------------------------------------------------------------------

const MAX_CATS := 6                 ## Cats the player can own at once.
const CAT_PRICE := 15
const COOLDOWN_SECONDS := 180.0     ## 3 minutes, both cats, when a pair ends.
const COUPLES_TO_WIN := 3
const START_MOOD := 0.5             ## Both cats, every date.
const TREATS_PER_POINT := 4
const GREAT_POINTS := 3             ## 3 to 5 is Great, 0 to 2 is Failed.
const DATES_PER_PAIR := 3

## A failed date 1 does not have to end the pair: it continues when the two
## cats' average willingness is OVER this many whole percentage points.
## A fixed check, not a roll, so the match-check screen can show it honestly
## before the player commits.
##
## Whole percent on purpose. Biscuit and Luna average exactly 60%, and in
## binary 0.4 + 0.8 is 1.2000000000000002, so comparing floats would let that
## one pair through by accident. Rounding to percent makes 60 mean 60.
const RESCUE_WILLINGNESS_PERCENT := 60

const PERK_PRICES := {
	&"gentle_hint": 5,
	&"dizzy_mouse": 5,
	&"second_glance": 5,
	&"sweet_talk": 10,
}

const CAT_PATHS := {
	&"mochi": "res://assets/cats/mochi.tres",
	&"biscuit": "res://assets/cats/biscuit.tres",
	&"pepper": "res://assets/cats/pepper.tres",
	&"luna": "res://assets/cats/luna.tres",
	&"cleo": "res://assets/cats/cleo.tres",
	&"tofu": "res://assets/cats/tofu.tres",
	&"miso": "res://assets/cats/miso.tres",
	&"pickles": "res://assets/cats/pickles.tres",
}

## Unlocked from the start. The rest are bought with treats, in any order.
const STARTING_CATS: Array[StringName] = [&"mochi", &"biscuit", &"pepper", &"luna"]

# --- The run ----------------------------------------------------------------

var treats: int = 0
var owned: Array[CatData] = []
var for_sale: Array[CatData] = []
var cooldown_until: Dictionary = {}      ## cat id -> seconds on the game clock
var perks: Dictionary = {}               ## perk id -> how many the player owns
var couples_made: int = 0
var dates_played: int = 0
## The How to play pages open by themselves the first time the player
## presses Play, and never again in the same run.
var seen_how_to_play: bool = false

# --- The pair currently out on dates ----------------------------------------

var pair: Array[CatData] = []
var date_index: int = 0                  ## 0 cafe, 1 park, 2 restaurant
var mood: Array[float] = [START_MOOD, START_MOOD]
var perk_used_this_date: bool = false
var sweet_talk_used_this_pair: bool = false


func _ready() -> void:
	reset()


## Puts the game back to its opening state. Also used by tests.
func reset() -> void:
	treats = 0
	owned = []
	for_sale = []
	cooldown_until = {}
	perks = {}
	couples_made = 0
	dates_played = 0
	seen_how_to_play = false
	clear_pair()
	for cat_id in CAT_PATHS:
		var cat: CatData = load(CAT_PATHS[cat_id])
		if cat == null:
			push_error("GameState: could not load the cat at %s" % CAT_PATHS[cat_id])
			continue
		if cat_id in STARTING_CATS:
			owned.append(cat)
		else:
			for_sale.append(cat)

# --- Rating ------------------------------------------------------------------

## A date's rating, 0 to 5: the two cats' average mood times five, rounded.
func points_for(moods: Array[float] = mood) -> int:
	var average := (moods[0] + moods[1]) / 2.0
	return clampi(roundi(average * 5.0), 0, 5)


## What a rating pays. 4 treats a point, so 0 to 20 a date.
func treats_for(points: int) -> int:
	return points * TREATS_PER_POINT


## Great or Failed. There is no Okay.
func is_great(points: int) -> bool:
	return points >= GREAT_POINTS


## After a Failed date 1, does the pair carry on anyway?
func survives_failed_first_date(a: CatData, b: CatData) -> bool:
	return willingness_percent(a, b) > RESCUE_WILLINGNESS_PERCENT


## The pair's average willingness in whole percent, e.g. 60 for Biscuit + Luna.
## The match-check screen can show this number next to the dots.
func willingness_percent(a: CatData, b: CatData) -> int:
	return roundi(average_willingness(a, b) * 100.0)


func average_willingness(a: CatData, b: CatData) -> float:
	return (a.willingness + b.willingness) / 2.0

# --- Cooldown ----------------------------------------------------------------

func start_cooldown(cat: CatData) -> void:
	cooldown_until[cat.id] = _now() + COOLDOWN_SECONDS


## Seconds of cooldown left. 0 means the cat can be paired.
func cooldown_left(cat: CatData) -> float:
	if not cooldown_until.has(cat.id):
		return 0.0
	return maxf(0.0, cooldown_until[cat.id] - _now())


func is_available(cat: CatData) -> bool:
	return cooldown_left(cat) <= 0.0


## 95.0 becomes "1:35", for the hub list.
func format_time(seconds: float) -> String:
	var whole := ceili(seconds)
	@warning_ignore("integer_division")
	return "%d:%02d" % [whole / 60, whole % 60]

# --- The shop (called by the hub, see issue #23) ------------------------------

## Buys a cat. Returns false and changes nothing if the player cannot.
func buy_cat(cat: CatData) -> bool:
	if not cat in for_sale:
		return false
	if treats < CAT_PRICE or owned.size() >= MAX_CATS:
		return false
	treats -= CAT_PRICE
	for_sale.erase(cat)
	owned.append(cat)
	return true


## Buys one use of a perk. Returns false if the player cannot afford it.
func buy_perk(id: StringName) -> bool:
	if not PERK_PRICES.has(id):
		push_error("GameState: no such perk: %s" % id)
		return false
	var price: int = PERK_PRICES[id]
	if treats < price:
		return false
	treats -= price
	perks[id] = perk_count(id) + 1
	return true


func perk_count(id: StringName) -> int:
	return perks.get(id, 0)


## Spends one perk. Returns false if the player has none, or has already used
## one on this date.
func use_perk(id: StringName) -> bool:
	if perk_used_this_date or perk_count(id) <= 0:
		return false
	perks[id] = perk_count(id) - 1
	perk_used_this_date = true
	return true

# --- A pair's life ------------------------------------------------------------

func start_pair(a: CatData, b: CatData) -> void:
	pair = [a, b]
	date_index = 0
	mood = [START_MOOD, START_MOOD]
	perk_used_this_date = false
	sweet_talk_used_this_pair = false


func start_date() -> void:
	mood = [START_MOOD, START_MOOD]
	perk_used_this_date = false


## Moves one cat's mood, or both when index is -1. Stays within 0 and 1.
func change_mood(cat_index: int, delta: float) -> void:
	if cat_index == -1:
		for i in mood.size():
			mood[i] = clampf(mood[i] + delta, 0.0, 1.0)
	else:
		mood[cat_index] = clampf(mood[cat_index] + delta, 0.0, 1.0)


## Both cats go home on cooldown and can be paired with someone else.
func end_pair_unhappily() -> void:
	for cat in pair:
		start_cooldown(cat)
	clear_pair()
	_ensure_minimum_cats()


## A lasting couple: both cats leave the game for good.
func end_pair_as_couple() -> void:
	for cat in pair:
		owned.erase(cat)
	couples_made += 1
	clear_pair()
	_ensure_minimum_cats()


func clear_pair() -> void:
	pair = []
	date_index = 0
	mood = [START_MOOD, START_MOOD]
	perk_used_this_date = false
	sweet_talk_used_this_pair = false


func has_won() -> bool:
	return couples_made >= COUPLES_TO_WIN

# --- From one date to the next ------------------------------------------------

## What happens once a date has been rated.
enum Outcome {
	NEXT_DATE,   ## The same pair goes on to the next place.
	COUPLE,      ## Three dates done and the last was Great: they move in.
	PAIR_ENDS,   ## They go back to the hub on a cooldown.
}


## The gate after the date that has just been rated, from its [param points].
## All three gates live here, so the result screen only has to say them in
## words and the rules can be read in one place.
func outcome_after_date(points: int) -> Outcome:
	if pair.size() < 2:
		return Outcome.PAIR_ENDS

	var great := is_great(points)
	match date_index:
		0:
			# The cafe. A Great date always goes on. A Failed one still does
			# when the pair is willing enough - a fixed check and not a roll,
			# so the match check can promise it before the player commits.
			if great or survives_failed_first_date(pair[0], pair[1]):
				return Outcome.NEXT_DATE
			return Outcome.PAIR_ENDS
		1:
			# The park. Only a Great date reaches the restaurant. Sweet talk
			# can turn a Failed one around before this is asked.
			return Outcome.NEXT_DATE if great else Outcome.PAIR_ENDS
		_:
			# The restaurant, the last one.
			return Outcome.COUPLE if great else Outcome.PAIR_ENDS


## The same pair moves on to the next place, with fresh moods.
func advance_date() -> void:
	date_index += 1
	start_date()


## Sweet talk is offered on the result screen when the park went badly and
## the player owns one. Once a pair, and only there.
func can_sweet_talk(points: int) -> bool:
	return date_index == 1 \
		and not is_great(points) \
		and not sweet_talk_used_this_pair \
		and perk_count(&"sweet_talk") > 0


## Spends one Sweet talk. It is not limited to one a date like the minigame
## perks, so it does not go through use_perk().
func use_sweet_talk() -> bool:
	if sweet_talk_used_this_pair or perk_count(&"sweet_talk") <= 0:
		return false
	perks[&"sweet_talk"] = perk_count(&"sweet_talk") - 1
	sweet_talk_used_this_pair = true
	return true

# --- Private -------------------------------------------------------------------

## Below two cats the player could not pair anyone, so one arrives free.
func _ensure_minimum_cats() -> void:
	while owned.size() < 2 and not for_sale.is_empty():
		owned.append(for_sale.pop_front())


func _now() -> float:
	return Time.get_ticks_msec() / 1000.0
