extends "res://scenes/shop/shop_fx.gd"
## Tienda de Kaiba: elegir una carta. Un lector recorre su casilla y el holograma viaja al pedestal.
## No bloquea: se puede seguir eligiendo o comprar mientras dura.

const READ := 0.20
const TRIP := Vector2(0.14, 0.52)
const LAND := 0.84

var from := Rect2()                      # casilla de la carta, en unidades de pantalla
var solid := false                       # ya no se puede comprar mas: llega como carta, no como holograma
var _old: Texture2D                      # la que habia en el pedestal
var _floor: Brush
var _leaving: Card
var _ghost: Card
var _light: Brush


func _build() -> void:
	blocking = false
	length = LAND
	if short: speed *= 1.8
	_floor = _layer(true)
	_leaving = _card(_old)
	_ghost = _card(shop.card_art(order.keys()[0]))
	_light = _layer(true)


func _step(t: float, _delta: float) -> void:
	_floor.clear()
	_light.clear()
	var center := from.get_center() * U
	var tall := from.size.y * U
	var wide := from.size.x * U
	_leaving.visible = _old != null and t < 0.18
	if _leaving.visible: _leaving.pose(STAND, STAND_TALL * (1.0 - soft(span(t, 0.06, 0.18)) * 0.98), {"hologram": 1.0, "clock": clock})
	if t < READ and from.size.y > 0.0:
		var y := center.y - tall / 2.0 + tall * t / READ
		_light.ray(Vector2(center.x - wide / 2.0, y), Vector2(center.x + wide / 2.0, y), Brush.PALE, 2.0, 1.3)
		_light.halo(center.x, y, 60, 26, Brush.CYAN, 0.8)
	var u := span(t, TRIP.x, TRIP.y)
	_ghost.visible = u > 0.0
	if u <= 0.0: return
	var e := soft(u)
	var at := center.lerp(STAND, e) - Vector2(0, 60.0 * sin(PI * e))
	var high := lerpf(tall, STAND_TALL, e)
	var k := 1.0 - span(t, TRIP.y, LAND)
	if u >= 1.0: high = STAND_TALL * (1.0 + 0.04 * k * sin(k * 9.0))
	_ghost.pose(at, high, {"turn": -0.9 * sin(PI * e), "fade": 0.92 if u < 1.0 else 1.0, "shadow": 0.25 * (1.0 - e), "hologram": 0.0 if solid and u >= 1.0 else 1.0, "clock": clock})
	_light.halo(at.x, at.y, high * 0.55, high * 0.7, Brush.BLUE, 0.45 * sin(PI * u))
	if u >= 1.0: _plate_light(_floor, 0.9 * k)


func _settle() -> void:
	shop.hold_stand(false)
