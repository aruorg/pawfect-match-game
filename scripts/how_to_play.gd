extends Control
## The "How to play" pages, shown before the first visit to the studio and
## from the button on the title screen.
##
## Three short pages rather than one long wall of text: the player can read
## one, press Next, and be matchmaking inside a minute. The text is kept
## here, not in the scene, so the wording is in one place and the scene is
## just a frame to pour it into.
##
## Every number quoted below comes from GameState, so the pages cannot drift
## away from the rules the game actually plays by.

const LAST_BUTTON := "Start matchmaking"

## Filled in _ready(), because the numbers come from GameState.
var _pages: Array[Dictionary] = []
var _page: int = 0

@onready var _title: Label = $Panel/Margin/Rows/Title
@onready var _body: RichTextLabel = $Panel/Margin/Rows/Body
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
			"title": "You are training to be a matchmaker",
			"body": "You are a student at the cat matchmaking school, and this is your final assignment.

The school has handed you a studio full of cats and one instruction: see [b]%d of them paired off[/b] before you can call yourself qualified. Get three couples moving in together and you graduate.

Nobody is going to tell you which cats belong together. That is the exam." % GameState.COUPLES_TO_WIN,
		},
		{
			"title": "Reading a cat",
			"body": "Pick two cats from the studio and send them out together.

Every cat sits on one side of three lines: [b]Lazy or Energetic[/b], [b]Shy or Chatty[/b], [b]Tidy or Messy[/b]. Any two cats agree on some of them and clash on the rest.

Before you commit, the match check lays out exactly where they agree and where they clash. Agreeing makes the dates easier. Clashing does not stop you - it just means you have more work to do.",
		},
		{
			"title": "Three dates, one mood",
			"body": "A pair gets up to [b]%d dates[/b]: the cafe, the park, then the seafood restaurant. Each one is a small game, and playing it well lifts both cats' mood.

When a date ends, their average mood becomes a rating out of 5. [b]%d or more is a Great date.[/b] A Great date at the restaurant is the one that makes them a couple.

[b]Willingness[/b] is how ready a cat is to give a shaky start another go. If the first date goes badly but the pair averages more than [b]%d%%[/b] willingness, they forgive it and carry on anyway." % [
				GameState.DATES_PER_PAIR, GameState.GREAT_POINTS,
				GameState.RESCUE_WILLINGNESS_PERCENT,
			],
		},
		{
			"title": "Treats are the only currency",
			"body": "There are no levels, no XP and no score. A date pays [b]%d treats for every point[/b] it scored, so a perfect date is %d treats.

Spend them back at the studio:
  [b]A new cat[/b] costs %d treats. You can keep %d cats at once.
  [b]Perks[/b] cost %d to %d treats. Each one helps in one place: a gentle hint at the cafe, a dizzy mouse at the park, a second glance at the restaurant, and sweet talk to rescue a shaky second date.

If a pair runs out of chances, both cats rest for %d minutes before they can date again." % [
				GameState.TREATS_PER_POINT, GameState.TREATS_PER_POINT * 5,
				GameState.CAT_PRICE, GameState.MAX_CATS,
				_cheapest_perk(), _dearest_perk(),
				roundi(GameState.COOLDOWN_SECONDS / 60.0),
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
	_body.text = page["body"]
	_counter.text = "%d of %d" % [_page + 1, _pages.size()]
	_back.disabled = _page == 0
	_next.text = LAST_BUTTON if _page == _pages.size() - 1 else "Next"


func _on_back() -> void:
	if _page > 0:
		_page -= 1
		_show_page()


func _on_next() -> void:
	if _page < _pages.size() - 1:
		_page += 1
		_show_page()
	else:
		Router.go_to("hub")
