extends Control
## The "How to play" pages, shown before the first visit to the studio and
## from the button on the title screen.
##
## Four pages, each one a handful of points rather than paragraphs: a
## picture, a short heading and one line. Nobody reads an instructions
## screen that looks like an essay, so every point here has to survive
## being skimmed.
##
## The pictures are the game's own icons, so a thing looks the same here as
## it will when the player meets it. Every number comes from GameState, so
## the pages cannot drift away from the rules the game plays by.

const LAST_BUTTON := "Start matchmaking"

const HEART := "res://assets/ui/heart.png"
const HEART_HALF := "res://assets/ui/heart_half.png"
const CAT := "res://assets/ui/icon_cat.png"
const MATCH := "res://assets/ui/match_full.png"
const TIMER := "res://assets/ui/icon_timer.png"
const TREAT := "res://assets/ui/treat.png"
const ADD_CAT := "res://assets/ui/icon_add_cat.png"
const PERK := "res://assets/ui/perk_gentle_hint.png"

const ICON_SIZE := Vector2i(128, 128)
const ICON_SHOWN := Vector2(64, 64)

## Filled in _ready(), because the numbers come from GameState.
var _pages: Array[Dictionary] = []
var _page: int = 0

@onready var _title: Label = $Panel/Margin/Rows/Title
@onready var _points: VBoxContainer = $Panel/Margin/Rows/Points
@onready var _counter: Label = $Panel/Margin/Rows/Buttons/Counter
@onready var _back: Button = $Panel/Margin/Rows/Buttons/Back
@onready var _next: Button = $Panel/Margin/Rows/Buttons/Next


func _ready() -> void:
	_build_pages()
	_back.pressed.connect(_on_back)
	_next.pressed.connect(_on_next)
	# Opening the pages at all counts as having seen them, however the
	# player got here, so Play goes straight to the studio next time.
	GameState.seen_how_to_play = true
	_show_page()


## Called by the Router. There is nothing to set up, but the method has to
## exist for screens that are opened with data.
func setup(_data: Dictionary = {}) -> void:
	pass


func _build_pages() -> void:
	_pages = [
		{
			"title": "Your final assignment",
			"points": [
				[HEART, "Make %d couples" % GameState.COUPLES_TO_WIN,
					"Do that and you graduate from matchmaking school."],
				[CAT, "The studio is yours",
					"A room full of cats, and nobody to tell you who belongs with who."],
			],
		},
		{
			"title": "Picking a pair",
			"points": [
				[CAT, "Every cat sits on three lines",
					"Lazy or Energetic.   Shy or Chatty.   Tidy or Messy."],
				[MATCH, "Check before you commit",
					"The match check shows you where they agree and where they clash."],
			],
		},
		{
			"title": "The dates",
			"points": [
				[TIMER, "%d dates for each pair" % GameState.DATES_PER_PAIR,
					"Cafe, park, then the seafood restaurant. Each one is a small game."],
				[HEART, "Mood becomes a score",
					"Out of 5 at the end of a date. %d or more is a Great date." % GameState.GREAT_POINTS],
				[HEART_HALF, "Willingness",
					"How ready a cat is to forgive a bad first date. Over %d%% and the pair carries on." % GameState.RESCUE_WILLINGNESS_PERCENT],
			],
		},
		{
			"title": "Treats",
			"points": [
				[TREAT, "The only thing you collect",
					"%d treats per point, so a perfect date pays %d. No levels, no XP." % [
						GameState.TREATS_PER_POINT, GameState.TREATS_PER_POINT * 5]],
				[ADD_CAT, "New cats cost %d" % GameState.CAT_PRICE,
					"The studio holds %d at a time." % GameState.MAX_CATS],
				[PERK, "Perks cost %d to %d" % [_cheapest_perk(), _dearest_perk()],
					"Each one helps in one place: the cafe, the park, the restaurant, or a shaky second date."],
			],
		},
	]


func _cheapest_perk() -> int:
	var prices: Array = GameState.PERK_PRICES.values()
	prices.sort()
	return prices[0]


func _dearest_perk() -> int:
	var prices: Array = GameState.PERK_PRICES.values()
	prices.sort()
	return prices[-1]


func _show_page() -> void:
	var page: Dictionary = _pages[_page]
	_title.text = page["title"]

	for row in _points.get_children():
		_points.remove_child(row)
		row.queue_free()
	for point in page["points"]:
		_points.add_child(_make_point(point[0], point[1], point[2]))

	_counter.text = "%d of %d" % [_page + 1, _pages.size()]
	# On the first page there is no page to go back to, so Back leaves
	# instead - a dead button just looks broken.
	_back.text = "Back to menu" if _page == 0 else "Back"
	_next.text = LAST_BUTTON if _page == _pages.size() - 1 else "Next"


## One point: a picture on the left, a heading and a single line beside it.
func _make_point(icon_path: String, heading: String, line: String) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 20)

	var icon := TextureRect.new()
	icon.texture = Art.tex(icon_path, ICON_SIZE)
	icon.custom_minimum_size = ICON_SHOWN
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(icon)

	var words := VBoxContainer.new()
	words.add_theme_constant_override("separation", 2)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.size_flags_vertical = Control.SIZE_SHRINK_CENTER

	var heading_label := Label.new()
	heading_label.text = heading
	heading_label.add_theme_font_size_override("font_size", 26)
	heading_label.add_theme_color_override("font_color", Color(0.35, 0.2, 0.3))
	words.add_child(heading_label)

	var line_label := Label.new()
	line_label.text = line
	# "Body" is the theme's plain reading font: the display font is lovely
	# for a heading and hard work for a whole sentence.
	line_label.theme_type_variation = &"Body"
	line_label.add_theme_font_size_override("font_size", 19)
	line_label.add_theme_color_override("font_color", Color(0.4, 0.27, 0.37))
	line_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	words.add_child(line_label)

	row.add_child(words)
	return row


func _on_back() -> void:
	if _page > 0:
		_page -= 1
		_show_page()
	else:
		Router.go_to("title")


func _on_next() -> void:
	if _page < _pages.size() - 1:
		_page += 1
		_show_page()
	else:
		Router.go_to("hub")
