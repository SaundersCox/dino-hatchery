class_name DinoPreview
extends Node2D

# The dino in the chosen color, for the menu.
var color := Color.WHITE:
	set(value):
		color = value
		queue_redraw()


func _draw() -> void:
	var chest: Vector2 = Fighter.OVALS[Fighter.FIRST_HEAD_OVAL - 2][0]
	var head: Vector2 = Fighter.OVALS[Fighter.FIRST_HEAD_OVAL][0]
	draw_line(chest + Vector2(0, -6), head + Vector2(0, 6), color, 11.0)
	draw_colored_polygon(Fighter.tail_points(Fighter.OVALS[1][0], Fighter.OVALS[2][0], 0.0), color)
	for i in Fighter.OVALS.size():
		if i == 1 or i == 2:
			continue  # the tail, drawn above
		var oval: Array = Fighter.OVALS[i]
		var points := PackedVector2Array()
		for step in 32:
			var angle := TAU * step / 32.0
			points.append(oval[0] + (Vector2(cos(angle), sin(angle)) * oval[1]).rotated(oval[2]))
		draw_colored_polygon(points, color.darkened(0.25) if i == 0 else color)  # back leg
	draw_circle(Vector2(23, -34), 3.5, Color.BLACK)
