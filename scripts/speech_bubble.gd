extends PanelContainer
## One line of talk, in a rounded bubble.
##
## Used by the date screen's talk phase. The artist's speech_bubble.png can
## replace the rounded box later; nothing else has to change.

@onready var _text: Label = $Margin/Text


## Shows [param line] and makes the bubble visible.
func say(line: String) -> void:
	_text.text = line
	visible = true
