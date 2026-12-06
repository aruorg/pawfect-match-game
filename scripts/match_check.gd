extends Control
## The match check: how well the two picked cats fit, before their first date.
##
## It is only a hint for the player and never changes how a date goes. All
## the numbers come from Compatibility (traits) and GameState (willingness);
## this screen only shows them:
##   - both cats' profiles, left and right (cat_card.tscn),
##   - three dots, one filled per trait they agree on,
##   - a sentence in words, and the agreeing and clashing traits as pills,
##   - their average willingness, and whether they get a second chance if
##     the first date fails.
##
## Run on its own (F6) with no pair chosen, it shows Mochi and Biscuit.

const TRAIT_PILL := preload("res://scenes/trait_pill.tscn")

## How each trait axis (CatData.AXES) is said in the sentence:
## "...and clash on energy and tidiness."
const AXIS_WORDS := {
	&"energy": "energy",
	&"social": "socialising",
	&"habits": "tidiness",
}

const DOT_SIZE := 34
const DOT_ON := Color(0.851, 0.31, 0.561)       ## Filled: a trait they share.
const DOT_OFF := Color(1, 1, 1)                 ## Empty: a trait they clash on.
const DOT_EDGE := Color(0.557, 0.165, 0.388)

## Both notes explain what willingness is, not just what it does here: this
## screen is the first place a player meets the number. %d is filled in with
## GameState.RESCUE_WILLINGNESS_PERCENT so the text cannot drift from the rule.
const NOTE_SECOND_CHANCE := "How ready they are to forgive a bad first date. Over %d%%, so a bad first date will not end this pair."
const NOTE_NO_SECOND_CHANCE := "How ready they are to forgive a bad first date. Not over %d%%, so a bad first date ends this pair."

@onready var _title: Label = $Title
@onready var _left_card: PanelContainer = $LeftCard
@onready var _right_card: PanelContainer = $RightCard
@onready var _dots: HBoxContainer = $Middle/Dots
@onready var _sentence: Label = $Middle/Sentence
@onready var _agree_title: Label = $Middle/AgreeTitle
@onready var _agree_pills: HBoxContainer = $Middle/AgreePills
@onready var _clash_title: Label = $Middle/ClashTitle
@onready var _clash_rows: VBoxContainer = $Middle/ClashRows
@onready var _willingness: Label = $Middle/Willingness
@onready var _note: Label = $Middle/Note
@onready var _back: Button = $Buttons/Back
@onready var _start: Button = $Buttons/StartDate


func _ready() -> void:
	_back.pressed.connect(_on_back)
	_start.pressed.connect(_on_start)

	# Run on its own with F6: nobody picked a pair, so use a test pair.
	if GameState.pair.size() < 2 and get_tree().current_scene == self:
		GameState.start_pair(GameState.owned[0], GameState.owned[1])

	if GameState.pair.size() < 2:
		_title.text = "No pair chosen."
		_start.disabled = true
		return

	var a: CatData = GameState.pair[0]
	var b: CatData = GameState.pair[1]
	_title.text = "%s  +  %s" % [a.display_name, b.display_name]

	# The two profiles: portrait shown, Select button hidden.
	_left_card.setup(a)
	_left_card.show_as_profile()
	_right_card.setup(b)
	_right_card.show_as_profile()

	_show_dots(Compatibility.agreement(a, b))

	var shared := Compatibility.shared_traits(a, b)
	var clashes := Compatibility.clashing_traits(a, b)
	_sentence.text = make_sentence(shared, clashes)
	_show_agreeing(shared)
	_show_clashes(clashes)

	_willingness.text = "Average willingness %d%%" % GameState.willingness_percent(a, b)
	if GameState.survives_failed_first_date(a, b):
		_note.text = NOTE_SECOND_CHANCE % GameState.RESCUE_WILLINGNESS_PERCENT
	else:
		_note.text = NOTE_NO_SECOND_CHANCE % GameState.RESCUE_WILLINGNESS_PERCENT


## The sentence in words, for example:
## "They agree on being Shy and Tidy, and clash on energy."
## Static, so it can be tested without opening the screen.
static func make_sentence(shared: Array[StringName], clashes: Array) -> String:
	var agree_part := "They don't agree on anything"
	if not shared.is_empty():
		var words: Array[String] = []
		for t in shared:
			words.append(String(t))
		agree_part = "They agree on being " + _and_list(words)

	if clashes.is_empty():
		return agree_part + ", and don't clash at all!"

	var axes: Array[String] = []
	for clash in clashes:
		axes.append(AXIS_WORDS[_axis_of(clash[0])])
	return agree_part + ", and clash on " + _and_list(axes) + "."


## Joins words the way people write them:
## ["a"] -> "a", ["a", "b"] -> "a and b", ["a", "b", "c"] -> "a, b and c".
static func _and_list(words: Array[String]) -> String:
	if words.size() == 1:
		return words[0]
	var all_but_last := ", ".join(words.slice(0, words.size() - 1))
	return all_but_last + " and " + words[words.size() - 1]


## Which axis a trait belongs to: &"Lazy" -> &"energy".
static func _axis_of(trait_name: StringName) -> StringName:
	for axis in CatData.AXES:
		if trait_name in CatData.AXES[axis]:
			return axis
	return &""


## Three round dots: the first [param filled] are pink, the rest empty.
func _show_dots(filled: int) -> void:
	for i in Compatibility.AXIS_COUNT:
		var dot := Panel.new()
		dot.custom_minimum_size = Vector2(DOT_SIZE, DOT_SIZE)
		var style := StyleBoxFlat.new()
		style.bg_color = DOT_ON if i < filled else DOT_OFF
		style.border_color = DOT_EDGE
		style.set_border_width_all(3)
		style.set_corner_radius_all(roundi(DOT_SIZE / 2.0))   # Half the size = a circle.
		dot.add_theme_stylebox_override("panel", style)
		_dots.add_child(dot)


## The shared traits as pills. Hidden when there are none.
func _show_agreeing(shared: Array[StringName]) -> void:
	_agree_title.visible = not shared.is_empty()
	for t in shared:
		var pill := TRAIT_PILL.instantiate()
		_agree_pills.add_child(pill)
		pill.setup(t)


## One row per clash: [Lazy] vs [Energetic]. Hidden when there are none.
func _show_clashes(clashes: Array) -> void:
	_clash_title.visible = not clashes.is_empty()
	for clash in clashes:
		var row := HBoxContainer.new()
		row.alignment = BoxContainer.ALIGNMENT_CENTER
		row.add_theme_constant_override("separation", 10)
		_clash_rows.add_child(row)
		var left := TRAIT_PILL.instantiate()
		row.add_child(left)
		left.setup(clash[0])
		var vs := Label.new()
		vs.text = "vs"
		row.add_child(vs)
		var right := TRAIT_PILL.instantiate()
		row.add_child(right)
		right.setup(clash[1])


func _on_start() -> void:
	Router.go_to("date")


## Back to the hub. The hub already started this pair, so cancel it first,
## or it would stay in GameState.
func _on_back() -> void:
	GameState.clear_pair()
	Router.go_to("hub")
