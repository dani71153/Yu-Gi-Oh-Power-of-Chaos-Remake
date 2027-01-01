extends Node2D
## Tienda de Kaiba: base de las animaciones de compra. Cada una va en su archivo y se cambia sin tocar las demas:
##   shop_fx_pick.gd    elegir una carta de la lista
##   shop_fx_print.gd   carta normal: impresion laser
##   shop_fx_vault.gd   carta de 2.000: puerta blindada
##   shop_fx_case.gd    mazo entero: maletin
##   shop_fx_refuse.gd  no alcanza
## La carta ya esta comprada y guardada cuando empiezan: solo la enseñan. Medidas de los dibujos aprobados,
## 1200x900, y segundos a velocidad normal; `speed` sale de Configuracion (LauncherSettings.shop_*_speed).

signal ended

const Brush := preload("res://scenes/shop/shop_brush.gd")
const Card := preload("res://scenes/shop/shop_card.gd")
const Ink := preload("res://scenes/shop/shop_ink.gd")
const Store := preload("res://scenes/shop/shop_store.gd")
const U := 1.5                           # medidas de la animacion por unidad de pantalla
const WIDE := 1200.0
const HIGH := 900.0
const PURSE := Vector2(626, 22) * U      # de donde salen las fichas
const STAND := Vector2(138, 150) * U     # centro de la carta del pedestal
const STAND_TALL := 184.0 * U
const PLATE := 246.0 * U                 # altura del plato

var shop: Node2D                         # shop_kaiba.gd
var order := {}                          # id -> copias compradas
var before := 0                          # saldo antes de pagar
var short := false
var speed := 1.0
var clock := 0.0
var length := 1.0
var blocking := true                     # mientras dura, un clic solo la salta
var _rng := RandomNumberGenerator.new()
var _sparks: Array[Dictionary] = []
var _coins: Array[Dictionary] = []
var _cues := {}                          # sonidos ya dados


static func span(t: float, a: float, b: float) -> float:
	return clampf((t - a) / (b - a), 0.0, 1.0)


static func soft(x: float) -> float:
	x = clampf(x, 0.0, 1.0)
	return x * x * (3.0 - 2.0 * x)


static func brake(x: float) -> float:    # rapido y frena
	return 1.0 - pow(1.0 - clampf(x, 0.0, 1.0), 3.0)


static func rush(x: float) -> float:
	return pow(clampf(x, 0.0, 1.0), 3.0)


static func bounce(x: float) -> float:   # se pasa un poco y vuelve
	x = clampf(x, 0.0, 1.0) - 1.0
	return x * x * (2.9 * x + 1.9) + 1.0


func begin(the_shop: Node2D, what: Dictionary, paid_from: int, motion: String, pace: String) -> void:
	shop = the_shop
	order = what
	before = paid_from
	short = motion == "short"
	speed = float(LauncherSettings.SHOP_SPEEDS.get(pace, 1.0))
	scale = Vector2.ONE / U
	_rng.randomize()
	_build()


## Crea las capas, de abajo arriba, y pone `length`.
func _build() -> void:
	pass


## Un fotograma.
func _step(_t: float, _delta: float) -> void:
	pass


## Lo que tiene que quedar puesto, acabe sola o la salten.
func _settle() -> void:
	pass


func advance(delta: float) -> void:
	var passed := delta * speed
	clock += passed
	_step(clock, passed)
	if clock >= length: finish()


func finish() -> void:
	_settle()
	ended.emit()


func _layer(light := false) -> Brush:
	var made := Brush.new(light)
	add_child(made)
	return made


func _card(texture: Texture2D) -> Card:
	var made := Card.new()
	made.set_art(texture)
	made.visible = false
	add_child(made)
	return made


func _cue(name: String, when: bool) -> void:
	if not when or _cues.has(name): return
	_cues[name] = true
	Audio.play_sfx("kaiba/voice/internal/%s.wav" % name.get_slice(":", 0))


## El saldo baja de `from` a `to` mientras `k` va de 0 a 1.
func _pay(from: int, to: int, k: float, bump: float) -> void:
	shop.show_credits(to if k >= 1.0 else from - int(roundf((from - to) * soft(k) / 20.0)) * 20, bump)


# --- fichas: salen del saldo, cada una con su curva --------------------------------------------------

func _throw_coins(amount: int, target: Callable, start: float, pace: float, lasts: float, high := -90.0, size := 30.0) -> Array[Dictionary]:
	var made: Array[Dictionary] = []
	for i in amount:
		made.append({"at": start + i * pace, "lasts": lasts * (1.0 + 0.12 * _rng.randf()), "from": PURSE + Vector2(_rng.randf_range(-9, 9), _rng.randf_range(-5, 5)), "to": target.call(i),
			"high": high * _rng.randf_range(0.6, 1.3), "side": _rng.randf_range(-60, 60), "spin": _rng.randi() % 24, "size": size * _rng.randf_range(0.9, 1.1)})
	_coins.append_array(made)
	return made


static func lands(coin: Dictionary) -> float:
	return coin["at"] + coin["lasts"]


static func _coin_at(coin: Dictionary, u: float) -> Vector2:
	var v := u * u * (1.6 - 0.6 * u)
	return Vector2(coin["from"]).lerp(coin["to"], v) + Vector2(coin["side"], coin["high"]) * sin(PI * v)


func _draw_coins(paint: Brush, light: Brush, t: float) -> void:
	for coin in _coins:
		var u: float = (t - coin["at"]) / coin["lasts"]
		if u < 0.0 or u > 1.0: continue
		var at := _coin_at(coin, u)
		var tail := _coin_at(coin, maxf(u - 0.07, 0.0))
		light.ray(tail, at, Brush.BLUE, 5.0, 0.55, false)
		light.ray(tail.lerp(at, 0.5), at, Brush.CYAN, 2.5, 0.7, false)
		light.halo(at.x, at.y, coin["size"] * 0.9, coin["size"] * 0.9, Brush.BLUE, 0.35)
		paint.coin(at.x, at.y, coin["size"] * (1.15 - 0.25 * u), int(coin["spin"] + t * 40.0))


# --- chispas -----------------------------------------------------------------------------------------

func _spray(amount: int, at: Vector2, force: float, color: Color, angles: Vector2, life := 0.45, weight := 700.0, spread := 0.0) -> void:
	for i in amount:
		_sparks.append({"at": at + Vector2(_rng.randf_range(-spread, spread), 0), "speed": Vector2.from_angle(_rng.randf_range(angles.x, angles.y)) * force * _rng.randf_range(0.25, 1.0),
			"age": 0.0, "life": life * _rng.randf_range(0.4, 1.0), "weight": weight, "color": color})


func _draw_sparks(light: Brush, delta: float) -> void:
	for spark in _sparks:
		spark["at"] += spark["speed"] * delta
		spark["speed"].y += spark["weight"] * delta
		spark["age"] += delta
	_sparks = _sparks.filter(func(s: Dictionary) -> bool: return s["age"] < s["life"])
	for spark in _sparks:
		light.ray(spark["at"] - spark["speed"] * 0.022, spark["at"], spark["color"], 1.6, 1.1 * (1.0 - spark["age"] / spark["life"]), false)


# --- piezas comunes ----------------------------------------------------------------------------------

## El plato del pedestal encendido.
func _plate_light(light: Brush, k: float, color := Brush.BLUE) -> void:
	if k <= 0.0: return
	for circle: Array in [[88, 1.0], [72, 0.6], [54, 0.9]]: light.ring(STAND.x, PLATE, circle[0] * U, circle[0] / 3.6 * U, color, 3.0, k * circle[1] * 0.8)
	light.halo(STAND.x, PLATE, 120 * U, 40 * U, color, 0.5 * k)


## Destello verde en «Tienes» al llegar una copia.
func _owned_light(light: Brush, k: float) -> void:
	light.halo(222 * U, 445.4 * U, 70, 26, Brush.GREEN, 0.9 * k)
	light.halo(138 * U, 445.4 * U, 200, 26, Brush.GREEN, 0.25 * k)
