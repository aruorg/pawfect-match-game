extends Control
## Two cats became a couple: three Great dates in a row.
##
## The couple is made here rather than on the result screen, so the page can
## read who it was before GameState clears the pair. Both cats leave the game
## for good and couples_made goes up by one. After the third couple the
## ending page opens instead of the hub.
##
## Run on its own with F6 to see a sample couple.

@onready var _headline: Label = $Panel/Headline
@onready var _subtitle: Label = $Panel/Subtitle
@onready var _pictures: Array[TextureRect] = [$Panel/Cats/A/Picture, $Panel/Cats/B/Picture]
@onready var _names: Array[Label] = [$Panel/Cats/A/NameLabel, $Panel/Cats/B/NameLabel]
@onready var _continue: Button = $Panel/ContinueRow/Continue


func _ready() -> void:
	_continue.pressed.connect(_on_continue)

	if GameState.pair.size() < 2 and get_tree().current_scene == self:
		GameState.start_pair(GameState.owned[0], GameState.owned[1])

	if GameState.pair.size() < 2:
		push_error("Couple: no pair to celebrate.")
		return

	# Read the pair before ending it: end_pair_as_couple() clears it.
	var first := GameState.pair[0].display_name
	var second := GameState.pair[1].display_name
	for i in 2:
		var cat: CatData = GameState.pair[i]
		_pictures[i].texture = cat.get_portrait()
		_names[i].text = cat.display_name

	GameState.end_pair_as_couple()
	Sfx.default_meow()   # A happy meow for the new couple.

	_headline.text = "%s and %s are a match!" % [first, second]

	# Say what this means for the player, not just a count: a first-time
	# player has no reason to know what "1 of 3" is counting.
	var left := GameState.COUPLES_TO_WIN - GameState.couples_made
	if left > 0:
		_subtitle.text = "They are officially dating. %d more %s and you graduate." % [
			left, "match" if left == 1 else "matches",
		]
	else:
		_subtitle.text = "They are officially dating - and that is your final assignment done."

	_continue.text = "See how it ended" if GameState.has_won() else "Back to the studio"


func _on_continue() -> void:
	Router.go_to("ending" if GameState.has_won() else "hub")
