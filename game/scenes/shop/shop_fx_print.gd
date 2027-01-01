extends "res://scenes/shop/shop_fx.gd"
## Tienda de Kaiba: comprar una carta normal. Las fichas cargan el plato, un cabezal laser la imprime sobre su
## holograma y se guarda por la ranura. Varias copias salen seguidas, en la version corta.

const NEXT := 1.15                       # cada cuanto sale la siguiente copia
## Cuando pasa cada cosa: imprimir, guardarse, fichas (cuantas, cada cuanto, lo que tardan) y lo que tarda el cobro.
const FULL := {"print": Vector2(0.55, 1.25), "store": Vector2(1.52, 1.84), "coins": [10, 0.045, 0.42], "pay": 0.72, "shine": 0.30}
const FAST := {"print": Vector2(0.30, 0.52), "store": Vector2(0.66, 0.84), "coins": [5, 0.030, 0.26], "pay": 0.45, "shine": 0.14}

var _id := 0
var _copies := 1
var _price := 0
var _done := 0                           # copias ya enseñadas
var _times: Dictionary
var _throws: Array = []                  # las fichas de cada copia
var _floor: Brush
var _ghost: Card
var _real: Card
var _machine: Brush
var _light: Brush
var _money: Brush


func _build() -> void:
	_id = order.keys()[0]
	_copies = order[_id]
	_price = Store.price(CardDB.by_id(_id))
	if _copies > 1: short = true
	_times = FAST if short else FULL
	length = (_copies - 1) * NEXT + _times["store"].y + 0.5
	_floor = _layer(true)
	_ghost = _card(shop.card_art(_id))
	_real = _card(shop.card_art(_id))
	_machine = _layer()
	_light = _layer(true)
	_money = _layer()
	for i in _copies:
		_throws.append(_throw_coins(_times["coins"][0], func(_k: int) -> Vector2: return Vector2(STAND.x + _rng.randf_range(-60, 60), PLATE + _rng.randf_range(-8, 8)),
			i * NEXT + 0.05, _times["coins"][1], _times["coins"][2], -70.0))
	shop.hold_stand(true)


func _step(whole: float, delta: float) -> void:
	for brush: Brush in [_floor, _machine, _light, _money]: brush.clear()
	var turn := mini(int(whole / NEXT), _copies - 1)
	var t := whole - turn * NEXT
	var printing: Vector2 = _times["print"]
	var storing: Vector2 = _times["store"]
	_cue("card_open:%d" % turn, t > printing.y)
	_cue("card_move:%d" % turn, t > storing.x + 0.1)
	var at_start := before - _price * turn
	_pay(at_start, at_start - _price, span(t, 0.08, _times["pay"]), sin(PI * span(t, 0.08, _times["pay"])))
	if t > storing.y - 0.06 and _done <= turn:
		_done = turn + 1
		shop.reveal({_id: 1})
	var first: float = lands(_throws[turn][0]) - turn * NEXT
	_plate_light(_floor, soft(span(t, first, first + 0.25)) * (1.0 - soft(span(t, storing.y, storing.y + 0.35))) + 0.9 * maxf(0.0, 1.0 - absf(t - storing.y + 0.04) / 0.12))
	# La carta: holograma arriba de la linea, impresa debajo.
	var wide := STAND_TALL * Card.RATIO
	var bottom := STAND.y + STAND_TALL / 2.0
	var top := STAND.y - STAND_TALL / 2.0
	var u := span(t, printing.x, printing.y)
	var line := lerpf(bottom, top, u)
	_ghost.visible = false
	_real.visible = false
	if t < storing.x:
		if u < 1.0: _ghost.pose(STAND, STAND_TALL, {"hologram": 1.0, "clock": whole, "window": Vector2(-9999, line)})
		if u > 0.0:
			_real.pose(STAND, STAND_TALL * (1.0 + 0.05 * sin(PI * span(t, printing.y, printing.y + 0.22))), {"window": Vector2(line, 9999) if u < 1.0 else Vector2(-9999, 9999), "shadow": 0.5 * u if u >= 1.0 else 0.0,
				"heat": Vector2(1.0 - u if u < 1.0 else -0.3, 1.0 - span(t, printing.y, printing.y + 0.2)), "sweep": Vector3(span(t, printing.y, printing.y + _times["shine"]), 0.10, 0.9 if t > printing.y else 0.0)})
	else:
		var sunk := rush(span(t, storing.x, storing.y)) * (STAND_TALL * 0.60 + 40.0)
		if t <= storing.y + 0.05: _real.pose(STAND + Vector2(0, sunk), STAND_TALL, {"window": Vector2(-9999, PLATE + 2.0)})
		_light.ray(Vector2(STAND.x - wide / 2.0 - 6, PLATE), Vector2(STAND.x + wide / 2.0 + 6, PLATE), Brush.PALE, 3.0, 1.2 * (1.0 - span(t, storing.y, storing.y + 0.15)))
		if t > storing.y:
			# Vuelve a salir del plato lo que se ve en reposo: el holograma, o la carta si ya no caben mas.
			_ghost.pose(STAND, STAND_TALL, {"hologram": 0.0 if turn == _copies - 1 and Store.room(_id) == 0 else 1.0, "clock": whole,
				"window": Vector2(PLATE - (PLATE - top + 6.0) * brake(span(t, storing.y + 0.05, storing.y + 0.35)), 9999)})
	# El cabezal y sus railes.
	var shown := soft(span(t, printing.x - 0.22, printing.x)) * (1.0 - soft(span(t, printing.y + 0.05, printing.y + 0.30)))
	if shown > 0.0 and not short:
		var bar := (bottom + 12.0 * (1.0 - shown) + 14.0) if t < printing.x else (line if u < 1.0 else top) - 9.0
		var rail := Ink.sheet("print_rail")
		var head := Ink.sheet("print_head")
		for side: float in [-1.0, 1.0]: _machine.picture(rail, STAND.x + side * (wide / 2.0 + 31.0), STAND.y + 4.0, rail.get_size() * Vector2(0.40, 0.44 * shown + 0.02), Color(1, 1, 1, shown))
		_machine.picture(head, STAND.x, bar, head.get_size() * (wide + 92.0) / 660.0, Color(1, 1, 1, shown))
	if u > 0.0 and u < 1.0:
		_light.ray(Vector2(STAND.x - wide / 2.0, line), Vector2(STAND.x + wide / 2.0, line), Brush.PALE, 2.5, 1.5)
		_light.halo(STAND.x, line, wide * 0.8, 34, Brush.CYAN, 0.9)
		_light.halo(STAND.x, line, wide * 0.9, 90, Brush.BLUE, 0.35)
		_spray(roundi((420.0 if short else 300.0) * delta + _rng.randf()), Vector2(STAND.x, line + 2.0), 230.0, Brush.CYAN, Vector2(-2.9, -0.25), 0.42, 800.0, wide / 2.0)
	var flash := 1.0 - absf(t - printing.y) / 0.15
	_light.halo(STAND.x, STAND.y, wide * 1.3, STAND_TALL * 0.9, Brush.CYAN, 0.5 * flash)
	for coin: Dictionary in _coins: _light.halo(STAND.x, PLATE, 90, 34, Brush.CYAN, 0.6 * (1.0 - absf(whole - lands(coin) - 0.03) / 0.09))
	_draw_coins(_money, _light, whole)
	if t > storing.y - 0.06:             # «Tienes» y la copia de la casilla
		var k := 1.0 - span(t, storing.y - 0.06, storing.y + 0.45)
		_owned_light(_light, k)
		var cell: Rect2 = shop.cell_of(_id)
		if cell.size.x > 0.0: _light.halo((cell.end.x - 7.0) * U, (cell.end.y - 5.5) * U, 46, 30, Brush.CYAN, k)
	_draw_sparks(_light, delta)


func _settle() -> void:
	if _done < _copies: shop.reveal({_id: _copies - _done})
	shop.show_credits(before - _price * _copies)
	shop.hold_stand(false)
