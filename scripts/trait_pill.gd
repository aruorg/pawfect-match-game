extends PanelContainer
## A small rounded label for one trait, like "Shy".
##
## Used by the profile panel (cat_card) and later by the match check. The
## rounded look comes from the StyleBox in trait_pill.tscn.

@onready var _label: Label = $Label


## Shows one trait. Call after the pill has been added with add_child().
func setup(trait_name: StringName) -> void:
	_label.text = String(trait_name)
