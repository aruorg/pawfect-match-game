class_name DateQuestions
extends RefCounted
## Builds the questions for the cafe minigame ("Remind me-ow").
##
## In every question one cat has forgotten what the other cat likes, and the
## player picks the right like out of three. Questions are about likes only:
## traits decide how well two cats fit, and never appear here.
##
## Other scripts use it with:
##     DateQuestions.make_question(forgetful_cat, remembered_cat)

## Every like a cat can have. These are also the 8 like icons the artist
## draws (res://assets/tiles/like_<name>.png). Add a like here when a new
## cat brings a new one.
const ALL_LIKES: Array[StringName] = [
	&"fish", &"quiet places", &"loud music", &"books",
	&"rainy days", &"sunny windows", &"shrimp", &"chicken",
]

## How many wrong answers sit next to the right one.
const WRONG_ANSWERS := 2


## Makes one question. Returns a Dictionary with:
##   "text":    for example "Mochi forgot what Biscuit likes."
##   "correct": the right answer, one of [param remembered]'s two likes
##   "options": three answers in random order (the right one and two wrong)
## The wrong answers are likes that NEITHER cat has, so a wrong answer can
## never secretly be right.
## [param avoid] is a like that should not be the answer this time (the one
## asked about this cat last time), so the same question does not repeat.
static func make_question(forgetful: CatData, remembered: CatData, avoid: StringName = &"") -> Dictionary:
	# The right answer: one of the remembered cat's likes, if possible not
	# the same one as last time.
	var choices: Array = []
	for like in remembered.likes:
		if like != avoid:
			choices.append(like)
	if choices.is_empty():
		choices = Array(remembered.likes)
	var correct: StringName = choices.pick_random()

	# The wrong answers: likes neither cat has, picked at random.
	var wrong_pool: Array = []
	for like in ALL_LIKES:
		if not like in forgetful.likes and not like in remembered.likes:
			wrong_pool.append(like)
	wrong_pool.shuffle()

	var options: Array = [correct]
	options.append_array(wrong_pool.slice(0, WRONG_ANSWERS))
	options.shuffle()

	return {
		"text": "%s forgot what %s likes." % [forgetful.display_name, remembered.display_name],
		"correct": correct,
		"options": options,
	}
