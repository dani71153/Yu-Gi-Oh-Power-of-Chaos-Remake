extends "res://scenes/shop/shop_fx.gd"
## Tienda de Kaiba: completar un mazo. Sube el maletin, se abre, cada carta vuela desde su hueco a su monton, se
## cierra con sus dos cierres y se va. case.webp: 0 a 35 se abre, 36 abierto y vacio, 37 a 60 crecen los
## montones, 61 a 90 se cierra y 91 a 96 los cierres.

const MIDDLE := Vector2(WIDE, HIGH) / 2.0
const BIG := 0.94
const DIM := Color(0.24, 0.28, 0.35)
## Cara de arriba de cada monton: vacio y lleno.
const PILES_LOW := [[Vector2(383.0, 498.2), Vector2(550.5, 498.2), Vector2(546.0, 697.1), Vector2(363.7, 697.1)], [Vector2(649.5, 498.2), Vector2(817.0, 498.2), Vector2(836.3, 697.1), Vector2(654.0, 697.1)]]
const PILES_HIGH := [[Vector2(380.4, 476.5), Vector2(549.9, 476.5), Vector2(545.3, 676.2), Vector2(360.5, 676.2)], [Vector2(650.1, 476.5), Vector2(819.6, 476.5), Vector2(839.5, 676.2), Vector2(654.7, 676.2)]]
## Sube, se abre, primera carta, cada cuanto sale otra, lo que vuela, lo que tarda en cerrarse, el clac, lo que se queda y lo que tarda en irse.
const FULL := {"come": Vector2(0.10, 0.50), "open": Vector2(0.46, 0.98), "first": 0.92, "pace": 0.044, "fly": 0.44, "wait": 0.10, "shut": 0.46, "click": 0.05, "stay": 0.85, "leave": 0.35, "room": 1.45}
const FAST := {"come": Vector2(0.06, 0.30), "open": Vector2(0.26, 0.56), "first": 0.44, "pace": 0.017, "fly": 0.34, "wait": 0.04, "shut": 0.28, "click": 0.03, "stay": 0.62, "leave": 0.26, "room": 0.56}

var cells: Array = []                    # de donde sale cada carta: [id, Rect2 en unidades de pantalla]
var total := 40                          # cartas del mazo, para el letrero
var _times: Dictionary
var _lands := PackedFloat32Array()
var _costs := PackedInt32Array()
var _have := 0                           # las que se tienen al cerrar, con las recien compradas
var _shut := Vector2.ZERO
var _click := 0.0
var _leave := Vector2.ZERO
var _reel: RefCounted
var _last := 0
var _done := false
var _metal: Brush
var _tops: Array[Card] = []
var _glow: Brush
var _flying: Array[Card] = []
var _light: Brush
var _sign: Brush


func _build() -> void:
	_times = FAST if short else FULL
	_have = total - Store.count(shop.deck_missing()) + cells.size()
	var pace := minf(_times["pace"], _times["room"] / cells.size())
	for i in cells.size():
		_lands.append(_times["first"] + i * pace + _times["fly"])
		_costs.append(Store.price(CardDB.by_id(cells[i][0])))
	var last := _lands[-1]
	_shut = Vector2(last + _times["wait"], last + _times["wait"] + _times["shut"])
	_click = _shut.y + _times["click"]
	_leave = Vector2(_click + _times["stay"], _click + _times["stay"] + _times["leave"])
	length = _leave.y + 0.75
	_reel = shop.reel("case")
	_reel.prepare(range(0, 8))
	_metal = _layer()
	for i in 2: _tops.append(_card(null))
	_glow = _layer(true)
	for i in mini(cells.size(), ceili(_times["fly"] / pace) + 1): _flying.append(_card(null))
	_light = _layer(true)
	_sign = _layer()


## Un punto del dibujo, con el maletin en la altura `y`.
func _place(point: Vector2, y: float) -> Vector2:
	return Vector2(MIDDLE.x + (point.x - MIDDLE.x) * BIG, y + (point.y - MIDDLE.y) * BIG)


func _pile(side: int, fill: float, y: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in 4: out.append(_place(PILES_LOW[side][i].lerp(PILES_HIGH[side][i], fill), y))
	return out


## Monton en el que cae la carta `i`: se alternan y la ultima queda a la derecha.
func _side(i: int) -> int:
	return (i + 1 - (cells.size() - 1) % 2) % 2 if cells.size() > 1 else 0


func _step(t: float, delta: float) -> void:
	for brush: Brush in [_metal, _glow, _light, _sign]: brush.clear()
	shop.show_veil(soft(span(t, 0.05, 0.40)) * (1.0 - soft(span(t, _leave.x + 0.02, _leave.y))), DIM, 2.2)
	var inside := 0
	var paid := 0
	var bump := 0.0
	for i in _lands.size():
		inside += int(_lands[i] <= t)
		var leaves: float = _lands[i] - _times["fly"] * 0.9
		if leaves <= t: paid += _costs[i]
		if t - leaves >= 0.0 and t - leaves < 0.10: bump = maxf(bump, 1.0 - (t - leaves) / 0.10)
	shop.show_credits(before - paid, bump)
	if t > _leave.x and not _done:
		_done = true
		shop.reveal(order)
	_cue("start", t > _times["come"].x)
	_cue("card_move", t > _times["first"])
	_cue("card_open", t > _lands[-1])
	_cue("equip", t > _click)
	for card: Card in _tops + _flying: card.visible = false
	if t > _times["come"].x and t < _leave.y: _show_case(t, inside, delta)
	var z := t - _leave.x - 0.12
	if z > 0.0 and z < 0.8:              # una luz recorre el mazo ya completo
		var spots: Array = shop.deck_cells()
		for i in spots.size():
			var at: Vector2 = spots[i].get_center() * U
			_light.halo(at.x, at.y + 6.0, 60, 80, Brush.GREEN, 0.45 * (1.0 - absf(z - 0.026 * (i % 10) - 0.05 * (i / 10) - 0.08) / 0.12))
	_draw_sparks(_light, delta)


func _show_case(t: float, inside: int, delta: float) -> void:
	var come: Vector2 = _times["come"]
	var open: Vector2 = _times["open"]
	var y := MIDDLE.y + 12.0 + (760.0 * (1.0 - bounce(span(t, come.x, come.y))) if t < come.y else 0.0) + 900.0 * rush(span(t, _leave.x, _leave.y))
	var g := t - _click
	if g > 0.0: y += 7.0 * exp(-g * 14.0) * cos(g * 70.0)
	var fill := float(inside) / cells.size()
	var frame := 0.0
	if t >= _click: frame = 91.0 + 5.0 * span(t, _click - 0.02, _click + 0.07)
	elif t >= _shut.x: frame = 61.0 + 29.0 * span(t, _shut.x, _shut.y)
	elif t >= open.x: frame = 35.0 * span(t, open.x, open.y) if inside == 0 else 36.0 + 24.0 * fill
	_metal.shade(MIDDLE.x, y + 190.0, 330, 130, 0.5 * (1.0 - span(t, _leave.x, _leave.y)))
	_metal.picture(_reel.picture(roundi(frame), clampi(roundi(frame) - _last, 1, 4)), MIDDLE.x, y - 32.0 * BIG, Vector2(_reel.size) * BIG)
	_last = roundi(frame)
	if inside > 0 and t < _shut.x:
		for side in 2:
			for i in range(inside - 1, -1, -1):
				if _side(i) != side: continue
				_tops[side].set_art(shop.card_art(cells[i][0]))
				_tops[side].lay(_pile(side, fill, y), 0.8)
				break
	var lit := soft(span(t, open.x + 0.1, open.y)) * (1.0 - soft(span(t, _shut.x, _shut.y)))
	_glow.halo(MIDDLE.x, y + 90.0, 420, 250, Brush.BLUE, 0.30 * lit, 1.5)
	# Cada carta salta de su hueco, vuela y cae en su monton.
	var fly: float = _times["fly"]
	for i in _lands.size():
		var s := (t - _lands[i] + fly) / fly
		var from: Vector2 = cells[i][1].get_center() * U
		var side := _side(i)
		if s > 0.0 and s < 1.0:
			var quad := _pile(side, fill, y)
			var goal := (quad[0] + quad[1] + quad[2] + quad[3]) / 4.0
			var v := soft(s)
			var at := from.lerp(goal, v) - Vector2(0, 190.0 * pow(sin(PI * v), 0.9))
			var tall: float = cells[i][1].size.y * U
			var high := tall + 90.0 * sin(PI * minf(v * 1.25, 1.0)) + ((quad[3].y - quad[0].y) * 1.22 - tall) * v
			var card := _flying[i % _flying.size()]
			card.set_art(shop.card_art(cells[i][0]))
			card.pose(at, high, {"turn": TAU * v if i % 3 == 0 else -0.8 * sin(PI * v), "nod": 0.62 * v, "shadow": 0.3 * (1.0 - v)})
			_glow.halo(at.x, at.y, high * 0.5, high * 0.6, Brush.BLUE, 0.30)
		var hit := 1.0 - absf(t - _lands[i] - 0.02) / 0.07
		if hit > 0.0:
			var spot := _place((PILES_HIGH[side][0] + PILES_HIGH[side][2]) / 2.0, y)
			_light.halo(spot.x, spot.y, 130, 110, Brush.CYAN, 0.35 * hit)
		var e := (t - _lands[i] + fly) / 0.20
		if e > 0.0 and e < 1.0: _light.halo(from.x, from.y, 70, 90, Brush.CYAN, 0.8 * (1.0 - e))
	if g > 0.0 and g < 0.22:             # los dos cierres
		for side: float in [-1.0, 1.0]:
			_light.halo(MIDDLE.x + side * 200.0, y + 232.0, 130, 90, Brush.CYAN, 1.0 - g / 0.22)
			if g < 0.04: _spray(roundi(960.0 * delta), Vector2(MIDDLE.x + side * 200.0, y + 236.0), 360.0, Brush.PALE, Vector2(-PI * 0.95, -PI * 0.05), 0.45, 900.0, 20.0)
	if g > 0.10 and g < 0.75:            # un brillo cruza la tapa
		var p := span(g, 0.10, 0.60)
		var x := MIDDLE.x - 380.0 + 760.0 * p
		_light.ray(Vector2(x - 40, y + 205), Vector2(x + 60, y - 150), Brush.CYAN, 26.0, 0.10 * sin(PI * p), false)
		_light.ray(Vector2(x - 40, y + 205), Vector2(x + 60, y - 150), Brush.PALE, 8.0, 0.22 * sin(PI * p), false)
	var shown := soft(span(g, 0.06, 0.22)) * (1.0 - soft(span(t, _leave.x - 0.08, _leave.x + 0.06)))
	if shown > 0.0:
		Ink.words(_sign.get_canvas_item(), str(shop.Texts.text("deck_done")) if _have == total else shop.deck_name().to_upper(), Vector2(MIDDLE.x, 172), 56.0 * (1.15 - 0.15 * shown), Ink.WHITE, 0.5, 700, 1040.0, Ink.GLOW, shown)
		Ink.words(_sign.get_canvas_item(), str(shop.Texts.text("sign")) % [_have, total], Vector2(MIDDLE.x, 222), 30.0, Ink.GREEN, 0.5, 700, 0.0, Color("0a7a4a"), shown)


func _settle() -> void:
	if not _done: shop.reveal(order)
	shop.show_credits(before - Store.cost(order))
	shop.show_veil(0.0)
