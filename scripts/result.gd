extends Control
## Stub result screen. The rating is already the real one; issue #20 adds the
## gates that decide whether the pair goes on to another date.

@onready var _title: Label = $Panel/Title
@onready var _info: Label = $Panel/Info
@onready var _hub: Button = $Panel/Buttons/Hub
@onready var _couple: Button = $Panel/Buttons/Couple
@onready var _ending: Button = $Panel/Buttons/Ending


func _ready() -> void:
	_hub.pressed.connect(_on_hub)
	_couple.pressed.connect(_on_couple)
	_ending.pressed.connect(_on_ending)

	var points := GameState.points_for()
	var earned := GameState.treats_for(points)
	GameState.treats += earned
	GameState.dates_played += 1

	_title.text = "Great" if GameState.is_great(points) else "Failed"
	_info.text = "%d of 5 points, %d treats earned." % [points, earned]


func _on_hub() -> void:
	GameState.end_pair_unhappily()
	Router.go_to("hub")


func _on_couple() -> void:
	Router.go_to("couple")


func _on_ending() -> void:
	Router.go_to("ending")
