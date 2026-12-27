extends RefCounted
## Estado temporal del duelo, separado de la colección y los mazos.

const VERSION := 1
const MAX_BYTES := 16 * 1024 * 1024


static func _path(directory: String) -> String:
	return directory.path_join("duel-in-progress.bin")


## Escritura en segundo plano (write_later): solo la ultima pendiente importa.
static var _lock := Mutex.new()
static var _waiting := {}      # {directory, value} por escribir
static var _writing := false
static var _task := -1
static var _late := OK         # como acabo la ultima


static func exists(directory: String) -> bool:
	settle()
	return FileAccess.file_exists(_path(directory))


static func read(directory: String) -> Dictionary:
	return read_path(_path(directory))


## Permite validar una descarga antes de sustituir el duelo en curso.
static func read_path(path: String) -> Dictionary:
	settle()
	if not FileAccess.file_exists(path):
		return {}
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null or file.get_length() < 41 or file.get_length() > MAX_BYTES:
		return {}
	if file.get_32() != VERSION:
		return {}
	var size := file.get_32()
	if size < 4 or size > MAX_BYTES:
		return {}
	var digest := file.get_buffer(32)
	var compressed := file.get_buffer(file.get_length() - file.get_position())
	if digest != _hash(compressed):
		return {}
	var payload := compressed.decompress(size, FileAccess.COMPRESSION_FASTLZ)
	if payload.size() != size:
		return {}
	var value: Variant = bytes_to_var(payload)
	if not value is Dictionary or value.get("game") not in ["yugi", "kaiba", "joey"]:
		return {}
	var lp: Variant = value.get("lp")
	var match_state: Variant = value.get("match")
	if not lp is Array or lp.size() != 2 or not match_state is Array or match_state.size() != 5 \
			or not value.get("initial") is bool:
		return {}
	var stage: Variant = value.get("stage", "")
	if not stage is String or stage not in ["", "swap", "janken"]:
		return {}
	if stage != "":
		var results: Variant = match_state[2]
		if int(match_state[0]) != 1 or int(match_state[1]) not in [1, 2, 3] \
				or not results is Array or results.size() != 3 or int(match_state[3]) != 0:
			return {}
	return value


static func write_match_stage(directory: String, game: String, stage: String, match_state: Array) -> Error:
	return write(directory, {
		"game": game,
		"lp": [8000, 8000],
		"match": match_state,
		"initial": true,
		"stage": stage,
	})


static func write(directory: String, value: Dictionary) -> Error:
	settle()
	return _write(directory, value)


## Como write, sin esperar al disco: comprime y escribe un hilo aparte. Si aun escribe la anterior,
## esta espera su turno y sustituye a la que hubiera en cola. Devuelve como acabo la ultima.
static func write_later(directory: String, value: Dictionary) -> Error:
	var job := {"directory": directory, "value": value.duplicate(true)}   # el duelo sigue cambiando lo suyo
	_lock.lock()
	_waiting = job
	var begin := not _writing
	_writing = true
	var late := _late
	_lock.unlock()
	if begin:
		if _task >= 0: WorkerThreadPool.wait_for_task_completion(_task)
		_task = WorkerThreadPool.add_task(_write_waiting)
	return late


## Espera a que no quede nada por escribir. Sin escrituras en segundo plano no hace nada.
static func settle() -> Error:
	if _task < 0: return OK
	WorkerThreadPool.wait_for_task_completion(_task)
	_task = -1
	return _late


static func _write_waiting() -> void:
	while true:
		_lock.lock()
		var job := _waiting
		_waiting = {}
		_writing = not job.is_empty()
		_lock.unlock()
		if job.is_empty(): return
		var err := _write(job["directory"], job["value"])
		_lock.lock()
		_late = err
		_lock.unlock()


static func _write(directory: String, value: Dictionary) -> Error:
	var path := _path(directory)
	var err := DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	if err != OK:
		return err
	var payload := var_to_bytes(value)
	if payload.size() > MAX_BYTES:
		return ERR_OUT_OF_MEMORY
	var compressed := payload.compress(FileAccess.COMPRESSION_FASTLZ)
	if compressed.is_empty() or compressed.size() + 40 > MAX_BYTES:
		return ERR_INVALID_DATA
	var temporary := path + ".tmp"
	var file := FileAccess.open(temporary, FileAccess.WRITE)
	if file == null:
		return FileAccess.get_open_error()
	file.store_32(VERSION)
	file.store_32(payload.size())
	file.store_buffer(_hash(compressed))
	file.store_buffer(compressed)
	file.flush()
	err = file.get_error()
	file.close()
	if err != OK:
		return err
	return DirAccess.rename_absolute(temporary, path)


static func clear(directory: String) -> Error:
	settle()
	var path := _path(directory)
	return DirAccess.remove_absolute(path) if FileAccess.file_exists(path) else OK


static func _hash(payload: PackedByteArray) -> PackedByteArray:
	var context := HashingContext.new()
	context.start(HashingContext.HASH_SHA256)
	context.update(payload)
	return context.finish()
