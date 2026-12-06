extends Control
## Seafood restaurant minigame (date 3): "Pawfect serve".
##
## Everything sits on one big board (the Board panel). It starts with an
## intro: the name of the game, what to do, and a Start button. Then
## 3 rounds. Every round has three steps:
##   1. Orders: each cat orders 2 dishes in a speech bubble. The player reads
##      as long as they like and clicks OK.
##   2. Picking: the bubbles go away and a 30-second timer starts. "What did
##      Mochi order?" - the player picks 2 of the 6 dish tiles - then the
##      same for the other cat.
##   3. Result: how many picks were right, and what the cats really ordered.
##      Every pick moves both cats' mood: right +5%, wrong -5%. Picks still
##      missing when the time ran out count as wrong.
##
## Like every minigame it only reports (scored, finished); the date screen
## owns the mood. The mood changes when a round ends, not on every click,
## so the mood bars can not give away whether a pick was right.
##
## Run this scene on its own (F6) to test it: it starts with Mochi and
## Biscuit and prints every signal. Press G to test the Second glance perk.

## mood_delta is on the 0-to-1 scale (0.05 = 5%). cat_index is -1: both cats.
signal scored(cat_index: int, mood_delta: float)
signal finished()

# --- Numbers to tune while playtesting --------------------------------------

const DISHES := ["Fish", "Milk", "Shrimp", "Chicken", "Egg", "Crab"]
const ROUNDS := 3
const DISHES_PER_CAT := 2
const SECONDS_PER_ROUND := 30.0
const RIGHT_DELTA := 0.05
const WRONG_DELTA := -0.05
const SECOND_GLANCE_SECONDS := 3.0

## Dish icons: res://assets/tiles/dish_fish.png and so on, shown above the
## dish name. Until a file exists, Art.tex() shows a magenta square there.
const DISH_ICON_PATH := "res://assets/tiles/dish_%s.png"
const DISH_ICON_SIZE := Vector2i(96, 96)
## How big the dish icons are on the result page.
const RESULT_ICON_SIZE := Vector2(80, 80)

## Cats used when this scene runs on its own (F6).
const TEST_PAIR := ["res://assets/cats/mochi.tres", "res://assets/cats/biscuit.tres"]

const TILE := preload("res://scenes/tile_button.tscn")

@onready var _round_label: Label = $Info/RoundLabel
@onready var _time_label: Label = $Info/TimeLabel
@onready var _intro: VBoxContainer = $Intro
@onready var _start: Button = $Intro/StartButton
@onready var _info: VBoxContainer = $Info
@onready var _bubbles: HBoxContainer = $Bubbles
@onready var _bubble_texts: Array[Label] = [$Bubbles/BubbleA/Margin/Rows/Order, $Bubbles/BubbleB/Margin/Rows/Order]
@onready var _bubble_names: Array[Label] = [$Bubbles/BubbleA/Margin/Rows/Name, $Bubbles/BubbleB/Margin/Rows/Name]
@onready var _cats: Control = $Cats
@onready var _cat_pictures: Array[TextureRect] = [$Cats/CatA, $Cats/CatB]
@onready var _ok: Button = $OkButton
@onready var _menu: VBoxContainer = $Menu
@onready var _prompt: Label = $Menu/Prompt
@onready var _tiles: GridContainer = $Menu/Tiles
@onready var _result: VBoxContainer = $Result
@onready var _result_label: Label = $Result/ResultLabel
@onready var _mood_label: Label = $Result/MoodLabel
@onready var _answers: HBoxContainer = $Result/Answers
@onready var _next: Button = $Result/NextButton
@onready var _round_timer: Timer = $RoundTimer
@onready var _glance_timer: Timer = $GlanceTimer

var _pair: Array = []
var _round: int = 0
## What each cat ordered this round: [["Fish", "Milk"], ["Egg", "Fish"]].
var _orders: Array = [[], []]
## What the player picked for each cat this round.
var _picks: Array = [[], []]
## Which cat the player is answering for: 0 or 1.
var _asking: int = 0
## "intro", "orders", "picking" or "result".
var _step: String = ""
var _standalone: bool = false


func _ready() -> void:
	_start.pressed.connect(_on_start)
	_ok.pressed.connect(_on_ok)
	_next.pressed.connect(_on_next)
	_round_timer.wait_time = SECONDS_PER_ROUND
	_round_timer.timeout.connect(_on_time_up)
	_glance_timer.wait_time = SECOND_GLANCE_SECONDS
	_glance_timer.timeout.connect(_end_glance)

	# The six dish tiles, made once and reused every round.
	for dish in DISHES:
		var tile := TILE.instantiate()
		_tiles.add_child(tile)
		var picture := Art.tex(DISH_ICON_PATH % dish.to_lower(), DISH_ICON_SIZE)
		tile.setup(dish, dish, picture)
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
	_step = "intro"
	_intro.visible = true
	for part in [_info, _bubbles, _cats, _ok, _menu, _result]:
		part.visible = false


func _on_start() -> void:
	_intro.visible = false
	_info.visible = true
	_start_round()


## The Second glance perk: switches back to the orders page (the cats and
## their bubbles) for 3 seconds, then back to the menu. The timer keeps
## running. It only does something while the player is picking; the perks
## issue (#24) should only offer the button then.
func use_perk() -> void:
	if _step != "picking":
		return
	_menu.visible = false
	_cats.visible = true
	_bubbles.visible = true
	_glance_timer.start()


## Hides the orders again. Back to the menu, if the player is still picking.
func _end_glance() -> void:
	_cats.visible = false
	_bubbles.visible = false
	_menu.visible = _step == "picking"


# --- Step 1: orders -----------------------------------------------------------

func _start_round() -> void:
	_round += 1
	_round_label.text = "Round %d of %d" % [_round, ROUNDS]
	_time_label.text = "Read their orders, then press OK"
	_time_label.visible = true

	# Each cat orders 2 different dishes. The two cats choose on their own,
	# so they may order the same dish.
	for i in 2:
		var menu: Array = DISHES.duplicate()
		menu.shuffle()
		_orders[i] = menu.slice(0, DISHES_PER_CAT)
		_bubble_names[i].text = _cat_name(i)
		if i < _pair.size() and _pair[i] != null:
			_cat_pictures[i].texture = _pair[i].get_body()
			# Cat 0 stands on the left and looks right; cat 1 the other way, so
			# the two look at each other whichever way their pictures face.
			_cat_pictures[i].flip_h = _pair[i].flip_to_look(i == 0)
		_bubble_texts[i].text = "%s and %s, please!" % [_orders[i][0], _orders[i][1]]
		_picks[i] = []

	_step = "orders"
	# The cats are on the board while they order, under their bubbles.
	_cats.visible = true
	_bubbles.visible = true
	_ok.visible = true
	_menu.visible = false
	_result.visible = false


func _on_ok() -> void:
	_step = "picking"
	_cats.visible = false
	_bubbles.visible = false
	_ok.visible = false
	_asking = 0
	_menu.visible = true
	_show_question()
	# The 30 seconds start only now, after the player has read the orders.
	_round_timer.start()


# --- Step 2: picking ----------------------------------------------------------

func _show_question() -> void:
	_prompt.text = "What did %s order? (pick %d)" % [_cat_name(_asking), DISHES_PER_CAT]
	_refresh_tiles()


## Clicking a tile picks it; clicking a picked tile un-picks it. The second
## pick moves on to the other cat, or ends the round.
func _on_tile_pressed(dish: String) -> void:
	if _step != "picking":
		return
	var picks: Array = _picks[_asking]
	if dish in picks:
		picks.erase(dish)
	elif picks.size() < DISHES_PER_CAT:
		picks.append(dish)
	_refresh_tiles()

	if picks.size() == DISHES_PER_CAT:
		if _asking == 0:
			_asking = 1
			_show_question()
		else:
			_end_round(false)


## Draws the tiles picked for the cat being asked about as selected.
func _refresh_tiles() -> void:
	for tile in _tiles.get_children():
		tile.set_selected(tile.id in _picks[_asking])


func _process(_delta: float) -> void:
	if _step == "picking":
		# ceil: 9.2 seconds left shows as "10 s", never "0 s" too early.
		_time_label.text = "%d s" % ceili(_round_timer.time_left)


func _on_time_up() -> void:
	if _step == "picking":
		_end_round(true)


# --- Step 3: result -----------------------------------------------------------

func _end_round(time_ran_out: bool) -> void:
	_step = "result"
	_round_timer.stop()
	_glance_timer.stop()
	_end_glance()   # _step is "result" now, so this also hides the menu.

	# Every pick counts once. A pick that never happened (time ran out)
	# counts as wrong.
	var right := 0
	var total := 2 * DISHES_PER_CAT
	for i in 2:
		for dish in _picks[i]:
			if dish in _orders[i]:
				right += 1
	var wrong := total - right
	for n in right:
		scored.emit(-1, RIGHT_DELTA)
	for n in wrong:
		scored.emit(-1, WRONG_DELTA)

	# How much the mood moved this round, in whole percent, for both cats.
	var gained := roundi(right * RIGHT_DELTA * 100.0)
	var lost := roundi(wrong * -WRONG_DELTA * 100.0)
	_mood_label.text = "Right: +%d%%   Wrong: -%d%%\nBoth cats' mood: %+d%%" % [
		gained, lost, gained - lost]

	var lead := "Time's up! " if time_ran_out else ""
	_result_label.text = "%sYou got %d of %d right!" % [lead, right, total]
	_show_answers()
	_time_label.visible = false  # No timer on the result step.
	_next.text = "Next round" if _round < ROUNDS else "Done"
	_next.disabled = false
	_result.visible = true


## What each cat really ordered, as pictures: the cat's name, and under it
## its two dishes, each an icon with the dish name below it.
func _show_answers() -> void:
	for column in _answers.get_children():
		_answers.remove_child(column)
		column.queue_free()

	for i in 2:
		var column := VBoxContainer.new()
		column.mouse_filter = Control.MOUSE_FILTER_IGNORE
		column.add_theme_constant_override("separation", 6)
		_answers.add_child(column)

		var title := Label.new()
		title.text = "%s ordered" % _cat_name(i)
		title.add_theme_font_size_override("font_size", 22)
		title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		column.add_child(title)

		var dishes := HBoxContainer.new()
		dishes.mouse_filter = Control.MOUSE_FILTER_IGNORE
		dishes.alignment = BoxContainer.ALIGNMENT_CENTER
		dishes.add_theme_constant_override("separation", 16)
		column.add_child(dishes)

		for dish in _orders[i]:
			var item := VBoxContainer.new()
			item.mouse_filter = Control.MOUSE_FILTER_IGNORE
			dishes.add_child(item)
			var icon := TextureRect.new()
			icon.texture = Art.tex(DISH_ICON_PATH % dish.to_lower(), DISH_ICON_SIZE)
			icon.custom_minimum_size = RESULT_ICON_SIZE
			icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			item.add_child(icon)
			var name_label := Label.new()
			name_label.text = dish
			name_label.add_theme_font_size_override("font_size", 18)
			name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			item.add_child(name_label)


func _on_next() -> void:
	if _round < ROUNDS:
		_start_round()
	else:
		_next.disabled = true
		finished.emit()


## Test key for the Second glance perk. Only works when run on its own (F6),
## so it can never be used in the real game.
func _unhandled_input(event: InputEvent) -> void:
	if _standalone and event is InputEventKey and event.pressed \
			and not event.echo and event.keycode == KEY_G:
		print("Test: Second glance used")
		use_perk()


## The name of cat 0 or 1, or "Cat 1" / "Cat 2" if there is no pair.
func _cat_name(index: int) -> String:
	if index < _pair.size() and _pair[index] != null:
		return _pair[index].display_name
	return "Cat %d" % (index + 1)
