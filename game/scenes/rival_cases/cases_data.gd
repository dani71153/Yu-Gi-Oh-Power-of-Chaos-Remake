extends RefCounted
## Decks de la IA de Kaiba: los 19 del juego y los del jugador. Solo datos; la pantalla es cases_kaiba.gd.
## Cada uno se nombra como en Game.rival_deck: "kaiba/file/kaiba_j.json" o "kmine:3". Los del jugador, los que
## estan en juego y los ya vistos se guardan en rival_decks_kaiba.json, junto a la partida.

const GAME := "kaiba"
const FOLDER := "kaiba/file/"
const MINE_PREFIX := "kmine:"
const MAIN_MIN := 40
const MAIN_MAX := 80
const FUSION_MAX := 15
const NAME_MAX := 26                     # cabe «Attaque de la main (copie)»
## Los del juego, en el orden de la estanteria: la carta de la ventana de su maletin, su dificultad y, si es otra, la
## carta de la tapa.
## Los de dificultad 3 llevan cartas de Yugi: como en el original, Kaiba no los usa hasta que tienes alguna.
const DECKS := {
	"kaiba_j": ["Destiny Board", 0], "kaiba_jj": ["Serpent Night Dragon", 0],
	"kaiba_gensaku": ["Battle Ox", 1, "Blue-Eyes White Dragon"], "kaiba_equip": ["Maha Vailo", 1], "kaiba_hand": ["Robbin' Goblin", 1],
	"kaiba_fusion": ["Thunder Dragon", 1], "kaiba_deck": ["Gravekeeper's Servant", 1], "kaiba_blueeyes": ["Blue-Eyes White Dragon", 1],
	"kaiba_inifu": ["Giant Germ", 1], "kaiba_dragon": ["Barrel Dragon", 1],
	"kaiba_k": ["La Jinn the Mystical Genie of the Lamp", 2], "kaiba_kk": ["Ancient Lamp", 2], "kaiba_kkk": ["Vorse Raider", 2],
	"yk_bokori": ["Summoned Skull", 1], "yk_kongo": ["Trap Hole", 1], "yk_counter": ["Seiyaryu", 1],
	"yk_k": ["Wall of Illusion", 3], "yk_kk": ["Ushi Oni", 3], "yk_kkk": ["Magician of Faith", 3],
}
const LEVELS := ["easy", "normal", "hard", "expert"]

static var _data := {}
static var _loaded_from := ""


static func _path() -> String:
	return Paths.save_dir.path_join("rival_decks_kaiba.json")


static func data() -> Dictionary:
	if _loaded_from != _path():
		_loaded_from = _path()
		var read: Variant = JSON.parse_string(FileAccess.get_file_as_string(_path())) if FileAccess.file_exists(_path()) else null
		_data = read if read is Dictionary else {}
		for key in ["decks", "on", "seen"]:
			if not _data.get(key) is Array: _data[key] = []
		_data["decks"] = _data["decks"].filter(func(deck: Variant) -> bool:
			return deck is Dictionary and deck.get("main") is Array and deck.get("fusion") is Array and deck.has("id"))
	return _data


## Se escribe aparte y se renombra: un corte no deja los decks a medias.
static func save() -> bool:
	DirAccess.make_dir_recursive_absolute(Paths.save_dir)
	var temporary := _path() + ".tmp"
	var file := FileAccess.open(temporary, FileAccess.WRITE)
	if file == null: return false
	file.store_string(JSON.stringify(data(), "\t"))
	file.close()
	return DirAccess.rename_absolute(temporary, _path()) == OK


static func original_key(name: String) -> String:
	return "%s%s.json" % [FOLDER, name]


static func short_name(key: String) -> String:
	return key.get_file().get_basename()


static func is_mine(key: String) -> bool:
	return key.begins_with(MINE_PREFIX)


## Si `key` es un deck de Kaiba: los de Yugi van por RivalDecks.
static func owns(key: String) -> bool:
	return is_mine(key) or key.begins_with(FOLDER)


static func mine() -> Array[String]:
	var keys: Array[String] = []
	for deck in data()["decks"]: keys.append(MINE_PREFIX + str(int(deck["id"])))
	return keys


static func originals() -> Array[String]:
	var keys: Array[String] = []
	for name: String in DECKS: keys.append(original_key(name))
	return keys


static func all() -> Array[String]:
	return mine() + originals()


static func _entry(key: String) -> Dictionary:
	for deck in data()["decks"]:
		if MINE_PREFIX + str(int(deck["id"])) == key: return deck
	return {}


## {"main", "side", "fusion"} con ids internos; vacio si no existe.
static func deck(key: String) -> Dictionary:
	var source: Variant = _entry(key) if is_mine(key) else Assets.read_json(key)
	if not source is Dictionary or source.is_empty(): return {}
	var out := {}
	for zone in ["main", "side", "fusion"]:
		out[zone] = source.get(zone, []).map(func(id: Variant) -> int: return int(id))
	return out


static func deck_name(key: String) -> String:
	return str(_entry(key).get("name", ""))


static func valid(key: String) -> bool:
	var size: int = deck(key).get("main", []).size()
	return size >= MAIN_MIN and size <= MAIN_MAX


static func level(key: String) -> int:
	return -1 if is_mine(key) else int(DECKS.get(short_name(key), ["", 1])[1])


## Si Kaiba puede sacarlo al azar. Los que llevan cartas de Yugi esperan a que tengas alguna.
static func available(key: String) -> bool:
	if is_mine(key): return valid(key)
	return not short_name(key).begins_with("yk_") or Game.has_previous_cards(GAME)


# --- cuales estan en juego ---------------------------------------------------------------------

## Los que pueden tocar segun el ajuste «Decks de Kaiba».
static func enabled() -> Array[String]:
	var keys: Array[String] = []
	match LauncherSettings.kaiba_decks:
		"original":
			for name: String in RivalDeckChoice.KAIBA[int(Game.has_previous_cards(GAME))]: keys.append(original_key(name))
		"mixed": keys = all()
		_:
			for key in all():
				if key in data()["on"]: keys.append(key)
	return keys.filter(available)


static func set_enabled(key: String, on: bool) -> void:
	var keys := enabled()
	if on and key not in keys: keys.append(key)
	elif not on: keys.erase(key)
	_store_enabled(keys)


## Guarda la lista y deja el ajuste en el valor que le corresponde, o en "custom".
static func _store_enabled(keys: Array[String]) -> void:
	data()["on"] = keys.duplicate()
	for mode: String in ["original", "mixed", "custom"]:
		LauncherSettings.kaiba_decks = mode
		var same := enabled()
		if same.size() == keys.size() and same.all(func(key: String) -> bool: return key in keys): break
	save()
	LauncherSettings.save_preferences()


## `original` es el mazo que sacaria el juego original: marca la dificultad segun la coleccion y la racha. Elige entre
## los que estan en juego los de esa dificultad, o cualquiera si no hay; los del jugador valen para todas. No repite `last`.
static func choose(original: String, last: String, draw: Callable) -> String:
	var ready := enabled()
	var wanted := mini(level(original), 2)
	var pool: Array[String] = ready.filter(func(key: String) -> bool: return is_mine(key) or mini(level(key), 2) == wanted)
	if pool.is_empty() or pool == [last]: pool = ready.duplicate()
	if pool.size() > 1: pool.erase(last)
	return original if pool.is_empty() else pool[int(draw.call()) % pool.size()]


# --- decks del jugador -------------------------------------------------------------------------

## Crea un deck, en juego si ya esta completo, y devuelve su clave.
static func create(name: String, source := {}) -> String:
	var keys := enabled()
	var id := 1
	for entry in data()["decks"]: id = maxi(id, int(entry["id"]) + 1)
	data()["decks"].push_front({"id": id, "name": name.left(NAME_MAX),
		"main": source.get("main", []).duplicate(), "fusion": source.get("fusion", []).duplicate()})
	var key := MINE_PREFIX + str(id)
	if valid(key): keys.append(key)
	_store_enabled(keys)
	return key


static func update(key: String, name: String, contents: Dictionary) -> bool:
	var entry := _entry(key)
	if entry.is_empty(): return false
	var keys := enabled()
	var was_valid := valid(key)
	entry["name"] = name.strip_edges().left(NAME_MAX)
	entry["main"] = contents["main"].duplicate()
	entry["fusion"] = contents["fusion"].duplicate()
	# Al completarlo entra en juego; si deja de estar completo, sale.
	if not valid(key): keys.erase(key)
	elif not was_valid and key not in keys: keys.append(key)
	_store_enabled(keys)
	return save()


static func remove(key: String) -> void:
	var keys := enabled()
	keys.erase(key)
	data()["decks"].erase(_entry(key))
	_store_enabled(keys)


# --- visibilidad -------------------------------------------------------------------------------

static func mark_seen(key: String) -> void:
	if not key.begins_with(FOLDER) or key in data()["seen"]: return
	data()["seen"].append(key)
	save()


## Los del jugador siempre se ven: los ha hecho el.
static func hidden(key: String) -> bool:
	return LauncherSettings.rival_hidden and not is_mine(key) and key not in data()["seen"]


# --- resumen -----------------------------------------------------------------------------------

## Las cartas en el orden de la espuma: monstruos de mas a menos ATK, magias, trampas y, al final, las fusiones.
static func sorted_cards(contents: Dictionary) -> Array[int]:
	var out: Array[int] = []
	for zone: String in ["main", "fusion"]:
		var ids: Array = contents.get(zone, []).duplicate()
		var rank := {}
		for id: int in ids:
			var card := CardDB.by_id(id)
			rank[id] = [maxi(0, ["monster", "spell", "trap"].find(str(card.get("category", "")))), -int(card.get("atk", 0)), CardDB.name_of(id), id]
		ids.sort_custom(func(a: int, b: int) -> bool: return rank[a] < rank[b])
		out.append_array(ids)
	return out


## La carta de la ventana del maletin; en los del jugador, su monstruo de mas ATK.
static func cover(key: String, contents: Dictionary) -> int:
	return _named(contents, DECKS[short_name(key)][0]) if key.begins_with(FOLDER) else RivalDecks.star(contents)


## La carta que sale en grande en la tapa.
static func hero(key: String, contents: Dictionary) -> int:
	return _named(contents, DECKS[short_name(key)][-1]) if key.begins_with(FOLDER) and DECKS[short_name(key)].size() > 2 else cover(key, contents)


static func _named(contents: Dictionary, name: String) -> int:
	for id: int in contents.get("main", []):
		if CardDB.name_of(id, "eng") == name: return id
	return RivalDecks.star(contents)
