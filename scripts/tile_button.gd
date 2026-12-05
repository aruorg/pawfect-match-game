extends Button
## One answer tile: a dish in the restaurant, a like in the cafe.
##
## For now it shows text. When the icons arrive, setup() can be given a
## picture too, and it shows above the text.
##
## The tile does not decide anything itself. When it is clicked it sends
## "tile_pressed" with its id, and the minigame decides whether it becomes
## selected (set_selected). That way the minigame is in charge of rules like
## "pick exactly 2".

signal tile_pressed(id: String)

## What this tile stands for, e.g. "Fish". Sent with tile_pressed.
var id: String = ""


func _ready() -> void:
	# toggle_mode lets the tile stay drawn as "pressed" (selected). The
	# minigame sets that itself, so undo Godot's own flip on every click.
	pressed.connect(func() -> void:
		set_pressed_no_signal(not button_pressed)
		tile_pressed.emit(id))


## Shows one thing on the tile. [param picture] is optional, for later.
func setup(new_id: String, label: String, picture: Texture2D = null) -> void:
	id = new_id
	text = label
	icon = picture


## Draws the tile as selected (pink) or not, without sending any signal.
func set_selected(selected: bool) -> void:
	set_pressed_no_signal(selected)


## Colours the tile to show an answer, e.g. green for right, red for wrong.
## It copies the tile's normal look and only changes the colour, so the
## shape and border stay the same. clear_result() takes it off again.
func show_result(color: Color) -> void:
	var style := get_theme_stylebox("normal").duplicate()
	if style is StyleBoxFlat:
		style.bg_color = color
	for state in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
		add_theme_stylebox_override(state, style)


func clear_result() -> void:
	for state in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
		remove_theme_stylebox_override(state)
