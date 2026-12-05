extends Control
## Stub match check. Issue #19 gives it portraits and dots; the numbers it
## shows here already come from the real Compatibility rules.

@onready var _title: Label = $Panel/Title
@onready var _info: Label = $Panel/Info
@onready var _start: Button = $Panel/Buttons/StartDate
@onready var _back: Button = $Panel/Buttons/Back


func _ready() -> void:
	_start.pressed.connect(_on_start)
	_back.pressed.connect(_on_back)

	if GameState.pair.size() < 2:
		_info.text = "No pair chosen."
		return

	var a: CatData = GameState.pair[0]
	var b: CatData = GameState.pair[1]
	_title.text = "%s and %s" % [a.display_name, b.display_name]

	var lines: Array[String] = []
	lines.append("They agree on %d of 3." % Compatibility.agreement(a, b))

	var shared := Compatibility.shared_traits(a, b)
	if not shared.is_empty():
		var words: Array = []
		for t in shared:
			words.append(String(t))
		lines.append("Both are " + ", ".join(words) + ".")

	for clash in Compatibility.clashing_traits(a, b):
		lines.append("%s next to %s." % [clash[0], clash[1]])

	lines.append("")
	lines.append("Average willingness %d%%." % GameState.willingness_percent(a, b))
	_info.text = "\n".join(lines)


func _on_start() -> void:
	Router.go_to("date")


func _on_back() -> void:
	Router.go_to("hub")
