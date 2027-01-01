extends RefCounted
## Tienda de Kaiba: un WebP animado en el que cada fotograma es una imagen entera (tools/shop_kaiba.py frames).
## Cada uno se descodifica aparte, en los hilos del motor y antes de hacer falta: el juego nunca lo espera.

const AHEAD := 9                         # fotogramas preparados por delante
const FILE := "res://assets/shop/%s.webp"

var size := Vector2i.ZERO
var count := 0
var _data: PackedByteArray
var _spans: Array[Vector2i] = []         # donde empieza y cuanto ocupa la imagen de cada fotograma
var _ready := {}                         # fotograma -> Image
var _asked := {}                         # fotograma -> tarea en curso
var _lock := Mutex.new()
var _texture: ImageTexture
var _shown := -1


func _init(name: String) -> void:
	_data = FileAccess.get_file_as_bytes(FILE % name)
	var at := 12
	while at + 8 <= _data.size():
		var tag := _data.slice(at, at + 4).get_string_from_ascii()
		var length := int(_data.decode_u32(at + 4))
		if tag == "VP8X": size = Vector2i(_u24(at + 12) + 1, _u24(at + 15) + 1)
		elif tag == "ANMF": _spans.append(Vector2i(at + 24, length - 16))
		at += 8 + length + (length & 1)
	count = _spans.size()


func _u24(at: int) -> int:
	return _data[at] | _data[at + 1] << 8 | _data[at + 2] << 16


## Rehace con el fotograma un WebP normal, que es lo que Godot sabe leer.
func _still(frame: int) -> Image:
	var span := _spans[frame]
	var head := PackedByteArray()
	head.resize(30)
	for pair: Array in [[0, "RIFF"], [8, "WEBP"], [12, "VP8X"]]:
		var letters: PackedByteArray = pair[1].to_ascii_buffer()
		for i in 4: head[pair[0] + i] = letters[i]
	head.encode_u32(4, 22 + span.y)
	head.encode_u32(16, 10)
	head[20] = 0x10                      # lleva transparencia
	for i in 3:
		head[24 + i] = (size.x - 1) >> (8 * i) & 255
		head[27 + i] = (size.y - 1) >> (8 * i) & 255
	head.append_array(_data.slice(span.x, span.x + span.y))
	var image := Image.new()
	return image if image.load_webp_from_buffer(head) == OK else null


## Empieza a preparar fotogramas sueltos.
func prepare(frames: Array) -> void:
	for frame: int in frames:
		if frame < 0 or frame >= count or _asked.has(frame): continue
		_lock.lock()
		var known := _ready.has(frame)
		_lock.unlock()
		if not known: _asked[frame] = WorkerThreadPool.add_task(_decode.bind(frame), true, "fotograma de la tienda")


func _decode(frame: int) -> void:
	var image := _still(frame)
	_lock.lock()
	_ready[frame] = image
	_lock.unlock()


## La imagen de `frame`; si aun no esta, la mas cercana ya preparada. `step`, cuantos avanza cada vez.
func picture(frame: int, step := 1) -> Texture2D:
	frame = clampi(frame, 0, count - 1)
	prepare(range(frame, mini(count, frame + AHEAD * maxi(step, 1)), maxi(step, 1)))
	var best := -1
	var image: Image
	_lock.lock()
	for key: int in _ready:
		if key <= frame and key > best and _ready[key] != null: best = key
	if best >= 0: image = _ready[best]
	for key: int in _ready.keys():
		if key < best and key > 1: _ready.erase(key)     # el 0 y el 1 (apagado y encendido) se quedan
	_lock.unlock()
	for key: int in _asked.keys():
		if WorkerThreadPool.is_task_completed(_asked[key]):
			WorkerThreadPool.wait_for_task_completion(_asked[key])
			_asked.erase(key)
	if best >= 0 and best != _shown:
		_shown = best
		if _texture == null: _texture = ImageTexture.create_from_image(image)
		else: _texture.update(image)
	return _texture


## Un fotograma suelto con textura propia, para tenerlo a la vez que otro. Espera a que este.
func still(frame: int) -> Texture2D:
	prepare([frame])
	if _asked.has(frame):
		WorkerThreadPool.wait_for_task_completion(_asked[frame])
		_asked.erase(frame)
	return ImageTexture.create_from_image(_ready[frame]) if _ready.get(frame) != null else null


func close() -> void:
	for key: int in _asked: WorkerThreadPool.wait_for_task_completion(_asked[key])
	_asked.clear()
	_ready.clear()
