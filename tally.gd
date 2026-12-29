class_name Tally
extends Counter

# Lives as hearts, or eggs as eggs, one picture each. Past "limit" it shows one
# picture and a number instead.
const STEP := 34.0

var heart := false
var slots := 0    # faded places left showing when there are fewer than this
var limit := 99
var spot := Color("7bc96f")


func _write() -> void:
	var count := int(shown)
	var numbered := count > limit
	text = "x%d" % count if numbered else ""
	horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	var icons := 1 if numbered else maxi(maxi(count, slots), 1)
	size = Vector2(STEP * icons + (48.0 if numbered else 0.0), 42.0)
	pivot_offset = size / 2.0
	queue_redraw()


func _draw() -> void:
	var count := int(shown)
	var numbered := count > limit
	var icons := 1 if numbered else maxi(maxi(count, slots), 1)
	for i in icons:
		var at := Vector2(STEP * i + STEP / 2.0, 21.0)
		var full := i < count
		if heart:
			_draw_heart(at, Color("ff4d6d") if full else Color(1, 1, 1, 0.22))
		else:
			_draw_one_egg(at, full)


func _draw_heart(at: Vector2, color: Color) -> void:
	var points := PackedVector2Array()
	for step in 32:
		var t := TAU * step / 32.0
		points.append(at + Vector2(16.0 * pow(sin(t), 3.0),
				-(13.0 * cos(t) - 5.0 * cos(2.0 * t) - 2.0 * cos(3.0 * t) - cos(4.0 * t))) * 0.9)
	draw_colored_polygon(points, color)


func _draw_one_egg(at: Vector2, full: bool) -> void:
	draw_set_transform(at, 0.0, Vector2(0.8, 1.0))
	draw_circle(Vector2.ZERO, 15.0, Color(1.0, 0.98, 0.9, 1.0 if full else 0.22))
	if full:
		draw_circle(Vector2(-4, -4), 4.5, spot)
		draw_circle(Vector2(5, 5), 3.5, spot)
	draw_set_transform(Vector2.ZERO)
