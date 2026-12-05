extends Control
## The hub: the player's cats, one at a time, and where pairs are picked.
##
## Left: a scrollable list of the cats the player owns (cat_row.tscn).
## Middle: the cat on show, big, standing on the bottom of its area.
## Right: that cat's profile panel (cat_card.tscn) with the Select button.
## Bottom: an empty strip kept free for the shop (issue #23).
##
## Picking a pair: show a cat, press Select, show another cat, press Select
## again, and the match check opens. Pressing Select on the picked cat
## un-picks it. A cat on cooldown is greyed out and can not be picked.

const CAT_ROW := preload("res://scenes/cat_row.tscn")

const HINT_START := "Pick two cats to send on a date"
const HINT_PICKED := "%s is picked. Now choose a partner."

## How often the cooldown countdowns are updated, in seconds.
const REFRESH_SECONDS := 1.0

@onready var _hint: Label = $Hint
## The rows sit in an Inset with space at the top and bottom, so a pink row
## never pokes out over the panel's rounded corners.
@onready var _rows: VBoxContainer = $CatList/Inset/Scroll/Rows
@onready var _stage: Control = $Stage
@onready var _body: TextureRect = $Stage/Body
@onready var _card: PanelContainer = $Profile
@onready var _refresh_timer: Timer = $RefreshTimer

## The cat on show in the middle and in the profile panel.
var _shown: CatData = null
## The first cat of the pair, once it has been picked. null = none yet.
var _picked: CatData = null


func _ready() -> void:
	_card.show_portrait(false)
	_card.select_pressed.connect(_on_select_pressed)
	_stage.resized.connect(_place_body)
	_refresh_timer.wait_time = REFRESH_SECONDS
	_refresh_timer.timeout.connect(_refresh)
	_refresh_timer.start()

	build_rows()
	# Start by showing the first cat that is ready, or else just the first.
	var first: CatData = null
	for cat in GameState.owned:
		if GameState.is_available(cat):
			first = cat
			break
	if first == null and not GameState.owned.is_empty():
		first = GameState.owned[0]
	if first != null:
		_show(first)


## Makes one row per owned cat. Public so the shop (#23) can call it again
## after a new cat has been bought.
func build_rows() -> void:
	for row in _rows.get_children():
		_rows.remove_child(row)
		row.queue_free()
	for cat in GameState.owned:
		var row := CAT_ROW.instantiate()
		_rows.add_child(row)
		row.setup(cat)
		row.row_pressed.connect(_show)
		# A pink line under every row except the last one.
		row.show_line(cat != GameState.owned.back())
	_refresh()


## Puts a cat on show: big in the middle, its profile on the right.
func _show(cat: CatData) -> void:
	_shown = cat
	_body.texture = cat.get_body()
	_card.setup(cat)
	_place_body()
	_refresh()


func _on_select_pressed(cat: CatData) -> void:
	if not GameState.is_available(cat):
		return  # Resting cats can not be picked (the button is off anyway).

	if _picked == null:
		_picked = cat                    # First cat of the pair.
	elif _picked == cat:
		_picked = null                   # Pressed again: un-pick it.
	else:
		# Second cat: the pair is complete, on to the match check.
		GameState.start_pair(_picked, cat)
		Router.go_to("match")
		return
	_refresh()


## Brings every text and button up to date: row statuses, countdowns, the
## Select button and the hint at the top. Runs every second for the timers.
func _refresh() -> void:
	for row in _rows.get_children():
		var cat: CatData = row.cat
		var left := GameState.cooldown_left(cat)
		var text := "Ready"
		if left > 0.0:
			text = "Resting %s" % GameState.format_time(left)
		elif cat == _picked:
			text = "Picked"
		row.set_status(text, cat == _shown, left > 0.0, cat == _picked)

	if _shown != null:
		var left := GameState.cooldown_left(_shown)
		if left > 0.0:
			_card.set_select_button("Resting %s" % GameState.format_time(left), false)
		elif _shown == _picked:
			_card.set_select_button("Un-pick", true)
		elif _picked != null:
			_card.set_select_button("Pair with %s" % _picked.display_name, true)
		else:
			_card.set_select_button("Select", true)

	if _picked != null:
		_hint.text = HINT_PICKED % _picked.display_name
	else:
		_hint.text = HINT_START


## Sizes the big cat picture to fit its area and stands it on the bottom.
## TextureRect can only centre a picture, and the cat pictures have
## different amounts of empty space above them (lying cats have more), so a
## centred lying cat would float in the air. Standing on the bottom fixes it.
func _place_body() -> void:
	if _body.texture == null:
		return
	var picture := _body.texture.get_size()
	var area := _stage.size
	# The biggest size that still fits: the smaller of the two scales.
	var scale_to_fit := minf(area.x / picture.x, area.y / picture.y)
	_body.size = picture * scale_to_fit
	_body.position = Vector2((area.x - _body.size.x) / 2.0, area.y - _body.size.y)
