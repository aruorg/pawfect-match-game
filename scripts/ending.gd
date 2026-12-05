extends Control
## Stub ending page, reached after the third couple.

@onready var _info: Label = $Panel/Info
@onready var _again: Button = $Panel/Buttons/Again


func _ready() -> void:
	_again.pressed.connect(_on_again)
	_info.text = "%d couples made over %d dates." % [
		GameState.couples_made, GameState.dates_played,
	]


func _on_again() -> void:
	GameState.reset()
	Router.go_to("title")
