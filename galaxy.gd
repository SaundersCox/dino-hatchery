class_name Galaxy
extends CanvasLayer

# A starry sky behind everything. It is painted into one picture the first time,
# so afterwards each frame just shows that picture.
const SIZE := Vector2i(640, 360)

static var picture: ImageTexture


func _ready() -> void:
	layer = -10  # behind the game, and it doesn't scroll with the camera
	if picture == null:
		picture = _paint()
	var view := TextureRect.new()
	view.texture = picture
	view.size = Vector2(1280, 720)
	view.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(view)


static func _paint() -> ImageTexture:
	var noise := FastNoiseLite.new()
	noise.seed = 7
	noise.frequency = 0.018
	noise.fractal_octaves = 4
	# Soft clouds are painted small, then smoothed up.
	var image := Image.create(SIZE.x / 4, SIZE.y / 4, false, Image.FORMAT_RGBA8)
	for y in image.get_height():
		for x in image.get_width():
			var down := y / float(image.get_height())
			var color := Color("0b0d22").lerp(Color("181236"), down)
			# A diagonal band, like the Milky Way.
			var band := clampf(1.0 - absf(down - 0.75 + 0.5 * x / image.get_width()) * 2.2, 0.0, 1.0)
			var purple := clampf(noise.get_noise_2d(x * 2.0, y * 2.0) + 0.15, 0.0, 1.0)
			var teal := clampf(noise.get_noise_2d(x * 2.0 + 500.0, y * 2.0), 0.0, 1.0)
			color = color.lerp(Color("6b3fa0"), purple * (0.25 + 0.55 * band))
			color = color.lerp(Color("1f6f8b"), teal * band * 0.6)
			image.set_pixel(x, y, color)
	image.resize(SIZE.x, SIZE.y, Image.INTERPOLATE_BILINEAR)
	var random := RandomNumberGenerator.new()
	random.seed = 11
	for i in 420:
		var at := Vector2i(random.randi_range(1, SIZE.x - 2), random.randi_range(1, SIZE.y - 2))
		var light := random.randf_range(0.25, 0.85)
		var star := image.get_pixelv(at).lerp(Color("dfe6ff"), light)
		image.set_pixelv(at, star)
		if i % 25 == 0:  # a few bigger, twinkly ones
			for step in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
				image.set_pixelv(at + step, image.get_pixelv(at + step).lerp(Color("dfe6ff"), light * 0.6))
	return ImageTexture.create_from_image(image)
