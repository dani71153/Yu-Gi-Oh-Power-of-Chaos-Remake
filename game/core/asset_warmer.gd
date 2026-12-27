extends RefCounted
## Lee imagenes y sonidos en un hilo aparte. Leer un archivo en mitad del duelo para el fotograma:
## unos milisegundos con el disco despierto y varios segundos si es externo y estaba dormido.
## El hilo solo lee y descodifica; Assets y Audio recogen el resultado en el hilo principal.

var _thread: Thread
var _lock := Mutex.new()
var _jobs: Array[Dictionary] = []
var _next := 0
var _done: Array[Dictionary] = []
var _stop := false
var _running := false   # solo cambia con _lock: un hilo que ya se va no recogeria trabajos nuevos


## {kind: "picture", path, pack, original} o {kind: "sound", path}. Se leen en el orden recibido.
func add(jobs: Array[Dictionary]) -> void:
	_lock.lock()
	_jobs = _jobs.slice(_next) + jobs
	_next = 0
	var goes_on := _running
	_running = true
	_lock.unlock()
	if goes_on: return
	if _thread != null: _thread.wait_to_finish()
	_stop = false
	_thread = Thread.new()
	_thread.start(_work, Thread.PRIORITY_LOW)


## Lo primero que este listo, o {}.
func take() -> Dictionary:
	_lock.lock()
	var made: Dictionary = {} if _done.is_empty() else _done.pop_front()
	_lock.unlock()
	return made


func finished() -> bool:
	_lock.lock()
	var empty := _done.is_empty() and not _running
	_lock.unlock()
	return empty


## Para el hilo y olvida lo que quedara. Lo mas que espera es el archivo que este leyendo.
func close() -> void:
	if _thread == null: return
	_lock.lock()
	_stop = true
	_lock.unlock()
	_thread.wait_to_finish()
	_thread = null


func _work() -> void:
	while true:
		_lock.lock()
		if _stop or _next >= _jobs.size():
			_running = false
			_lock.unlock()
			return
		var job: Dictionary = _jobs[_next]
		_next += 1
		_lock.unlock()
		var made := read_sound(job["path"]) if job["kind"] == "sound" else read_picture(job["path"], job["pack"], job["original"])
		if made.is_empty(): continue
		made["path"] = job["path"]
		_lock.lock()
		_done.append(made)
		_lock.unlock()


## {image, keyed, hd, size, enlarged}, o {} si no se puede leer. `original`: recurso al que sustituye.
static func read_picture(path: String, pack: bool, original: String) -> Dictionary:
	var image := Image.load_from_file(path)
	if image == null: return {}
	# Detecta en C++ si el recurso usa color clave binario (alfa 0/255) para aplicar
	# reconstrucción vectorial de bordes solo donde corresponde (nunca en alfa suave 8-bit).
	var made := {"image": image, "keyed": image.detect_alpha() == Image.ALPHA_BIT, "size": Vector2i.ZERO, "enlarged": false}
	# Equivale a la opcion de importacion fix_alpha_border: evita que el color clave que
	# queda bajo los pixeles transparentes "sangre" al escalar con filtrado.
	image.fix_alpha_edges()
	made["hd"] = pack and (image.get_width() > 256 or image.get_height() > 256)
	if made["hd"] and not image.has_mipmaps(): image.generate_mipmaps()
	# El juego coloca y recorta estas imagenes con las medidas del original al que sustituyen.
	if original != "":
		var before := Image.load_from_file(original)
		if before != null:
			made["size"] = before.get_size()
			made["enlarged"] = image.get_width() > before.get_width()
	return made


static func read_sound(path: String) -> Dictionary:
	var stream := sound(path)
	return {} if stream == null else {"stream": stream}


static func sound(path: String) -> AudioStream:
	if path.get_extension().to_lower() == "ogg":
		var ogg := AudioStreamOggVorbis.load_from_file(path)
		if ogg != null: ogg.loop = false
		return ogg
	# install.wav tiene smpl sin bucles (numSampleLoops=0). El lector de Godot4.7
	# lo trata como bucle0..0: playing=true pero no avanza ni se oye. Los originales
	# controlan los bucles desde sus tablas/DirectSound, no desde smpl.
	var wav: AudioStreamWAV
	var data := FileAccess.get_file_as_bytes(path)
	if data.size() >= 12 and data.slice(0, 4).get_string_from_ascii() == "RIFF":
		var pcm := data.slice(0, 12)
		var offset := 12
		while offset + 8 <= data.size():
			var length := int(data.decode_u32(offset + 4))
			var end := offset + 8 + length + (length & 1)
			if end > data.size(): break
			if data.slice(offset, offset + 4).get_string_from_ascii() != "smpl":
				pcm.append_array(data.slice(offset, end))
			offset = end
		pcm.encode_u32(4, pcm.size() - 8)
		wav = AudioStreamWAV.load_from_buffer(pcm)
	else:
		wav = AudioStreamWAV.load_from_file(path)
	if wav != null: wav.loop_mode = AudioStreamWAV.LOOP_DISABLED
	return wav
