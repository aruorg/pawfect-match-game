extends PanelContainer
## The profile panel for one cat: name, age, personality, trait pills, likes,
## willingness and a Select button.
##
## The hub shows it next to the big cat. The match check can reuse it with
## show_as_profile(), which hides the Select button and shows the portrait.
##
## The card does not decide anything itself. When its button is pressed it
## sends "select_pressed", and the screen that owns the card decides what
## happens.

## Sent when the Select button is pressed. Carries this card's cat.
signal select_pressed(cat: CatData)

const TRAIT_PILL := preload("res://scenes/trait_pill.tscn")

## Same picture and naming as the cafe tiles, so a like looks the same
## wherever the player meets it. A space in the id is an underscore in the
## file name: "quiet places" -> like_quiet_places.png.
const LIKE_ICON_PATH := "res://assets/tiles/like_%s.png"
const LIKE_ICON_SIZE := Vector2i(96, 96)
## Two of these sit side by side in a 320-wide card, so the box is small -
## but the artwork has transparent padding inside its square, so the glyph
## itself comes out noticeably smaller than the box.
const LIKE_ICON_SHOWN := Vector2(40, 40)

## The cat this card is showing.
var cat: CatData

@onready var _portrait: TextureRect = $Margin/Rows/Portrait
@onready var _name: Label = $Margin/Rows/NameLabel
@onready var _personality: Label = $Margin/Rows/PersonalityLabel
@onready var _traits: HBoxContainer = $Margin/Rows/Traits
@onready var _likes: HBoxContainer = $Margin/Rows/Likes
@onready var _willingness_label: Label = $Margin/Rows/WillingnessLabel
@onready var _willingness_bar: ProgressBar = $Margin/Rows/WillingnessBar
@onready var _willingness_note: Label = $Margin/Rows/WillingnessNote
@onready var _select: Button = $Margin/Rows/SelectButton


func _ready() -> void:
	_select.pressed.connect(func() -> void: select_pressed.emit(cat))


## Fills the card with one cat. Call after the card has been added to a
## screen with add_child().
func setup(new_cat: CatData) -> void:
	cat = new_cat
	_portrait.texture = cat.get_portrait()
	_name.text = "%s, age %d" % [cat.display_name, cat.age]
	_personality.text = cat.personality

	# One pill per trait. Take the old cat's pills out first (remove_child
	# right away, so they do not show for one more frame), then free them.
	for pill in _traits.get_children():
		_traits.remove_child(pill)
		pill.queue_free()
	for trait_name in cat.traits:
		var pill := TRAIT_PILL.instantiate()
		_traits.add_child(pill)
		pill.setup(trait_name)

	# One picture per like, built here rather than in the scene because a
	# cat can carry any number of them.
	for item in _likes.get_children():
		_likes.remove_child(item)
		item.queue_free()
	for like in cat.likes:
		_likes.add_child(_make_like(String(like)))

	# Willingness is stored as 0.0 to 1.0; people read it as a percentage.
	var percent := roundi(cat.willingness * 100.0)
	_willingness_label.text = "Willingness %d%%" % percent
	_willingness_bar.value = percent
	# Spelled out on the card, because a bare percentage tells a first-time
	# player nothing about what it is for.
	# Just what the number is. What it does for a particular pair is the
	# match check's job to say, and it already does - saying it on both
	# cards as well read as the same sentence three times over.
	_willingness_note.text = "How ready %s is to forgive a bad first date." % cat.display_name


## One like: its picture with the name beside it.
func _make_like(like: String) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL

	var icon := TextureRect.new()
	icon.texture = Art.tex(LIKE_ICON_PATH % like.replace(" ", "_"), LIKE_ICON_SIZE)
	icon.custom_minimum_size = LIKE_ICON_SHOWN
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	row.add_child(icon)

	var label := Label.new()
	# "quiet places" -> "Quiet places", the same wording as the cafe tiles.
	label.text = like.left(1).to_upper() + like.substr(1)
	label.add_theme_font_size_override("font_size", 14)
	label.add_theme_color_override("font_color", Color(0.29, 0.16, 0.26))
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(label)
	return row


## Shows or hides the round portrait at the top. The hub hides it, because
## the big picture of the cat is already right next to the card.
func show_portrait(visible_now: bool) -> void:
	_portrait.visible = visible_now


## Sets the Select button's text, and whether it can be pressed.
func set_select_button(text: String, enabled: bool) -> void:
	_select.text = text
	_select.disabled = not enabled


## Turns the card into a "just looking" card for screens where the cat is
## already picked: no Select button, portrait shown.
func show_as_profile() -> void:
	_select.hide()
	show_portrait(true)
