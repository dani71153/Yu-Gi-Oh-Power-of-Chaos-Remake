extends Node2D
## Mazo, cementerio y fusion de Kaiba como un bloque con altura de verdad (LauncherSettings.deck_look;
## Pen de Kaiba, K25). La pila original se apila en diagonal y, con la mesa inclinada, parece torcida
## hacia el jugador; aqui se ve el canto de delante. "block" se apoya en la mesa; "tray" va en una
## bandeja de acero con luces que levanta el fondo. Solo con la camara inclinada. Dibuja en pantalla,
## justo debajo de `_board` (replay_viewer.gd), que le pasa los montones en cada repaso de la mesa.

const Paint := preload("res://scenes/duel/duel_card_paint.gd")
const HALF := DuelGeometry.FIELD_SIZE / 2.0
const LONG := DuelGeometry.FIELD_SIZE.y
const FULL := 40.0                 # cartas de un mazo entero...
const THICK := {"block": 21.0, "tray": 23.0}   # ...y lo que levanta sobre la mesa
const LEAN := 11.0                 # inclinacion de la bandeja, en grados
const LIP := 5.0                   # y altura de su borde de delante
const RISE := 0.22                 # segundos que tarda en salir de la mesa
const AWAIT := 0.6                 # y los que espera a una carta que viene de camino
const PAPER := Color(0.80, 0.82, 0.86)
const STEEL := Color(0.36, 0.42, 0.49)
const DARK := Color(0.07, 0.09, 0.12)
const LEDS := [Color(0.25, 0.85, 1.0), Color(1.0, 0.33, 0.28)]

var look := "block"
var _next := {}
var _shown := {}
var _out := {}                     # cuanto ha salido cada bandeja, 0-1
var _awaited := {}                 # segundos que aun se espera una carta en un monton vacio


func _init(which := "block") -> void:
	look = which
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS


# --- lo que pide la mesa -----------------------------------------------------------------------

func begin() -> void:
	_next = {}


## Un monton con `count` cartas a la vista (barajando, menos de las que tiene). `bare`: la de encima
## la dibuja una animacion.
func put(p: int, loc: int, pile: Dictionary, count: int, bare: bool) -> void:
	var face := bool(pile.get("face", loc == DuelMem.LOC_GRAVE))
	var width := 1.0
	if int(pile.get("animation_state", 0)) == 7:
		var counter := int(pile.get("animation_counter", 0))
		if counter >= 128: face = not face
		width = absf(DuelVisualMath.cos_fx(counter) / 65536.0)
	_next[Vector2i(p, loc)] = [count, int(pile["top"]) if face else -1, width, bare]


func finish() -> void:
	if _next == _shown: return
	_shown = _next.duplicate(true)
	set_process(true)
	queue_redraw()


## Viene una carta de camino: si el monton esta vacio, su bandeja sale ya.
func expect(p: int, loc: int) -> void:
	_awaited[Vector2i(p, loc)] = AWAIT
	set_process(true)


## Donde queda una carta del monton, para lo que se mueve plano por la mesa: el punto de la mesa que en
## pantalla cae sobre ella. Mismo indice que classic_pile.gd: la de encima o la del fondo.
func spot(p: int, loc: int, index: int, count: int) -> Vector2:
	var bottom := (index != 0) if loc == DuelMem.LOC_DECK else (index == 0)
	return DuelCamera.unproject(_pose(p, loc, 1.0).call(0.0, LONG / 2.0, 0.0 if bottom else _thick(count)))


# --- medidas -----------------------------------------------------------------------------------

func _thick(count: int) -> float:
	return THICK[look] * minf(count / FULL, 1.4)


## Punto del monton en pantalla: a lo ancho desde el centro, a lo largo desde el canto de delante y
## hacia arriba. `out`: cuanto ha salido la bandeja.
func _pose(p: int, loc: int, out: float) -> Callable:
	var at := DuelGeometry.location(p, loc)
	var angle := deg_to_rad(LEAN) * out if look == "tray" else 0.0
	var foot := LIP * out if look == "tray" else 0.0
	return func(across: float, along: float, up: float) -> Vector2:
		return DuelCamera.raised(Vector2(at.x + across, at.y + HALF.y - cos(angle) * along + sin(angle) * up), foot + sin(angle) * along + cos(angle) * up)


# --- dibujo ------------------------------------------------------------------------------------

func _process(delta: float) -> void:
	var moving := false
	for p in 2:
		for loc in [DuelMem.LOC_FUSION, DuelMem.LOC_DECK, DuelMem.LOC_GRAVE]:
			var key := Vector2i(p, loc)
			var wait := maxf(0.0, _awaited.get(key, 0.0) - delta)
			_awaited[key] = wait
			var goal := 1.0 if _shown.has(key) or wait > 0.0 else 0.0
			var now: float = _out.get(key, goal)   # al empezar ya estan fuera
			_out[key] = move_toward(now, goal, delta / RISE)
			if now != goal or wait > 0.0: moving = true
	if moving and look == "tray": queue_redraw()
	if not moving: set_process(false)


func _draw() -> void:
	for p in [1, 0]:
		for loc in [DuelMem.LOC_FUSION, DuelMem.LOC_DECK, DuelMem.LOC_GRAVE]:
			var key := Vector2i(p, loc)
			var out := smoothstep(0.0, 1.0, _out.get(key, 1.0 if _shown.has(key) else 0.0)) if look == "tray" else 1.0
			if look == "tray" and out > 0.0: _tray(p, loc, out)
			if _shown.has(key) and int(_shown[key][0]) > 0: _block(p, loc, out, _shown[key])


func _block(p: int, loc: int, out: float, pile: Array) -> void:
	var at := _pose(p, loc, out)
	var thick := _thick(pile[0])
	if look == "block": _shade(p, loc, HALF.x, 0.0, LONG, 1.0)
	# Costado que mira a la camara.
	var side := _facing(at, HALF.x, thick)
	_quad([at.call(side, 0.0, 0.0), at.call(side, LONG, 0.0), at.call(side, LONG, thick), at.call(side, 0.0, thick)],
		[PAPER.darkened(0.72), PAPER.darkened(0.78), PAPER.darkened(0.55), PAPER.darkened(0.48)])
	# Canto de delante, por laminas: cada una con su linea de sombra.
	var sheets := clampi(int(thick * 0.33), 1, 9)
	for i in sheets:
		var low := thick * i / sheets
		var high := thick * (i + 1.0) / sheets
		var lit := lerpf(0.42, 0.98, (i + 1.0) / sheets)
		for band: Array in [[low, lerpf(low, high, 0.3), 0.42], [lerpf(low, high, 0.3), high, 1.0]]:
			var tone := Color(PAPER.r * lit * band[2], PAPER.g * lit * band[2], PAPER.b * lit * band[2])
			_quad([at.call(-HALF.x, 0.0, band[0]), at.call(HALF.x, 0.0, band[0]), at.call(HALF.x, 0.0, band[1]), at.call(-HALF.x, 0.0, band[1])], [tone, tone, tone, tone])
		if i > 0: _line(at.call(side, 0.0, low), at.call(side, LONG, low), Color(0.02, 0.02, 0.04, 0.45), 0.5)
	# Carta de encima. Mientras la mueve una animacion, o al girar, asoma la siguiente.
	var card := int(pile[1])
	var width := HALF.x * float(pile[2])
	if pile[3] or width < HALF.x:
		if loc == DuelMem.LOC_GRAVE: _quad(_top(at, p, HALF.x, thick), [DARK, DARK, DARK, DARK])
		else: Paint.card(self, _top(at, p, HALF.x, thick), _texture(-1))
	if not pile[3] and width > 0.5: Paint.card(self, _top(at, p, width, thick), _texture(card))
	var rim := _top(at, p, HALF.x, thick)
	for i in 4: _line(rim[i], rim[(i + 1) % 4], Color(1, 0.86, 0.7, 0.35), 0.5)


## Cara de arriba, desde la esquina superior izquierda de la carta; la del rival mira hacia el.
func _top(at: Callable, p: int, width: float, thick: float) -> PackedVector2Array:
	var turn := -1.0 if p == 1 else 1.0
	var back := 0.0 if p == 1 else LONG
	return PackedVector2Array([at.call(-width * turn, back, thick), at.call(width * turn, back, thick), at.call(width * turn, LONG - back, thick), at.call(-width * turn, LONG - back, thick)])


## Bandeja de acero: borde, fondo oscuro y una tira de luz a cada lado, del color de su jugador.
func _tray(p: int, loc: int, out: float) -> void:
	var at := _pose(p, loc, out)
	var ground := DuelGeometry.location(p, loc)
	var wide := HALF.x + 4.0
	var near := -4.0
	var far := LONG + 4.0
	var under := func(across: float, along: float) -> Vector2: return DuelCamera.project(Vector2(ground.x + across, ground.y + HALF.y - along))
	_shade(p, loc, wide, near, far, out)
	var side := _facing(at, wide, 4.0)
	_quad([under.call(side, near), under.call(side, far), at.call(side, far, 0.0), at.call(side, near, 0.0)], [DARK, DARK, STEEL.darkened(0.45), STEEL.darkened(0.3)], out)
	_quad([under.call(-wide, near), under.call(wide, near), at.call(wide, near, 0.0), at.call(-wide, near, 0.0)], [DARK, DARK, STEEL, STEEL], out)
	var rim := [at.call(-wide, far, 0.0), at.call(wide, far, 0.0), at.call(wide, near, 0.0), at.call(-wide, near, 0.0)]
	_quad(rim, [STEEL.darkened(0.25), STEEL.darkened(0.25), STEEL.lightened(0.18), STEEL.lightened(0.18)], out)
	_quad([at.call(-wide + 2.5, far - 2.5, 0.0), at.call(wide - 2.5, far - 2.5, 0.0), at.call(wide - 2.5, near + 2.5, 0.0), at.call(-wide + 2.5, near + 2.5, 0.0)], [DARK, DARK, DARK, DARK], out)
	for i in 4: _line(rim[i], rim[(i + 1) % 4], Color(0.85, 0.92, 1.0, (0.75 if i == 2 else 0.4) * out), 0.7)
	for x: float in [-wide + 1.2, wide - 1.2]:
		_line(at.call(x, 4.0, 0.0), at.call(x, 30.0, 0.0), Color(LEDS[p], 0.35 * out), 2.2)
		_line(at.call(x, 4.0, 0.0), at.call(x, 30.0, 0.0), Color(LEDS[p].lightened(0.4), out), 0.8)


## Sombra suave sobre la mesa.
func _shade(p: int, loc: int, wide: float, near: float, far: float, power: float) -> void:
	var at := DuelGeometry.location(p, loc)
	for k in 4:
		var grow := 1.5 + k * 1.6
		var tone := Color(0, 0, 0, 0.2 * power)
		_quad([DuelCamera.project(Vector2(at.x - wide - grow, at.y + HALF.y - far - grow)), DuelCamera.project(Vector2(at.x + wide + grow, at.y + HALF.y - far - grow)),
			DuelCamera.project(Vector2(at.x + wide + grow, at.y + HALF.y - near + grow)), DuelCamera.project(Vector2(at.x - wide - grow, at.y + HALF.y - near + grow))], [tone, tone, tone, tone])


## Lado del monton que mira a la camara: el de la derecha (+) o el de la izquierda (-).
static func _facing(at: Callable, wide: float, up: float) -> float:
	var corner: Vector2 = at.call(wide, 0.0, 0.0)
	return wide if (at.call(wide, LONG, 0.0) - corner).cross(at.call(wide, 0.0, up) - corner) <= 0.0 else -wide


func _texture(card: int) -> Texture2D:
	# A escala 1, las minis nativas, como _card de replay_viewer.gd.
	var small := get_tree().root.get_stretch_transform().get_scale().y <= 1.0
	return CardDB.card_texture(card, small) if card >= 0 else Assets.texture("common/mini/card_ura.png" if small else "common/card/card_ura.png")


func _quad(points: Array, tones: Array, power := 1.0) -> void:
	draw_primitive(PackedVector2Array(points), PackedColorArray(tones.map(func(tone: Color) -> Color: return Color(tone, tone.a * power))), PackedVector2Array())


func _line(from: Vector2, to: Vector2, tone: Color, width: float) -> void:
	draw_line(from, to, tone, width, true)
