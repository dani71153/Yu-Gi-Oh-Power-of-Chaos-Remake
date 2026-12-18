class_name RivalDecks
extends RefCounted
## Decks de la IA de Yugi: los del juego, los de RivalDeckChoice.YUGI y los del jugador.
## Cada uno se nombra como en Game.rival_deck: "yugi/file/cpu01.json", "deck:magos" o "mine:3".
## Los del jugador, los que estan en juego y los ya vistos se guardan en rival_decks.json,
## junto a la partida.

const MINE_PREFIX := "mine:"
const ORIGINALS := ["01", "02", "03", "04", "j", "jj", "k", "kk"]
const MAIN_MIN := 40
const MAIN_MAX := 80
const FUSION_MAX := 15
const NAME_MAX := 22
## Cartas que la CPU original lleva encima y no juega nunca, o casi nunca (duel_ai.gd lo corrige).
const NEVER_USED := [319, 328, 688, 1016]   # Stop Defense, Dragon Capture Jar, Reverse Trap, Castle Walls
const EQUIP_FIRST := 300
const EQUIP_LAST := 327
const POLYMERIZATION := 1003

static var _data := {}
static var _loaded_from := ""


static func _path() -> String:
	return Paths.save_dir.path_join("rival_decks.json")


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


static func original_key(suffix: String) -> String:
	return "yugi/file/cpu%s.json" % suffix


static func is_mine(key: String) -> bool:
	return key.begins_with(MINE_PREFIX)


static func is_new(key: String) -> bool:
	return key.begins_with(RivalDeckChoice.YUGI_PREFIX)


static func mine() -> Array[String]:
	var keys: Array[String] = []
	for deck in data()["decks"]: keys.append(MINE_PREFIX + str(int(deck["id"])))
	return keys


static func originals() -> Array[String]:
	var keys: Array[String] = []
	for suffix: String in ORIGINALS: keys.append(original_key(suffix))
	return keys


static func news() -> Array[String]:
	var keys: Array[String] = []
	for name: String in RivalDeckChoice.YUGI: keys.append(RivalDeckChoice.YUGI_PREFIX + name)
	return keys


static func all() -> Array[String]:
	return mine() + news() + originals()


static func _entry(key: String) -> Dictionary:
	for deck in data()["decks"]:
		if MINE_PREFIX + str(int(deck["id"])) == key: return deck
	return {}


## {"main", "side", "fusion"} con ids internos; vacio si no existe.
static func deck(key: String) -> Dictionary:
	if is_new(key): return RivalDeckChoice.yugi_deck(key, LauncherSettings.fair_shuffle)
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


# --- cuales estan en juego ---------------------------------------------------------------------

## Los que pueden tocar segun el ajuste "Decks de Yugi"; un deck incompleto no entra nunca.
static func enabled() -> Array[String]:
	var keys: Array[String] = []
	match LauncherSettings.rival_decks:
		"original": keys = originals()
		"mixed": keys = all()
		"new": keys = mine() + news()
		_:
			for key in all():
				if key in data()["on"]: keys.append(key)
	return keys.filter(func(key: String) -> bool: return not is_mine(key) or valid(key))


static func set_enabled(key: String, on: bool) -> void:
	var keys := enabled()
	if on and key not in keys: keys.append(key)
	elif not on: keys.erase(key)
	_store_enabled(keys)


## Guarda la lista y deja el ajuste en el valor que le corresponde, o en "custom".
static func _store_enabled(keys: Array[String]) -> void:
	data()["on"] = keys.duplicate()
	LauncherSettings.rival_decks = "custom"
	for mode: String in ["original", "mixed", "new"]:
		LauncherSettings.rival_decks = mode
		var same := enabled()
		if same.size() == keys.size() and same.all(func(key: String) -> bool: return key in keys): break
		LauncherSettings.rival_decks = "custom"
	save()
	LauncherSettings.save_preferences()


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
	if key == "" or is_mine(key) or key in data()["seen"]: return
	data()["seen"].append(key)
	save()


## Los del jugador siempre se ven: los ha hecho el.
static func hidden(key: String) -> bool:
	return LauncherSettings.rival_hidden and not is_mine(key) and key not in data()["seen"]


# --- resumen -----------------------------------------------------------------------------------

## [monstruos, magias, trampas] del mazo principal.
static func counts(contents: Dictionary) -> Array[int]:
	var out: Array[int] = [0, 0, 0]
	for id: int in contents.get("main", []):
		match str(CardDB.by_id(id).get("category", "")):
			"spell": out[1] += 1
			"trap": out[2] += 1
			_: out[0] += 1
	return out


## Carta que representa al deck: su monstruo de mas ATK; Exodia si lleva las cinco piezas.
static func star(contents: Dictionary) -> int:
	var main: Array = contents.get("main", [])
	if [16, 17, 18, 19, 20].all(func(id: int) -> bool: return id in main): return 20
	var best := -1
	var attack := -9999
	for id: int in main:
		var card := CardDB.by_id(id)
		if card.get("category", "") != "monster": continue
		# Sin un monstruo grande, las copias pesan: asi la portada representa al deck.
		var value := int(card["atk"])
		if value < 2000: value = value + 250 * (main.count(id) - 1) - 2000
		if value > attack:
			best = id
			attack = value
	return best


## Cartas del deck que la CPU no sabra aprovechar con los ajustes actuales.
static func unused_cards(contents: Dictionary) -> Array[int]:
	var out: Array[int] = []
	for id: int in contents.get("main", []):
		if id in out: continue
		if id == POLYMERIZATION:
			if contents.get("fusion", []).is_empty(): out.append(id)
		elif not LauncherSettings.smart_cards and (id in NEVER_USED or (id >= EQUIP_FIRST and id <= EQUIP_LAST)):
			out.append(id)
	return out
