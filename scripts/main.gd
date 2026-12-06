extends Control
## The one scene Godot loads at startup.
##
## It owns the ScreenHost that every screen lives inside, and the treats
## counter that stays on top of all of them. Everything else is a screen,
## swapped in and out by the Router autoload.


@onready var _host: Control = $ScreenHost
@onready var _treats: Label = $Hud/Treats
@onready var _menu: Button = $Hud/MenuButton


func _ready() -> void:
	Router.host = _host
	_refresh_treats()
	_menu.pressed.connect(_on_menu)
	Router.screen_changed.connect(_on_screen_changed)
	Router.go_to("title")


func _on_screen_changed(screen: String) -> void:
	_refresh_treats()
	# The counter is hidden where treats mean nothing: the title screen has
	# none yet, and the help pages and the ending are not places to spend
	# them. It is a solid pill now, so on those screens it would just sit
	# on top of the card behind it.
	_treats.visible = screen not in ["title", "help", "ending"]
	# Menu is hidden where it would be pointless or confusing: the title
	# IS the menu, and the help pages and the ending have their own way
	# out already.
	_menu.visible = screen not in ["title", "help", "ending"]


## Back to the title from anywhere. Walking out in the middle of a date
## abandons it: the pair is dropped rather than scored, so nobody gains or
## loses mood for a date that never finished.
func _on_menu() -> void:
	GameState.clear_pair()
	Router.go_to("title")


func _process(_delta: float) -> void:
	# Cheap, and it keeps the counter honest while a screen spends treats.
	_refresh_treats()


func _refresh_treats() -> void:
	_treats.text = "Treats: %d" % GameState.treats
