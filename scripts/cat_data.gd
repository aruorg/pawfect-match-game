class_name CatData
extends Resource
## One cat: who they are, and the two things the game asks about them.
##
## Traits decide whether a pair is worth sending on a date (see Compatibility).
## Likes are what the cafe minigame asks about. The two never mix.
##
## Cats live as .tres files in assets/cats/, so they can be tuned in the
## inspector without touching code.

## The three trait axes. Every cat takes exactly one side of each, so any two
## cats agree on 0 to 3 of them and clash on the rest.
const AXES := {
	&"energy": [&"Lazy", &"Energetic"],
	&"social": [&"Shy", &"Chatty"],
	&"habits": [&"Tidy", &"Messy"],
}

## Sizes the artist draws at. Used for placeholders until the art lands.
const BODY_SIZE := Vector2i(460, 600)
const PORTRAIT_SIZE := Vector2i(560, 440)

@export var id: StringName
@export var display_name: String
@export var age: int
@export_multiline var personality: String

## Exactly 3, one from each axis.
@export var traits: Array[StringName] = []

## Exactly 2. The cafe minigame asks about these.
@export var likes: Array[StringName] = []

## 0.0 to 1.0. Feeds the date 1 rescue check.
@export_range(0.0, 1.0, 0.05) var willingness: float = 0.5

## Leave both empty until the art arrives. The getters below then fall back to
## res://assets/cats/<id>.png and <id>_portrait.png, and to a magenta
## placeholder if even those are missing.
@export var body: Texture2D
@export var portrait: Texture2D

## Which way the cat looks in its body picture: "left" or "right". When two
## cats are on screen together, each one is flipped if needed so they look
## at each other (see flip_to_look). Change this when a new picture arrives.
@export_enum("left", "right") var faces: String = "left"


## Whether the body picture must be mirrored (TextureRect.flip_h) so the
## cat looks the way we want.
## [param look_right]: true for the cat on the LEFT side of the screen (it
## looks right, towards the middle), false for the cat on the right side.
func flip_to_look(look_right: bool) -> bool:
	var faces_right := faces == "right"
	# Flip only when the picture looks the other way than we want.
	return faces_right != look_right


## Full-body picture, for the date screens and the hub list.
func get_body() -> Texture2D:
	if body != null:
		return body
	return Art.tex("res://assets/cats/%s.png" % id, BODY_SIZE)


## Face picture, for the match check and the profile panel.
func get_portrait() -> Texture2D:
	if portrait != null:
		return portrait
	return Art.tex("res://assets/cats/%s_portrait.png" % id, PORTRAIT_SIZE)


## "Mochi, 14 — Calm, loves long naps", for printing and debugging.
func _to_string() -> String:
	return "%s, %d - %s [%s] likes %s, willingness %d%%" % [
		display_name, age, personality,
		", ".join(Array(traits).map(func(t): return String(t))),
		", ".join(Array(likes).map(func(l): return String(l))),
		roundi(willingness * 100.0),
	]
