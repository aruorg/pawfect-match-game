@tool
extends ColorRect
## A pink background covered in a pattern of tiny hearts.
##
## The pink itself is this ColorRect's normal "color". On top of it, _draw()
## draws small hearts in rows; every other row is shifted by half a step, so
## the hearts sit in a diagonal pattern like polka dots.
##
## The hearts are drawn in code (no picture file), so they stay sharp at any
## size. Godot only draws them again when the size changes, so the pattern
## costs nothing while playing.
##
## @tool makes it draw in the editor too, so you see the pattern while
## laying out a screen. All the numbers below can be changed in the
## Inspector.
##
## Used as the background of the hub (studio.tscn) and the match check.

@export var heart_color := Color(0.93, 0.6, 0.72, 0.55):
	set(value):
		heart_color = value
		queue_redraw()
## How wide one heart is, in pixels.
@export var heart_size := 8.0:
	set(value):
		heart_size = value
		queue_redraw()
## Distance between two hearts next to each other, in pixels.
@export var spacing := 36.0:
	set(value):
		spacing = value
		queue_redraw()

## One heart's outline, made once (see _heart_shape) and moved around.
var _heart: PackedVector2Array = PackedVector2Array()


func _ready() -> void:
	resized.connect(queue_redraw)


## Godot draws the ColorRect's pink first; this draws the hearts on top.
func _draw() -> void:
	if spacing <= 0.0 or heart_size <= 0.0:
		return
	_heart = _heart_shape(heart_size)

	var row := 0
	var y := spacing / 2.0
	while y < size.y + spacing:
		# Every other row starts half a step further right.
		var x := spacing / 2.0 if row % 2 == 0 else spacing
		while x < size.x + spacing:
			var points := PackedVector2Array()
			for p in _heart:
				points.append(p + Vector2(x, y))
			draw_colored_polygon(points, heart_color)
			x += spacing
		y += spacing * 0.5   # Rows closer together than columns: a diagonal grid.
		row += 1


## The outline of a heart [param width] pixels wide, centred on (0, 0).
## It uses the classic "heart curve" from maths: as t goes round a circle,
## x = 16 sin³(t) and y = 13 cos(t) - 5 cos(2t) - 2 cos(3t) - cos(4t)
## trace a heart. It is 32 units wide, so it is scaled to the width we want.
func _heart_shape(width: float) -> PackedVector2Array:
	var scale_by := width / 32.0
	var points := PackedVector2Array()
	var steps := 24
	for i in steps:
		var t := TAU * i / steps
		var x := 16.0 * pow(sin(t), 3)
		var y := 13.0 * cos(t) - 5.0 * cos(2.0 * t) - 2.0 * cos(3.0 * t) - cos(4.0 * t)
		# Screen y grows downwards, so flip it to get the point at the bottom.
		points.append(Vector2(x, -y) * scale_by)
	return points
