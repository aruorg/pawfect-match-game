extends Control
## Stub couple page. Issue #20 decides when this is reached.

@onready var _title: Label = $Panel/Title
@onready var _back: Button = $Panel/Buttons/Back


func _ready() -> void:
	_back.pressed.connect(_on_back)
	if GameState.pair.size() == 2:
		_title.text = "%s and %s became a couple" % [
			GameState.pair[0].display_name, GameState.pair[1].display_name,
		]


func _on_back() -> void:
	GameState.end_pair_as_couple()
	if GameState.has_won():
		Router.go_to("ending")
	else:
		Router.go_to("hub")
