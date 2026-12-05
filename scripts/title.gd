extends Control
## Stub title screen. Issue #18 gives it the logo and the audio button.

@onready var _play: Button = $Panel/Buttons/Play


func _ready() -> void:
	_play.pressed.connect(_on_play)


func _on_play() -> void:
	Router.go_to("hub")
