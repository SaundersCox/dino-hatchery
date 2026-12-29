class_name DinoPreview
extends Node2D

# The dino in the chosen color, for the menu.
var color := Color.WHITE:
	set(value):
		color = value
		queue_redraw()


func _draw() -> void:
	for i in Fighter.OVALS.size():
		var oval: Array = Fighter.OVALS[i]
		var points := PackedVector2Array()
		for step in 32:
			var angle := TAU * step / 32.0
			points.append(oval[0] + (Vector2(cos(angle), sin(angle)) * oval[1]).rotated(oval[2]))
		draw_colored_polygon(points, color.darkened(0.25) if i == 0 else color)  # back leg
	draw_circle(Vector2(15, -32), 3.5, Color.BLACK)
