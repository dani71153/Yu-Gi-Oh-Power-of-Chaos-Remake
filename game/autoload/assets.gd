extends Node
## Acceso a data/ (fuera de res://, porque los assets de Konami no van en el proyecto).
## - Busqueda sin distinguir mayusculas: los scripts dicen "TITLE1.bmp" y el archivo es
##   "title1.png"; en Android el sistema de archivos si distingue.
## - ".bmp"/".yga" se resuelven al ".png" convertido.
## - "?" es la letra de idioma; si el recurso no existe en ese idioma se usa el ingles.

const LANG_FALLBACK := "e"
const LANGUAGES := {"s": "Español", "e": "English", "g": "Deutsch", "f": "Français", "i": "Italiano", "j": "日本語"}
const TEXT_LANGUAGES := {"s": "spa", "e": "eng", "g": "ger", "f": "fra", "i": "ita", "j": "jpn"}
# Rotulos propios del selector; traducciones del port, no recursos del original.
const PORT_LABELS := {
	"s": ["ELIGE JUEGO", "CONFIGURACIÓN", "Música", "Silenciar", "Idioma"],
	"e": ["CHOOSE GAME", "SETTINGS", "Music", "Mute", "Language"],
	"g": ["SPIEL WÄHLEN", "EINSTELLUNGEN", "Musik", "Stumm", "Sprache"],
	"f": ["CHOISIR UN JEU", "PARAMÈTRES", "Musique", "Muet", "Langue"],
	"i": ["SCEGLI GIOCO", "IMPOSTAZIONI", "Musica", "Silenzia", "Lingua"],
	"j": ["ゲームを選択", "設定", "音楽", "ミュート", "言語"],
}

func port_label(index: int) -> String:
	return str(PORT_LABELS.get(lang, PORT_LABELS[LANG_FALLBACK])[index])


const MAX_HD_TEXTURES := 120
const WARM_USEC := 2500   # por fotograma, para lo leido en segundo plano
const AssetPacks = preload("res://core/asset_packs.gd")
const AssetWarmer = preload("res://core/asset_warmer.gd")

var lang := "s"
var _index := {}        # ruta relativa en minusculas -> ruta absoluta
var _pack_paths := {}   # ruta absoluta -> true si proviene de un pack personalizado
var _original_pixels := {} # ruta del original -> Image
var _replaced := {}     # ruta absoluta de un pack con logical_size -> ruta del recurso al que sustituye
var _textures := {}     # ruta absoluta -> Texture2D
var _hd_lru: Array[String] = [] # cola LRU para texturas HD de packs (>256 px) para acotar RAM en Android
var hd_room := MAX_HD_TEXTURES # cupo de la cola; warm lo amplia
var _warmer: AssetWarmer
var _layouts := {}      # ruta absoluta -> Layout
var _missing := {}      # Un aviso por recurso ausente, aunque se solicite cada fotograma.
var _voice_packs := {}


func _ready() -> void:
	reindex()


func reindex() -> void:
	cool()
	hd_room = MAX_HD_TEXTURES
	_index.clear()
	_pack_paths.clear()
	_replaced.clear()
	_original_pixels.clear()
	_textures.clear()
	_hd_lru.clear()
	_layouts.clear()
	_missing.clear()
	var index_file := Paths.cmdline_value("asset-index")
	if index_file != "" and FileAccess.file_exists(index_file):
		var cached: Variant = JSON.parse_string(FileAccess.get_file_as_string(index_file))
		if cached is Dictionary:
			var root_a := str(cached.get("root", "")).replace("\\", "/").rstrip("/")
			var root_b := Paths.data_dir.replace("\\", "/").rstrip("/")
			if root_a == root_b and cached.get("files") is Dictionary:
				_index = cached["files"].duplicate()
	if _index.is_empty() and DirAccess.dir_exists_absolute(Paths.data_dir):
		_scan(Paths.data_dir, "")
	# Capa de overrides de packs personalizados (cartas HD, fundas, tapetes, voces).
	# Se escanean despues de data/ en orden de prioridad sin modificar los archivos importados.
	if Paths.cmdline_value("no-packs") == "":
		for pack_dir in AssetPacks.enabled_pack_dirs():
			_scan(pack_dir, "", true, AssetPacks.keeps_logical_size(pack_dir))
	_voice_packs.clear()
	var voices: Variant = read_json("voice_manifest.json")
	if voices is Dictionary:
		_voice_packs = voices.get("games", {})


func voice_language(game: String) -> String:
	var pack: Dictionary = _voice_packs.get(game, {})
	var available: Array = pack.get("languages", [])
	if available.has(lang):
		return lang
	return str(pack.get("default", ""))


## Preferencia del port; los originales se instalaban con un idioma fijo.
func set_language(value: String) -> bool:
	if not LANGUAGES.has(value):
		return false
	lang = value
	return true


func system_language(locale: String = OS.get_locale_language()) -> String:
	return {"es": "s", "en": "e", "de": "g", "fr": "f", "it": "i", "ja": "j"}.get(locale.replace("-", "_").get_slice("_", 0).to_lower(), "e")


func preferred_language() -> String:
	var config := ConfigFile.new()
	config.load(Paths.settings_path())
	var value := str(config.get_value("preferences", "language", SaveData.data.get("settings", {}).get("language", system_language())))
	return value if LANGUAGES.has(value) else system_language()


func remember_language(value: String) -> void:
	if not set_language(value):
		return
	var config := ConfigFile.new()
	config.load(Paths.settings_path())
	config.set_value("preferences", "language", value)
	config.save(Paths.settings_path())
	if Paths.has_data():
		SaveData.data.get_or_add("settings", {})["language"] = value
		SaveData.save()


func text_language() -> String:
	return TEXT_LANGUAGES.get(lang, "spa")


func dialog_texts() -> Variant:
	var texts: Variant = read_json("common/db/dlg_%s.json" % text_language())
	return texts if texts != null else read_json("common/db/dlg_eng.json")


## Ruta absoluta de un recurso, o "" si no existe.
func resolve(rel_path: String) -> String:
	var rel := rel_path.replace("\\", "/").to_lower()
	var parts := rel.split("/")
	if parts.size() == 4 and parts[1] == "voice" and parts[2] in ["stream", "internal"]:
		var pack: Dictionary = _voice_packs.get(parts[0], {})
		var choices: Array = [lang, pack.get("default", ""), "e"]
		choices.append_array(pack.get("languages", []))
		for language in choices:
			var localized := "%s/voice/%s/%s/%s" % [parts[0], language, parts[2], parts[3]]
			var voice := _lookup(localized)
			if voice != "":
				return voice
	for ext in [".bmp", ".yga"]:
		if rel.ends_with(ext):
			rel = rel.trim_suffix(ext) + ".png"
	if rel.contains("?"):
		var found: String = _lookup(rel.replace("?", lang))
		if found == "":
			found = _lookup(rel.replace("?", LANG_FALLBACK))
		return found
	return _lookup(rel)


func _lookup(rel: String) -> String:
	var path: String = _index.get(rel, "")
	# La copia optimizada conserva los nombres WAV en scripts y tablas nativas.
	if path == "" and rel.ends_with(".wav"):
		path = _index.get(rel.trim_suffix(".wav") + ".ogg", "")
	if path == "" and rel.ends_with(".png"):
		var stem := rel.trim_suffix(".png")
		path = _index.get(stem + ".webp", "")
		if path == "":
			path = _index.get(stem + ".jpg", "")
		if path == "":
			path = _index.get(stem + ".jpeg", "")
	return path


func exists(rel_path: String) -> bool:
	return resolve(rel_path) != ""


func texture(rel_path: String) -> Texture2D:
	var path := resolve(rel_path)
	if path == "":
		if not _missing.has(rel_path):
			_missing[rel_path] = true
			push_warning("Recurso no encontrado: %s" % rel_path)
		return null
	if not _textures.has(path):
		var made := AssetWarmer.read_picture(path, _pack_paths.has(path), _replaced.get(path, ""))
		if made.is_empty():
			push_error("No se pudo cargar %s" % path)
			return null
		_keep(path, made)
	elif _hd_lru.has(path):
		_hd_lru.erase(path)
		_hd_lru.append(path)
	return _textures[path]


func _keep(path: String, made: Dictionary) -> void:
	var tex := ImageTexture.create_from_image(made["image"])
	if made["size"] != Vector2i.ZERO:
		tex.set_size_override(made["size"])
		if made["enlarged"]: tex.set_meta("enlarged", _replaced[path])
	if made["keyed"]:
		tex.set_meta("keyed_alpha", true)
	_textures[path] = tex
	if made["hd"]:
		_hd_lru.append(path)
		while _hd_lru.size() > hd_room:
			var oldest: String = _hd_lru.pop_front()
			_textures.erase(oldest)


## Rutas relativas, en minusculas, de todo lo instalado.
func names() -> Array:
	return _index.keys()


## Ya esta en memoria: pedirla no toca el disco.
func in_memory(rel_path: String) -> bool:
	return _textures.has(resolve(rel_path))


## Lee en segundo plano, en este orden, las imagenes y los sonidos que faltan en memoria. El cupo de
## imagenes HD crece para que quepan todas y siga quedando el normal para las demas.
func warm(pictures: Array, sounds: Array = []) -> void:
	var jobs: Array[Dictionary] = []
	var asked := {}
	var from_packs := 0
	for rel: String in pictures:
		var path := resolve(rel)
		if path == "" or asked.has(path): continue
		asked[path] = true
		from_packs += int(_pack_paths.has(path))
		if not _textures.has(path):
			jobs.append({"kind": "picture", "path": path, "pack": _pack_paths.has(path), "original": _replaced.get(path, "")})
	hd_room = MAX_HD_TEXTURES + from_packs
	var others := _hd_lru.filter(func(path: String) -> bool: return not asked.has(path))
	for path: String in others.slice(0, maxi(0, others.size() - MAX_HD_TEXTURES)):   # las de duelos anteriores
		_hd_lru.erase(path)
		_textures.erase(path)
	for rel: String in sounds:
		var path := resolve(rel)
		if path == "" or Audio._cache.has(path) or asked.has(path): continue
		asked[path] = true
		jobs.append({"kind": "sound", "path": path})
	if jobs.is_empty(): return
	if _warmer == null: _warmer = AssetWarmer.new()
	_warmer.add(jobs)
	set_process(true)


## Recoge lo leido poco a poco: subir cada imagen a la grafica tambien cuesta.
func _process(_delta: float) -> void:
	if _warmer == null:
		set_process(false)
		return
	var start := Time.get_ticks_usec()
	while Time.get_ticks_usec() - start < WARM_USEC:
		var made: Dictionary = _warmer.take()
		if made.is_empty():
			if _warmer.finished(): cool()
			return
		if made.has("stream"): Audio.adopt(made["path"], made["stream"])
		elif not _textures.has(made["path"]): _keep(made["path"], made)


## Deja de leer en segundo plano. Lo que ya esta en memoria se queda.
func cool() -> void:
	if _warmer != null: _warmer.close()
	_warmer = null


func _exit_tree() -> void:
	cool()


## Pixeles con las medidas que usa el juego (mascaras del raton): si un pack amplia la imagen, los
## del original al que sustituye.
func pixels(tex: Texture2D) -> Image:
	if not tex.has_meta("enlarged"): return tex.get_image()
	var path: String = tex.get_meta("enlarged")
	if not _original_pixels.has(path): _original_pixels[path] = Image.load_from_file(path)
	return _original_pixels[path]


func layout(rel_txt_path: String) -> Layout:
	var rel := rel_txt_path.trim_suffix(".txt") + ".layout.json"
	var path := resolve(rel)
	if path == "":
		push_error("Script de maquetacion no encontrado: %s" % rel_txt_path)
		return Layout.new()
	if not _layouts.has(path):
		_layouts[path] = Layout.from_json(FileAccess.get_file_as_string(path), rel_txt_path)
	return _layouts[path]


func read_json(rel_path: String) -> Variant:
	var path := resolve(rel_path)
	if path == "":
		return null
	return JSON.parse_string(FileAccess.get_file_as_string(path))


func _scan(abs_dir: String, rel_dir: String, from_pack := false, keep_size := false) -> void:
	var dir := DirAccess.open(abs_dir)
	if dir == null:
		return
	dir.list_dir_begin()
	var name := dir.get_next()
	while name != "":
		var abs_path := abs_dir.path_join(name)
		var rel := name if rel_dir == "" else rel_dir + "/" + name
		if dir.current_is_dir():
			if not name.begins_with("."):
				_scan(abs_path, rel, from_pack, keep_size)
		else:
			var key := rel.to_lower()
			if from_pack and key == AssetPacks.PACK_META_NAME:
				name = dir.get_next()
				continue
			if keep_size:
				# _lookup parte de .png y busca los demas formatos: el original puede tener otra extension.
				var image := key.get_extension() in ["webp", "jpg", "jpeg"]
				var previous := _lookup(key.get_basename() + ".png" if image else key)
				if previous != "": _replaced[abs_path] = _replaced.get(previous, previous)
			_index[key] = abs_path
			if from_pack:
				_pack_paths[abs_path] = true
				# Permite que un pack en .webp/.jpg sobreescriba un .png de data/, y .ogg a .wav.
				for ext in [".webp", ".jpg", ".jpeg"]:
					if key.ends_with(ext):
						_index[key.trim_suffix(ext) + ".png"] = abs_path
						break
				if key.ends_with(".ogg"):
					_index[key.trim_suffix(".ogg") + ".wav"] = abs_path
		name = dir.get_next()
