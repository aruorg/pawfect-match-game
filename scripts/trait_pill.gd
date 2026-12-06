extends PanelContainer
## A small rounded label for one trait, like "Shy".
##
## Used by the profile panel (cat_card) and the match check. There is no
## picture for a trait, so the pill has to carry the look on its own: each
## of the three axes gets its own colour, so three pills in a row read as
## three different things at a glance.
##
## The look is built in code rather than in trait_pill.tscn because one
## scene has to cover six traits, and a StyleBox in a scene file can only
## hold one set of colours.

## Background, border and text colour for every trait, grouped by axis:
## energy is peach, social is periwinkle, habits are mint.
const COLORS := {
	&"Lazy":      [Color(1.00, 0.89, 0.80), Color(0.80, 0.45, 0.25), Color(0.52, 0.26, 0.12)],
	&"Energetic": [Color(1.00, 0.89, 0.80), Color(0.80, 0.45, 0.25), Color(0.52, 0.26, 0.12)],
	&"Shy":       [Color(0.86, 0.89, 0.99), Color(0.40, 0.47, 0.76), Color(0.22, 0.27, 0.52)],
	&"Chatty":    [Color(0.86, 0.89, 0.99), Color(0.40, 0.47, 0.76), Color(0.22, 0.27, 0.52)],
	&"Tidy":      [Color(0.84, 0.94, 0.87), Color(0.33, 0.62, 0.45), Color(0.15, 0.40, 0.26)],
	&"Messy":     [Color(0.84, 0.94, 0.87), Color(0.33, 0.62, 0.45), Color(0.15, 0.40, 0.26)],
}
## For anything that is not one of the six traits above.
const FALLBACK := [Color(0.93, 0.90, 0.98), Color(0.55, 0.48, 0.74), Color(0.23, 0.20, 0.42)]

@onready var _label: Label = $Label


## Shows one trait. Call after the pill has been added with add_child().
func setup(trait_name: StringName) -> void:
	_label.text = String(trait_name)

	var colors: Array = COLORS.get(trait_name, FALLBACK)
	var style := StyleBoxFlat.new()
	style.bg_color = colors[0]
	style.border_color = colors[1]
	style.set_border_width_all(2)
	style.set_corner_radius_all(14)
	# Kept tight on purpose: the profile card is only 320 wide, and three
	# long traits ("Energetic Chatty Messy") have to sit in a row inside it
	# without pushing the card off the side of the screen.
	style.content_margin_left = 12.0
	style.content_margin_right = 12.0
	style.content_margin_top = 4.0
	style.content_margin_bottom = 4.0
	# A soft shadow in the border colour lifts the pill off the panel.
	style.shadow_color = Color(colors[1].r, colors[1].g, colors[1].b, 0.22)
	style.shadow_size = 3
	style.shadow_offset = Vector2(0, 2)

	add_theme_stylebox_override("panel", style)
	_label.add_theme_color_override("font_color", colors[2])
