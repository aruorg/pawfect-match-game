extends Button
## One row in the hub's cat list: a boxed portrait, the name and a status.
##
## The whole row is a button. The row does not decide anything itself: when
## it is clicked it sends "row_pressed" with its cat, and the hub decides
## what happens (it shows that cat big, with its profile).

signal row_pressed(cat: CatData)

## Status texts are set by the hub through set_status().
const RESTING_TINT := Color(1, 1, 1, 0.45)   ## Greyed out while on cooldown.
const NORMAL_TINT := Color(1, 1, 1, 1)

var cat: CatData

## The face picture, in a small box with a rounded pink border (a
## StyleBoxFlat in cat_row.tscn). The box has about the same shape as the
## portrait art (560 x 440), so nothing important is cut off.
@onready var _portrait: TextureRect = $Content/Frame/Portrait
@onready var _name: Label = $Content/Texts/NameLine/Name
## The heart picture (assets/ui/heart.png) next to a picked cat's name. A
## picture, not the ♥ symbol: the game's fonts don't have ♥, so the web
## version would show an empty box.
@onready var _heart: TextureRect = $Content/Texts/NameLine/Heart
@onready var _lock: Control = $Content/Texts/NameLine/Lock
@onready var _status: Label = $Content/Texts/Status
@onready var _line: ColorRect = $Line


func _ready() -> void:
	pressed.connect(func() -> void: row_pressed.emit(cat))


## Fills the row with one cat. Call after add_child().
func setup(new_cat: CatData) -> void:
	cat = new_cat
	_portrait.texture = cat.get_portrait()
	_name.text = cat.display_name


## Updates the status line and the look of the row.
## [param shown]: this is the cat on show in the middle of the hub.
## [param resting]: the cat is on cooldown, so the row is greyed out.
## [param picked]: the cat is picked for the pair, so it gets a heart.
func set_status(text: String, shown: bool, resting: bool, picked: bool) -> void:
	_status.text = text
	_heart.visible = picked
	# button_pressed draws the row in its "pressed" style (a light pink
	# background), which marks the cat that is on show.
	button_pressed = shown
	modulate = RESTING_TINT if resting else NORMAL_TINT


## Shows a padlock next to the name (where the heart goes) for a cat that is
## still for sale.
func set_locked(locked: bool) -> void:
	_lock.visible = locked


## Shows or hides the pink line under the row. The hub hides it on the last
## row, so lines only sit BETWEEN rows.
func show_line(visible_now: bool) -> void:
	_line.visible = visible_now
