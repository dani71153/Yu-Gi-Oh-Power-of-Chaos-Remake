extends "res://scenes/shop/shop_page.gd"
## Tienda de Kaiba: completar un mazo, uno guardado por el jugador o uno del rival al que ya vencio. Enseña lo que
## falta y lo compra de una vez; si no alcanza para todo, empieza por lo mas barato.

const COLUMNS := 10
const PER_PAGE := 40
const CELL := Vector2(49.5, 72)
const MARK := Rect2(584, 404, 190, 32)
const BUY := Rect2(584, 446, 190, 38)
const SINGLE := Rect2(584, 496, 190, 28)
const LEFT := Rect2(20, 559, 156, 24)
const RIGHT := Rect2(184, 559, 156, 24)
const PREVIOUS := Rect2(676, 559, 24, 24)
const NEXT := Rect2(756, 559, 24, 24)
const HERO := Rect2(633, 62, 92, 134)

var kind := ""                           # "own" o "rival"
var deck := ""
var _cards: Array[int] = []
var _have: Array[bool] = []              # si cada carta ya esta en la coleccion
var _need := {}                          # id -> copias que faltan
var _first := 0
var _kept := false


func setup(the_shop: Node2D) -> void:
	_sheet = "deck"
	super(the_shop)


func open(what: String, name: String) -> bool:
	var cards := Store.rival_deck(name) if what == "rival" else Store.own_deck(name)
	if cards.is_empty(): return false
	kind = what
	deck = name
	_cards = cards
	_first = 0
	_kept = false
	refresh()
	_ask(_seen(), _cards)
	return true


func title_of_deck() -> String:
	return Texts.deck(deck) if kind == "rival" else deck


func refresh() -> void:
	var left := {}
	_have.clear()
	for id in _cards:
		left[id] = int(left.get(id, shop.owned(id))) - 1
		_have.append(left[id] >= 0)
	_need = Store.missing(_cards)
	queue_redraw()


func missing() -> Dictionary:
	return _need


func size_of_deck() -> int:
	return _cards.size()


func _pages() -> int:
	return maxi(1, ceili(float(_cards.size()) / PER_PAGE))


func _seen() -> Array[int]:
	return _cards.slice(_first * PER_PAGE, (_first + 1) * PER_PAGE)


static func _cell(i: int) -> Rect2:
	return Rect2(Vector2(24 + i % COLUMNS * 52.6, 92 + i / COLUMNS * 110.5), CELL)


func cells() -> Array:
	return range(_seen().size()).map(func(i: int) -> Rect2: return _cell(i))


## De donde sale cada copia comprada: [id, casilla]; lo barato primero y las dos mas caras al final.
func flights(order: Dictionary) -> Array:
	var left := order.duplicate()
	var out := []
	for i in _cards.size():
		if _have[i] or int(left.get(_cards[i], 0)) <= 0: continue
		left[_cards[i]] -= 1
		var at := i - _first * PER_PAGE
		out.append([_cards[i], _cell(at) if at >= 0 and at < PER_PAGE else Rect2(Vector2(262, 470), CELL)])
	out.sort_custom(func(a: Array, b: Array) -> bool: return Store.price(CardDB.by_id(a[0])) < Store.price(CardDB.by_id(b[0])))
	return out


func turn(step: int) -> void:
	var next := clampi(_first + step, 0, _pages() - 1)
	if next == _first: return
	_first = next
	Audio.play_sfx("kaiba/voice/internal/cursor.wav")
	_ask(_seen())
	queue_redraw()


func key(event: InputEventKey) -> bool:
	match event.keycode:
		KEY_LEFT, KEY_PAGEUP: turn(-1)
		KEY_RIGHT, KEY_PAGEDOWN: turn(1)
		KEY_ENTER, KEY_KP_ENTER:
			if not _need.is_empty(): act("buy")
		_: return false
	return true


# --- lo que se puede pulsar --------------------------------------------------------------------------

## Se compra todo lo que falta o, si no alcanza, lo mas barato. Si no alcanza ni para una, se pide la mas barata.
func _offer() -> Dictionary:
	var can := Store.affordable(_need)
	if not can.is_empty() or _need.is_empty(): return can
	var cheapest: int = _need.keys()[0]
	for id: int in _need:
		if Store.price(CardDB.by_id(id)) < Store.price(CardDB.by_id(cheapest)): cheapest = id
	return {cheapest: 1}


func _unwished() -> Array:
	return _need.keys().filter(func(id: int) -> bool: return Store.wished(id) < int(_need[id]))


func spots() -> Dictionary:
	var out := super()
	out["own"] = LEFT
	out["rival"] = RIGHT
	if not _need.is_empty():
		out["buy"] = BUY
		out["single"] = SINGLE
		if not _unwished().is_empty(): out["mark"] = MARK
	elif kind == "rival" and not _kept: out["keep"] = MARK
	if _first > 0: out["previous"] = PREVIOUS
	if _first < _pages() - 1: out["next"] = NEXT
	for i in _seen().size(): out["card_%d" % i] = _cell(i)
	return out


func act(name: String) -> void:
	match name:
		"own", "rival":
			Audio.play_sfx("kaiba/voice/internal/decide.wav")
			shop.choose_deck(name)
		"buy": shop.buy_deck(_offer())
		"single": shop.show_cards(_need.keys())
		"mark":
			for id: int in _need: Store.wish(id, int(_need[id]))
			Audio.play_sfx("kaiba/voice/internal/card_open.wav")
			shop.save()
		"keep":
			_kept = Store.save_rival_deck(deck, title_of_deck())
			Audio.play_sfx("kaiba/voice/internal/%s.wav" % ("decide" if _kept else "unable"))
		"previous": turn(-1)
		"next": turn(1)
	queue_redraw()


# --- dibujo ------------------------------------------------------------------------------------------

func _draw() -> void:
	super()
	var rid := get_canvas_item()
	_title(Texts.text("complete_title"))
	for pair: Array in [["own", LEFT, "my_decks"], ["rival", RIGHT, "rival_decks"]]:
		_sheen(pair[0], pair[1])
		Ink.words(rid, Texts.text(pair[2]), pair[1].get_center() + Vector2(0, 0.3), 10.5, Ink.INK, 0.5, 600, 144)
	if _cards.is_empty(): return
	var note := Ink.words(rid, Texts.text("rival_beaten" if kind == "rival" else "own_deck"), Vector2(550, 64), 9.5, Ink.SKY, 1.0)
	Ink.words(rid, title_of_deck().to_upper(), Vector2(24, 64), 18.0, Ink.WHITE, 0.0, 700, 510 - note, Ink.GLOW)
	var seen := _seen()
	var shown := _cards[0]
	for i in seen.size():
		var box := _cell(i)
		var have := _have[_first * PER_PAGE + i]
		_flat(seen[i], box, 1.0 if have else 0.42)
		if hovered == "card_%d" % i:
			shown = seen[i]
			draw_rect(box.grow(1.0), Color(0.5, 0.9, 1.0, 0.9), false, 1.3, true)
		if have: Ink.words(rid, Texts.text("have_it"), Vector2(box.get_center().x, box.position.y + 82), 8.2, Ink.GREEN, 0.5)
		else: Ink.price(rid, Ink.number(Store.price(CardDB.by_id(seen[i]))), Vector2(box.get_center().x, box.position.y + 82), 8.6)
	RenderingServer.canvas_item_add_set_transform(rid, Transform2D(deg_to_rad(3.0), HERO.get_center()))
	_flat(shown, Rect2(-HERO.size / 2.0, HERO.size))
	RenderingServer.canvas_item_add_set_transform(rid, Transform2D.IDENTITY)
	var lacking := _have.count(false)
	var done := lacking == 0
	for row: Array in [[223.4, "deck_cards", _cards.size()], [245.4, "have", _cards.size() - lacking], [267.4, "need", lacking]]:
		Ink.words(rid, Texts.text(row[1]), Vector2(592, row[0]), 9.5, Ink.LINE)
		Ink.words(rid, str(row[2]), Vector2(766, row[0]), 11.0, Ink.GREEN if done and row[1] != "deck_cards" else Ink.WHITE, 1.0, 700)
	for row: Array in [[312.0, "buy_all", Store.cost(_need)], [336.0, "your_credits", roundi(shop.shown_credits)]]:
		var value := Ink.number(row[2])
		Ink.words(rid, Texts.text(row[1]), Vector2(584, row[0]), 10.5, Ink.SOFT, 0.0, 600, 104)
		var wide := Ink.words(rid, value, Vector2(774, row[0] + 0.4), 14.0, Ink.WHITE, 1.0, 700)
		Ink.coin(rid, Vector2(774 - wide - 12, row[0]), 5.6)
	Ink.paragraph(rid, Texts.text("done_hint" if done else "hint"), Vector2(584, 364), 9.0, 190.0, 3, 12.5)
	var can := _offer()
	var label: String = Texts.text("deck_done")
	if not _need.is_empty(): label = str(Texts.text("buy_some")) % [Store.count(can), Ink.number(Store.cost(can))]
	var top: String = str(Texts.text("mark")) % Store.count(_need) if not _need.is_empty() else str(Texts.text("keep"))
	if not _need.is_empty() and _unwished().is_empty(): top = Texts.text("marked")
	elif _need.is_empty() and _kept: top = Texts.text("kept")
	if not _need.is_empty() or kind == "rival":
		_sheen("mark", MARK)
		_sheen("keep", MARK)
		Ink.words(rid, top, MARK.get_center() + Vector2(0, 0.3), 10.5, Ink.INK if spots().has("mark") or spots().has("keep") else Color(Ink.SOFT, 0.6), 0.5, 600, 180)
	_buy_button(BUY, label, not _need.is_empty(), str(Texts.text("lack")) % Ink.number(maxi(0, Store.cost(can) - Store.credits())), 12.5)
	_sheen("single", SINGLE)
	Ink.words(rid, Texts.text("one_by_one"), SINGLE.get_center() + Vector2(0, 0.3), 10.5, Color(Ink.INK, 1.0 if not _need.is_empty() else 0.35), 0.5, 600, 180)
	if _pages() > 1:
		for pair: Array in [["previous", PREVIOUS, "‹"], ["next", NEXT, "›"]]:
			Ink.part(rid, "mini", pair[1])
			_sheen(pair[0], pair[1])
			Ink.words(rid, pair[2], pair[1].get_center() - Vector2(0, 0.8), 15.0, Color(Ink.INK, 1.0 if spots().has(pair[0]) else 0.35), 0.5)
		Ink.words(rid, "%d / %d" % [_first + 1, _pages()], Vector2(728, 571.3), 10.5, Ink.SOFT, 0.5)
	elif kind == "rival": Ink.words(rid, Texts.text("only_beaten"), Vector2(780, 571.3), 9.5, Ink.SKY, 1.0)
