extends Control
## The ending, reached after the last couple: the player qualifies.
##
## The numbers come from GameState, so the write-up matches the run that
## actually happened rather than a fixed script.

@onready var _title: Label = $Panel/Title
@onready var _info: Label = $Panel/Info
@onready var _again: Button = $Panel/Buttons/Again


func _ready() -> void:
	_again.pressed.connect(_on_again)

	var couples := GameState.couples_made
	var dates := GameState.dates_played
	_title.text = "You are a qualified matchmaker"
	_info.text = (
		"%d %s moved in together, and it took you %d %s to get them there.\n\n"
		+ "The school has seen enough. Your name goes on the certificate, the "
		+ "studio stays yours, and somewhere out there %s cats are arguing "
		+ "about whose turn it is to feed the fish.\n\n"
		+ "Thank you for playing."
	) % [
		couples, "couple" if couples == 1 else "couples",
		dates, "date" if dates == 1 else "dates",
		couples * 2,
	]


func _on_again() -> void:
	GameState.reset()
	Router.go_to("title")
