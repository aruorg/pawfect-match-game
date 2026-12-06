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

## The cat this card is showing.
var cat: CatData

@onready var _portrait: TextureRect = $Margin/Rows/Portrait
@onready var _name: Label = $Margin/Rows/NameLabel
@onready var _personality: Label = $Margin/Rows/PersonalityLabel
@onready var _traits: HBoxContainer = $Margin/Rows/Traits
@onready var _likes: Label = $Margin/Rows/LikesLabel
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

	# join() glues the list into one text: "fish, quiet places".
	var likes: PackedStringArray = []
	for like in cat.likes:
		likes.append(String(like))
	_likes.text = "Likes: " + ", ".join(likes)

	# Willingness is stored as 0.0 to 1.0; people read it as a percentage.
	var percent := roundi(cat.willingness * 100.0)
	_willingness_label.text = "Willingness %d%%" % percent
	_willingness_bar.value = percent
	# Spelled out on the card, because a bare percentage tells a first-time
	# player nothing about what it is for.
	_willingness_note.text = (
		"How ready %s is to forgive a bad first date. Over %d%% average and the pair carries on anyway."
		% [cat.display_name, GameState.RESCUE_WILLINGNESS_PERCENT]
	)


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
