extends Control
## How the date went: a rating out of 5, the treats it paid, and how each
## cat feels about it.
##
## The rating is the one in GameState: the two cats' average mood times five,
## rounded, so 0 to 5. Three or more is Great; there is nothing in between.
## Treats are paid once, here, the moment the screen opens.
##
## What happens next - the willingness check before date 2, Sweet talk, the
## couple page, the ending - belongs to issue #20. Until then the Continue
## button chains the dates so the whole loop can be played and tested.
##
## Run on its own with F6 to see a sample result.

const DOT_COUNT := 5
const DOT_SIZE := 44
const DOT_ON := Color(0.851, 0.31, 0.561)
const DOT_OFF := Color(1, 1, 1)
const DOT_EDGE := Color(0.557, 0.165, 0.388)

const TREAT_BOWL := "res://assets/ui/treat_bowl.png"
const BOWL_SIZE := Vector2i(96, 96)

@onready var _headline: Label = $Panel/Headline
@onready var _subtitle: Label = $Panel/Subtitle
@onready var _dots: HBoxContainer = $Panel/Dots
@onready var _pictures: Array[TextureRect] = [$Panel/Cats/A/Picture, $Panel/Cats/B/Picture]
@onready var _mood_labels: Array[Label] = [$Panel/Cats/A/MoodLabel, $Panel/Cats/B/MoodLabel]
@onready var _bowl: TextureRect = $Panel/Treats/Bowl
@onready var _treats_label: Label = $Panel/Treats/Earned
@onready var _continue: Button = $Panel/ContinueRow/Continue

var _points: int = 0


func _ready() -> void:
	_continue.pressed.connect(_on_continue)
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
	var earned := GameState.treats_for(_points)
	GameState.treats += earned
	GameState.dates_played += 1

	var great := GameState.is_great(_points)
	_headline.text = "Great date!" if great else "Not this time"
	_subtitle.text = "%d of %d points" % [_points, DOT_COUNT]
	_treats_label.text = "+%d treats" % earned
	_show_dots(_points)

	for i in 2:
		var cat: CatData = GameState.pair[i]
		_pictures[i].texture = cat.get_portrait()
		_mood_labels[i].text = "%s  %d%%" % [
			cat.display_name, roundi(GameState.mood[i] * 100.0),
		]

	_continue.text = "On to the next date" if _another_date() else "Back to the studio"


## Five round dots, the first [param filled] of them pink. Same look as the
## three on the match check screen.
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


## Placeholder for issue #20's gates: a Great date leads to the next one
## until the pair has had all three.
func _another_date() -> bool:
	return GameState.is_great(_points) \
		and GameState.date_index < GameState.DATES_PER_PAIR - 1


func _on_continue() -> void:
	if _another_date():
		GameState.date_index += 1
		Router.go_to("date")
	elif GameState.is_great(_points):
		# Three Great dates: they move in together.
		Router.go_to("couple")
	else:
		GameState.end_pair_unhappily()
		Router.go_to("hub")
