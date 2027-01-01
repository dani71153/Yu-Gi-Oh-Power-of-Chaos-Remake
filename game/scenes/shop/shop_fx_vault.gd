extends "res://scenes/shop/shop_fx.gd"
## Tienda de Kaiba: comprar una carta de 2.000. Cae una camara acorazada, las fichas encienden sus doce pilotos,
## gira el volante, se abre y la carta sale girando. Con varias copias se abre una sola vez.
## vault.webp: 0 apagada, 1 con los pilotos, 2 a 31 el volante y 32 a 83 la puerta.

const RAYS := preload("res://scenes/shop/shop_rays.gdshader")
const MIDDLE := Vector2(WIDE, HIGH) / 2.0
const OFFSET := Vector2(-115, 0)         # centro de la lamina respecto al de la pantalla
const WHEEL := Vector2(2, 31)
const DOOR := Vector2(32, 83)
const PILOT := 262.0                     # radio al que estan los pilotos
const DIM := Color(0.20, 0.24, 0.31)
## Cuando pasa cada cosa: llega, gira, abre, sale la carta, se queda y vuelve a su casilla.
const FULL := {"land": 0.42, "wheel": Vector2(1.26, 1.74), "open": Vector2(1.76, 2.56), "rise": Vector2(2.20, 2.86), "back": Vector2(3.50, 3.90), "shine": 0.45}
const FAST := {"land": 0.20, "wheel": Vector2.ZERO, "open": Vector2(0.24, 0.70), "rise": Vector2(0.42, 0.80), "back": Vector2(1.12, 1.42), "shine": 0.25}

var _id := 0
var _times: Dictionary
var _paid := 0
var _reel: RefCounted
var _off: Texture2D
var _on: Texture2D
var _last := -1
var _done := false
var _name := ""
var _metal: Brush
var _glow: Brush
var _rays: Node2D
var _prize: Card
var _light: Brush
var _sign: Brush
var _money: Brush


func _build() -> void:
	_id = order.keys()[0]
	_paid = Store.cost(order)
	_times = FAST if short else FULL
	length = _times["back"].y + 0.55
	_name = CardDB.text(CardDB.by_id(_id), "names").to_upper() + (" ×%d" % order[_id] if order[_id] > 1 else "")
	_reel = shop.reel("vault")
	_off = shop.still("vault", 0)
	_on = shop.still("vault", 1)
	_reel.prepare(range(int(WHEEL.x) if not short else int(DOOR.x), (int(WHEEL.x) if not short else int(DOOR.x)) + 10))
	_metal = _layer()
	_glow = _layer(true)
	_rays = Node2D.new()
	_rays.material = ShaderMaterial.new()
	_rays.material.shader = RAYS
	_rays.draw.connect(func() -> void: _rays.draw_texture_rect(_off, Rect2(MIDDLE - Vector2(620, 620), Vector2(1240, 1240)), false))
	add_child(_rays)
	_prize = _card(shop.card_art(_id))
	_light = _layer(true)
	_sign = _layer()
	_money = _layer()
	if short: _throw_coins(6, func(i: int) -> Vector2: return _pilot(i * 2), 0.02, 0.012, 0.20, -60.0, 34.0)
	else: _throw_coins(12, _pilot, 0.30, 0.047, 0.34, -60.0, 34.0)


## Los pilotos se encienden desde arriba, como un reloj.
static func _pilot(i: int) -> Vector2:
	return MIDDLE + Vector2.from_angle(TAU * i / 12.0 - PI / 2.0) * PILOT


func _step(t: float, delta: float) -> void:
	for brush: Brush in [_metal, _glow, _light, _sign, _money]: brush.clear()
	var land: float = _times["land"]
	var wheel: Vector2 = _times["wheel"]
	var open: Vector2 = _times["open"]
	var rise: Vector2 = _times["rise"]
	var back: Vector2 = _times["back"]
	shop.show_veil(soft(span(t, 0.04, land)) * (1.0 - soft(span(t, back.x, back.y - 0.05))), DIM, 3.5)
	var last := lands(_coins[-1])
	_pay(before, before - _paid, span(t, 0.1, last), sin(PI * span(t, 0.1, last + 0.1)))
	if t > back.y - 0.06 and not _done:
		_done = true
		shop.reveal(order)
	_cue("card_normal_brake", t > land)
	_cue("equip", wheel != Vector2.ZERO and t > wheel.x)
	_cue("magic_active", t > open.x)
	_cue("card_move", t > back.x)
	var gone := soft(span(t, back.x + 0.05, back.x + 0.20))
	_rays.visible = false
	if t > 0.06 and t < back.y:
		var e := span(t, 0.06, land)
		var k := t - land
		var big := (1.0 + 0.42 * (1.0 - rush(e))) * (1.0 - 0.10 * gone)
		var tint := Color(1, 1, 1, soft(span(t, 0.06, 0.06 + (land - 0.06) * 0.5)) * (1.0 - gone))
		var at := MIDDLE + OFFSET * big + Vector2(0, 9.0 * exp(-k * 13.0) * sin(k * 75.0) if k > 0.0 else 0.0)
		var size := Vector2(_reel.size) * big
		var frame := -1
		if t >= open.x: frame = roundi(lerpf(DOOR.x, DOOR.y, span(t, open.x, open.y)))
		elif wheel != Vector2.ZERO and t >= wheel.x: frame = roundi(lerpf(WHEEL.x, WHEEL.y, span(t, wheel.x, wheel.y)))
		if frame >= 0:
			_metal.picture(_reel.picture(frame, clampi(frame - _last, 1, 4) if _last >= 0 else 1), at.x, at.y, size, tint)
			_last = frame
		else:
			_metal.picture(_off, at.x, at.y, size, tint)
			for i in _coins.size():
				var lit := soft(span(t, lands(_coins[i]) - 0.01, lands(_coins[i]) + 0.05)) * tint.a
				if lit > 0.0: for pilot: int in ([i * 2, i * 2 + 1] if short else [i]): _sector(pilot, at, big, lit)
		if e >= 1.0 and k < 0.05:
			for side: float in [-1.0, 1.0]: _spray(roundi(840.0 * delta), MIDDLE + Vector2(side * 300.0, 372.0), 420.0, Brush.CYAN, Vector2(-PI * 0.95, -PI * 0.05), 0.5, 900.0, 110.0)
		if k > 0.0 and k < 0.25: _glow.ring(MIDDLE.x, MIDDLE.y, 300.0 + k * 1500.0, 300.0 + k * 1500.0, Brush.CYAN, 3.0, 0.5 * (1.0 - k / 0.25))
		for i in _coins.size():
			var spot := _pilot(i * 2 if short else i)
			_glow.halo(spot.x, spot.y, 90, 90, Brush.CYAN, 0.8 * (1.0 - absf(t - lands(_coins[i]) - 0.04) / 0.12))
		if wheel != Vector2.ZERO:
			_glow.halo(MIDDLE.x, MIDDLE.y, 420, 420, Brush.CYAN, 0.28 * (1.0 - absf(t - wheel.y + 0.02) / 0.10))
			if t > wheel.y - 0.06 and t < wheel.y:
				for i in 12:
					var angle := TAU * i / 12.0 + 0.26
					_spray(roundi(100.0 * delta + _rng.randf()), MIDDLE + Vector2.from_angle(angle) * 222.0, 200.0, Brush.PALE, Vector2(angle - 0.6, angle + 0.6), 0.35, 500.0)
		var lit_room := soft(span(t, open.x + 0.12 * (open.y - open.x), open.y)) * (1.0 - gone)
		_glow.halo(MIDDLE.x + 20, MIDDLE.y, 330, 330, Brush.BLUE, 0.55 * lit_room, 1.5)
		_glow.halo(MIDDLE.x, MIDDLE.y, 170, 170, Brush.CYAN, 0.45 * lit_room, 1.5)
		_rays.visible = lit_room > 0.0
		_rays.material.set_shader_parameter("force", 0.62 * lit_room)
		_rays.material.set_shader_parameter("clock", t)
		if lit_room > 0.3 and _rng.randf() < 48.0 * delta: _spray(1, MIDDLE + Vector2(_rng.randf_range(-150, 150), _rng.randf_range(-160, 160)), 130.0, Brush.CYAN, Vector2(0, TAU), 1.0, -60.0)
	_prize.visible = false
	if t >= rise.x: _show_prize(t, rise, back)
	var burst := 1.0 - absf(t - back.x - 0.09) / (0.10 if t < back.x + 0.09 else 0.24)
	if burst > 0.0: _light.halo(MIDDLE.x, MIDDLE.y, 700, 560, Brush.CYAN, 0.62 * burst * burst, 1.5)
	_draw_coins(_money, _light, t)
	var arrived := t - back.y
	if arrived > -0.03:
		var q := maxf(1.0 - (arrived + 0.03) / 0.55, 0.0)
		var home := _home()
		_light.halo(home.x, home.y, 120, 150, Brush.CYAN, 0.9 * q * q)
		_light.ring(home.x, home.y, 60.0 + 260.0 * (1.0 - q), 60.0 + 260.0 * (1.0 - q), Brush.CYAN, 2.0, 0.5 * q)
		_owned_light(_light, q)
	_draw_sparks(_light, delta)


func _show_prize(t: float, rise: Vector2, back: Vector2) -> void:
	var s := span(t, rise.x, rise.y)
	var q := brake(s)
	var tall := lerpf(90.0, 560.0, q)
	var turn := -TAU * (1.0 - q) + (0.0 if s < 1.0 else 0.10 * sin((t - rise.y) * 2.6))
	var at := MIDDLE - Vector2(0, 24.0 * q)
	var v := span(t, back.x, back.y)
	var shine := span(t, rise.y - 0.10, rise.y + _times["shine"])
	if v > 0.0:
		var w := soft(v)
		var home := _home()
		at = at.lerp(home, w) - Vector2(0, 70.0 * sin(PI * w))
		tall = lerpf(tall, _home_tall(), w)
		turn = turn * (1.0 - w) - 0.7 * sin(PI * w)
	if v < 1.0:
		if v == 0.0: _glow.halo(at.x, at.y, tall * 0.62, tall * 0.72, Brush.BLUE, 0.55 * minf(s * 2.0, 1.0), 1.5)
		else: _light.halo(at.x, at.y, tall * 0.5, tall * 0.6, Brush.CYAN, 0.30)
		_prize.pose(at, tall, {"turn": turn, "fade": minf(s * 5.0, 1.0), "shadow": 0.55 * (1.0 - v), "sweep": Vector3(shine, 0.11, 1.0 if shine > 0.0 and shine < 1.0 else 0.0)})
	var written := soft(span(t, rise.y - 0.05, rise.y + 0.15)) * (1.0 - soft(span(t, back.x - 0.05, back.x + 0.12)))
	if written > 0.0: Ink.words(_sign.get_canvas_item(), _name, MIDDLE + Vector2(0, 411), 44.0 * (0.92 + 0.08 * written), Ink.WHITE, 0.5, 700, 1040.0, Ink.GLOW, written)


## Un piloto: el trozo de la lamina encendida que le toca.
func _sector(i: int, at: Vector2, big: float, lit: float) -> void:
	var points := PackedVector2Array()
	var uvs := PackedVector2Array()
	var middle := TAU * i / 12.0 - PI / 2.0
	for edge in 2:
		for k in 5:
			var angle := middle + TAU / 24.0 * ((k - 2) / 2.0) * (1.0 if edge == 0 else -1.0)
			var spot := Vector2.from_angle(angle) * (238.0 if edge == 0 else 290.0)
			points.append(at + (spot - OFFSET) * big)
			uvs.append((spot - OFFSET) / Vector2(_reel.size) + Vector2(0.5, 0.5))
	RenderingServer.canvas_item_add_polygon(_metal.get_canvas_item(), points, PackedColorArray([Color(1, 1, 1, lit)]), uvs, _on.get_rid())


## A donde vuelve la carta: su casilla o, si no esta a la vista, el pedestal.
func _home() -> Vector2:
	var cell: Rect2 = shop.cell_of(_id)
	return cell.get_center() * U if cell.size.x > 0.0 else STAND


func _home_tall() -> float:
	var cell: Rect2 = shop.cell_of(_id)
	return cell.size.y * U if cell.size.x > 0.0 else STAND_TALL


func _settle() -> void:
	if not _done: shop.reveal(order)
	shop.show_credits(before - _paid)
	shop.show_veil(0.0)
