class_name Counter
extends Label

# A number on screen that catches the eye when it changes. With "rolls" it
# counts up to the new value; going up, it swells and shrinks "pulses" times.
var caption := ""
var rolls := false
var pulses := 1
var value := 0
var shown := 0.0
var tween: Tween
var started := false


func show_value(number: int) -> void:
	if not started or number < value:  # first time, or a fresh game
		started = true
		value = number
		shown = number
		_write()
		return
	if number > value:
		_pulse()
	value = number
	if not rolls:
		shown = number
		_write()


func _process(delta: float) -> void:
	if shown < value:
		shown = minf(shown + maxf(value - shown, 60.0) * delta * 5.0, value)
		_write()


func _write() -> void:
	text = "%s: %d" % [caption, int(shown)]
	pivot_offset = get_minimum_size() / 2.0


func _pulse() -> void:
	if tween:
		tween.kill()
	scale = Vector2.ONE
	modulate = Color.WHITE
	tween = create_tween()
	for i in pulses:
		tween.tween_property(self, "scale", Vector2.ONE * 1.6, 0.15)
		tween.parallel().tween_property(self, "modulate", Color("ffe45c"), 0.15)
		tween.tween_property(self, "scale", Vector2.ONE, 0.18)
		tween.parallel().tween_property(self, "modulate", Color.WHITE, 0.18)
