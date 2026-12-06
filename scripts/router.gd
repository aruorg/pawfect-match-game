extends Node
## Swaps the one screen that is on show.
##
## Registered as the autoload "Router". Main hands it the ScreenHost node on
## startup, and from then on any screen can move the game along without
## knowing anything about its parent:
##
##     Router.go_to("match", {"pair": [a, b]})
##
## The new screen gets setup(data) after it enters the tree, so its @onready
## nodes already exist by then. A screen without a setup() method is fine.

signal screen_changed(screen: String)

const SCREENS := {
	"title": "res://scenes/title.tscn",
	"help": "res://scenes/how_to_play.tscn",
	"hub": "res://scenes/studio.tscn",
	"match": "res://scenes/match_check.tscn",
	"date": "res://scenes/date.tscn",
	"result": "res://scenes/result.tscn",
	"couple": "res://scenes/couple.tscn",
	"ending": "res://scenes/ending.tscn",
}

## Set by Main in _ready(). Every screen becomes a child of this node.
var host: Node = null

## Which screen is on show, as a key of SCREENS. Empty before the first one.
var current: String = ""


func go_to(screen: String, data: Dictionary = {}) -> void:
	if host == null:
		push_error("Router: no host yet. Main must set Router.host before calling go_to().")
		return
	if not SCREENS.has(screen):
		push_error("Router: there is no screen named '%s'." % screen)
		return

	for child in host.get_children():
		host.remove_child(child)
		child.queue_free()

	var packed: PackedScene = load(SCREENS[screen])
	if packed == null:
		push_error("Router: could not load %s" % SCREENS[screen])
		return

	var node := packed.instantiate()
	host.add_child(node)
	if node.has_method("setup"):
		node.setup(data)

	current = screen
	screen_changed.emit(screen)
