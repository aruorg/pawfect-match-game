@tool
extends Control
## A padlock, drawn in code so it needs no picture and always looks sharp.
## It fills this node's size: make the node bigger for a bigger lock.
##
## Used in the hub for cats that are for sale: a small one next to the name
## in the list, and a big one on top of the greyed-out cat.
##
## @tool makes it draw in the editor too, so you can see it while laying out.

@export var color := Color(0.35, 0.2, 0.3):
	set(value):
		color = value
		queue_redraw()
## The little keyhole in the middle of the lock.
@export var keyhole_color := Color(1, 1, 1, 0.9):
	set(value):
		keyhole_color = value
		queue_redraw()


func _ready() -> void:
	resized.connect(queue_redraw)


func _draw() -> void:
	var w := size.x
	var h := size.y
	# The body is the lower part, the shackle (the loop) sits on top of it.
	var body_top := h * 0.45
	var shackle_width := w * 0.13

	# Shackle: half a circle with two short legs going down into the body.
	var centre := Vector2(w / 2.0, h * 0.36)
	var radius := w * 0.27
	draw_arc(centre, radius, PI, TAU, 16, color, shackle_width, true)
	for x in [centre.x - radius, centre.x + radius]:
		draw_line(Vector2(x, centre.y), Vector2(x, body_top + 1.0), color, shackle_width, true)

	# Body: a box with rounded corners.
	var body := StyleBoxFlat.new()
	body.bg_color = color
	body.set_corner_radius_all(roundi(w * 0.14))
	draw_style_box(body, Rect2(w * 0.08, body_top, w * 0.84, h - body_top))

	# Keyhole: a dot with a short slot under it.
	var hole := Vector2(w / 2.0, body_top + (h - body_top) * 0.42)
	draw_circle(hole, w * 0.08, keyhole_color, true, -1.0, true)
	draw_line(hole, hole + Vector2(0, h * 0.14), keyhole_color, w * 0.07, true)
