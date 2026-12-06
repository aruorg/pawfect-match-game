extends Control
## Cafe minigame (date 1): "Remind me-ow".
##
## Everything sits on one big board, like the restaurant. It starts with an
## intro (name, what to do, Start). Then 4 rounds of 30 seconds:
##   - One cat has forgotten what the other cat likes. The cats take turns:
##     Mochi forgets, then Biscuit, then Mochi, then Biscuit, so both cats'
##     moods get the same chances.
##   - The forgetful cat has a "?" bubble. The player picks the right like
##     out of 3 tiles (DateQuestions makes the question).
##   - Right: +20% mood to the cat being remembered. Wrong, or time runs
##     out: -10% to that cat. Only ONE cat's mood moves, so cat_index is 0
##     or 1 here (the park and restaurant always move both cats).
##   - The answer flashes for a moment (right tile green, a wrong pick red),
##     then the next round starts by itself.
##   - After round 4 an "All done!" page shows how many answers were right
##     and how much each cat's mood went up or down. Its Done button sends
##     "finished".
##
## Like every minigame it only reports (scored, finished); the date screen
## owns the mood.
##
## Run this scene on its own (F6) to test it: it starts with Mochi and
## Biscuit and prints every signal. Press H to test the Gentle hint perk.

## cat_index: 0 or 1, the cat whose mood changes. mood_delta on the 0-to-1
## scale (0.2 = 20%).
signal scored(cat_index: int, mood_delta: float)
signal finished()

# --- Numbers to tune while playtesting --------------------------------------

const ROUNDS := 4
const SECONDS_PER_ROUND := 30.0
const RIGHT_DELTA := 0.20
const WRONG_DELTA := -0.10
## How long the green / red answer stays up before the next round.
const FLASH_SECONDS := 1.5
## The notes can be opened once per cafe date, for this many seconds. One
## peek only, so the notes are a lifeline and the Gentle hint perk (one
## wrong answer removed) is still worth having.
const PEEK_SECONDS := 3.0

const RIGHT_COLOR := Color(0.55, 0.82, 0.5)
const WRONG_COLOR := Color(0.93, 0.42, 0.42)

## The round is written as a conversation: the forgetful cat gropes for the
## answer, the player picks what they say, and the other cat answers back.
## A few lines each so four rounds do not read the same way twice.
const ASK_LINES := [
	"Wait... what is it you like again, {them}?",
	"Hm. {them}, remind me what you are into?",
	"I know this one. {them}, you love...?",
	"Don't tell me. {them} likes...?",
	"This is embarrassing. {them}, help me out?",
	"It was on the tip of my tongue. {them} is mad about...?",
	"Right, {them}. Your favourite thing in the world is...?",
]
const SAY_LINE := "You love {like}, right?"
const SAY_NOTHING := "...I have got nothing."
const REPLY_RIGHT := [
	"Yes! You remembered.",
	"That's the one. Good memory.",
	"See, you do listen.",
	"Exactly right. I am impressed.",
	"How did you know that?",
	"Correct. You are better at this than you look.",
]
const REPLY_WRONG := [
	"That is not me at all.",
	"Not even close, {me}.",
	"Were you listening at all?",
	"You are thinking of somebody else, {me}.",
	"No. But thank you for trying.",
	"Absolutely not. Try again next time.",
]
const REPLY_SILENCE := [
	"...you have no idea, do you.",
	"Take your time. Or don't.",
	"We are just going to sit here, then.",
	"I will pretend that was a thoughtful pause.",
]

## Like icons: res://assets/tiles/like_fish.png, like_quiet_places.png and
## so on (spaces become _). Until a file exists, Art.tex() shows magenta.
const LIKE_ICON_PATH := "res://assets/tiles/like_%s.png"
const LIKE_ICON_SIZE := Vector2i(96, 96)

## Cats used when this scene runs on its own (F6).
const TEST_PAIR := ["res://assets/cats/mochi.tres", "res://assets/cats/biscuit.tres"]

const TILE := preload("res://scenes/tile_button.tscn")

@onready var _intro: VBoxContainer = $Intro
@onready var _start: Button = $Intro/StartButton
@onready var _info: VBoxContainer = $Info
@onready var _round_label: Label = $Info/RoundLabel
@onready var _time_label: Label = $Info/TimeLabel
@onready var _cats: Control = $Cats
@onready var _cat_pictures: Array[TextureRect] = [$Cats/CatA, $Cats/CatB]
@onready var _bubbles: Array[PanelContainer] = [$Cats/BubbleA, $Cats/BubbleB]
@onready var _bubble_texts: Array[Label] = [$Cats/BubbleA/Margin/Text, $Cats/BubbleB/Margin/Text]
@onready var _question: Label = $Question
@onready var _tiles: HBoxContainer = $Tiles
## The player's notes (each cat's likes). Hidden; the Notes button shows them
## once per date for PEEK_SECONDS, then it greys out.
@onready var _notes: PanelContainer = $Notes
@onready var _notes_button: Button = $NotesButton
@onready var _peek_timer: Timer = $PeekTimer
## The little message on the first click: "once per date, for 3 seconds",
## with Use and Not now.
@onready var _peek_ask: PanelContainer = $PeekAsk
@onready var _notes_rows: VBoxContainer = $Notes/Margin/Rows/CatRows
@onready var _summary: VBoxContainer = $Summary
@onready var _score_label: Label = $Summary/ScoreLabel
@onready var _mood_label: Label = $Summary/MoodLabel
@onready var _done: Button = $Summary/DoneButton
@onready var _round_timer: Timer = $RoundTimer
@onready var _flash_timer: Timer = $FlashTimer

var _pair: Array = []
var _round: int = 0
## Which cat forgot (0 or 1), and which cat is being remembered.
var _forgetful: int = 0
var _remembered: int = 1
## This round's question, from DateQuestions.make_question().
var _q: Dictionary = {}
## The like asked about each cat last time, so it is not asked again.
var _last_asked: Array[StringName] = [&"", &""]
## How many answers were right, and how much each cat's mood moved in
## total (on the 0-to-1 scale), for the "All done!" page.
var _right_count: int = 0
var _mood_change: Array[float] = [0.0, 0.0]
## True once the player has used this date's one peek at the notes.
var _peek_used: bool = false
## "intro", "asking", "flash" or "done".
var _step: String = ""
var _standalone: bool = false


func _ready() -> void:
	_start.pressed.connect(_on_start)
	_notes_button.pressed.connect(_ask_peek)
	$PeekAsk/Margin/Rows/Buttons/Use.pressed.connect(_peek)
	$PeekAsk/Margin/Rows/Buttons/NotNow.pressed.connect(func() -> void: _peek_ask.visible = false)
	_peek_timer.wait_time = PEEK_SECONDS
	_peek_timer.timeout.connect(_show_notes.bind(false))
	_done.pressed.connect(_on_done)
	_round_timer.wait_time = SECONDS_PER_ROUND
	_round_timer.timeout.connect(_on_time_up)
	_flash_timer.wait_time = FLASH_SECONDS
	_flash_timer.timeout.connect(_on_flash_done)

	# Three answer tiles, made once and filled again every round.
	for i in 3:
		var tile := TILE.instantiate()
		# Slightly smaller text than the restaurant, so long likes like
		# "Sunny windows" fit without making the tile (and the row) wider.
		tile.add_theme_font_size_override("font_size", 18)
		_tiles.add_child(tile)
		tile.tile_pressed.connect(_on_tile_pressed)

	# Run on its own with F6: start ourselves and print the signals.
	if get_tree().current_scene == self:
		_standalone = true
		scored.connect(func(cat_index: int, delta: float) -> void:
			print("scored(%d, %+.2f)" % [cat_index, delta]))
		finished.connect(func() -> void: print("finished()"))
		var test_pair: Array = []
		for path in TEST_PAIR:
			test_pair.append(load(path))
		begin(test_pair)


## Starts the minigame. Called by the date screen. It opens on the intro;
## the first round starts when the player presses Start.
func begin(pair: Array) -> void:
	_pair = pair
	_round = 0
	_last_asked = [&"", &""]
	_right_count = 0
	_mood_change = [0.0, 0.0]
	_peek_used = false
	_step = "intro"
	_intro.visible = true
	for part in [_info, _cats, _question, _tiles, _summary, _notes, _notes_button, _peek_ask]:
		part.visible = false
	for i in 2:
		if i < _pair.size() and _pair[i] != null:
			_cat_pictures[i].texture = _pair[i].get_body()
			# Cat 0 stands on the left and looks right; cat 1 the other way, so
			# the two look at each other whichever way their pictures face.
			_cat_pictures[i].flip_h = _pair[i].flip_to_look(i == 0)
	_fill_notes()


## The Gentle hint perk: takes away one wrong tile in this round. The perks
## issue (#24) adds the button and the count, and only calls this.
func use_perk() -> void:
	if _step != "asking":
		return
	for tile in _tiles.get_children():
		if tile.id != String(_q["correct"]) and not tile.disabled:
			# Hidden but still taking its place, so the other tiles stay put.
			tile.disabled = true
			tile.modulate.a = 0.0
			return


## The matchmaker's notebook: both cats' likes, left open on the table for
## the whole minigame.
##
## This is the first minigame a player meets, and without it the round is a
## memory test - the likes were last seen on the match check screen, and
## there is nothing to check against. With the notes it asks whether you are
## paying attention, which is the thing the game is actually about.
func _fill_notes() -> void:
	for row in _notes_rows.get_children():
		_notes_rows.remove_child(row)
		row.queue_free()
	for cat in _pair:
		if cat == null:
			continue
		_notes_rows.add_child(_make_note_row(cat))


## One line of the notebook: a cat's name, then each of its likes.
func _make_note_row(cat: CatData) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)

	var name_label := Label.new()
	name_label.text = cat.display_name
	name_label.custom_minimum_size = Vector2(140, 0)
	name_label.add_theme_font_size_override("font_size", 20)
	name_label.add_theme_color_override("font_color", Color(0.35, 0.2, 0.3))
	name_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(name_label)

	for like in cat.likes:
		row.add_child(_make_note_like(String(like)))
	return row


## One like in the notebook: its picture and its name.
func _make_note_like(like: String) -> HBoxContainer:
	var chip := HBoxContainer.new()
	chip.add_theme_constant_override("separation", 6)
	chip.size_flags_horizontal = Control.SIZE_EXPAND_FILL

	var icon := TextureRect.new()
	icon.texture = Art.tex(LIKE_ICON_PATH % like.replace(" ", "_"), LIKE_ICON_SIZE)
	icon.custom_minimum_size = Vector2(34, 34)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	chip.add_child(icon)

	var label := Label.new()
	label.text = like.left(1).to_upper() + like.substr(1)
	label.add_theme_font_size_override("font_size", 17)
	label.add_theme_color_override("font_color", Color(0.29, 0.16, 0.26))
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	chip.add_child(label)
	return chip


func _on_start() -> void:
	_intro.visible = false
	_info.visible = true
	_cats.visible = true
	_question.visible = true
	_tiles.visible = true
	_notes_button.visible = true
	_start_round()


## The Notes button: first explains the rule ("once per date, for 3
## seconds") and waits for Use or Not now.
func _ask_peek() -> void:
	if _peek_used or _step != "asking":
		return
	_peek_ask.visible = true


## Use: opens the notes for PEEK_SECONDS. Only once per date. The round
## timer keeps running meanwhile.
func _peek() -> void:
	_peek_ask.visible = false
	if _peek_used or _step != "asking":
		return
	_peek_used = true
	_show_notes(true)
	_peek_timer.start()


## Shows or hides the notes and brings the button up to date:
## "Notes ▲" while the peek is still available, "Notes ▼" (greyed) while
## the notes are open, "Notes used" (greyed) once the peek is spent.
func _show_notes(open: bool) -> void:
	_notes.visible = open
	if not open:
		_peek_ask.visible = false
	if open:
		_notes_button.text = "Notes ▼"
	elif _peek_used:
		_notes_button.text = "Notes used"
		_peek_timer.stop()
	else:
		_notes_button.text = "Notes ▲"
	_notes_button.disabled = _peek_used


func _start_round() -> void:
	_round += 1
	_round_label.text = "Round %d of %d" % [_round, ROUNDS]
	# Every round starts with the notes closed: try from memory first.
	_show_notes(false)

	# The cats take turns: round 1 cat 0 forgets, round 2 cat 1, and so on.
	_forgetful = (_round - 1) % 2
	_remembered = 1 - _forgetful
	_q = DateQuestions.make_question(_pair[_forgetful], _pair[_remembered], _last_asked[_remembered])
	_last_asked[_remembered] = _q["correct"]

	# The forgetful cat speaks first; the other one only answers once the
	# player has picked, so the two bubbles read in order.
	for i in 2:
		_bubbles[i].visible = i == _forgetful
	_bubble_texts[_forgetful].text = ASK_LINES.pick_random().format({
		"them": _cat_name(_remembered),
	})
	_question.text = "Pick what %s says" % _cat_name(_forgetful)

	var options: Array = _q["options"]
	for i in options.size():
		var tile = _tiles.get_child(i)
		var like := String(options[i])
		# "quiet places" shows as "Quiet places": only the first letter big.
		var label := like.left(1).to_upper() + like.substr(1)
		tile.setup(like, label, Art.tex(LIKE_ICON_PATH % like.replace(" ", "_"), LIKE_ICON_SIZE))
		tile.clear_result()
		tile.set_selected(false)
		tile.disabled = false
		tile.modulate.a = 1.0

	_step = "asking"
	_round_timer.start()


func _process(_delta: float) -> void:
	if _step == "asking":
		# ceil: 9.2 seconds left shows as "10 s", never "0 s" too early.
		_time_label.text = "%d s" % ceili(_round_timer.time_left)


func _on_tile_pressed(like: String) -> void:
	if _step == "asking":
		_answer(like)


func _on_time_up() -> void:
	if _step == "asking":
		_answer("")   # No answer: counts as wrong.


## Scores the answer and flashes it: the right tile green, a wrong pick red.
## An empty [param like] means the time ran out.
func _answer(like: String) -> void:
	_step = "flash"
	_round_timer.stop()
	_peek_ask.visible = false   # The question is over; no peeking now.
	var right := like == String(_q["correct"])
	var delta := RIGHT_DELTA if right else WRONG_DELTA
	scored.emit(_remembered, delta)
	_mood_change[_remembered] += delta
	if right:
		_right_count += 1

	for tile in _tiles.get_children():
		tile.disabled = true   # No more clicks until the next round.
		if tile.id == String(_q["correct"]):
			tile.show_result(RIGHT_COLOR)
		elif tile.id == like:
			tile.show_result(WRONG_COLOR)

	# Put the chosen answer in the forgetful cat's mouth, then let the other
	# cat answer it. That turn-taking is the whole point of the round.
	if like == "":
		_bubble_texts[_forgetful].text = SAY_NOTHING
	else:
		_bubble_texts[_forgetful].text = SAY_LINE.format({"like": like})
	var reply: Array = REPLY_RIGHT if right else (REPLY_SILENCE if like == "" else REPLY_WRONG)
	_bubbles[_remembered].visible = true
	_bubble_texts[_remembered].text = reply.pick_random().format({
		"me": _cat_name(_forgetful),
	})

	if right:
		_time_label.text = "Right! %s +%d%%" % [_cat_name(_remembered), roundi(RIGHT_DELTA * 100.0)]
	elif like == "":
		_time_label.text = "Time's up! %s -%d%%" % [_cat_name(_remembered), roundi(-WRONG_DELTA * 100.0)]
	else:
		_time_label.text = "Not quite! %s -%d%%" % [_cat_name(_remembered), roundi(-WRONG_DELTA * 100.0)]
	_flash_timer.start()


func _on_flash_done() -> void:
	if _round < ROUNDS:
		_start_round()
	else:
		_show_summary()


## The "All done!" page: how many were right, and each cat's mood change,
## e.g. "Mochi +10%   Biscuit -20%". The cats stay on the board.
func _show_summary() -> void:
	_step = "done"
	_info.visible = false
	_question.visible = false
	_tiles.visible = false
	_show_notes(false)
	_notes_button.visible = false
	for bubble in _bubbles:
		bubble.visible = false
	_score_label.text = "You got %d of %d right!" % [_right_count, ROUNDS]
	_mood_label.text = "Mood:  %s %+d%%     %s %+d%%" % [
		_cat_name(0), roundi(_mood_change[0] * 100.0),
		_cat_name(1), roundi(_mood_change[1] * 100.0),
	]
	_done.disabled = false
	_summary.visible = true


func _on_done() -> void:
	_done.disabled = true
	finished.emit()


## Test key for the Gentle hint perk. Only works when run on its own (F6),
## so it can never be used in the real game.
func _unhandled_input(event: InputEvent) -> void:
	if _standalone and event is InputEventKey and event.pressed \
			and not event.echo and event.keycode == KEY_H:
		print("Test: Gentle hint used")
		use_perk()


## The name of cat 0 or 1, or "Cat 1" / "Cat 2" if there is no pair.
func _cat_name(index: int) -> String:
	if index < _pair.size() and _pair[index] != null:
		return _pair[index].display_name
	return "Cat %d" % (index + 1)
