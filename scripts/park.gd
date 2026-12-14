extends Control
## Park minigame (date 2): "Toy mouse timing".
##
## A toy mouse runs left and right inside a long bar along the bottom of the
## screen. Two lines across the bar mark the zone. The player clicks when the
## mouse is between the lines, so both cats can play together. 5 tries: on
## every try the zone jumps to a new place and the mouse runs a little faster.
##
## Every minigame talks to the date screen in the same way:
##   - the date screen calls begin(pair) to start it,
##   - the minigame sends "scored" each time something good or bad happens,
##   - and sends "finished" when it is over.
## The minigame never changes the mood itself. The date screen owns the mood
## and the mood bars, so the mood rules live in one place.
##
## Run this scene on its own (F6) to test it: it opens on the intro with Mochi
## and Biscuit and prints every signal to the Output panel. Press D to test
## the Dizzy mouse perk.

## Sent after every try. cat_index is -1 because the park always changes
## both cats' mood. mood_delta is on the 0-to-1 mood scale: 0.1 is 10%.
signal scored(cat_index: int, mood_delta: float)
## Sent once, after the last try.
signal finished()

# --- Numbers to tune while playtesting --------------------------------------

const TRIES := 5
const SECONDS_PER_TRY := 10.0       ## Running out of time counts as a miss.
const START_SPEED := 400.0          ## Pixels per second on the first try.
const SPEED_STEP := 75.0            ## Added to the speed on every new try.
const ZONE_WIDTH := 160.0           ## Wider zone = easier game.
const ZONE_HEIGHT := 100.0          ## Same as BAR_HEIGHT, so the zone fills the bar.
## The zone is never placed in the first part of the bar, where the mouse
## starts, so a try can not be won by clicking straight away. 0.25 = the
## first quarter of the bar is kept free.
const ZONE_FREE_START := 0.25
const PAUSE_SECONDS := 1.0          ## How long "Hit!" or "Miss" stays up.
const DIZZY_FACTOR := 0.5           ## Dizzy mouse perk: half speed.
const HIT_DELTA := 0.10             ## +10% mood to both cats.
const MISS_DELTA := -0.10           ## -10% mood to both cats.

## How far down the screen the mouse runs: 5/6 of the height is the middle
## of the lower third.
const LANE_HEIGHT_FRACTION := 5.0 / 6.0

# --- Art (placeholders until the real files arrive) -------------------------

const MOUSE_PATH := "res://assets/minigames/park_mouse.png"
const MOUSE_CAUGHT_PATH := "res://assets/minigames/park_mouse_caught.png"
const HIT_SPARKLE_PATH := "res://assets/minigames/park_hit_sparkle.png"
const ZONE_SPARKLE_PATH := "res://assets/minigames/park_zone_sparkle.png"
## The mouse is drawn from a square picture, so this box is fitted to,
## not filled: a 110-tall box puts a mouse of about 110x70 in a bar
## that is 100 tall.
const MOUSE_SIZE := Vector2i(140, 110)
const HIT_SPARKLE_SIZE := Vector2i(180, 180)

## The bar and the zone are drawn in code (not painted into a picture), so
## their size and colours are easy to tune here.
const BAR_MARGIN := 80.0            ## Space between the bar and the screen edges.
const BAR_HEIGHT := 100.0
const BAR_FILL := Color(1.0, 1.0, 1.0, 0.85)
const BAR_EDGE := Color(0.3, 0.35, 0.6)
const BAR_EDGE_WIDTH := 4
const ZONE_FILL := Color(1.0, 0.85, 0.3, 0.2)   ## Faint glow between the lines.
const ZONE_LINE := Color(0.3, 0.35, 0.6)
const ZONE_LINE_WIDTH := 4.0
const ZONE_LINE_OVERHANG := 30.0    ## How far the lines stick out of the bar.

## Cats used when this scene runs on its own (F6).
const TEST_PAIR := ["res://assets/cats/mochi.tres", "res://assets/cats/biscuit.tres"]

@onready var _mouse: TextureRect = $Mouse
@onready var _zone_sparkle: TextureRect = $ZoneSparkle
@onready var _hit_sparkle: TextureRect = $HitSparkle
@onready var _try_label: Label = $Info/TryLabel
@onready var _time_label: Label = $Info/TimeLabel
@onready var _feedback: Label = $Feedback
@onready var _info: VBoxContainer = $Info
@onready var _intro: Control = $Intro
@onready var _start: Button = $Intro/Box/StartButton
@onready var _try_timer: Timer = $TryTimer
@onready var _pause_timer: Timer = $PauseTimer

var _pair: Array = []
var _try_number: int = 0            ## Which try is on, 1 to TRIES. 0 = not started.
var _running: bool = false          ## True while the mouse is running and a click counts.
var _in_intro: bool = false         ## True while the intro is on show (before Start).
var _speed: float = START_SPEED
var _direction: float = 1.0         ## 1 = running right, -1 = running left.
var _mouse_x: float = 0.0           ## Where the CENTRE of the mouse is.
var _dizzy: bool = false            ## Dizzy mouse is waiting or active.
var _bar := Rect2()                 ## The bar, worked out in _layout().
var _zone := Rect2()                ## The target zone, worked out in _layout().
## Where the zone is along the bar: 0 = as far left as allowed, 1 = as far
## right. Kept as a fraction so the zone stays put if the screen is resized.
var _zone_spot: float = 0.5
var _lane_y: float = 0.0
var _standalone: bool = false       ## True when run on its own with F6.


func _ready() -> void:
	# Pictures come through Art.tex(), which shows a magenta square while a
	# file has not been delivered yet.
	_mouse.texture = Art.tex(MOUSE_PATH, MOUSE_SIZE)
	_hit_sparkle.texture = Art.tex(HIT_SPARKLE_PATH, HIT_SPARKLE_SIZE)
	_zone_sparkle.texture = Art.tex(ZONE_SPARKLE_PATH, Vector2i(int(ZONE_WIDTH), int(ZONE_HEIGHT)))
	_mouse.size = Vector2(MOUSE_SIZE)
	_hit_sparkle.size = Vector2(HIT_SPARKLE_SIZE)
	_hit_sparkle.visible = false
	_feedback.visible = false

	_try_timer.wait_time = SECONDS_PER_TRY
	_pause_timer.wait_time = PAUSE_SECONDS
	_try_timer.timeout.connect(_on_try_timer_timeout)
	_pause_timer.timeout.connect(_on_pause_timer_timeout)
	_start.pressed.connect(_on_start)

	# Place everything now, and again if the screen size ever changes.
	resized.connect(_layout)
	_layout()

	# Run on its own with F6: there is no date screen to start us, so start
	# ourselves with a test pair and print the signals instead.
	if get_tree().current_scene == self:
		_standalone = true
		scored.connect(func(cat_index: int, delta: float) -> void:
			print("scored(%d, %+.2f)" % [cat_index, delta]))
		finished.connect(func() -> void: print("finished()"))
		var test_pair: Array = []
		for path in TEST_PAIR:
			test_pair.append(load(path))
		begin(test_pair)


## Starts the minigame. Called by the date screen. Like the cafe and the
## restaurant, it opens on the intro (name, what to do, Start); the first
## try starts when the player presses Start.
func begin(pair: Array) -> void:
	_pair = pair
	_try_number = 0
	_show_intro(true)


## Shows the intro and hides the game (bar, lines, mouse, "Try 1 of 5"),
## or the other way round.
func _show_intro(on: bool) -> void:
	_in_intro = on
	_intro.visible = on
	for part in [_info, _mouse, _zone_sparkle]:
		part.visible = not on
	queue_redraw()  # The bar and the lines are drawn in _draw().


func _on_start() -> void:
	_show_intro(false)
	_start_next_try()


## The Dizzy mouse perk: the mouse runs at half speed for one try. Used during
## a try, it slows that try straight away; used between tries, the next one.
## The perks issue (#24) adds the button and the count, and calls this.
func use_perk() -> void:
	if _dizzy:
		return  # Already slowed: using it twice would waste a perk.
	_dizzy = true
	if _running:
		_speed *= DIZZY_FACTOR


func _start_next_try() -> void:
	_try_number += 1
	_speed = START_SPEED + SPEED_STEP * (_try_number - 1)
	if _dizzy:
		_speed *= DIZZY_FACTOR

	# The zone jumps to a new, random place for this try and stays there.
	_zone_spot = randf()
	_layout()

	# Every try starts with the mouse at the left end of the bar, running right.
	_direction = 1.0
	_mouse_x = _left_limit()
	_mouse.texture = Art.tex(MOUSE_PATH, MOUSE_SIZE)
	_hit_sparkle.visible = false
	_feedback.visible = false

	_try_label.text = "Try %d of %d" % [_try_number, TRIES]
	_running = true
	_try_timer.start()
	_place_mouse()


## Runs every frame. While a try is on, moves the mouse and turns it around
## at the edges of the screen.
func _process(delta: float) -> void:
	if not _running:
		return

	# Distance = speed x time. delta is the time since the last frame, so the
	# mouse moves at the same speed on fast and slow computers.
	_mouse_x += _direction * _speed * delta
	if _mouse_x > _right_limit():
		_mouse_x = _right_limit()
		_direction = -1.0
	elif _mouse_x < _left_limit():
		_mouse_x = _left_limit()
		_direction = 1.0
	_place_mouse()

	# ceil: 9.2 seconds left shows as "10 s", so it never shows "0 s" early.
	_time_label.text = "%d s" % ceili(_try_timer.time_left)


## A click anywhere in the park ends the try.
func _gui_input(event: InputEvent) -> void:
	if not _running:
		return
	if event is InputEventMouseButton and event.pressed \
			and event.button_index == MOUSE_BUTTON_LEFT:
		accept_event()  # Nothing else should react to this click.
		var mouse_centre := Vector2(_mouse_x, _lane_y)
		if _zone.has_point(mouse_centre):
			_end_try("Hit!", HIT_DELTA)
		else:
			_end_try("Miss", MISS_DELTA)


## Test key for the Dizzy mouse perk. Only works when run on its own (F6),
## so it can never be used in the real game.
func _unhandled_input(event: InputEvent) -> void:
	if _standalone and event is InputEventKey and event.pressed \
			and not event.echo and event.keycode == KEY_D:
		print("Test: Dizzy mouse used")
		use_perk()


func _on_try_timer_timeout() -> void:
	if _running:
		_end_try("Too slow!", MISS_DELTA)


func _end_try(message: String, mood_delta: float) -> void:
	_running = false
	_try_timer.stop()
	scored.emit(-1, mood_delta)

	# The perk only lasts for the try it was used on.
	_dizzy = false

	_feedback.text = message
	_feedback.visible = true
	if mood_delta > 0.0:
		# A hit: show the caught mouse and a sparkle where it was caught.
		_mouse.texture = Art.tex(MOUSE_CAUGHT_PATH, MOUSE_SIZE)
		_hit_sparkle.position = Vector2(_mouse_x, _lane_y) - _hit_sparkle.size / 2.0
		_hit_sparkle.visible = true

	# Wait a moment so the player sees what happened, then go on.
	_pause_timer.start()


func _on_pause_timer_timeout() -> void:
	if _try_number >= TRIES:
		_feedback.text = "All done!"
		finished.emit()
	else:
		_start_next_try()


## Works out where the bar and the zone are from the size of the screen.
func _layout() -> void:
	_lane_y = size.y * LANE_HEIGHT_FRACTION
	_bar = Rect2(
		BAR_MARGIN, _lane_y - BAR_HEIGHT / 2.0,
		size.x - 2.0 * BAR_MARGIN, BAR_HEIGHT)

	# The zone's left edge can go from just after the free start of the bar
	# to as far right as still fits. lerpf picks the point _zone_spot of the
	# way between those two: 0 = first, 1 = last, 0.5 = halfway.
	var first_x := _bar.position.x + _bar.size.x * ZONE_FREE_START
	var last_x := _bar.end.x - ZONE_WIDTH
	var zone_x := lerpf(first_x, last_x, _zone_spot)
	_zone = Rect2(zone_x, _lane_y - ZONE_HEIGHT / 2.0, ZONE_WIDTH, ZONE_HEIGHT)
	_zone_sparkle.position = _zone.position
	_zone_sparkle.size = _zone.size
	_mouse_x = clampf(_mouse_x, _left_limit(), _right_limit())
	_place_mouse()
	queue_redraw()  # Draw the zone again in its new place.


## Draws the bar and the zone. Godot calls this when queue_redraw() asks for
## it. Everything here is drawn behind the mouse and the sparkles, because
## children are always drawn on top of their parent.
func _draw() -> void:
	if _in_intro:
		return  # Nothing to see behind the intro yet.

	# The bar: a box with fully rounded ends, like a pill.
	var bar_style := StyleBoxFlat.new()
	bar_style.bg_color = BAR_FILL
	bar_style.border_color = BAR_EDGE
	bar_style.set_border_width_all(BAR_EDGE_WIDTH)
	bar_style.set_corner_radius_all(int(BAR_HEIGHT / 2.0))
	draw_style_box(bar_style, _bar)

	# The zone: a faint glow, and a line across the bar on each side.
	var glow := Rect2(_zone.position.x, _bar.position.y, _zone.size.x, _bar.size.y)
	draw_rect(glow, ZONE_FILL, true)
	var top := _bar.position.y - ZONE_LINE_OVERHANG
	var bottom := _bar.end.y + ZONE_LINE_OVERHANG
	for x in [_zone.position.x, _zone.end.x]:
		draw_line(Vector2(x, top), Vector2(x, bottom), ZONE_LINE, ZONE_LINE_WIDTH)


## Moves the mouse picture to _mouse_x on the lane, facing where it runs.
func _place_mouse() -> void:
	_mouse.position = Vector2(_mouse_x, _lane_y) - _mouse.size / 2.0
	# Both mouse pictures are drawn facing LEFT (nose left, tail trailing
	# right), so the one that needs flipping is the one running RIGHT.
	_mouse.flip_h = _direction > 0.0


## The furthest left and right the mouse's centre can go, so the whole
## mouse stays inside the bar.
func _left_limit() -> float:
	return _bar.position.x + MOUSE_SIZE.x / 2.0


func _right_limit() -> float:
	return _bar.end.x - MOUSE_SIZE.x / 2.0
