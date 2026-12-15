extends RefCounted
## The last bridge the player picked in each world, as a picture for the
## world's screen: taken from its card as its test starts (level_screen.gd),
## kept in memory and beside the save, so it is there after a restart too.

const Progress := preload("res://game/progress.gd")

static var _pictures := {}   # world key -> Texture2D, or null once looked for and not found
static var _task := -1


static func _path(key: String) -> String:
	return "%s_bridge_%s.webp" % [Progress.save_path.get_basename(), key]


## The picture for a world, or null if no bridge has been picked there.
static func picture(key: String) -> Texture2D:
	if not _pictures.has(key):
		_pictures[key] = null
		if Progress.saving and FileAccess.file_exists(_path(key)):
			var img := Image.new()
			if img.load_webp_from_buffer(FileAccess.get_file_as_bytes(_path(key))) == OK:
				_pictures[key] = ImageTexture.create_from_image(img)
	return _pictures[key]


static func keep(key: String, img: Image) -> void:
	if img == null or img.is_empty():
		return
	_pictures[key] = ImageTexture.create_from_image(img)
	if not Progress.saving:
		return
	# Written on another thread: packing it takes a few frames on a phone.
	if _task >= 0:
		WorkerThreadPool.wait_for_task_completion(_task)
	_task = WorkerThreadPool.add_task(_write.bind(img, _path(key)))


static func _write(img: Image, path: String) -> void:
	img.convert(Image.FORMAT_RGB8)
	img.save_webp(path, true, 0.9)
