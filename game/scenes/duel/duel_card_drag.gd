extends Node2D
## Arrastre de una carta de la mano al campo (no existe en el original; solo Yugi en PC,
## LauncherSettings.drag_cards). Solo es la vista: normal_duel.gd decide que cartas, acciones y
## casillas valen y ejecuta la accion con los mismos clics que el menu contextual.

const Art := preload("res://scenes/duel/duel_panel_art.gd")
const MENU_TEXT: Dictionary = preload("res://core/mobile_pointer.gd").MENU_TEXT
const RIGHT_CLICK := {"s": "Clic derecho: %s", "e": "Right-click: %s", "f": "Clic droit : %s",
	"g": "Rechtsklick: %s", "i": "Clic destro: %s", "j": "右クリック：%s"}
const NOT_NOW := {"s": "Ahora no se puede jugar", "e": "Can't be played now", "f": "Injouable pour l'instant",
	"g": "Jetzt nicht spielbar", "i": "Non giocabile ora", "j": "今は使えません"}

const BLUE := Color(0.16, 0.5, 1.0)
const GOLD := Color("ffd75e")
const HALF := Vector2(35, 46)          # casilla dibujada en el campo, como duel_zone_picker.gd
const LIFT := 0.12
const TURN := 0.18
const FALL := 0.2
const RING := 0.35
const BACK := 0.22
const SHOW_OFFSET := Vector2(36, 34)   # sobre una casilla la carta se aparta para verla

## "", "drag", "fall" (cae en la mesa), "hold" (espera a que el juego la coloque) o "back".
var state := ""
var zones: Array[int] = []
var actions: Array[int] = []
var action := 0
var hot := -1
var monster := true
var known := false                     # el motor ya ha dicho que acciones hay

signal landed                          # la carta ha terminado de caer
signal returned                        # ha vuelto a la mano

var _front: Texture2D
var _back: Texture2D
var _pointer := Vector2.ZERO
var _grab := Vector2.ZERO
var _at := Vector2.ZERO
var _tilt := 0.0
var _size := 0.8
var _rest := 0.73
var _drag_size := 0.82
var _time := 0.0                       # desde que empezo el estado
var _turn := 1.0                       # vuelta de la carta: 1 = quieta
var _turned := false                   # boca abajo (al terminar la vuelta)
var _from := Vector2.ZERO
var _home := Vector2.ZERO
var _from_tilt := 0.0
var _land := -1
var _ring := -1.0                      # negativo: aun no empieza
var _ring_zone := -1
var _ring_down := false
var _sparks: Array = []


func _init() -> void:
	z_index = 3000


func active() -> bool:
	return state != ""


## `center` y `rest`: centro y escala de la carta en la mano.
func start(card_id: int, center: Vector2, rest: float, pointer: Vector2, is_monster: bool) -> void:
	_front = CardDB.card_texture(card_id)
	_back = Assets.texture("common/card/card_ura.png")
	state = "drag"
	monster = is_monster
	known = false
	zones = []
	actions = []
	action = 0
	hot = -1
	_pointer = pointer
	_grab = center - pointer
	_at = center
	_tilt = 0.0
	_rest = rest
	_size = rest
	_drag_size = maxf(rest, 0.82)
	_time = 0.0
	_turn = 1.0
	_turned = false
	z_index = 3000
	queue_redraw()


func set_actions(list: Array[int], current: int) -> void:
	known = true
	actions = list
	action = current
	_turned = action == 5
	queue_redraw()


## Clic derecho: la accion siguiente.
func next_action() -> void:
	if actions.size() < 2: return
	action = actions[(actions.find(action) + 1) % actions.size()]
	if (action == 5) != _turned:
		_turned = action == 5
		_turn = 0.0
	hot = -1


func point(at: Vector2) -> void:
	_pointer = at
	hot = zone_at(at)


## Centro del recuadro dibujado en el campo: el de los monstruos queda algo bajo la carta.
static func _center(z: int) -> Vector2:
	return DuelGeometry.zone(0, z) + Vector2(0, 7 if z < 5 else 0)


func zone_at(at: Vector2) -> int:
	var flat := DuelCamera.unproject(at)
	for z in zones:
		if Rect2(_center(z) - HALF, HALF * 2).has_point(flat): return z
	return -1


func fall(z: int) -> void:
	state = "fall"
	_land = z
	_time = 0.0
	_from = _at
	_from_tilt = _tilt
	zones = []


func go_back(home: Vector2) -> void:
	if state == "": return
	_from = DuelCamera.project(DuelGeometry.zone(0, _land)) if state == "hold" else _at
	_from_tilt = 0.0 if state == "hold" else _tilt
	_home = home
	_time = 0.0
	if _turned: _turn = 0.0
	_turned = false
	zones = []
	state = "back"


func finish() -> void:
	state = ""
	zones = []
	z_index = 52
	queue_redraw()


## Anillo y chispas en la casilla `z`, dentro de `delay` segundos.
func impact(z: int, face_down: bool, delay := 0.0) -> void:
	_ring = -delay - 0.0001
	_ring_zone = z
	_ring_down = face_down
	_sparks.clear()
	for i in 26:
		_sparks.append([Vector2.from_angle(randf() * TAU), randf_range(34, 92), randf_range(6, 26), randf_range(0.8, 2.2)])


func _process(delta: float) -> void:
	if _ring_zone >= 0:
		_ring += delta
		if _ring >= RING: _ring_zone = -1
		queue_redraw()
	if state == "": return
	_time += delta
	_turn = minf(_turn + delta / TURN, 1.0)
	match state:
		"drag":
			var soft := 1.0 - exp(-delta * 22.0)
			var target := _pointer + (SHOW_OFFSET if hot >= 0 else _grab)
			var before := _at
			_at = _at.lerp(target, soft)
			var speed := (_at.x - before.x) / maxf(delta, 0.001)
			_tilt = lerpf(_tilt, clampf(speed * 0.0004, -0.26, 0.26), 1.0 - exp(-delta * 10.0))
			_size = lerpf(_rest, _drag_size, smoothstep(0.0, 1.0, _time / LIFT))
		"fall":
			if _time >= FALL:
				state = "hold"
				_time = 0.0
				_turn = 1.0
				z_index = 52
				impact(_land, _turned)
				landed.emit()
		"back":
			var t := ease(clampf(_time / BACK, 0.0, 1.0), 0.4)
			_at = _from.lerp(_home, t)
			_tilt = lerpf(_from_tilt, 0.0, t)
			_size = lerpf(_drag_size, _rest, t)
			if _time >= BACK:
				finish()
				returned.emit()
	queue_redraw()


# --- dibujo ------------------------------------------------------------------------------------

static func _quad(center: Vector2, size: Vector2, angle: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for corner: Vector2 in [Vector2(-0.5, -0.5), Vector2(0.5, -0.5), Vector2(0.5, 0.5), Vector2(-0.5, 0.5)]:
		out.append(center + (corner * size).rotated(angle))
	return out


## La carta ya colocada en la casilla, en la perspectiva de la camara.
func _table_quad(z: int, down: bool) -> PackedVector2Array:
	var out := _quad(DuelGeometry.zone(0, z), Vector2(50, 72), PI / 2 if down and z < 5 else 0.0)
	for i in 4: out[i] = DuelCamera.project(out[i])
	return out


## Textura deformada a cuatro esquinas, en rejilla para que la perspectiva no la parta.
func _paint(q: PackedVector2Array, texture: Texture2D, tint := Color.WHITE) -> void:
	if texture == null: return
	const CELLS := 6
	for y in CELLS:
		for x in CELLS:
			var points := PackedVector2Array()
			var uvs := PackedVector2Array()
			for corner: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]:
				var uv := (Vector2(x, y) + corner) / CELLS
				uvs.append(uv)
				points.append(q[0].lerp(q[1], uv.x).lerp(q[3].lerp(q[2], uv.x), uv.y))
			draw_primitive(points, PackedColorArray([tint, tint, tint, tint]), uvs, texture)


func _glow(q: PackedVector2Array, color: Color, power: float) -> void:
	var line := q.duplicate()
	line.append(q[0])
	for k in 5: draw_polyline(line, Color(color, 0.1 * power), 3.0 + 4.0 * k, true)
	draw_polyline(line, Color(color.lightened(0.4), power), 2.0, true)


func _shade(q: PackedVector2Array, offset: Vector2, alpha: float) -> void:
	var mid := (q[0] + q[2]) / 2.0
	for k in 5:
		var out := PackedVector2Array()
		for point_at in q: out.append(mid + (point_at - mid) * (1.0 + 0.03 * k) + offset)
		_fill(out, Color(0, 0, 0, alpha / 5.0))


## Cuadrilatero relleno; de canto no se puede triangular y tampoco se veria.
func _fill(q: PackedVector2Array, color: Color) -> void:
	draw_primitive(q, PackedColorArray([color, color, color, color]), PackedVector2Array())


func _draw() -> void:
	if _ring_zone >= 0 and _ring >= 0.0: _draw_ring()
	if state == "": return
	for z in zones:
		var q := PackedVector2Array()
		for corner: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
			q.append(DuelCamera.project(_center(z) + HALF * corner))
		var on := z == hot
		var shown := minf(_time / LIFT, 1.0)
		_fill(q, Color(BLUE, (0.4 if on else 0.2) * shown))
		_glow(q, Color.WHITE if on else BLUE, (1.0 if on else 0.75) * shown)
	if state == "drag" and hot >= 0:
		_paint(_table_quad(hot, _turned), _back if _turned else _front, Color(1, 1, 1, 0.8))
	if state == "hold":
		_paint(_table_quad(_land, _turned), _back if _turned else _front)
		return
	var squeeze := maxf(absf(cos(_turn * PI)), 0.02)
	var down := _turned if _turn >= 0.5 else not _turned
	var texture := _back if down else _front
	var card := _quad(_at, DuelGeometry.HAND_SIZE * _size * Vector2(squeeze, 1.0), _tilt)
	if state == "fall":
		var t := clampf(_time / FALL, 0.0, 1.0)
		var land := _table_quad(_land, _turned)
		_shade(land, Vector2(0, 2), 0.45 * t)
		t = t * t
		# De la mano a la mesa: se mueve, se encoge y gira hacia la postura final.
		var angle := lerpf(_from_tilt, PI / 2 if _turned and _land < 5 else 0.0, t)
		var upright := _quad(_from.lerp(DuelCamera.project(DuelGeometry.zone(0, _land)), t) - Vector2(0, 26.0 * sin(t * PI)),
				DuelGeometry.HAND_SIZE * lerpf(_size, 0.5, t) * Vector2(squeeze, 1.0), angle)
		for i in 4: card[i] = upright[i].lerp(land[i], t)
	else: _shade(card, Vector2(10, 15), 0.45)
	_paint(card, texture)
	if state != "back": _glow(card, GOLD, 0.7)
	if state == "drag" and known: _draw_caption()


func _draw_caption() -> void:
	var names: Array = MENU_TEXT.get(Assets.lang, MENU_TEXT["e"])
	var title: String = NOT_NOW.get(Assets.lang, NOT_NOW["e"]) if action == 0 else names[action]
	var hint := ""
	if actions.size() > 1:
		hint = String(RIGHT_CLICK.get(Assets.lang, RIGHT_CLICK["e"])) % names[actions[(actions.find(action) + 1) % actions.size()]]
	var width := maxf(Art._width(Art.font(), title, 15), Art._width(Art.font(), hint, 11) + (20.0 if hint != "" else 0.0)) + 22.0
	var size := Vector2(width, 44 if hint != "" else 26)
	var half := DuelGeometry.HAND_SIZE.y * _size / 2.0
	var mid := _at + Vector2(0, half + 10.0 + size.y / 2.0)
	if mid.y + size.y / 2.0 > 596.0: mid.y = _at.y - half - 10.0 - size.y / 2.0
	mid.x = clampf(mid.x, 232.0 + width / 2.0, 796.0 - width / 2.0)
	var rect := Rect2(mid - size / 2.0, size)
	Art.box(self, rect, Color(0.05, 0.03, 0.1, 0.94), GOLD, 7, 1)
	Art.label(self, title, rect.position + Vector2(width / 2.0, 14 if hint != "" else 13), 15, GOLD, 0.5)
	if hint == "": return
	var left := rect.position.x + (width - Art._width(Art.font(), hint, 11) - 16.0) / 2.0
	var mouse := Rect2(left, rect.position.y + 24, 10, 14)
	Art.box(self, mouse, Color.TRANSPARENT, Color.WHITE, 5, 1)
	draw_rect(Rect2(mouse.position + Vector2(5, 1), Vector2(4, 5)), GOLD)
	Art.label(self, hint, Vector2(left + 16.0, rect.position.y + 31), 11, Color("f5edd9"))


func _draw_ring() -> void:
	var t := _ring / RING
	var fade := 1.0 - t * t
	var mid := DuelGeometry.zone(0, _ring_zone)
	for k in 3:
		var radius := (26.0 + 62.0 * ease(t, 0.4)) * (1.0 - 0.16 * k)
		var points := PackedVector2Array()
		for i in 49: points.append(DuelCamera.project(mid + Vector2.from_angle(i * TAU / 48.0) * radius))
		for g in 4: draw_polyline(points, Color(GOLD, (0.16 - 0.03 * k) * fade), 2.0 + g * 4.0, true)
		draw_polyline(points, Color(GOLD.lightened(0.5), (0.9 - 0.28 * k) * fade), 2.0, true)
	_glow(_table_quad(_ring_zone, _ring_down), GOLD, fade)
	for spark: Array in _sparks:
		var at := DuelCamera.project(mid + spark[0] * float(spark[1]) * ease(t, 0.5)) - Vector2(0, float(spark[2]) * sin(t * PI))
		draw_circle(at, float(spark[3]) * 3.0, Color(GOLD, 0.16 * fade))
		draw_circle(at, float(spark[3]), Color(1, 0.95, 0.75, fade))
