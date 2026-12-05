extends Control
## Stub date screen. Issue #17 gives it the two cats, mood bars and the Talk
## phase, and hosts a real minigame. Until then the two buttons stand in for
## playing one well or badly.

const PLACES := ["Cafe", "Park", "Seafood restaurant"]

@onready var _title: Label = $Panel/Title
@onready var _info: Label = $Panel/Info
@onready var _good: Button = $Panel/Buttons/Good
@onready var _bad: Button = $Panel/Buttons/Bad


func _ready() -> void:
	_good.pressed.connect(_finish.bind(0.9))
	_bad.pressed.connect(_finish.bind(0.25))

	GameState.start_date()
	var place: String = PLACES[clampi(GameState.date_index, 0, PLACES.size() - 1)]
	_title.text = "Date %d - %s" % [GameState.date_index + 1, place]

	if GameState.pair.size() == 2:
		_info.text = "%s and %s, both starting at 50%% mood." % [
			GameState.pair[0].display_name, GameState.pair[1].display_name,
		]


func _finish(final_mood: float) -> void:
	GameState.mood[0] = final_mood
	GameState.mood[1] = final_mood
	Router.go_to("result")
