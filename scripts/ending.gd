extends Control
## Stub ending page, reached after the third couple.

@onready var _info: Label = $Panel/Info
@onready var _again: Button = $Panel/Buttons/Again


func _ready() -> void:
	_again.pressed.connect(_on_again)
	var couples := GameState.couples_made
	var dates := GameState.dates_played
	_info.text = "%d %s made over %d %s." % [
		couples, "couple" if couples == 1 else "couples",
		dates, "date" if dates == 1 else "dates",
	]


func _on_again() -> void:
	GameState.reset()
	Router.go_to("title")
