extends RefCounted
## Campos modernos (LauncherSettings.field), dibujados por tools/modern_fields.py (Yugi) y
## tools/modern_fields_kaiba.py (Kaiba). Ocupan el sitio de las imagenes fie_* con sus mismas
## medidas, asi que el resto del duelo no los distingue.

const PATH := "res://assets/fields/%s_%s.webp"
const BARE_PATH := "res://assets/fields/bare_%s"  # el centro sin el ojo tallado
const BARE := Vector2i(600, 702)                    # su sitio en la imagen (BARE de modern_fields.py)
const SIZE := Vector2i(570, 600)
## Mesas de Kaiba: una magia de campo es su suelo con el marco de la mesa encima.
const FRAMED := ["arena", "torre", "virtual", "orbital", "cubo", "steel"]
const NORMAL := "normal"
## Con la camara original, la cubierta que llena el exterior de esas mesas (tools/field_decks_kaiba.py).
static var decked := false:
	set(value):
		if value != decked: release()
		decked = value

## Terrenos de Kaiba sin suelo ni cubierta: lo que se ve por los huecos del marco es su paisaje
## (duel_relief_kaiba.gd).
static var hollow := []:
	set(value):
		if value != hollow: release()
		hollow = value

static var _textures := {}        # ruta -> ImageTexture
static var _loading := {}         # ruta -> Thread que devuelve la Image
## Sin el ojo tallado: lo pone en relieve duel_millennium_eye.gd.
static var bare := false:
	set(value):
		if value != bare: release()
		bare = value


static func path(style: String, terrain: String) -> String:
	return PATH % [style, terrain]


static func _open(file: String) -> Image:
	var image := Image.new()
	return image if image.load_webp_from_buffer(FileAccess.get_file_as_bytes(file)) == OK else null


static func _read(file: String, without_eye: bool, with_deck: bool) -> Image:
	var parts := file.get_file().get_basename().split("_")
	if parts[0] in FRAMED:
		if parts[1] == "frame":
			var frame := _open(file)
			if frame == null: return null
			frame.convert(Image.FORMAT_RGBA8)
			frame.fix_alpha_edges()
			frame.generate_mipmaps()
			return frame
		var floor_image := _open(PATH % ["floor", parts[1]]) if parts[1] != NORMAL else _open(file)
		if floor_image == null: return null
		for part: String in (["frame"] if parts[1] != NORMAL else []) + (["deck"] if with_deck else []):
			var layer := _open(PATH % [parts[0], part])
			if layer == null: return null
			floor_image.convert(Image.FORMAT_RGBA8)
			layer.convert(Image.FORMAT_RGBA8)
			floor_image.blend_rect(layer, Rect2i(Vector2i.ZERO, layer.get_size()), Vector2i.ZERO)
		floor_image.convert(Image.FORMAT_RGB8)
		floor_image.generate_mipmaps()
		return floor_image
	var image := _open(file)
	if image == null: return null
	if without_eye:
		var patch := Image.new()
		if patch.load_webp_from_buffer(FileAccess.get_file_as_bytes(BARE_PATH % file.get_file())) == OK:
			patch.convert(image.get_format())
			image.blit_rect(patch, Rect2i(Vector2i.ZERO, patch.get_size()), BARE)
	image.generate_mipmaps()
	return image


## Los terrenos huecos comparten la imagen del marco.
static func _shown(file: String) -> String:
	var parts := file.get_file().get_basename().split("_")
	return PATH % [parts[0], "frame"] if parts[0] in FRAMED and parts[1] in hollow else file


## Empieza a abrir una mesa sin parar el duelo: hace falta unos fotogramas despues.
static func request(file: String) -> void:
	file = _shown(file)
	if _textures.has(file) or _loading.has(file): return
	var thread := Thread.new()
	if thread.start(_read.bind(file, bare, decked)) == OK: _loading[file] = thread


## Si `texture` ya no tendria que esperar al hilo.
static func ready(file: String) -> bool:
	file = _shown(file)
	return _textures.has(file) or not _loading.has(file) or not _loading[file].is_alive()


static func texture(file: String) -> Texture2D:
	file = _shown(file)
	if _textures.has(file): return _textures[file]
	var image: Image
	if _loading.has(file):
		image = _loading[file].wait_to_finish()
		_loading.erase(file)
	else:
		image = _read(file, bare, decked)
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
