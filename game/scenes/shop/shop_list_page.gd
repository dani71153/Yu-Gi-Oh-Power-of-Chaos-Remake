extends "res://scenes/shop/shop_page.gd"
## Tienda de Kaiba: la lista de cartas, con la elegida sobre el pedestal. Filtros, busqueda por el nombre al
## escribir, cantidad y deseadas (la estrella; tambien con clic derecho en una carta).

const COLUMNS := 7
const PER_PAGE := 28
const CELL := Vector2(57, 82.6)
const TABS := ["all", "missing", "monsters", "spells", "traps", "wishes"]
const LESS := Rect2(24, 464, 26, 22)
const MORE := Rect2(226, 464, 26, 22)
const BUY := Rect2(24, 498, 228, 38)
const STAR := Rect2(232, 272, 22, 22)
const PREVIOUS := Rect2(640, 559, 24, 24)
const NEXT := Rect2(756, 559, 24, 24)
const LEFT := Rect2(20, 559, 156, 24)
const RIGHT := Rect2(184, 559, 156, 24)
const STAND := Vector2(138, 150)
const ACCENTS := {"á": "a", "à": "a", "â": "a", "ä": "a", "é": "e", "è": "e", "ê": "e", "ë": "e", "í": "i", "ì": "i", "î": "i", "ï": "i", "ó": "o", "ò": "o", "ô": "o", "ö": "o", "ú": "u", "ù": "u", "û": "u", "ü": "u", "ñ": "n", "ç": "c", "ß": "ss"}

static var _last := {"tab": 0, "pick": -1}   # donde se quedo la ultima vez

var pick := -1
var amount := 1
var search := ""
var only: Array[int] = []                # «Elegir de una en una»: solo estas
var _all: Array[Dictionary] = []
var _names := {}                         # id -> nombre sin acentos, para buscar
var _tab := 0
var _ids: Array[int] = []                # lo que pasa el filtro
var _first := 0                          # pagina
var _stand: Card
var _clock := 0.0
var _held := false                       # una animacion se ocupa del pedestal


func setup(the_shop: Node2D) -> void:
	super(the_shop)
	_all = Store.catalogue()
	for card in _all: _names[int(card["internal_id"])] = _plain(CardDB.text(card, "names"))
	_stand = Card.new()
	add_child(_stand)
	_tab = _last["tab"]
	_filter()
	pick = _last["pick"] if _last["pick"] in _ids else (_ids[0] if not _ids.is_empty() else int(_all[0]["internal_id"]))
	_first = maxi(0, _ids.find(pick)) / PER_PAGE
	_load()
	_dress()


static func _plain(value: String) -> String:
	value = value.to_lower()
	for letter: String in ACCENTS: value = value.replace(letter, ACCENTS[letter])
	return value


# --- lista -------------------------------------------------------------------------------------------

func _passes(card: Dictionary, tab: int) -> bool:
	var id := int(card["internal_id"])
	match TABS[tab]:
		"missing": return shop.owned(id) == 0
		"monsters": return card["category"] == "monster"
		"spells": return card["category"] == "spell"
		"traps": return card["category"] == "trap"
		"wishes": return Store.wished(id) > 0
	return true


func _filter() -> void:
	_ids.clear()
	var wanted := _plain(search)
	for card in _all:
		var id := int(card["internal_id"])
		if not only.is_empty():
			if id not in only: continue
		elif not _passes(card, _tab): continue
		if wanted == "" or wanted in _names[id]: _ids.append(id)
	_first = clampi(_first, 0, maxi(0, _pages() - 1))


func _pages() -> int:
	return maxi(1, ceili(float(_ids.size()) / PER_PAGE))


func _seen(page := _first) -> Array[int]:
	return _ids.slice(page * PER_PAGE, (page + 1) * PER_PAGE)


func _load() -> void:
	_ask([pick] + _seen(), _seen(_first + 1))
	queue_redraw()


## Casilla de una carta, o vacio si no esta a la vista.
func cell_of(id: int) -> Rect2:
	var at := _seen().find(id)
	return _cell(at) if at >= 0 else Rect2()


static func _cell(i: int) -> Rect2:
	return Rect2(Vector2(279 + i % COLUMNS * 72.6, 77 + i / COLUMNS * 117.4), CELL)


func show_only(ids: Array[int]) -> void:
	only = ids
	search = ""
	_first = 0
	_filter()
	if not _ids.is_empty(): _put(_ids[0])
	_load()


func refresh() -> void:
	# Las pestañas que dependen de lo que tienes se rehacen al volver, no mientras se compra.
	_dress()
	queue_redraw()


func open_tab(i: int) -> void:
	_tab = i
	only = []
	search = ""
	_first = 0
	_last["tab"] = i
	_filter()
	_load()


func turn(step: int) -> void:
	var next := clampi(_first + step, 0, _pages() - 1)
	if next == _first: return
	_first = next
	Audio.play_sfx("kaiba/voice/internal/cursor.wav")
	_load()


# --- la elegida --------------------------------------------------------------------------------------

func choose(id: int) -> void:
	if id == pick: return
	var old := shop.card_art(pick) as Texture2D
	_put(id)
	Audio.play_sfx("kaiba/voice/internal/cursor.wav")
	shop.play_pick(id, old, cell_of(id))


func _put(id: int) -> void:
	pick = id
	_last["pick"] = id
	amount = 1
	_dress()
	queue_redraw()


func hold(held: bool) -> void:
	_held = held
	_stand.visible = not held


func _dress() -> void:
	_stand.set_art(shop.card_art(pick))
	amount = clampi(amount, 1, maxi(1, room()))


## Copias que aun se pueden comprar, segun lo que se ve en la pagina.
func room() -> int:
	return maxi(0, Store.limit(pick) - shop.owned(pick))


func _process(delta: float) -> void:
	super(delta)
	_clock += delta
	if _held: return
	var look := {"hologram": 1.0 if room() > 0 else 0.0, "clock": _clock}
	look.merge(shop.stand_look, true)
	_stand.pose(STAND, 184.0, look)


# --- entrada -----------------------------------------------------------------------------------------

func spots() -> Dictionary:
	var out := super()
	for i in TABS.size(): out["tab_%d" % i] = Rect2(272 + i * 86.2, 44, 82.4, 20)
	if room() > 0: out["star"] = STAR
	if amount > 1: out["less"] = LESS
	if amount < room(): out["more"] = MORE
	if room() > 0: out["buy"] = BUY
	out["decks"] = LEFT
	out["sell"] = RIGHT
	if _first > 0: out["previous"] = PREVIOUS
	if _first < _pages() - 1: out["next"] = NEXT
	var seen := _seen()
	for i in seen.size(): out["card_%d" % seen[i]] = _cell(i).grow_individual(4, 3, 4, 22)
	return out


func act(name: String) -> void:
	if name.begins_with("card_"):
		choose(name.trim_prefix("card_").to_int())
		return
	match name:
		"star": _toggle(pick)
		"less", "more":
			amount = clampi(amount + (1 if name == "more" else -1), 1, room())
			Audio.play_sfx("kaiba/voice/internal/cursor.wav")
		"buy": shop.buy_card(pick, amount)
		"decks": shop.open_decks()
		"sell": shop.ask_sell()
		"previous": turn(-1)
		"next": turn(1)
		_:
			if name.begins_with("tab_"):
				Audio.play_sfx("kaiba/voice/internal/cursor.wav")
				open_tab(name.trim_prefix("tab_").to_int())
	queue_redraw()


func _toggle(id: int) -> void:
	if Store.wished(id) == 0 and Store.room(id) == 0: return
	Store.wish(id, 0 if Store.wished(id) > 0 else Store.room(id))
	Audio.play_sfx("kaiba/voice/internal/card_open.wav")
	shop.save()
	queue_redraw()


## Clic derecho: en una carta, la marca como deseada. Devuelve si hizo algo.
func second(at: Vector2) -> bool:
	var found := hit(at)
	if not found.begins_with("card_"): return false
	_toggle(found.trim_prefix("card_").to_int())
	return true


func key(event: InputEventKey) -> bool:
	match event.keycode:
		KEY_LEFT, KEY_RIGHT, KEY_UP, KEY_DOWN:
			_walk({KEY_LEFT: -1, KEY_RIGHT: 1, KEY_UP: -COLUMNS, KEY_DOWN: COLUMNS}[event.keycode])
		KEY_PAGEUP: turn(-1)
		KEY_PAGEDOWN: turn(1)
		KEY_ENTER, KEY_KP_ENTER:
			if room() > 0: shop.buy_card(pick, amount)
		KEY_BACKSPACE:
			if search == "": return false
			_look_for(search.left(-1))
		KEY_ESCAPE:
			if search == "" and only.is_empty(): return false
			only = []
			_look_for("")
		_:
			var letter := String.chr(event.unicode) if event.unicode >= 32 else ""
			if letter == "" or event.ctrl_pressed or event.alt_pressed or (letter == " " and search == ""): return false
			if search.length() < 24: _look_for(search + letter)
	return true


func _look_for(value: String) -> void:
	search = value
	_first = 0
	_filter()
	_load()


func _walk(step: int) -> void:
	if _ids.is_empty(): return
	var at := _ids.find(pick)
	at = 0 if at < 0 else clampi(at + step, 0, _ids.size() - 1)
	if at / PER_PAGE != _first:
		_first = at / PER_PAGE
		_load()
	choose(_ids[at])


# --- dibujo ------------------------------------------------------------------------------------------

func _draw() -> void:
	super()
	var rid := get_canvas_item()
	_title(Texts.text("title"))
	var missing := 0
	for card in _all: missing += int(shop.owned(int(card["internal_id"])) == 0)
	for i in TABS.size():
		var box := Rect2(272 + i * 86.2, 44, 82.4, 20)
		var on := i == _tab and only.is_empty()
		if on: Ink.part(rid, "tab_on", Rect2(box.position - Vector2(1, 1), Ink.PARTS["tab_on"].size))
		_sheen("tab_%d" % i, box, 5.0)
		var label: String = Texts.text(TABS[i])
		if "%d" in label: label = label % {"all": _all.size(), "missing": missing, "wishes": Store.wish_list().size()}[TABS[i]]
		Ink.words(rid, label, box.get_center() + Vector2(0, 0.4), 9.0, Ink.WHITE if on else Color("9fc4e8"), 0.5, 600, 76)
	_draw_pick(rid)
	var seen := _seen()
	for i in seen.size():
		if seen[i] == pick: Ink.part(rid, "cell_on", Rect2(_cell(i).position - Vector2(7, 7.6), Ink.PARTS["cell_on"].size))
	for i in seen.size(): _draw_cell(rid, seen[i], _cell(i))
	if seen.is_empty():
		var empty: String = Texts.text("no_wishes" if TABS[_tab] == "wishes" and search == "" and only.is_empty() else "none")
		var rows := Ink.lines_of(empty, 11.0, 360.0, 3, 600)
		for i in rows.size(): Ink.words(rid, rows[i], Vector2(530, 300 + i * 16), 11.0, Ink.SKY, 0.5)
	for pair: Array in [["decks", LEFT, "complete"], ["sell", RIGHT, "sell"]]:
		_sheen(pair[0], pair[1])
		Ink.words(rid, Texts.text(pair[2]), pair[1].get_center() + Vector2(0, 0.3), 10.5, Ink.INK, 0.5, 600, 144)
	for pair: Array in [["previous", PREVIOUS, "‹"], ["next", NEXT, "›"]]:
		_sheen(pair[0], pair[1])
		Ink.words(rid, pair[2], pair[1].get_center() - Vector2(0, 0.8), 15.0, Color(Ink.INK, 1.0 if spots().has(pair[0]) else 0.35), 0.5)
	Ink.words(rid, "%d / %d" % [_first + 1, _pages()], Vector2(710, 571.3), 10.5, Ink.SOFT, 0.5)
	var times := LauncherSettings.shop_credits
	if search != "": Ink.words(rid, str(Texts.text("search")) % (search + "_"), Vector2(356, 571.3), 11.0, Ink.GOLD, 0.0, 700, 270)
	else: Ink.words(rid, str(Texts.text("earn")) % [Ink.number(Store.WIN * times), Ink.number(Store.LOSS * times)], Vector2(356, 571.3), 9.5, Ink.SKY, 0.0, 600, 270)


func _draw_cell(rid: RID, id: int, box: Rect2) -> void:
	_flat(id, box)
	if hovered == "card_%d" % id and id != pick: draw_rect(box.grow(1.2), Color(0.5, 0.9, 1.0, 0.9), false, 1.4, true)
	Ink.price(rid, Ink.number(Store.price(CardDB.by_id(id))), Vector2(box.get_center().x, box.end.y + 13), 9.5, Ink.WHITE if id == pick else Ink.PALE)
	if Store.wished(id) > 0: Ink.star(rid, Vector2(box.end.x - 5, box.position.y + 6), 7.0)
	var have: int = shop.owned(id)
	if have == 0: return
	var corner := box.end + Vector2(1, 1)
	var tab := PackedVector2Array([corner + Vector2(-18, 0), corner + Vector2(-18, -9.3), corner + Vector2(-14, -14), corner + Vector2(0, -14), corner])
	draw_colored_polygon(tab, Color("0a2b57"))
	tab.append(tab[0])
	draw_polyline(tab, Color("39e0ff"), 0.7, true)
	Ink.words(rid, "×%d" % have, Vector2(box.end.x - 7.5, box.end.y - 5.7), 9.5, Ink.WHITE, 0.5, 700)


func _draw_pick(rid: RID) -> void:
	var card := CardDB.by_id(pick)
	var left := room()
	Ink.words(rid, CardDB.text(card, "names"), Vector2(24, 284), 15.0, Ink.WHITE, 0.0, 700, 200)
	if left > 0:
		if Store.wished(pick) > 0: Ink.star(rid, Vector2(242, 283), 8.0)
		else: Ink.star(rid, Vector2(242, 283), 8.0, Color(0.55, 0.75, 0.95, 0.75 if hovered == "star" else 0.28))
	var monster: bool = card["category"] == "monster"
	var kind := CardDB.type_text(card).trim_prefix("[").trim_suffix("]")
	var line := kind
	if monster: line = " · ".join([str(Texts.text("level")) % int(card["level"]), kind, str(Texts.text("attributes").get(str(card["attribute"]), ""))])
	Ink.words(rid, line, Vector2(24, 304), 9.0, Ink.SKY, 0.0, 600, 166 if monster else 228)
	if monster: Ink.words(rid, "%d / %d" % [card["atk"], card["defense"]], Vector2(252, 304), 10.0, Ink.WHITE, 1.0, 700)
	Ink.paragraph(rid, CardDB.text(card, "descriptions"), Vector2(24, 335), 8.8, 228.0, 6, 13.0)
	var cost := Store.price(card)
	Ink.words(rid, Texts.text("price"), Vector2(32, 423.4), 9.5, Ink.LINE)
	var value := Ink.number(cost)
	Ink.coin(rid, Vector2(238 - Ink.width(value, 11.0, 700) - 7, 423), 5.2)
	Ink.words(rid, value, Vector2(244, 423.4), 11.0, Ink.WHITE, 1.0, 700)
	Ink.words(rid, Texts.text("owned"), Vector2(32, 445.4), 9.5, Ink.LINE)
	var have: int = shop.owned(pick)
	Ink.words(rid, str(Texts.text("of")) % [have, Store.limit(pick)], Vector2(244, 445.4), 10.5, Ink.GREEN if have > 0 else Ink.WHITE, 1.0, 700)
	_sheen("less", LESS)
	_sheen("more", MORE)
	Ink.words(rid, "–", LESS.get_center(), 14.0, Color(Ink.INK, 1.0 if amount > 1 else 0.35), 0.5)
	Ink.words(rid, "+", MORE.get_center(), 14.0, Color(Ink.INK, 1.0 if amount < left else 0.35), 0.5)
	Ink.words(rid, str(Texts.text("copy" if amount == 1 else "copies")) % amount, Vector2(138, 475.4), 10.5, Ink.WHITE if left > 0 else Color(Ink.SOFT, 0.5), 0.5)
	_buy_button(BUY, str(Texts.text("buy")) % Ink.number(cost * amount) if left > 0 else str(Texts.text("full")), left > 0, str(Texts.text("lack")) % Ink.number(maxi(0, cost * amount - Store.credits())), 14.0)
