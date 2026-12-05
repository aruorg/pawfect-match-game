extends Control
## Stub hub. Issue #19 turns this into the scrollable cat menu with the
## profile panel and the shop. For now it lists the cats and starts a pair,
## which is enough to prove GameState loaded all eight.

@onready var _info: Label = $Panel/Info
@onready var _pair: Button = $Panel/Buttons/Pair


func _ready() -> void:
	_pair.pressed.connect(_on_pair)
	_refresh()


func _refresh() -> void:
	var lines: Array[String] = []
	for cat in GameState.owned:
		var left := GameState.cooldown_left(cat)
		if left > 0.0:
			lines.append("%s - resting, %s left" % [cat.display_name, GameState.format_time(left)])
		else:
			lines.append("%s - ready" % cat.display_name)
	lines.append("")
	lines.append("%d cats owned, %d for sale, %d couples made." % [
		GameState.owned.size(), GameState.for_sale.size(), GameState.couples_made,
	])
	_info.text = "\n".join(lines)


func _on_pair() -> void:
	var ready_cats: Array[CatData] = []
	for cat in GameState.owned:
		if GameState.is_available(cat):
			ready_cats.append(cat)
	if ready_cats.size() < 2:
		_info.text = "No two cats are ready. Wait for a cooldown to run out."
		return
	GameState.start_pair(ready_cats[0], ready_cats[1])
	Router.go_to("match")
