extends RefCounted
## Campos modernos de Yugi (LauncherSettings.field), dibujados por tools/modern_fields.py. Ocupan el
## sitio de las imagenes fie_* con sus mismas medidas, asi que el resto del duelo no los distingue.

const PATH := "res://assets/fields/%s_%s.webp"
const BARE_PATH := "res://assets/fields/bare_%s"  # el centro sin el ojo tallado
const BARE := Vector2i(600, 702)                    # su sitio en la imagen (BARE de modern_fields.py)
const SIZE := Vector2i(570, 600)

static var _textures := {}        # ruta -> ImageTexture
static var _loading := {}         # ruta -> Thread que devuelve la Image
## Sin el ojo tallado: lo pone en relieve duel_millennium_eye.gd.
static var bare := false:
	set(value):
		if value != bare: release()
		bare = value


static func path(style: String, terrain: String) -> String:
	return PATH % [style, terrain]


static func _read(file: String, without_eye: bool) -> Image:
	var image := Image.new()
	if image.load_webp_from_buffer(FileAccess.get_file_as_bytes(file)) != OK: return null
	if without_eye:
		var patch := Image.new()
		if patch.load_webp_from_buffer(FileAccess.get_file_as_bytes(BARE_PATH % file.get_file())) == OK:
			patch.convert(image.get_format())
			image.blit_rect(patch, Rect2i(Vector2i.ZERO, patch.get_size()), BARE)
	image.generate_mipmaps()
	return image


## Empieza a abrir una mesa sin parar el duelo: hace falta unos fotogramas despues.
static func request(file: String) -> void:
	if _textures.has(file) or _loading.has(file): return
	var thread := Thread.new()
	if thread.start(_read.bind(file, bare)) == OK: _loading[file] = thread


static func texture(file: String) -> Texture2D:
	if _textures.has(file): return _textures[file]
	var image: Image
	if _loading.has(file):
		image = _loading[file].wait_to_finish()
		_loading.erase(file)
	else:
		image = _read(file, bare)
	if image == null:
		push_error("No se pudo cargar %s" % file)
		return null
	var result := ImageTexture.create_from_image(image)
	result.set_size_override(SIZE)
	_textures[file] = result
	return result


## Suelta las mesas abiertas; ocupan unos 16 MB cada una.
static func release() -> void:
	for thread: Thread in _loading.values(): thread.wait_to_finish()
	_loading.clear()
	_textures.clear()
