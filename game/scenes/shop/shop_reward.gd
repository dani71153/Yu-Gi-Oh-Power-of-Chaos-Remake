extends Node2D
## Tienda de Kaiba: panel del final del duelo. Sustituye a YOU GET: las cartas ganadas, por que se cobran los
## creditos y el saldo. Lo abre duel_result.gd cuando todo esta ya guardado; aqui solo se enseña.

signal closed(to_shop: bool)

const Ink := preload("res://scenes/shop/shop_ink.gd")
const Card := preload("res://scenes/shop/shop_card.gd")
const Brush := preload("res://scenes/shop/shop_brush.gd")
const Store := preload("res://scenes/shop/shop_store.gd")
const Texts := preload("res://scenes/shop/shop_texts.gd")
const SLOT := Vector2(106, 146)
const STEP := 111.0                      # de una carta a la siguiente, con cinco o menos
const ROOM := 550.0
const OPEN := 0.28                       # segundos: abrirse, primera carta, cada cuanto otra, girar, cada linea y contar
const FIRST := 0.35
const PACE := 0.16
const FLIP := 0.42
const LINE := 0.20
const COUNT := 0.5

var prizes: Array = []                   # [{id, new, wish, sold}]
var rows: Array[Dictionary] = []         # shop_store.gd, statement()
var result := 1
var _sheet := "reward"
var _rect := Rect2()
var _scale := 1.0                        # las cartas encogen cuando hay mas de cinco
var _slots: Array[Rect2] = []
var _cards: Array[Card] = []
var _light: Brush
var _top := 0.0                          # altura de la primera linea
var _age := 0.0
var _rows_at := 0.0                      # cuando empieza a cobrarse
var _end := 0.0
var _mouse := Vector2(-1, -1)
var _hovered := ""
var _leaving := ""
var _gone := 0.0
var _heard := 0


func setup(outcome: int, cards: Array, paid: Array[Dictionary]) -> void:
	result = outcome
	prizes = cards
	rows = paid
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_sheet = "loss" if prizes.is_empty() else "reward"
	var size := Vector2(620, 246 if prizes.is_empty() else 418)
	_rect = Rect2((Vector2(800, 600) - size) / 2.0, size)
	_top = _rect.position.y + (47.0 if prizes.is_empty() else 251.0)
	_scale = minf(1.0, ROOM / (prizes.size() * STEP - 5.0)) if not prizes.is_empty() else 1.0
	var left := 400.0 - (prizes.size() * STEP - 5.0) * _scale / 2.0
	for i in prizes.size():
		_slots.append(Rect2(Vector2(left + i * STEP * _scale, _rect.position.y + 67.0 + 73.0 * (1.0 - _scale)), SLOT * _scale))
		var card := Card.new()
		card.visible = false
		add_child(card)
		_cards.append(card)
	_light = Brush.new(true)
	add_child(_light)
	_rows_at = OPEN if prizes.is_empty() else FIRST + prizes.size() * PACE + FLIP
	_end = _rows_at + rows.size() * LINE + COUNT
	Assets.warm(prizes.map(func(p: Dictionary) -> String: return CardDB.picture_of(int(p["id"]))))


func _buttons() -> Dictionary:
	var y := _rect.end.y - 50.0
	return {"shop": Rect2(122, y, 168, 28), "next": Rect2(510, y, 168, 28)}


func input(event: InputEvent, at: Vector2) -> void:
	if _leaving != "": return
	if event is InputEventMouse:
		_mouse = at
		_hovered = ""
		for name: String in _buttons():
			if _buttons()[name].has_point(at): _hovered = name
	var press: bool = event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT
	var accept: bool = event is InputEventKey and event.pressed and not event.echo and event.keycode in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE, KEY_ESCAPE]
	if not press and not accept: return
	if press and _hovered != "": _leave(_hovered)
	elif _age < _end: _age = _end        # un clic fuera de los botones lo enseña todo de golpe
	elif accept: _leave("next")


func _leave(name: String) -> void:
	_leaving = name
	Audio.play_sfx("kaiba/voice/internal/decide.wav")


func _process(delta: float) -> void:
	_age += delta
	if _leaving != "":
		_gone += delta
		if _gone >= 0.16:
			set_process(false)
			closed.emit(_leaving == "shop")
			return
	var steps := 0
	for i in prizes.size(): steps += int(_age > FIRST + i * PACE)
	for i in rows.size(): steps += int(_age > _rows_at + i * LINE)
	if steps > _heard and _age < _end + 0.1: Audio.play_sfx("kaiba/voice/internal/%s.wav" % ("card_open" if steps <= prizes.size() else "cursor"))
	_heard = steps
	_light.clear()
	for i in _cards.size(): _pose(i)
	queue_redraw()


func _pose(i: int) -> void:
	var t := _age - FIRST - i * PACE
	var box := _slots[i]
	var at := box.position + Vector2(53, 67.5) * _scale
	var u := clampf(t / FLIP, 0.0, 1.0)
	var e := u * u * (3.0 - 2.0 * u)
	_cards[i].visible = t > -0.12
	if not _cards[i].visible: return
	if _cards[i].art == null: _cards[i].set_art(CardDB.card_texture(int(prizes[i]["id"])))
	var shine := clampf((t - FLIP) / 0.4, 0.0, 1.0)
	_cards[i].pose(at - Vector2(0, 10.0 * sin(PI * e) * _scale), 125.0 * _scale * (1.0 + 0.12 * sin(PI * e)), {"turn": PI * (1.0 - e), "focus": 900.0, "fade": clampf((t + 0.12) / 0.12, 0.0, 1.0),
		"sweep": Vector3(shine, 0.1, 0.8 if shine > 0.0 and shine < 1.0 and (prizes[i]["new"] or prizes[i].has("wish")) else 0.0)})
	var flash := 1.0 - absf(t - FLIP) / 0.25
	_light.halo(at.x, at.y, 90 * _scale, 110 * _scale, Color(1.0, 0.72, 0.25) if prizes[i].has("wish") else Brush.BLUE, 0.6 * flash)


func _draw() -> void:
	var k := clampf(_age / OPEN, 0.0, 1.0)
	k = 1.0 - pow(1.0 - k, 3.0)
	if _leaving != "": k = 1.0 - clampf(_gone / 0.16, 0.0, 1.0)
	modulate.a = k
	draw_rect(Rect2(-400, -300, 1600, 1200), Color(0.0, 0.01, 0.03, 0.45))
	var rid := get_canvas_item()
	draw_texture_rect(Ink.sheet("panel_" + _sheet), _rect.grow(Ink.PAD), false)
	Ink.words(rid, Texts.text(["victory", "defeat", "tie"][clampi(result - 1, 0, 2)]), Vector2(400, _rect.position.y + 20.5), 14.0, Color("dff3ff"), 0.5, 700, 320, Ink.GLOW)
	if not prizes.is_empty():
		Ink.words(rid, Texts.text("your_card") if prizes.size() == 1 else str(Texts.text("your_cards")) % prizes.size(), Vector2(400, _rect.position.y + 55.5), 10.5, Ink.SKY, 0.5)
	for i in prizes.size(): _draw_slot(rid, i)
	_draw_rows(rid)
	for name: String in _buttons():
		var box: Rect2 = _buttons()[name]
		Ink.part(rid, "blue" if name == "next" else "steel", box, Color(1.25, 1.25, 1.25) if _hovered == name else Color.WHITE)
		Ink.words(rid, Texts.text("next" if name == "next" else "go"), box.get_center() + Vector2(0, 0.3), 13.0 if name == "next" else 10.5, Ink.WHITE, 0.5, 700 if name == "next" else 600, 150)


func _draw_slot(rid: RID, i: int) -> void:
	var prize: Dictionary = prizes[i]
	var box := _slots[i]
	var open := _age > FIRST + i * PACE + FLIP * 0.5
	Ink.part(rid, "slot_gold" if prize.has("wish") and open else "slot", box)
	if not open: return
	var middle := box.get_center().x
	if _scale > 0.75: Ink.words(rid, CardDB.name_of(int(prize["id"])), Vector2(middle, box.position.y + 138.0 * _scale), 8.8, Ink.WHITE if prize.has("wish") else Ink.PALE, 0.5, 600, 98.0 * _scale)
	if prize.has("wish"): Ink.star(rid, Vector2(box.end.x - 5, box.position.y + 9), 9.0 * _scale)
	var note := "sold_tag" if prize.get("sold", false) else "wished" if prize.has("wish") else "new" if prize["new"] else ""
	if note != "": Ink.words(rid, Texts.text(note), Vector2(middle, box.end.y + 16), 9.0, {"wished": Color("ffd27a"), "new": Ink.GREEN, "sold_tag": Ink.SOFT}[note], 0.5, 600, 108.0 * _scale)


func _draw_rows(rid: RID) -> void:
	var pitch := minf(24.0, 96.0 / maxi(1, rows.size()))
	var total := 0
	for row in rows: total += int(row["value"])
	for i in rows.size():
		var row := rows[i]
		var lit := clampf((_age - _rows_at - i * LINE) / 0.15, 0.0, 1.0)
		var box := Rect2(122, _top + 9.0 + i * pitch, 314, minf(20.0, pitch - 3.0))
		Ink.part(rid, "tray", box, Color(1, 1, 1, 0.45 + 0.55 * lit))
		if lit <= 0.0: continue
		var label: String = Texts.text(row["key"])
		match str(row["key"]):
			"first": label = label % Texts.deck(row["deck"])
			"healthy": label = label % Ink.number(Store.HEALTHY_LP)
			"sold": label = label % int(row["count"])
		if row["key"] != "sold" and int(row["count"]) > 1: label += " ×%d" % row["count"]
		var size := minf(10.0, box.size.y * 0.55)
		Ink.words(rid, label, Vector2(132, box.get_center().y + 0.4), size, Ink.LINE, 0.0, 600, 230, Color.TRANSPARENT, lit)
		Ink.words(rid, "+" + Ink.number(row["value"]), Vector2(428, box.get_center().y + 0.4), size * 1.1, Ink.GREEN, 1.0, 700, 0.0, Color.TRANSPARENT, lit)
	var counted := clampf((_age - _rows_at - 0.1) / maxf(0.01, rows.size() * LINE + COUNT - 0.2), 0.0, 1.0)
	var purse := Rect2(452, _top + 9.0, 226, 92)
	Ink.part(rid, "wallet", purse)
	Ink.words(rid, Texts.text("wallet"), Vector2(565, purse.position.y + 20), 10.5, Ink.SKY, 0.5)
	var value := Ink.number(Store.credits() - roundi(total * (1.0 - counted) / 10.0) * 10)
	var wide := Ink.words(rid, value, Vector2(576, purse.position.y + 57), 27.0 * (1.0 + 0.06 * sin(PI * counted)), Ink.WHITE, 0.5, 700, 170, Ink.GLOW)
	Ink.coin(rid, Vector2(576 - wide / 2.0 - 20, purse.position.y + 56), 11.0)
