extends "res://scenes/shop/shop_fx.gd"
## Tienda de Kaiba: no alcanza. El boton se niega y se pone rojo, el holograma se corta un instante, las fichas se
## vuelven a medio camino y el saldo avisa. Sin animacion solo queda el boton en rojo y el sonido.

const ENDS := Vector2(1.55, 1.80)

var still := false
var with_stand := true                   # en la pagina del mazo no hay pedestal
var _light: Brush
var _money: Brush


func _build() -> void:
	blocking = false
	length = 2.0
	_light = _layer(true)
	_money = _layer()
	if not still: _throw_coins(6, func(i: int) -> Vector2: return Vector2(STAND.x + 30.0 * (i - 2.5), PLATE), 0.02, 0.03, 0.36, -70.0)
	Audio.play_sfx("kaiba/voice/internal/unable.wav")


func _step(t: float, _delta: float) -> void:
	_light.clear()
	_money.clear()
	var red := soft(span(t, 0.06, 0.14)) * (1.0 - soft(span(t, ENDS.x, ENDS.y)))
	var g := t - 0.08
	shop.refuse_button(red, 0.0 if still or g < 0.0 or g > 0.8 else 10.0 * exp(-g * 7.0) * sin(g * 46.0) / U)
	var alarm := soft(span(t, 0.34, 0.42)) * (1.0 - soft(span(t, ENDS.x, ENDS.y)))
	shop.show_credits(before, 0.0, alarm)
	if still: return
	var broken := exp(-g * 6.0) if g > 0.0 and g < 0.7 else 0.0
	if with_stand:
		if broken > 0.05:
			_rng.seed = int(t * 30.0) + 7
			var cuts := PackedFloat32Array()
			var slips := PackedFloat32Array()
			for i in 7: cuts.append(_rng.randf())
			cuts.sort()
			for i in 8: slips.append(_rng.randf_range(-0.13, 0.13))
			shop.stand_look = {"tear": broken, "cuts": cuts, "slips": slips, "red": broken, "fade": 1.0 - 0.35 * broken}
		else: shop.stand_look = {}
		for circle: Array in [[88, 1.0], [72, 0.6], [54, 0.9]]: _light.ring(STAND.x, PLATE, circle[0] * U, circle[0] / 3.6 * U, Brush.RED, 3.0, broken * circle[1] * 0.8)
		for coin in _coins:              # salen, no llegan y vuelven
			var w: float = (t - coin["at"]) / 0.62
			if w <= 0.0 or w >= 1.0: continue
			var v := sin(PI * w) * 0.42
			var at := Vector2(coin["from"]).lerp(coin["to"], v) + Vector2(coin["side"] * 0.5 * v, 0)
			_money.coin(at.x, at.y, coin["size"], int(coin["spin"] + t * 40.0), Color.WHITE.lerp(Color(1.0, 0.32, 0.28), soft(span(w, 0.4, 0.6))))
			_light.halo(at.x, at.y, coin["size"], coin["size"], Brush.RED if w > 0.5 else Brush.BLUE, 0.35)
	if alarm > 0.0: _light.halo(695 * U, 22 * U, 190, 44, Brush.RED, 0.42 * alarm * (0.5 + 0.5 * cos((t - 0.36) * 11.0)))


func _settle() -> void:
	shop.stand_look = {}
	shop.refuse_button(0.0, 0.0)
	shop.show_credits(before)
