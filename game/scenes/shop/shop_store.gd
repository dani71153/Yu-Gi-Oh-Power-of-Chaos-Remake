extends RefCounted
## Tienda de cartas de Kaiba: créditos, precios, deseadas, ventas y lo que paga cada duelo. Solo datos; la
## pantalla es shop_kaiba.gd. Se guarda en la partida, en SaveData.data["shop"]:
##   credits  saldo
##   wishes   id -> copias que se quieren; la primera carta de cada premio sale de aqui
##   beaten   mazos del rival ya vencidos, para pagar su primera vez y poder completarlos
## La coleccion es la de siempre, comun a los juegos. Con «Tienda» en No, nada de esto se usa.

const Rivals := preload("res://scenes/rival_cases/cases_data.gd")
const LIMITS := preload("res://core/native_card_limits.gd")
const GAME := "kaiba"
## Precios por rango: lo decide la propia carta (ataque, nivel y efecto); las limitadas a una copia, el mas alto.
const PRICES := [100, 400, 1000, 2000]
const TOP_PRICE := 2000
const WIN := 1000
const LOSS := 400
const FIRST_WIN := 1000
const HEALTHY := 200
const HEALTHY_LP := 4000
const COPIES := 3
const MAX_CREDITS := 9999999

## Lo que ha ido pagando el match en curso: [{"key", "count", "value", "deck"}].
static var _match_rows: Array[Dictionary] = []


static func enabled(game: String) -> bool:
	return game == GAME and LauncherSettings.card_shop and not Paths.android_platform()


static func data() -> Dictionary:
	var shop: Dictionary = SaveData.data.get_or_add("shop", {})
	for pair: Array in [["credits", 0], ["wishes", {}], ["beaten", []]]: shop.get_or_add(pair[0], pair[1])
	return shop


static func credits() -> int:
	return int(data()["credits"])


static func earn(amount: int) -> void:
	data()["credits"] = clampi(credits() + amount, 0, MAX_CREDITS)


# --- cartas ------------------------------------------------------------------------------------------

## Todo lo que se vende: las cartas que Kaiba puede usar. Monstruos de mas a menos ATK, magias y trampas.
static func catalogue() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for card in CardDB.usable_in(GAME):
		if card["image"] != null and limit(int(card["internal_id"])) > 0: out.append(card)
	var rank := {}
	for card in out: rank[card["internal_id"]] = [["monster", "spell", "trap"].find(str(card["category"])), -int(card["atk"]), CardDB.text(card, "names").to_lower()]
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return rank[a["internal_id"]] < rank[b["internal_id"]])
	return out


static func price(card: Dictionary) -> int:
	var id := int(card["internal_id"])
	if id in LIMITS.OLD_LIMITED: return TOP_PRICE
	match str(card["category"]):
		"spell": return PRICES[1]
		"trap": return PRICES[2]
	var atk := int(card["atk"])
	var level := int(card["level"])
	var kind := str(card.get("monster_kind", "normal"))
	# Ataque desde el que sube de rango, segun cuanto cuesta invocarlo.
	var steps := [1500, 1800] if level <= 4 else [2000, 2300] if level <= 6 else [1900, 2300, 2800]
	if kind == "fusion": steps = [1800, 2400, 3500]
	var rank := 0
	for step: int in steps: rank += int(atk >= step)
	if kind in ["effect", "ritual"]: rank += 1
	return PRICES[mini(rank, PRICES.size() - 1)]


static func owned(id: int) -> int:
	return SaveData.card_count(id)


## Copias que admite un mazo: mas no sirven, asi que no se venden.
static func limit(id: int) -> int:
	return LIMITS.copy_limit(GAME, id, SaveData.data.get("native_system", {}))


static func room(id: int) -> int:
	return maxi(0, limit(id) - owned(id))


## Compra y guarda. `order` es id -> copias. Devuelve false, sin tocar nada, si no alcanza.
static func buy(order: Dictionary) -> bool:
	var total := cost(order)
	if order.is_empty() or total > credits(): return false
	earn(-total)
	for id: int in order:
		SaveData.add_card(id, int(order[id]))
		fulfil(id, int(order[id]))
	return true


static func cost(order: Dictionary) -> int:
	var total := 0
	for id: int in order: total += price(CardDB.by_id(id)) * int(order[id])
	return total


## Lo que pasa de tres copias: id -> cuantas sobran.
static func extras() -> Dictionary:
	var out := {}
	for card in CardDB.usable_in(GAME):
		var id := int(card["internal_id"])
		if card["image"] != null and owned(id) > COPIES: out[id] = owned(id) - COPIES
	return out


static func resale(order: Dictionary) -> int:
	return cost(order) / 2


static func sell(order: Dictionary) -> int:
	var paid := resale(order)
	for id: int in order: SaveData.add_card(id, -mini(int(order[id]), maxi(0, owned(id) - COPIES)))
	earn(paid)
	return paid


# --- deseadas ----------------------------------------------------------------------------------------

static func wished(id: int) -> int:
	return int(data()["wishes"].get(str(id), 0))


static func wish(id: int, copies: int) -> void:
	var wishes: Dictionary = data()["wishes"]
	if copies <= 0: wishes.erase(str(id))
	else: wishes[str(id)] = copies


## Ha llegado una copia: se descuenta de lo que se deseaba.
static func fulfil(id: int, copies := 1) -> void:
	if wished(id) > 0: wish(id, mini(wished(id) - copies, room(id)))


static func wish_list() -> Array[int]:
	var out: Array[int] = []
	for key: String in data()["wishes"]:
		if CardDB.is_usable(int(key), GAME) and room(int(key)) > 0: out.append(int(key))
	return out


## La primera carta del premio es una deseada, si queda alguna.
static func wish_first(prizes: Array) -> void:
	var wishes := wish_list()
	if prizes.is_empty() or wishes.is_empty(): return
	for i in prizes.size():
		if int(prizes[i]["id"]) in wishes:
			prizes.push_front(prizes.pop_at(i))
			prizes[0]["wish"] = true
			return
	var id := wishes[UiRandom.draw_mod(wishes.size())]
	prizes[0] = {"id": id, "new": owned(id) == 0, "wish": true}


# --- lo que paga un duelo ----------------------------------------------------------------------------

## Paga el duelo que acaba de terminar y apunta por que. `result`: 1 gana el jugador, 2 pierde, 3 empate.
static func pay_duel(result: int, life: int, surrendered: bool, rival_deck: String, match_duel: int) -> void:
	if match_duel <= 1: _match_rows.clear()
	if surrendered: return
	var times := LauncherSettings.shop_credits
	_note({1: "win", 2: "lose", 3: "draw"}.get(result, "draw"), (WIN if result == 1 else LOSS) * times)
	if result != 1: return
	# Los mazos que se inventa el jugador no cuentan: crear uno tras otro daria la prima cada vez.
	var key := rival_deck.get_file().get_basename() if not Rivals.is_mine(rival_deck) else ""
	var beaten: Array = data()["beaten"]
	if key != "" and key not in beaten:
		beaten.append(key)
		_note("first", FIRST_WIN * times, key)
	if life > HEALTHY_LP: _note("healthy", HEALTHY * times)


static func _note(key: String, value: int, deck := "") -> void:
	earn(value)
	for row in _match_rows:
		if row["key"] == key and row["deck"] == deck:
			row["count"] += 1
			row["value"] += value
			return
	_match_rows.append({"key": key, "count": 1, "value": value, "deck": deck})


## Filas del panel final, con las cartas repetidas del premio, que se venden solas.
static func statement(sold := 0, paid := 0) -> Array[Dictionary]:
	var out: Array[Dictionary] = _match_rows.duplicate(true)
	if sold > 0: out.append({"key": "sold", "count": sold, "value": paid, "deck": ""})
	return out


static func has_statement() -> bool:
	return not _match_rows.is_empty()


## Guarda en la coleccion las cartas del premio; la cuarta copia se cambia por créditos. Devuelve [vendidas, cobrado].
static func collect(prizes: Array) -> Array[int]:
	var spare := {}
	for prize: Dictionary in prizes:
		var id := int(prize["id"])
		if owned(id) >= COPIES:
			spare[id] = int(spare.get(id, 0)) + 1
			prize["sold"] = true
			continue
		SaveData.add_card(id)
		fulfil(id)
	var paid := resale(spare)
	earn(paid)
	var sold := 0
	for id: int in spare: sold += int(spare[id])
	return [sold, paid]


# --- mazos -------------------------------------------------------------------------------------------

static func beaten_decks() -> Array:
	return data()["beaten"]


## Mazo por el que se pregunta: {"key", "name", "rival", "cards": [ids]}. Vacio si no se puede leer.
static func rival_deck(key: String) -> Array[int]:
	var raw: Variant = Assets.read_json("%s/file/%s.json" % [GAME, key])
	return _ids(raw) if raw is Dictionary else ([] as Array[int])


static func decks_dir() -> String:
	return Paths.save_dir.path_join("decks")


static func own_decks() -> PackedStringArray:
	var out := PackedStringArray()
	if DirAccess.dir_exists_absolute(decks_dir()):
		for file in DirAccess.get_files_at(decks_dir()):
			if file.get_extension().to_lower() == "ydc": out.append(file.get_basename())
	out.sort()
	return out


static func own_deck(name: String) -> Array[int]:
	return _ids(Ydc.load(decks_dir().path_join(name + ".ydc")))


static func save_rival_deck(key: String, name: String) -> bool:
	var raw: Variant = Assets.read_json("%s/file/%s.json" % [GAME, key])
	if not raw is Dictionary: return false
	var deck := {}
	for zone: String in ["main", "fusion", "side"]: deck[zone] = raw.get(zone, []).map(func(id: Variant) -> int: return int(id))
	return Ydc.save(decks_dir().path_join(name.validate_filename() + ".ydc"), deck, SaveData.deck_file_header())


## Cartas del mazo que la tienda conoce: monstruos de mas a menos ATK, magias, trampas.
static func _ids(deck: Dictionary) -> Array[int]:
	var out: Array[int] = []
	for zone: String in ["main", "fusion", "side"]:
		for id: Variant in deck.get(zone, []):
			if CardDB.is_usable(int(id), GAME) and CardDB.by_id(int(id))["image"] != null: out.append(int(id))
	var rank := {}
	for id in out:
		var card := CardDB.by_id(id)
		rank[id] = [["monster", "spell", "trap"].find(str(card["category"])), -int(card["atk"]), CardDB.text(card, "names"), id]
	out.sort_custom(func(a: int, b: int) -> bool: return rank[a] < rank[b])
	return out


## Lo que falta para tener `cards`: id -> copias, sin pasar de lo que se puede comprar.
static func missing(cards: Array[int]) -> Dictionary:
	var need := {}
	for id in cards: need[id] = int(need.get(id, 0)) + 1
	for id: int in need.keys():
		need[id] = mini(int(need[id]) - owned(id), room(id))
		if need[id] <= 0: need.erase(id)
	return need


## De lo que falta, lo que se puede pagar empezando por lo mas barato.
static func affordable(need: Dictionary) -> Dictionary:
	var copies: Array = []
	for id: int in need:
		for i in int(need[id]): copies.append([price(CardDB.by_id(id)), id])
	copies.sort()
	var left := credits()
	var out := {}
	for copy: Array in copies:
		if copy[0] > left: break
		left -= copy[0]
		out[copy[1]] = int(out.get(copy[1], 0)) + 1
	return out


static func count(order: Dictionary) -> int:
	var total := 0
	for id: int in order: total += int(order[id])
	return total
