extends Control
## The one scene Godot loads at startup.
##
## It owns the ScreenHost that every screen lives inside, and the treats
## counter that stays on top of all of them. Everything else is a screen,
## swapped in and out by the Router autoload.


@onready var _host: Control = $ScreenHost
@onready var _treats: Label = $Hud/Treats


func _ready() -> void:
	Router.host = _host
	_refresh_treats()
	Router.screen_changed.connect(_on_screen_changed)
	Router.go_to("title")


func _on_screen_changed(screen: String) -> void:
	_refresh_treats()
	# The title screen has no treats to show yet, so the counter is hidden
	# there.
	_treats.visible = screen != "title"


func _process(_delta: float) -> void:
	# Cheap, and it keeps the counter honest while a screen spends treats.
	_refresh_treats()


func _refresh_treats() -> void:
	_treats.text = "Treats: %d" % GameState.treats
