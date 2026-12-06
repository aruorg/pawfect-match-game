extends Control
## How the date went, and what it means for the pair.
##
## The rating is GameState's: the two cats' average mood times five, rounded,
## so 0 to 5. Three or more is Great; there is nothing in between. Treats are
## paid once, here, the moment the screen opens.
##
## The gate itself lives in GameState.outcome_after_date(). This screen only
## says it in words and sends the player where it points:
##   - the cafe goes on when it was Great, or when the pair's average
##     willingness is over 60% (a fixed check, not a roll),
##   - the park goes on only when it was Great, unless Sweet talk saves it,
##   - the restaurant makes a couple when it was Great,
##   - anything else sends both cats home to rest.
##
## Run on its own with F6 to see a sample result.

const DOT_COUNT := 5
const DOT_SIZE := 44
const DOT_ON := Color(0.851, 0.31, 0.561)
const DOT_OFF := Color(1, 1, 1)
const DOT_EDGE := Color(0.557, 0.165, 0.388)

const TREAT_BOWL := "res://assets/ui/treat_bowl.png"
const BOWL_SIZE := Vector2i(96, 96)

## Said in the sentences: "...are going to the park."
const PLACES := ["cafe", "park", "seafood restaurant"]

@onready var _headline: Label = $Panel/Headline
@onready var _subtitle: Label = $Panel/Subtitle
@onready var _dots: HBoxContainer = $Panel/Dots
@onready var _pictures: Array[TextureRect] = [$Panel/Cats/A/Picture, $Panel/Cats/B/Picture]
@onready var _mood_labels: Array[Label] = [$Panel/Cats/A/MoodLabel, $Panel/Cats/B/MoodLabel]
@onready var _bowl: TextureRect = $Panel/Treats/Bowl
@onready var _treats_label: Label = $Panel/Treats/Earned
@onready var _reason: Label = $Panel/Reason
@onready var _sweet_talk: Button = $Panel/ContinueRow/SweetTalk
@onready var _continue: Button = $Panel/ContinueRow/Continue

## What the cats actually scored. Drives the dots and the treats.
var _points: int = 0

## What the gate judges. Sweet talk lifts this to Great without changing the
## dots or the treats, which were earned on the real performance.
var _gate_points: int = 0

## GameState.Outcome, as a plain int. Defaults to PAIR_ENDS (2) so a
## screen that opened without a pair can only go back to the hub.
var _outcome: int = 2
var _rescued: bool = false


func _ready() -> void:
	_continue.pressed.connect(_on_continue)
	_sweet_talk.pressed.connect(_on_sweet_talk)
	_bowl.texture = Art.tex(TREAT_BOWL, BOWL_SIZE)

	# Run on its own with F6: there was no date, so show a sample one.
	if GameState.pair.size() < 2 and get_tree().current_scene == self:
		GameState.start_pair(GameState.owned[0], GameState.owned[1])
		GameState.mood[0] = 0.8
		GameState.mood[1] = 0.6

	if GameState.pair.size() < 2:
		push_error("Result: no pair to report on.")
		return

	_points = GameState.points_for()
	_gate_points = _points
	var earned := GameState.treats_for(_points)
	GameState.treats += earned
	GameState.dates_played += 1

	_subtitle.text = "%d of %d points" % [_points, DOT_COUNT]
	_treats_label.text = "+%d treats" % earned
	_show_dots(_points)

	for i in 2:
		var cat: CatData = GameState.pair[i]
		_pictures[i].texture = cat.get_portrait()
		_mood_labels[i].text = "%s  %d%%" % [
			cat.display_name, roundi(GameState.mood[i] * 100.0),
		]

	_refresh_gate()


## Everything that Sweet talk can change. The dots and the treats are not
## here: those are settled the moment the screen opens.
func _refresh_gate() -> void:
	_outcome = GameState.outcome_after_date(_gate_points)
	_headline.text = "Great date!" if GameState.is_great(_gate_points) else "Not this time"
	_reason.text = _reason_text()
	_sweet_talk.visible = GameState.can_sweet_talk(_gate_points)
	_sweet_talk.text = "Use Sweet talk (%d left)" % GameState.perk_count(&"sweet_talk")

	if _outcome == GameState.Outcome.NEXT_DATE:
		_continue.text = "On to the %s" % _next_place()
	elif _outcome == GameState.Outcome.COUPLE:
		_continue.text = "See them move in"
	else:
		_continue.text = "Back to the studio"


func _next_place() -> String:
	return PLACES[mini(GameState.date_index + 1, PLACES.size() - 1)]


## One sentence saying why the pair goes on or stops.
func _reason_text() -> String:
	var a: CatData = GameState.pair[0]
	var b: CatData = GameState.pair[1]
	var names := "%s and %s" % [a.display_name, b.display_name]

	if _outcome == GameState.Outcome.COUPLE:
		return "%s are moving in together." % names

	if _outcome == GameState.Outcome.NEXT_DATE:
		if _rescued:
			return "Sweet talk turned it around. %s are off to the %s." % [names, _next_place()]
		if GameState.is_great(_gate_points):
			return "That went well. %s are off to the %s." % [names, _next_place()]
		# Only the first date can go on after a Failed one, and only on
		# willingness.
		return "It did not go well, but at %d%% average willingness they are both game to try again at the %s." % [
			GameState.willingness_percent(a, b), _next_place(),
		]

	var rest := " Both cats go home to rest for %s." % GameState.format_time(GameState.COOLDOWN_SECONDS)
	match GameState.date_index:
		0:
			return ("The first date did not go well, and at %d%% average willingness neither was keen on another."
				% GameState.willingness_percent(a, b)) + rest
		1:
			return ("The park did not go well, so %s are calling it off." % names) + rest
		_:
			return "So close. The last date did not go well." + rest


## Five round dots, the first [param filled] of them pink. The same look as
## the three on the match check screen.
func _show_dots(filled: int) -> void:
	for i in DOT_COUNT:
		var dot := Panel.new()
		dot.custom_minimum_size = Vector2(DOT_SIZE, DOT_SIZE)
		var style := StyleBoxFlat.new()
		style.bg_color = DOT_ON if i < filled else DOT_OFF
		style.border_color = DOT_EDGE
		style.set_border_width_all(3)
		style.set_corner_radius_all(roundi(DOT_SIZE / 2.0))
		dot.add_theme_stylebox_override("panel", style)
		_dots.add_child(dot)


func _on_sweet_talk() -> void:
	if not GameState.use_sweet_talk():
		return
	_rescued = true
	_gate_points = GameState.GREAT_POINTS
	_refresh_gate()


func _on_continue() -> void:
	if _outcome == GameState.Outcome.NEXT_DATE:
		GameState.advance_date()
		Router.go_to("date")
	elif _outcome == GameState.Outcome.COUPLE:
		Router.go_to("couple")
	else:
		GameState.end_pair_unhappily()
		Router.go_to("hub")
