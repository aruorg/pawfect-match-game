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
		# The park minigame is only a mouse and a bar: it draws no cats of
		# its own, so the date screen keeps showing ours while it is played.
		"keeps_cats": true,
	},
	{
		"name": "Seafood restaurant",
		"background": "res://assets/backgrounds/restaurant.png",
		"scene": "res://scenes/restaurant.tscn",
	},
]

const BACKGROUND_SIZE := Vector2i(1920, 1080)

## Where the two cats stand while a "keeps_cats" minigame is running. Their
## talk spots are too low and too wide: the park's mouse bar runs across
## y 550-650, so the pair moves up and shrinks to watch from the sides.
const WATCHING_RECTS := [
	Rect2(70.0, 190.0, 250.0, 320.0),
	Rect2(960.0, 190.0, 250.0, 320.0),
]

## The perk that belongs to each place, in the same order as PLACES. Only
## this one is offered here, and only while its own minigame is running.
const PERKS := [&"gentle_hint", &"dizzy_mouse", &"second_glance"]
const PERK_NAMES := {
	&"gentle_hint": "Gentle hint",
	&"dizzy_mouse": "Dizzy mouse",
	&"second_glance": "Second glance",
}
const PERK_HINTS := {
	&"gentle_hint": "Takes one wrong answer away.",
	&"dizzy_mouse": "The mouse runs slow for one try.",
	&"second_glance": "Shows the orders again for 3 seconds.",
}
const PERK_ICONS := {
	&"gentle_hint": "res://assets/ui/perk_gentle_hint.png",
	&"dizzy_mouse": "res://assets/ui/perk_dizzy_mouse.png",
	&"second_glance": "res://assets/ui/perk_second_glance.png",
}
const PERK_ICON_SIZE := Vector2i(128, 128)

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
## What the two cats say before the minigame, as {me} (the cat speaking)
## and {them} (the other one).
##
## Each place holds SEVERAL conversations and one is picked at random when
## the date starts, so a player who sends three pairs to the cafe does not
## sit through the same script three times. Add another conversation by
## adding another list of three lines - nothing else has to change.
const TALK := [
	[  # Cafe: they have just met.
		[
			{"who": 0, "text": "Hi {them}. I am {me}. I got us the table by the window."},
			{"who": 1, "text": "Thank you {them}! I have never done this before. Is it always this quiet?"},
			{"who": 0, "text": "Only until the coffee comes. Ask me anything."},
		],
		[
			{"who": 1, "text": "You must be {them}. You are smaller than I pictured."},
			{"who": 0, "text": "And you are louder than I pictured. I think this will be fine."},
			{"who": 1, "text": "I already ordered for both of us. I hope you like surprises."},
		],
		[
			{"who": 0, "text": "Sorry I am late, {them}. I sat at the wrong table first."},
			{"who": 1, "text": "I know. I watched the whole thing."},
			{"who": 0, "text": "...let us start again. Hello. I am {me}."},
		],
		[
			{"who": 1, "text": "So, {them}. The matchmaker says we are a good idea."},
			{"who": 0, "text": "The matchmaker is a student. We are the homework."},
			{"who": 1, "text": "Then let us be a good grade."},
		],
	],
	[  # Park: they are getting comfortable.
		[
			{"who": 1, "text": "You came back, {them}! I brought my favourite toy mouse."},
			{"who": 0, "text": "Then we had better catch it together."},
			{"who": 1, "text": "Last one to the grass is a wet kitten."},
		],
		[
			{"who": 0, "text": "I have not been out here since I was a kitten, {them}."},
			{"who": 1, "text": "It has not changed. Still grass. Still birds that cheat."},
			{"who": 0, "text": "Then nothing has been lost. Show me the mouse."},
		],
		[
			{"who": 1, "text": "Careful, {them}, the grass is damp."},
			{"who": 0, "text": "I noticed. My paws noticed first."},
			{"who": 1, "text": "Sit on the blanket with me, then. I saved you the dry half."},
		],
		[
			{"who": 0, "text": "{them}, be honest. Are you any good at chasing things?"},
			{"who": 1, "text": "Dreadful. But I am very fast at looking like I tried."},
			{"who": 0, "text": "Perfect. Nobody will know but us."},
		],
	],
	[  # Seafood restaurant: this one decides it.
		[
			{"who": 0, "text": "{them}, there are fish in the walls. Actual fish."},
			{"who": 1, "text": "Do not stare at them. We are guests."},
			{"who": 0, "text": "I am not staring. I am planning."},
		],
		[
			{"who": 1, "text": "This is the nicest place I have been, {them}. Do not let me knock anything over."},
			{"who": 0, "text": "I will catch it. Order whatever you like."},
			{"who": 1, "text": "Careful. I take that kind of thing seriously."},
		],
		[
			{"who": 0, "text": "Third date, {them}. People say that means something."},
			{"who": 1, "text": "People say a lot of things. What do you say?"},
			{"who": 0, "text": "I say let us get through dinner and find out."},
		],
		[
			{"who": 1, "text": "The tank is enormous, {them}. I could watch it all night."},
			{"who": 0, "text": "You could. But then you would miss me."},
			{"who": 1, "text": "...fair. The fish can wait."},
		],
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
@onready var _perk_button: Button = $PerkSlot/PerkButton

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
		# Cat 0 stands on the left and looks right; cat 1 the other way, so
		# the two look at each other whichever way their pictures face.
		_cats[i].flip_h = cat.flip_to_look(i == 0)
		_bars[i].setup(cat)
		_bubbles[i].visible = false
	_refresh_bars()

	_perk_button.pressed.connect(_on_perk_pressed)
	_refresh_perk()   # Hidden until the minigame is actually running.

	_talk.gui_input.connect(_on_talk_input)
	# A different conversation each time a pair comes to this place.
	_lines = TALK[_place].pick_random()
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
	# Most places draw their own pair, so the talk layer goes away whole.
	# Where it does not, the cats stay on as scenery: the labels and bubbles
	# are hidden one by one, and the layer stops taking clicks so the
	# minigame underneath gets them.
	var keeps_cats: bool = PLACES[_place].get("keeps_cats", false)
	_talk.visible = keeps_cats
	if keeps_cats:
		_talk.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_place_label.visible = false
		_hint.visible = false
		for i in 2:
			_bubbles[i].visible = false
			_cats[i].modulate = Color(1, 1, 1)
			_cats[i].position = WATCHING_RECTS[i].position
			_cats[i].size = WATCHING_RECTS[i].size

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
	_refresh_perk()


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


# --- The perk --------------------------------------------------------------

## The perk for this place: Gentle hint at the cafe, Dizzy mouse at the park,
## Second glance at the restaurant.
func _perk_id() -> StringName:
	return PERKS[_place]


## The button is only there while the minigame is running, the player owns
## one, and no perk has been used on this date yet.
func _refresh_perk() -> void:
	var id := _perk_id()
	var usable := _game != null \
		and not GameState.perk_used_this_date \
		and GameState.perk_count(id) > 0
	_perk_button.visible = usable
	if not usable:
		return
	_perk_button.text = "x%d" % GameState.perk_count(id)
	_perk_button.tooltip_text = "%s: %s" % [PERK_NAMES[id], PERK_HINTS[id]]
	_perk_button.icon = Art.tex(PERK_ICONS[id], PERK_ICON_SIZE)


## Spends the perk and lets the minigame do whatever its own perk does. The
## minigames each have use_perk() already; none of them needed changing.
func _on_perk_pressed() -> void:
	if not GameState.use_perk(_perk_id()):
		return
	if _game != null and _game.has_method("use_perk"):
		_game.use_perk()
	_refresh_perk()
