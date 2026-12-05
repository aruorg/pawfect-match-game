class_name Compatibility
extends RefCounted
## How well two cats fit, from their traits alone.
##
## Every cat holds one side of each of the three axes in CatData.AXES, so
## agreement and clashes always add up to 3. Likes are deliberately not used
## here - they belong to the cafe minigame.
##
## This is a hint for the player. It never changes a date's outcome.

const AXIS_COUNT := 3


## How many traits the two cats share: 0 to 3. This is the dot count.
static func agreement(a: CatData, b: CatData) -> int:
	var n := 0
	for t in a.traits:
		if t in b.traits:
			n += 1
	return n


## How many axes they disagree on: always 3 minus the agreement.
static func clash_count(a: CatData, b: CatData) -> int:
	return AXIS_COUNT - agreement(a, b)


## The traits both cats hold, e.g. [&"Shy", &"Tidy"].
static func shared_traits(a: CatData, b: CatData) -> Array[StringName]:
	var out: Array[StringName] = []
	for t in a.traits:
		if t in b.traits:
			out.append(t)
	return out


## One entry per axis they disagree on, as [a's side, b's side]:
## [[&"Lazy", &"Energetic"]]. The asking cat's trait always comes first.
static func clashing_traits(a: CatData, b: CatData) -> Array:
	var out: Array = []
	for axis in CatData.AXES.values():
		for t in a.traits:
			if t in axis and not (t in b.traits):
				var other: StringName = axis[0] if axis[1] == t else axis[1]
				out.append([t, other])
	return out
