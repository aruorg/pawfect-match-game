extends Control
## One date: a short talk between the two cats, then the minigame of the
## place they are at.
##
## The date screen owns the mood. Every minigame reports what happened with
## "scored" and this screen moves GameState.mood, so the mood rules live in
## one place and the minigames stay interchangeable:
##   - begin(pair) starts it,
##   - "scored" says which cat felt what,
##   - "finished" says it is over.
##
## What happens after the result is issue #20's job, not this screen's.
##
## Run on its own with F6 to see the cafe with Mochi and Biscuit.

const PLACES := [
	{
		"name": "Cafe",
		"background": "res://assets/backgrounds/cafe.png",
		"scene": "res://scenes/cafe.tscn",
	},
	{
		"name": "Park",
		"background": "res://assets/backgrounds/park.png",
		"scene": "res://scenes/park.tscn",
	},
	{
		"name": "Seafood restaurant",
		"background": "res://assets/backgrounds/restaurant.png",
		"scene": "res://scenes/restaurant.tscn",
	},
]

const BACKGROUND_SIZE := Vector2i(1920, 1080)

## Testing aid for the gates (issue #20). Set this to a mood from 0.0 to 1.0
## and every date ends with both cats at that mood, so any branch can be
## reached without having to play a minigame well or badly on purpose:
## 0.9 is a Great date, 0.2 a Failed one. -1.0 is off. Leave it off.
const DEBUG_FORCE_MOOD := -1.0

## Draft talk lines, one list per date, in the order they are said.
## "who" is 0 for the first cat and 1 for the second. In the text,
## {me} becomes the speaker's name and {them} the other cat's, so the same
## line works for any pair. Replace these freely: nothing reads them but the
## talk phase below.
const TALK := [
	[  # Cafe: they have just met.
		{"who": 0, "text": "Hi {them}. I am {me}. I got us the table by the window."},
		{"who": 1, "text": "Thank you {them}! I have never done this before. Is it always this quiet?"},
		{"who": 0, "text": "Only until the coffee comes. Ask me anything."},
	],
	[  # Park: they are getting comfortable.
		{"who": 1, "text": "You came back, {them}! I brought my favourite toy mouse."},
		{"who": 0, "text": "Then we had better catch it together."},
		{"who": 1, "text": "Last one to the grass is a wet kitten."},
	],
	[  # Restaurant: this one decides it.
		{"who": 0, "text": "{them}, this place has real tablecloths. I think that means it is serious."},
		{"who": 1, "text": "Then let us order properly. No sharing one bowl tonight."},
		{"who": 0, "text": "No promises, {them}."},
	],
]

@onready var _background: TextureRect = $Background
@onready var _host: Control = $MinigameHost
@onready var _talk: Control = $Talk
@onready var _place_label: Label = $Talk/PlaceLabel
@onready var _hint: Label = $Talk/Hint
@onready var _cats: Array[TextureRect] = [$Talk/CatA, $Talk/CatB]
@onready var _bubbles: Array = [$Talk/BubbleA, $Talk/BubbleB]
@onready var _bars: Array = [$Bars/MoodA, $Bars/MoodB]

var _place: int = 0
var _lines: Array = []
var _line: int = -1
var _game: Node = null


func _ready() -> void:
	# Run on its own with F6: nobody picked a pair, so use the first two cats.
	if GameState.pair.size() < 2 and get_tree().current_scene == self:
		GameState.start_pair(GameState.owned[0], GameState.owned[1])

	if GameState.pair.size() < 2:
		push_error("Date: no pair chosen.")
		return

	GameState.start_date()
	_place = clampi(GameState.date_index, 0, PLACES.size() - 1)

	_background.texture = Art.tex(PLACES[_place]["background"], BACKGROUND_SIZE)
	_place_label.text = "Date %d of %d - %s" % [
		_place + 1, GameState.DATES_PER_PAIR, PLACES[_place]["name"],
	]

	for i in 2:
		var cat: CatData = GameState.pair[i]
		_cats[i].texture = cat.get_body()
		_bars[i].setup(cat)
		_bubbles[i].visible = false
	_refresh_bars()

	_talk.gui_input.connect(_on_talk_input)
	_lines = TALK[_place]
	_show_next_line()


# --- The talk --------------------------------------------------------------

func _on_talk_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed \
			and event.button_index == MOUSE_BUTTON_LEFT:
		_show_next_line()


## Shows the next line, or starts the minigame when they are out of lines.
func _show_next_line() -> void:
	_line += 1
	if _line >= _lines.size():
		_start_minigame()
		return

	var line: Dictionary = _lines[_line]
	var who: int = line["who"]
	var other: int = 1 - who
	_bubbles[who].say(line["text"].format({
		"me": GameState.pair[who].display_name,
		"them": GameState.pair[other].display_name,
	}))
	_bubbles[other].visible = false

	# The cat talking stands out; the one listening waits in the back.
	_cats[who].modulate = Color(1, 1, 1)
	_cats[other].modulate = Color(0.8, 0.8, 0.85)

	_hint.text = "Click to go on" if _line < _lines.size() - 1 else "Click to start"


# --- The minigame ----------------------------------------------------------

func _start_minigame() -> void:
	_talk.visible = false

	var packed: PackedScene = load(PLACES[_place]["scene"])
	if packed == null:
		push_error("Date: could not load %s" % PLACES[_place]["scene"])
		return

	_game = packed.instantiate()
	_host.add_child(_game)
	_game.scored.connect(_on_scored)
	_game.finished.connect(_on_finished)
	# begin() after add_child, so the minigame's own nodes are ready.
	_game.begin(GameState.pair)


## cat_index is -1 when the minigame moved both cats at once.
func _on_scored(cat_index: int, mood_delta: float) -> void:
	GameState.change_mood(cat_index, mood_delta)
	_refresh_bars()


func _on_finished() -> void:
	if DEBUG_FORCE_MOOD >= 0.0:
		GameState.mood[0] = DEBUG_FORCE_MOOD
		GameState.mood[1] = DEBUG_FORCE_MOOD
	Router.go_to("result")


func _refresh_bars() -> void:
	for i in 2:
		_bars[i].set_mood(GameState.mood[i])
