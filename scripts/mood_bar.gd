extends PanelContainer
## One cat's mood during a date: the name, a bar and the percent.
##
## The bar never works anything out. The date screen owns the mood (it lives
## in GameState.mood) and calls set_mood() whenever it changes, so the mood
## rules stay in one place.

## The bar changes colour so a cat in trouble is easy to spot at a glance.
const LOW := Color(0.93, 0.42, 0.42)        ## Under 40%.
const MID := Color(0.97, 0.76, 0.35)        ## 40% to 69%.
const HIGH := Color(0.55, 0.82, 0.5)        ## 70% and up: happy to go again.
const LOW_UNTIL := 40
const MID_UNTIL := 70

@onready var _name_label: Label = $Rows/Top/NameLabel
@onready var _percent: Label = $Rows/Top/Percent
@onready var _bar: ProgressBar = $Rows/Bar


## Call once, when the date starts.
func setup(cat: CatData) -> void:
	_name_label.text = cat.display_name if cat != null else "Cat"


## [param value] is on the same 0-to-1 scale as GameState.mood.
func set_mood(value: float) -> void:
	var percent := roundi(clampf(value, 0.0, 1.0) * 100.0)
	_bar.value = percent
	_percent.text = "%d%%" % percent

	var fill := StyleBoxFlat.new()
	if percent < LOW_UNTIL:
		fill.bg_color = LOW
	elif percent < MID_UNTIL:
		fill.bg_color = MID
	else:
		fill.bg_color = HIGH
	fill.set_corner_radius_all(10)
	_bar.add_theme_stylebox_override("fill", fill)
